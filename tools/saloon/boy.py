"""Take the real Arduboy FX-C out of its Blender file and make it small enough for the end of a bar.

  blender -b "Arduboy FX-C.blend" --disable-autoexec -P tools/saloon/boy.py -- tools/saloon/art/boy.json

The model has half a million triangles; held before the eyes, thirty thousand do. Bodies are thinned, the tiny
parts on the board become boxes, and the copper on it goes to build/saloon/board.npz for board.py to draw. Everything is written in metres, standing on its lower edge:
x to the right, y up, z out of the front. The file is only read, never saved.
"""
import json
import sys

import bpy
from mathutils import Matrix, Vector

out = sys.argv[sys.argv.index('--') + 1]
D = bpy.data.objects
glass, case = D['Body6.001'], D['Body1']


def world(o):
    return [o.matrix_world @ v.co for v in o.data.vertices]


mean = lambda o: sum(world(o), Vector())/len(o.data.vertices)
# the assembly stands askew in the file: the glass over the screen says which way is front, two screws say what is level
flat = max(glass.data.polygons, key=lambda p: p.area)
front = (glass.matrix_world.to_3x3().inverted().transposed() @ flat.normal).normalized()
if front.dot(mean(D['Body1.009']) - mean(D['Body1.053'])) < 0: # the keys are in front of the chips
    front = -front
up = mean(D['Body1.006']) - mean(D['Body1.005']); up = (up - front*up.dot(front)).normalized()
right = up.cross(front)
here = world(case)
lo = Vector([min(p.dot(e) for p in here) for e in (right, up, front)]); hi = Vector([max(p.dot(e) for p in here) for e in (right, up, front)])
k = .0856/(hi - lo).y
own = Matrix.Scale(k, 4) @ Matrix.Translation((-(lo.x + hi.x)/2, -lo.y, -lo.z)) @ Matrix((right, up, front)).to_4x4()

# name: how many triangles are left, and what it is made of here
PARTS = {'Body1': (10500, 'clear'), 'Body1.021': (400, 'clear'), 'Body1.001': (2600, 'alu'), 'Body1.002': (2200, 'lime'), 'Body1.015': (2200, 'lime'), 'Body1.003': (1300, 'black'),
         'Body1.008': (1300, 'black'), 'Body1.009': (1300, 'black'), 'Body1.010': (1300, 'black'), 'Body1.061': (3200, 'steel'), 'Body2.036': (900, 'steel'),
         **{'Body1.'+n: (560, 'brass') for n in ('007', '012', '013', '014')}, **{'Body1.'+n: (480, 'screw') for n in ('004', '005', '006', '011')}}
# copper and solder mask are as thin as print, so they become a picture: see board.py
SKIP = {'Board.001', 'Body1.018', 'Body1.019', 'Body2', 'Body2.001', 'CopperHoles', 'Body4', 'Body1.016', 'Body1.017', 'Body4.001', 'Body3', 'Body3.001', 'Body22.001', 'Body1.057',
        'Body2.003', 'Body5.001', 'Body4.003', 'Body3.003'} # and what is behind and below the display is built after a photograph, in inside.mjs


def thinned(o, want):
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); m.transform(own @ o.matrix_world)
    t = bpy.data.objects.new('t', m); bpy.context.scene.collection.objects.link(t); have = sum(len(p.vertices) - 2 for p in m.polygons)
    w = t.modifiers.new('w', 'WELD'); w.merge_threshold = 1e-6
    flat = t.modifiers.new('f', 'DECIMATE'); flat.decimate_type = 'DISSOLVE'; flat.angle_limit = .06
    t.modifiers.new('q', 'TRIANGULATE'); bpy.context.view_layer.update(); n = len(t.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.polygons)
    if n > want:
        t.modifiers.new('d', 'DECIMATE').ratio = want/n; bpy.context.view_layer.update()
    q = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    for p in q.polygons:
        p.use_smooth = True
    q.set_sharp_from_angle(angle=.6); bpy.data.objects.remove(t); t = bpy.data.objects.new('t', q); bpy.context.scene.collection.objects.link(t)
    n = t.modifiers.new('n', 'WEIGHTED_NORMAL'); n.mode = 'FACE_AREA_WITH_ANGLE'; n.weight = 100; n.keep_sharp = True; bpy.context.view_layer.update() # the large faces are flat, and have to mirror as if they were
    q = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get())); seen, idx = {}, []
    for p in q.polygons:
        for l in p.loop_indices: # hundredths of a millimetre, hundredths of a normal
            key = tuple(round(c*1e5) for c in q.vertices[q.loops[l].vertex_index].co) + tuple(round(c*100) for c in q.corner_normals[l].vector); idx.append(seen.setdefault(key, len(seen)))
    bpy.data.objects.remove(t); return have, [c for v in seen for c in v[:3]], [c for v in seen for c in v[3:]], idx


def box(o):
    q = [own @ c for c in world(o)]
    return [round(min(c[i] for c in q)*1e5) for i in range(3)], [round(max(c[i] for c in q)*1e5) for i in range(3)]


def kind(o):
    m = o.active_material; p = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if m and m.node_tree else None
    r, g, b = p.inputs['Base Color'].default_value[:3] if p else (.5, .5, .5)
    return 'black' if max(r, g, b) < .3 else 'gold' if r > b*1.5 else 'white' if min(r, g, b) > .9 else 'steel'


parts, boxes, before, after = [], [], 0, 0
for name, (want, what) in PARTS.items():
    have, pos, nor, idx = thinned(D[name], want); before += have; after += len(idx)//3; parts.append({'kind': what, 'pos': pos, 'nor': nor, 'idx': idx})
for o in D:
    if o.type == 'MESH' and o.name not in PARTS and o.name not in SKIP and not o.hide_render:
        a, c = box(o); size = [q - p for p, q in zip(a, c)]; before += sum(len(p.vertices) - 2 for p in o.data.polygons)
        if c[2] > 120 and max(size[:2]) > 38 and not (o.name[:6] == 'Body1.' and 100 < size[2] < 400 and abs(size[0] - size[1]) < 2 and size[0] > 240): # what shows from the front; the screws are turned where they are used
            boxes.append([kind(o), *a, *c])
json.dump({'parts': parts, 'boxes': boxes}, open(out, 'w'), separators=(',', ':'))
print('ALL', before, 'triangles ->', after + 10*len(boxes), 'and', len(boxes), 'boxes')

import os

import numpy as np

os.makedirs('build/saloon', exist_ok=True); layers = {}
for name in ('Body2', 'Body1.016', 'Body4', 'Body3', 'CopperHoles', 'Body1.018'):
    o = D[name]; o.data.calc_loop_triangles(); q = np.array([(own @ c)[:3] for c in world(o)])*1e3
    layers[name.replace('.', '_')] = q[np.array([t.vertices[:] for t in o.data.loop_triangles])].astype(np.float32)
np.savez_compressed('build/saloon/board.npz', **layers)
