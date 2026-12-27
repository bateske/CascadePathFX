// Headless AVR test and capture driver. Link against Ardens' debugger core
// (without LLVM). From a build directory containing the HEX and data:
//
//   ardens FX CascadePathFX-FX.hex CascadePathFX-data.bin < smoke.txt
//
// Use Mini in place of FX for the PE2 firmware, and optionally supply an
// 8192-byte save file after the data. stdin contains one command per line:
//
//   1000 - title.pgm     # wait a second, then capture a native OLED image
//   96 A                 # press A for 96 ms (also accepts B/U/D/L/R, e.g. UA)
//   96 - next.pgm        # release for 96 ms
//   save wagon.bin       # copy simulated save sectors to a file
//   ram snapshot.bin     # inspect simulated SRAM, including register offsets
//   globals 1971         # optional .data+.bss size in bytes from avr-size
//   reset                # reset the CPU without erasing external flash
//   record trip          # stream 128x64 gray8 at 31.25 Hz and s16le at 50 kHz
//   2000 -
//   stop                 # close trip.gray and trip.s16
//
// Each command prints CPU, display, stack and sound diagnostics. No game
// hooks or debug firmware are required.
#include <absim.hpp>
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

static std::vector<uint8_t> binary(char const* path) {
    std::ifstream file(path, std::ios::binary | std::ios::ate);
    if (!file || file.tellg() <= 0 || file.tellg() > 0x1000000)
        throw std::runtime_error(std::string("Missing or invalid file ") + path);
    std::vector<uint8_t> result(size_t(file.tellg()));
    file.seekg(0);
    if (!file.read(reinterpret_cast<char*>(result.data()), result.size()))
        throw std::runtime_error("short read");
    return result;
}

static std::ofstream output(std::string const& name) {
    if (name.empty()) throw std::runtime_error("missing output path");
    std::ofstream f(name, std::ios::binary);
    f.exceptions(std::ios::badbit | std::ios::failbit);
    return f;
}

static void buttons(absim::atmega32u4_t& c, std::string const& s) {
    if (s.find_first_not_of("-ABUDLR") != std::string::npos)
        throw std::runtime_error("invalid button");
    c.PINB() = s.find('B') == std::string::npos ? 0x10 : 0;
    c.PINE() = s.find('A') == std::string::npos ? 0x40 : 0;
    c.PINF() = 0xf0;
    for (int i = 0; i < 4; ++i)
        if (s.find("DLRU"[i]) != std::string::npos) c.PINF() &= ~(16 << i);
}

int main(int argc, char** argv) try {
    if (argc < 4 || argc > 5 || (std::string(argv[1]) != "FX" && std::string(argv[1]) != "Mini"))
        throw std::runtime_error("usage: ardens FX|Mini game.hex data.bin [save.bin]");
    auto instance = std::make_unique<absim::arduboy_t>();
    auto& a = *instance;
    auto& c = a.cpu;
    auto& d = a.display;
    const bool mini = std::string(argv[1]) == "Mini";
    a.cfg.fxport_reg = mini ? 0x2e : 0x2b;
    a.cfg.fxport_mask = mini ? 4 : 2;
    a.cfg.bootloader = true;
    a.cfg.boot_to_menu = false;
    std::ifstream hex(argv[2], std::ios::binary);
    if (!hex) throw std::runtime_error("could not open HEX");
    auto err = a.load_file("game.hex", hex);
    if (!err.empty()) throw std::runtime_error(err);
    a.fxdata = binary(argv[3]);
    a.fxsave = argc == 5 ? binary(argv[4]) : std::vector<uint8_t>(8192, 255);
    if (a.fxsave.size() != 8192 || a.fxdata.size() > 0xffe000 || a.fxdata.size() % 256)
        throw std::runtime_error("expected page-aligned game data and two save sectors");
    a.reload_fx();
    auto reset = [&] {
        buttons(c, "-");
        a.reset();
        d.enable_filter = d.enable_current_limiting = false;
    };
    reset();
    std::printf("%s %zu bytes, page 0x%04x\n",
        argv[1], a.fxdata.size(), unsigned(a.fx.min_page));
    std::ofstream video, sound;
    std::string line;
    int elapsed = 0, record_ms = 0;
    uint32_t faults = 0;
    std::array<uint8_t, 8192> pix;
    auto sample = [&] {
        std::transform(d.filtered_pixels.begin(), d.filtered_pixels.end(), pix.begin(),
                       [](uint8_t x){return uint8_t(x ? 255 : 0);});
        return reinterpret_cast<char*>(pix.data());
    };
    while (std::getline(std::cin, line)) {
        std::istringstream row(line.substr(0, line.find('#')));
        std::string cmd, arg, path;
        if (!(row >> cmd)) continue;
        row >> arg >> path;
        if (cmd == "globals") {
            auto count = std::stoul(arg);
            if (!count || count >= 2560) throw std::runtime_error("invalid global size");
            c.stack_check = uint32_t(0x100 + count);
            continue;
        }
        if (cmd == "reset") { reset(); continue; }
        if (cmd == "record") {
            if (arg.empty()) throw std::runtime_error("missing movie base name");
            record_ms = 0;
            video = output(arg + ".gray");
            sound = output(arg + ".s16");
            continue;
        }
        if (cmd == "stop") { video.close(); sound.close(); continue; }
        if (cmd == "ram") {
            output(arg).write(reinterpret_cast<char*>(c.data.data()), c.data.size());
            continue;
        }
        if (cmd == "save") {
            auto f = output(arg);
            for (unsigned i = 0xffe000; i < 0x1000000; ++i) f.put(char(a.fx.read_byte(i)));
            continue;
        }
        int ms = std::stoi(cmd);
        if (ms < 0 || ms > 600000) throw std::runtime_error("invalid duration");
        buttons(c, arg);
        int peak = 0;
        for (int i = 0; i < ms; ++i) {
            a.advance(1000000000ull);
            if (a.paused) throw std::runtime_error("Ardens paused");
            if (c.autobreaks.any()) {
                auto bits = uint32_t(c.autobreaks.to_ulong());
                if ((bits & ~faults) != 0) std::fprintf(stderr,
                    "Ardens warning 0x%x after %d ms, PC 0x%04x\n", bits, elapsed+i, c.pc*2);
                faults |= bits;
            }
            for (int s : c.sound_buffer) peak = std::max(peak, std::abs(s));
            if (video.is_open()) {
                if (++record_ms % 32 == 0) video.write(sample(), pix.size());
                sound.write(reinterpret_cast<char*>(c.sound_buffer.data()), c.sound_buffer.size()*2);
            }
            c.sound_buffer.clear();
        }
        elapsed += ms;
        sample();
        if (!path.empty())
            (output(path) << "P5\n128 64\n255\n").write(reinterpret_cast<char*>(pix.data()), pix.size());
        const std::string margin = c.stack_check <= 0x100 ? "n/a" :
            std::to_string(int(c.min_stack)-int(c.stack_check));
        std::printf("%6d ms  %-5s %4d lit  peak %5d  SP min 0x%04x  margin %4s  pc %04x  %s\n",
            elapsed, arg.c_str(), int(std::count(pix.begin(), pix.end(), 255)), peak,
            unsigned(c.min_stack), margin.c_str(), c.pc*2, path.c_str());
        std::fflush(stdout);
    }
    return faults ? 2 : 0;
} catch (std::exception const& e) {
    std::fprintf(stderr, "%s\n", e.what());
    return 1;
}
