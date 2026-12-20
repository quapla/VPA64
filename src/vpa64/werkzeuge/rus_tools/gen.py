# generate vpa_rus.hhh (CP866, CRLF) from help/vpa.hhh + translation map; check layout
import re, sys, importlib.util, glob, os
W = '/home/claude/w32_rus'
EN = W + '/help/vpa.hhh'
OUT = W + '/help/vpa_rus.hhh'
TR = {}
for fn in sorted(glob.glob(W + '/tools/tr_*.py')):
    ns = {}
    exec(open(fn, encoding='utf-8').read(), ns)
    for k, v in ns['T'].items():
        if k in TR: print('DUP', k, fn)
        TR[k] = v
YFIX = {460: '+40', 482: '+30'}
TOK = {'Spacebar': 'Пробел'}
lines = open(EN, 'rb').read().decode('latin-1').split('\r\n')
if lines[-1] == '': lines = lines[:-1]
rx = re.compile(r'^(T)(\s+)(\S+)(\s+)(\S+)(\s+)(\S+)(\s*)(.*)$')

def parse(l):
    m = rx.match(l)
    return m

# pass 1: English geometry per line: page, abs y, x, text
def geom(texts):
    """texts: dict lineno->(x,ystr,text,color) for T lines; also need L/C/F y updates"""
    pass

out = []
errors = []
page = None
y = 0
items = []       # (page, lineno, x, y, text_ru, color, text_en)
en_items = {}    # lineno -> (page, x, y, text_en)
# first compute English absolute positions
def walk(get_text):
    page = None; y = 0; res = []
    for i, l in enumerate(lines, 1):
        s = l.strip()
        if not s or s.startswith(';'): continue
        f = s.split()
        if f[0] == 'PAGE': page = f[1]; y = 0; continue
        if f[0] in ('WIDTH', 'KEY', 'VHLP'): continue
        if f[0] in ('C', 'L', 'F', 'R', 'T'):
            ys = f[3]
            y = y + int(ys[1:] or 0) if ys.startswith('+') else int(ys)
            if f[0] == 'T':
                m = rx.match(s)
                txt = get_text(i, m.group(9).strip())
                x = (480 - len(txt) * 8) // 2 if f[2] == '*' else int(f[2])
                res.append((page, i, x, y, txt, int(f[1])))
    return res
EN_IT = walk(lambda i, t: t)
EN_BY = {it[1]: it for it in EN_IT}
# overlay detection in English
OVL = {}   # lineno -> base lineno
for it in EN_IT:
    page, i, x, yy, t, c = it
    if not t.strip(): continue
    for b in EN_IT:
        if b[0] != page or b[1] >= i or b[3] != yy or b[1] == i: continue
        ok = True; any_ = False
        for m in re.finditer(r'\S+', t):
            px = x + 8 * m.start() - b[2]
            if px % 8: ok = False; break
            col = px // 8
            if b[4][col:col + len(m.group())] != m.group(): ok = False; break
            any_ = True
        if ok and any_ and b[1] in OVL: ok = False
        if ok and any_:
            OVL[i] = b[1]
# translated text lookup
def ru_text(i, t):
    if i in TR: return TR[i]
    return t
RU = {}
for it in EN_IT:
    RU[it[1]] = ru_text(it[1], it[4])
# compute overlays in Russian
OVR = {}  # lineno -> (x, text)
for i, b in OVL.items():
    if i in TR and not str(TR[i]).startswith('@'):
        continue   # manual
    bt = RU[b]; bx = EN_BY[b][2]
    if isinstance(bt, str) and '\n' in bt: bt = bt.split('\n')[0]
    toks = [m.group() for m in re.finditer(r'\S+', EN_BY[i][4])]
    pos = 0; cells = {}
    for tk in toks:
        tr = TOK.get(tk, tk)
        # prefer "(" tk ")" / tk bounded
        cand = None
        for pat in [r'\(' + re.escape(tr) + r'\)', r'(?<![\w-])' + re.escape(tr) + r'(?![\w])', re.escape(tr)]:
            mm = re.compile(pat).search(bt, pos)
            if mm:
                st = mm.start() + (1 if pat.startswith(r'\(') else 0)
                cand = st; break
        if cand is None:
            errors.append('overlay %d: token %r not in %r' % (i, tr, bt)); continue
        for k, ch in enumerate(tr): cells[cand + k] = ch
        pos = cand + len(tr)
    if cells:
        lo = min(cells); hi = max(cells)
        s = ''.join(cells.get(k, ' ') for k in range(lo, hi + 1))
        OVR[i] = (bx + 8 * lo, s)
