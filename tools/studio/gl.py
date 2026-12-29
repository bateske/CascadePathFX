"""A dark stage for the camera. Offscreen OpenGL without any extra packages.

The films are lit and photographed by fragment shaders. This module opens a
hidden window through the Windows OpenGL driver, links GLSL with #include
support and hands back pixels as NumPy arrays. The exposed one-bit negatives
are committed under art/, so rebuilding the cartridge never needs a GPU.
"""
import ctypes as C
import re
import sys
from ctypes import wintypes as WT
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
LIB = HERE/'lib'

GL_FRAGMENT, GL_VERTEX = 0x8B30, 0x8B31
GL_TEXTURE_2D, GL_FRAMEBUFFER = 0x0DE1, 0x8D40
GL_FLOAT, GL_UBYTE = 0x1406, 0x1401
FORMATS = {'rgba16f': (0x881A, 0x1908, GL_FLOAT), 'rgba32f': (0x8814, 0x1908, GL_FLOAT),
           'r32f': (0x822E, 0x1903, GL_FLOAT), 'rg32f': (0x8230, 0x8227, GL_FLOAT)}

VERTEX = """#version 430
void main(){ gl_Position=vec4(vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.,0,1); }
"""


class PIXELFORMAT(C.Structure):
    _fields_ = [('nSize', WT.WORD), ('nVersion', WT.WORD), ('dwFlags', WT.DWORD),
                ('iPixelType', C.c_ubyte), ('cColorBits', C.c_ubyte), ('pad', C.c_ubyte*13),
                ('cDepthBits', C.c_ubyte), ('cStencilBits', C.c_ubyte), ('cAux', C.c_ubyte),
                ('iLayerType', C.c_ubyte), ('bReserved', C.c_ubyte),
                ('m', WT.DWORD*3)]


class GL:
    """Entry points resolved by name. gl.UseProgram(p) calls glUseProgram."""
    def __init__(self):
        if sys.platform != 'win32':
            raise RuntimeError('Shooting new negatives needs Windows OpenGL. Packing does not.')
        user, gdi = C.WinDLL('user32'), C.WinDLL('gdi32')
        self.dll = C.WinDLL('opengl32')
        user.CreateWindowExW.restype = WT.HWND
        user.CreateWindowExW.argtypes = [WT.DWORD, WT.LPCWSTR, WT.LPCWSTR, WT.DWORD]+[C.c_int]*4+[C.c_void_p]*4
        user.GetDC.restype = C.c_void_p
        user.GetDC.argtypes = [WT.HWND]
        gdi.ChoosePixelFormat.argtypes = [C.c_void_p, C.c_void_p]
        gdi.SetPixelFormat.argtypes = [C.c_void_p, C.c_int, C.c_void_p]
        self.dll.wglCreateContext.restype = C.c_void_p
        self.dll.wglCreateContext.argtypes = [C.c_void_p]
        self.dll.wglMakeCurrent.argtypes = [C.c_void_p, C.c_void_p]
        self.dll.wglGetProcAddress.restype = C.c_void_p
        self.dll.wglGetProcAddress.argtypes = [C.c_char_p]
        self.hwnd = user.CreateWindowExW(0, 'STATIC', 'studio', 0, 0, 0, 16, 16, None, None, None, None)
        dc = user.GetDC(self.hwnd)
        fmt = PIXELFORMAT(nSize=C.sizeof(PIXELFORMAT), nVersion=1, dwFlags=0x24, cColorBits=32)
        gdi.SetPixelFormat(dc, gdi.ChoosePixelFormat(dc, C.byref(fmt)), C.byref(fmt))
        ctx = self.dll.wglCreateContext(dc)
        if not self.dll.wglMakeCurrent(dc, ctx):
            raise RuntimeError('could not open an OpenGL context')
        self.cache = {}
        self.dll.glGetString.restype = C.c_char_p
        self.renderer = self.dll.glGetString(0x1F01).decode()

    def __getattr__(self, name):
        if name not in self.cache:
            p = self.dll.wglGetProcAddress(('gl'+name).encode())
            if p and p > 3:
                f = self.dll._FuncPtr(p)
            else:
                f = getattr(self.dll, 'gl'+name)
            f.restype = C.c_int if name[:3] in ('Get', 'Cre', 'Che') else None
            self.cache[name] = f
        return self.cache[name]


_gl = None
def gl():
    global _gl
    if _gl is None:
        _gl = GL()
    return _gl


def source(path, seen=None):
    """Expand #include "file", pasting each file once. Returns [(text, file, line)]."""
    seen = set() if seen is None else seen
    path = Path(path)
    seen.add(path.resolve())
    out = []
    for n, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        m = re.match(r'\s*#include\s+"([^"]+)"', line)
        if m:
            other = next((d/m[1] for d in (LIB, path.parent, HERE) if (d/m[1]).exists()), None)
            if other is None:
                raise FileNotFoundError(f'{path}:{n}: {m[1]}')
            if other.resolve() not in seen:
                out += source(other, seen)
        else:
            out.append((line, path.name, n))
    return out


