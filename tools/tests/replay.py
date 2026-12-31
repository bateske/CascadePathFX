"""Drive the two AVR releases in Ardens and export repeatable input scripts."""
import argparse
import os
from pathlib import Path
import re
import struct
import subprocess


BUILD = Path(__file__).resolve().parents[2] / 'build'
DRIVER = BUILD / ('ardens-test.exe' if os.name == 'nt' else 'ardens-test')
DATA = BUILD / 'CascadePathFX-data.bin'


def avr_symbols(elf):
    """Read data symbols from avr-gcc's little-endian ELF32 without LLVM."""
    data = elf.read_bytes()
    if not data.startswith(b'\x7fELF\x01\x01'):
        raise ValueError('expected a little-endian ELF32 build')
    start, size, count = struct.unpack_from('<I10xHH', data, 32)
    sections = [struct.unpack_from('<10I', data, start + size*i) for i in range(count)]
    table = next(s for s in sections if s[1] == 2)  # SHT_SYMTAB
    names = sections[table[6]][4]
    symbols = {}
    for off in range(table[4], table[4]+table[5], table[9]):
        name, value, length = struct.unpack_from('<III', data, off)
        if not 0x800100 <= value < 0x800b00:
            continue
        symbol = data[names+name:data.index(0, names+name)].decode('ascii')
        short = re.match(r'_ZN4gameL\d+(.+?)E(?:\.|$)', symbol)
        symbols[short[1] if short else symbol] = (value - 0x800000, length)
    return symbols


def word(data, offset):
    return struct.unpack_from('<H', data, offset)[0]


def checkpoints(save, size):
    records = []
    assert len(save) == 8192
    for offset in range(0, len(save), 256):
        page = save[offset:offset+256]
        if page == b'\xff'*256:
            continue
        crc = 0x4658
        for x in page[:size+2]:
            crc ^= x
            for _ in range(8):
                crc = (crc >> 1) ^ (0xa001 if crc & 1 else 0)
        assert crc == word(page, size+2), f'bad CRC at byte {offset}'
        records.append((word(page, 0), page[2:size+2]))
    assert records, 'no checkpoints written'
    return sorted(records)