# emit
res = []
prev_t = None
for i, l in enumerate(lines, 1):
    s = l.strip()
    f = s.split()
    if f and f[0] == 'T':
        m = rx.match(l)
        if i in OVR:
            x, t = OVR[i]
            l = m.group(1) + m.group(2) + m.group(3) + m.group(4) + str(x).ljust(len(m.group(5))) + m.group(6) + m.group(7) + m.group(8) + t
        elif i in TR:
            v = TR[i]
            if isinstance(v, tuple):   # (x, text)
                x, v = v
                xs = str(x).ljust(len(m.group(5)))
            else:
                xs = m.group(5)
            parts = v.split('\n')
            l = m.group(1) + m.group(2) + m.group(3) + m.group(4) + xs + m.group(6) + m.group(7) + m.group(8) + parts[0]
            if len(parts) > 1:
                cx = int(xs) if xs.strip() != '*' else xs.strip()
                for p in parts[1:]:
                    ind = 16 if parts[0].startswith('- ') and isinstance(cx, int) else 0
                    xx = cx + ind if isinstance(cx, int) else cx
                    l += '\r\n' + 'T       %-8s%-8s%-8s%s' % (m.group(3), xx, '+9', p)
        prev_t = (i, l)
    if i in YFIX:   # move a line (the English page 1 ends below 480)
        ff = l.split()
        l = l.replace(ff[3], YFIX[i], 1) if l.split()[3] == ff[3] else l
    elif f and f[0] == 'L' and prev_t and f[3] == '+9' and f[5] == '+' and prev_t[0] in TR and prev_t[0] == last_t_line:
        # underline of a translated title / "See also"
        t = prev_t[1].split('\r\n')[0]
        txt = rx.match(t).group(9).strip()
        x1 = int(f[2]); x2 = x1 + len(txt) * 8 - 2
        l = re.sub(r'^(L\s+\S+\s+\S+\s+\S+\s+)(\d+)', lambda mm: mm.group(1) + str(x2), l)
    if f and f[0] == 'T': last_t_line = i
    elif s and not s.startswith(';'): last_t_line = None if f[0] != 'L' else last_t_line
    res.append(l)
last_t_line = None
txt = '\r\n'.join(res) + '\r\n'
# layout check on the generated file
lines2 = txt.split('\r\n')
page = None; y = 0; its = []
for n, l in enumerate(lines2, 1):
    s = l.strip()
    if not s or s.startswith(';'): continue
    f = s.split()
    if f[0] == 'PAGE': page = f[1]; y = 0; continue
    if f[0] in ('C', 'L', 'F', 'R', 'T'):
        ys = f[3]
        y = y + int(ys[1:] or 0) if ys.startswith('+') else int(ys)
        if f[0] == 'T':
            t = rx.match(s).group(9).strip()
            x = (480 - len(t) * 8) // 2 if f[2] == '*' else int(f[2])
            its.append((page, n, x, y, t))
            if x < 0 or x + len(t) * 8 > 480: errors.append('WIDE p%s out%d x=%d len=%d end=%d: %s' % (page, n, x, len(t), x + len(t) * 8, t))
            if y < 0 or y + 8 > 480: errors.append('LOW p%s out%d y=%d: %s' % (page, n, y, t))
for a in range(len(its)):
    for b in range(a + 1, len(its)):
        A = its[a]; B = its[b]
        if A[0] != B[0]: continue
        if abs(A[3] - B[3]) >= 8: continue
        a0, a1 = A[2], A[2] + 8 * len(A[4]); b0, b1 = B[2], B[2] + 8 * len(B[4])
        if a1 <= b0 or b1 <= a0: continue
        bad = False
        for px in range(max(a0, b0), min(a1, b1), 8):
            ca = A[4][(px - a0) // 8] if (px - a0) % 8 == 0 else 'X'
            cb = B[4][(px - b0) // 8] if (px - b0) % 8 == 0 else 'X'
            if ca == ' ' or cb == ' ': continue
            if A[3] == B[3] and ca == cb: continue
            bad = True; break
        if bad: errors.append('OVERLAP p%s out%d/%d: %r | %r' % (A[0], A[1], B[1], A[4], B[4]))
# untranslated check: lines with latin letters words >3 in gray text
if '-u' in sys.argv:
    for it in its:
        if re.search(r'[a-z]{4,}', it[4]) and not re.search('[а-яА-Я]', it[4]):
            print('UNTR out%d: %s' % (it[1], it[4]))
for e in errors: print(e)
open(OUT, 'wb').write(txt.encode('cp866', errors=('strict' if '-s' in sys.argv else 'replace')))
print('written', OUT, len(lines2), 'lines;', len(errors), 'problems; overlays', len(OVL))
