# ==== 4.1.71: copyright notice of the VPA64 rewrite in every file we wrote or changed ====
#      (MPL 2.0 allows adding a notice; existing notices stay untouched)
_ORIG = os.path.join(os.path.dirname(os.path.abspath(T)), 'orig')
_HDR_CHANGED = ("{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.\n"
                "  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.\n"
                "  If a copy of the MPL was not distributed with this file, You can obtain one at\n"
                "  https://mozilla.org/MPL/2.0/. }\n")
_HDR_NEW = ("{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.\n"
            "  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.\n"
            "  If a copy of the MPL was not distributed with this file, You can obtain one at\n"
            "  https://mozilla.org/MPL/2.0/. }\n")
def _norm(x): return x.replace('\r', '').strip()
for _d in ('vpa', 'unit', 'vhlp', 'cc'):
    _bd = os.path.join(T, _d)
    if not os.path.isdir(_bd): continue
    for _n in sorted(os.listdir(_bd)):
        if not _n.lower().endswith('.pas'): continue
        _f = _d + '/' + _n
        _s = load(_f)
        if '(C) 2026 by Steffen Frey' in _s: continue
        _o = os.path.join(_ORIG, _d, _n)
        if not os.path.exists(_o):
            if 'PCC II' in _s or 'PCC2ng' in _s[:3000]:      # pvcralg.pas: PCC II licence, our changes only
                _s = ("{ VPA64 - 64-bit rewrite 2026: changes (C) 2026 by Steffen Frey.\n"
                      "  Like the rest of this file they are subject to the PCC II License Terms\n"
                      "  (see LICENSE-PCC2.txt). }\n") + _s
            else:
                _s = _HDR_NEW + _s
            save(_f, _s)
        elif _norm(open(_o, encoding=ENC).read()) != _norm(_s):
            save(_f, _HDR_CHANGED + _s)
