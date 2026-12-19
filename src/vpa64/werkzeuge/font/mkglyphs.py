#!/usr/bin/env python3
# Builds the West-European characters of code page 437 for VPA's 8x16 message
# font from the letters already in it (rusfont.inc) plus accents.
import re, sys
src = open(sys.argv[1], encoding='latin1').read()
v = [int(x, 16) for x in re.findall(r'\$([0-9A-Fa-f]{2})', src)]
assert len(v) == 4096
def g(c): return v[ord(c)*16:ord(c)*16+16]
def p(s): return int(s.replace('.', '0').replace('#', '1'), 2)
ACC = {  # two rows each
 'uml':  ['.##.##..', '.##.##..'], 'acute': ['....##..', '...##...'], 'grave': ['..##....', '...##...'],
 'circ': ['...##...', '.##..##.'], 'tilde': ['.###.##.', '##.###..'], 'ring': ['..###...', '..#.#...'],
}
def lower(base, acc):
    r = list(g(base))
    if base == 'i': r[2] = r[3] = 0              # dotless i
    if base == 'y': r[2] = r[3] = 0
    a = ACC[acc]; r[2] = p(a[0]); r[3] = p(a[1])
    if acc == 'ring': r[1] = p('..###...'); r[2] = p('..#.#...'); r[3] = p('..###...')
    return r
def upper(base, acc):
    r = list(g(base))
    a = ACC[acc]
    if acc == 'uml': r[0] = p(a[0])
    else: r[0] = p(a[0]); r[1] = p(a[1])
    return r
def cedil(base):
    r = list(g(base)); r[13] = p('...##...'); r[14] = p('..##....'); return r
SZ = [p(x) for x in ['........', '........', '..####..', '.##..##.', '.##..##.', '.##.##..', '.####...',
                     '.##.##..', '.##..##.', '.##..##.', '.##..##.', '.##.##..', '.##.....', '.##.....', '........', '........']]
T = {0x80: cedil('C'), 0x81: lower('u','uml'), 0x82: lower('e','acute'), 0x83: lower('a','circ'), 0x84: lower('a','uml'),
     0x85: lower('a','grave'), 0x86: lower('a','ring'), 0x87: cedil('c'), 0x88: lower('e','circ'), 0x89: lower('e','uml'),
     0x8A: lower('e','grave'), 0x8B: lower('i','uml'), 0x8C: lower('i','circ'), 0x8D: lower('i','grave'), 0x8E: upper('A','uml'),
     0x8F: upper('A','ring'), 0x90: upper('E','acute'), 0x93: lower('o','circ'), 0x94: lower('o','uml'), 0x95: lower('o','grave'),
     0x96: lower('u','circ'), 0x97: lower('u','grave'), 0x98: lower('y','uml'), 0x99: upper('O','uml'), 0x9A: upper('U','uml'),
     0xA0: lower('a','acute'), 0xA1: lower('i','acute'), 0xA2: lower('o','acute'), 0xA3: lower('u','acute'), 0xA4: lower('n','tilde'),
     0xA5: upper('N','tilde'), 0xE1: SZ}
if len(sys.argv) > 2 and sys.argv[2] == 'show':
    txt = 'Grüße Äpfel Öl Übermut café ñ'
    for r in range(16):
        line = ''
        for ch in txt:
            c = ch.encode('cp437')[0]
            row = T[c][r] if c in T else v[c*16+r]
            line += format(row, '08b').replace('0', ' ').replace('1', '#')
        print(line)
    sys.exit()
out = ['{ VPA64 4.1.47: West-European letters of code page 437 for the message font,',
       '  made from its own letters plus accents (font/mkglyphs.py) }',
       'const Cp437N = %d;' % len(T),
       '      Cp437Code : array [1..Cp437N] of byte = (' + ','.join('$%02X' % c for c in sorted(T)) + ');',
       '      Cp437Glyph : array [1..Cp437N, 0..15] of byte = (']
for i, c in enumerate(sorted(T)):
    out.append('        (' + ','.join('$%02X' % b for b in T[c]) + ')' + (',' if i < len(T)-1 else ''))
out.append('      );')
open(sys.argv[2], 'w').write('\n'.join(out) + '\n')
open('VPA64RUS.FNT', 'wb').write(bytes(v))
print('ok', len(T))