class Program:
    def __init__(self, text, origin=()):
        g = gl()
        self.id = g.CreateProgram()
        for kind, body in ((GL_VERTEX, VERTEX), (GL_FRAGMENT, text)):
            s = g.CreateShader(kind)
            raw = body.encode()
            g.ShaderSource(s, 1, C.byref(C.c_char_p(raw)), None)
            g.CompileShader(s)
            ok = C.c_int()
            g.GetShaderiv(s, 0x8B81, C.byref(ok))
            if not ok.value:
                log = C.create_string_buffer(16384)
                g.GetShaderInfoLog(s, 16384, None, log)
                # Report the file and line that were included, not the pasted text.
                def place(m):
                    k = int(m[1])-2
                    return f'{origin[k][1]}:{origin[k][2]}' if 0 <= k < len(origin) else m[0]
                msg = re.sub(r'(?m)^\d+\((\d+)\)', place, log.value.decode())
                raise SyntaxError('GLSL\n'+msg)
            g.AttachShader(self.id, s)
        g.LinkProgram(self.id)
        ok = C.c_int()
        g.GetProgramiv(self.id, 0x8B82, C.byref(ok))
        if not ok.value:
            log = C.create_string_buffer(16384)
            g.GetProgramInfoLog(self.id, 16384, None, log)
            raise SyntaxError('GLSL link\n'+log.value.decode())
        self.where = {}

    @classmethod
    def load(cls, path):
        lines = source(path)
        return cls('#version 430\n'+'\n'.join(t for t, _, _ in lines), lines)

    def use(self, **uniforms):
        g = gl()
        g.UseProgram(self.id)
        for k, v in uniforms.items():
            if k not in self.where:
                self.where[k] = g.GetUniformLocation(self.id, k.encode())
            at = self.where[k]
            if at < 0:
                continue
            if isinstance(v, (int, np.integer)):
                g.Uniform1i(at, C.c_int(int(v)))
            else:
                a = np.atleast_1d(np.asarray(v, np.float32))
                {1: g.Uniform1fv, 2: g.Uniform2fv, 3: g.Uniform3fv, 4: g.Uniform4fv}[len(a)](
                    at, 1, a.ctypes.data_as(C.c_void_p))


class Texture:
    def __init__(self, w, h, kind='rgba16f', data=None, linear=False, wrap=False):
        g = gl()
        self.w, self.h, self.kind = w, h, kind
        inner, fmt, typ = FORMATS[kind]
        name = C.c_uint()
        g.GenTextures(1, C.byref(name))
        self.id = name.value
        g.BindTexture(GL_TEXTURE_2D, self.id)
        for pname, v in ((0x2801, 0x2601 if linear else 0x2600), (0x2800, 0x2601 if linear else 0x2600),
                         (0x2802, 0x2901 if wrap else 0x812F), (0x2803, 0x2901 if wrap else 0x812F)):
            g.TexParameteri(GL_TEXTURE_2D, pname, v)
        ptr = None if data is None else np.ascontiguousarray(data, np.float32).ctypes.data_as(C.c_void_p)
        g.TexImage2D(GL_TEXTURE_2D, 0, inner, w, h, 0, fmt, typ, ptr)

    def bind(self, unit):
        g = gl()
        g.ActiveTexture(0x84C0+unit)
        g.BindTexture(GL_TEXTURE_2D, self.id)


class Target:
    """One framebuffer with one or more float textures attached."""
    def __init__(self, w, h, *kinds):
        g = gl()
        self.w, self.h = w, h
        self.maps = [Texture(w, h, k) for k in kinds]
        name = C.c_uint()
        g.GenFramebuffers(1, C.byref(name))
        self.id = name.value
        g.BindFramebuffer(GL_FRAMEBUFFER, self.id)
        for i, t in enumerate(self.maps):
            g.FramebufferTexture2D(GL_FRAMEBUFFER, 0x8CE0+i, GL_TEXTURE_2D, t.id, 0)
        g.DrawBuffers(len(kinds), (C.c_uint*len(kinds))(*(0x8CE0+i for i in range(len(kinds)))))
        assert g.CheckFramebufferStatus(GL_FRAMEBUFFER) == 0x8CD5

    def draw(self, program, **uniforms):
        g = gl()
        g.BindFramebuffer(GL_FRAMEBUFFER, self.id)
        g.Viewport(0, 0, self.w, self.h)
        program.use(**uniforms)
        g.DrawArrays(4, 0, 3)

    def read(self, i=0):
        """Rows come back top first, like an image."""
        g = gl()
        t = self.maps[i]
        _, fmt, typ = FORMATS[t.kind]
        n = {0x1908: 4, 0x8227: 2, 0x1903: 1}[fmt]
        out = np.empty((self.h, self.w, n), np.float32)
        g.BindFramebuffer(GL_FRAMEBUFFER, self.id)
        g.ReadBuffer(0x8CE0+i)
        g.PixelStorei(0x0D05, 4)
        g.ReadPixels(0, 0, self.w, self.h, fmt, typ, out.ctypes.data_as(C.c_void_p))
        return out[::-1]