class Trip:
    def __init__(self, board, name, output):
        self.board = board
        self.dir = output / board / name
        self.dir.mkdir(parents=True, exist_ok=True)
        firmware = BUILD / f'CascadePathFX-{board}'
        self.symbols = avr_symbols(firmware.with_suffix('.elf'))
        self.command = [DRIVER, board, firmware.with_suffix('.hex'), DATA]
        self.driver = subprocess.Popen(self.command, cwd=self.dir, text=True,
                                       stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.log = (self.dir/'stats.txt').open('w')
        self.script = (self.dir/'replay.txt').open('w')
        self.pictures = 0
        self.minimum = 2560
        self.peak = 0
        print(self.driver.stdout.readline().strip(), file=self.log)
        self.send('globals ' + str(self.symbols['__bss_end'][0] - 256))

    def send(self, cmd):
        if not cmd.startswith('ram ') and cmd != '0 -':
            print(cmd, file=self.script, flush=True)
        self.driver.stdin.write(cmd + '\n')
        self.driver.stdin.flush()
        if cmd[0].isdigit():
            answer = self.driver.stdout.readline().strip()
            if not answer:
                raise RuntimeError('Ardens terminated')
            print(answer, file=self.log)
            self.minimum = min(self.minimum, int(re.search(r'margin\s+(-?\d+)', answer)[1]))
            self.peak = max(self.peak, int(re.search(r'peak\s+(\d+)', answer)[1]))

    def keys(self, steps):
        """A tap is 79 ms down, 90 ms up. A:800 holds A for 800 ms."""
        for step in steps.split():
            if step.isalpha():
                self.send(f'79 {step}')
                self.send('90 -')
            elif ':' in step:
                key, ms = step.split(':')
                self.send(f'{ms} {key}')
            else:
                self.send(f'{step} -')

    def capture(self, label):
        self.send(f'0 - {self.pictures:03d}-{label}.pgm')
        self.pictures += 1

    def inspect(self):
        # Only inspect after releasing the controls. No writes to game state.
        self.send('ram registers.bin')
        self.send('0 -')  # wait until the previous command has completed
        data = (self.dir/'registers.bin').read_bytes()
        self.state = {k: data[addr:addr+n] for k, (addr, n) in self.symbols.items()}
        self.j = self.state['j']
        self.mode = self.state['mode'][0]
        self.movie = self.state['film'][0]
        self.site = self.j[87]

    def finish(self, repeat):
        self.send('save journal.bin')
        self.driver.stdin.close()
        if self.driver.wait():
            raise RuntimeError('Ardens simulation reported warnings')
        self.log.close()
        self.script.close()
        assert self.minimum > 0, 'stack crossed static SRAM'
        assert self.peak > 0, 'silent playback'
        save = (self.dir/'journal.bin').read_bytes()
        seq, j = checkpoints(save, self.symbols['j'][1])[-1]
        if repeat:
            # No RAM inspection in this pass. Only fixed button timings.
            inputs = (self.dir/'replay.txt').read_text().replace('save journal.bin', 'save repeat.bin')
            subprocess.run(self.command, input=inputs, text=True, cwd=self.dir,
                           stdout=subprocess.DEVNULL, check=True)
            assert save == (self.dir/'repeat.bin').read_bytes(), 'replay diverged'
        print(f'{self.board:4} {self.dir.name:8}  {word(j,24):4} miles, {word(j,22):3} days, '
              f'{seq:2} saves, {self.minimum} B minimum stack margin, {self.pictures} screens')
        return j


def camp(trip):
    tap = trip.keys
    capture = trip.capture
    tap('1000')
    capture('title')
    tap('B R')
    capture('guide')
    tap('B R R')
    capture('songbook')
    tap('B L R A 400')
    capture('cinema')
    # The second A skips the opening film. The store leads straight on to the road.
    tap('B B A A D A U B U A D R U A 350')
    capture('leaving')
    tap('4500')
    capture('travel')
    tap('L')
    capture('chase-view')
    tap('U U R A')
    capture('scout')
    tap('B D')
    capture('history')
    tap('B R A')
    capture('story')
    tap('A B B B D A')
    capture('party')
    tap('B D D A A 520')
    capture('hunt')
    tap('A:800 96 B')
    capture('haul')
    trip.inspect()
    assert word(trip.j, 30) > 0, 'missed the first hunt'
    # The hunt ends on the road again. B makes camp.
    tap('A B U U U U U A A 600')
    capture('fish')
    # Wait for the middle fish and reel twice with a break for line tension. The second pull
    # is two ticks longer than it has to be, so it works at any phase of the clock.
    tap('310 A:285 150')
    capture('reel')
    tap('A:350 110 B')
    capture('catch')
    trip.inspect()
    assert trip.state['catchLB'][0] == 21, 'missed the trout'
    tap('A B U U U A 380')
    capture('saved')
    trip.inspect()
    assert trip.mode == 4 and trip.j[32:35] == b'BDA'
    saved = trip.j
    trip.send('reset')
    tap('1000 A')
    capture('resume')
    tap('A')
    trip.inspect()
    assert trip.mode == 4 and saved == trip.j, 'journal did not survive reset'
    tap('B')
    capture('resumed')


def recovery(trip):
    """Simulate losing power during programming of the third record."""
    size = trip.symbols['j'][1]
    saved = (trip.dir/'journal.bin').read_bytes()
    assert checkpoints(saved, size)[-1][0] == 3
    # This is a copy of the simulated save. Keep the original available.
    torn = saved[:560] + b'\xff' * (len(saved) - 560)
    (trip.dir/'torn.bin').write_bytes(torn)
    commands = ('1000 -\n' + ''.join(f'79 {b}\n90 -\n' for b in 'AAUUUA') +
                '410 - recovered.pgm\nsave recovered.bin\n')
    subprocess.run([*trip.command, 'torn.bin'], cwd=trip.dir, input=commands,
                   text=True, check=True, stdout=subprocess.DEVNULL)
    recovered = (trip.dir/'recovered.bin').read_bytes()
    assert recovered[:768] == torn[:768], 'overwrote a partially programmed page'
    latest = checkpoints(recovered[768:] + b'\xff'*768, size)[-1]
    assert latest == (3, saved[258:258+size]), 'failed to recover second record'


def journey(trip, long_way):
    tap = trip.keys
    capture = trip.capture
    # Outfit a banker's wagon, buy additional oxen, food, remedies and parts.
    tap('1024 A A A D R R D R:3500 140 D D D R R R R R D R R D R R D R R D 150')
    capture('supplies')
    tap('A 315')
    seen = set()
    for _ in range(600):
        trip.inspect()
        mode, site, movie = trip.mode, trip.site, trip.movie
        if movie != 255:
            if movie not in seen:
                tap('164')
                capture(f'film-{movie}')
                seen.add(movie)
            tap('A')
        elif mode == 10 and trip.state['word'][0]:  # a caption over the standing wagon
            said = ('leaving', 'trouble', 'arrived')[trip.state['word'][0]-1]
            if said not in seen:
                tap('480')
                capture(said)
                seen.add(said)
            tap('A:1200 120' if said == 'leaving' else '416 A')
        elif mode == 10:  # drive
            if site in (3, 7, 12, 14, 16, 17) and 100+site not in seen:
                capture(f'road-{site}')
                seen.add(100+site)
            tap('A:2400 120')
        elif mode == 11:
            capture(f'landmark-{site}')
            tap('U A B A')  # read, choose, close, proceed
        elif mode == 13:
            capture(f'crossing-{site}')
            tap('D A' if site == 2 else 'D D A')
        elif mode == 14:
            tap('3850')
            capture(f'river-{site}')
            tap('3950')
        elif mode == 15:
            capture('incident')
            tap('A')
        elif mode == 16:
            tap('A')
        elif mode == 4:
            tap('B')
        elif mode == 12:
            capture(f'fork-{site}')
            tap('D A' if (site == 16) != long_way else 'A')
        elif mode == 17:
            capture('defense')
            # The first rider always comes from the left, the second down the diagonal
            # from a side that depends on the mileage, the third from across.
            here, there = 'RL' if word(trip.j, 24) & 1 else 'LR'
            before = trip.j
            tap(f'LA:1100 {here}UA:1900 {there}A:900 160')
            trip.inspect()
            assert (word(trip.j, 30), trip.j[67:72]) == (word(before, 30), before[67:72]), 'lost a night raid'
        elif mode == 18:
            tap('A R:2100')
            capture('rapids')
            tap('R:11700 145')
        elif mode == 20:
            capture('finish')
            assert site == 17 and word(trip.j, 24) == (2007 if long_way else 1871)
            assert all(trip.j[67:72]), 'lost a traveler'
            if long_way:
                assert trip.state['row'][0] == 1, 'missed the dock'
            tap('U A B A 250 U')
            capture('scores')
            trip.inspect()
            assert trip.mode == 21
            tap('R')
            capture('stamps')
            return
        elif mode == 24:
            tap('B')
        else:
            capture('unexpected')
            raise RuntimeError(f'unexpected mode {mode} at landmark {site}')
    raise RuntimeError('did not finish within 600 decisions')


def main():
    if not __debug__:
        raise RuntimeError('test assertions require Python without -O')
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repeat', action='store_true', help='repeat from the saved inputs and compare saves')
    parser.add_argument('--board', choices=['FX', 'Mini'])
    parser.add_argument('--output', type=Path, default=BUILD/'tests', help='test output directory')
    args = parser.parse_args()
    for board in ([args.board] if args.board else ['FX', 'Mini']):
        for name in ('camp', 'journey'):
            trip = Trip(board, name, args.output.resolve())
            try:
                if name == 'camp':
                    camp(trip)
                else:
                    journey(trip, board == 'Mini')
                j = trip.finish(args.repeat)
                if name == 'journey':
                    assert j[90] == 12 and word(j, 91) > 0, 'missing final score'
                else:
                    recovery(trip)
            finally:
                if trip.driver.poll() is None:
                    trip.driver.terminate()
                    trip.driver.wait()


if __name__ == '__main__':
    main()
