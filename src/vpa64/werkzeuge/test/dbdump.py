#!/usr/bin/env python3
"""Lists the turns and blocks of a VPA database (VPAn.DB).  usage: dbdump.py <file> [-v]"""
import struct, sys, collections
d = open(sys.argv[1], 'rb').read(); verbose = '-v' in sys.argv
print('header', d[:12], 'version', d[14], 'size', len(d))
p = 15; turns = 0; tot = collections.Counter(); sizes = collections.defaultdict(set); bad = 0
while p < len(d):
    tag, size, num = struct.unpack('<4slh', d[p:p+10])
    if tag != b'TURN': print('BAD turn tag at', p, tag); bad += 1; break
    end = p + 116 + size; q = p + 116; turns += 1; line = []
    while q + 10 <= end:
        t, s, n = struct.unpack('<4slh', d[q:q+10])
        if s < 0 or q + 10 + s > end: print('  BAD block', t, s, 'in turn', num, 'at', q); bad += 1; break
        tot[t] += 1; sizes[t].add(s); line.append('%s:%d/%d' % (t.decode('latin-1'), s, n)); q += 10 + s
    if verbose: print('turn', num, 'size', size, ' '.join(line))
    p = end
print('turns', turns, 'bad', bad, 'end ok', p == len(d))
for t in sorted(tot): print(' ', t.decode('latin-1'), tot[t], 'sizes', sorted(sizes[t])[:6])
