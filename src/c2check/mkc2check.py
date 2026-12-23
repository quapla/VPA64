# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
# 0.56/0.42: builds tools/c2check.exe (the turn checker of PCC2ng, PCC II licence)
# for Win64 with mingw-w64.  Only the sources c2check really needs are compiled:
# the program is linked, the undefined symbols are mapped to their source files
# (c2ng: one class per file) and the link is repeated.  afl is built before with
# its own build system (see build.sh).  Paths: C2, AFL, AB below / environment.
import os,re,subprocess,sys,glob
C2=os.environ.get('C2NG','../c2ng'); AFL=os.environ.get('AFL','../afl'); AB=os.environ.get('AFLBUILD','afl-build')
OUT=os.environ.get('OUT','c2-build'); os.makedirs(OUT,exist_ok=True)
CXX='x86_64-w64-mingw32-g++'
FLAGS=['-mthreads','-O2','-ansi','-fmessage-length=0','-Wno-long-long','-DTARGET_OS_WIN32','-I'+C2,'-I'+OUT,'-I'+AFL,'-I'+AB]
pool=[os.path.relpath(p,C2) for p in glob.glob(C2+'/**/*.cpp',recursive=True) if not p.startswith(C2+'/test/') and '/server/' not in p and '/client/' not in p and not p.startswith(C2+'/ui/') and not p.startswith(C2+'/gfx/')]
poolset=set(pool)
srcs=['main/c2check.cpp']
srcs+=['game/v3/check/'+f for f in os.listdir(C2+'/game/v3/check') if f.endswith('.cpp')]
def obj(s): return os.path.join(OUT,'o',s.replace('/','_')[:-4]+'.o')
def compile(s):
    o=obj(s)
    if os.path.exists(o): return True
    os.makedirs(os.path.dirname(o),exist_ok=True)
    r=subprocess.run([CXX]+FLAGS+['-c',os.path.join(C2,s),'-o',o],capture_output=True,text=True)
    if r.returncode: print('COMPILE FAIL',s,r.stderr[-3000:]); return False
    return True
def mapsym(sym):
    sym=re.sub(r'^(vtable for |typeinfo for |typeinfo name for |VTT for |non-virtual thunk to |virtual thunk to |guard variable for )','',sym)
    sym=re.sub(r'\[abi:\w+\]','',sym)
    q=sym.split('(')[0]
    # strip templates
    while '<' in q:
        q2=re.sub(r'<[^<>]*>','',q)
        if q2==q: break
        q=q2
    parts=[p for p in q.split('::') if p]
    for n in range(len(parts),0,-1):
        cand='/'.join(parts[:n-1]+[parts[n-1].lower()])+'.cpp'
        if cand in poolset: return cand
    # free function: grep
    if len(parts)>=2:
        name=parts[-1]; ns='/'.join(parts[:-1])
        pat=re.compile(r'^(\S+\s+)*'+re.escape('::'.join(parts))+r'\s*\(|^'+re.escape(name)+r'\s*\(',re.M)
        cands=[p for p in pool if p.startswith(ns+'/') or p.startswith('/'.join(parts[:1])+'/')]
        for p in sorted(cands,key=lambda p:(not p.startswith(ns+'/'),len(p))):
            try: t=open(os.path.join(C2,p),encoding='latin-1').read()
            except: continue
            if pat.search(t): return p
    return None
for it in range(60):
    ok=all([compile(s) for s in srcs])
    if not ok: sys.exit(1)
    exe=os.path.join(OUT,'c2check.exe')
    r=subprocess.run([CXX,'-mthreads','-static','-o',exe]+[obj(s) for s in srcs]+[AB+'/libafl.a','-lws2_32'],capture_output=True,text=True)
    if r.returncode==0: print('LINK OK',len(srcs)); break
    und=set(re.findall(r"undefined reference to `([^']+)'",r.stderr))
    und|=set(re.findall(r"undefined reference to `(.+?)'\n",r.stderr))
    und=set(subprocess.run(['x86_64-w64-mingw32-c++filt'],input='\n'.join(und),capture_output=True,text=True).stdout.split('\n'))-{''}
    new=set(); miss=set()
    for u in und:
        m=mapsym(u)
        if m and m not in srcs: new.add(m)
        elif not m: miss.add(u)
    print('iter',it,'undef',len(und),'new',len(new),'miss',len(miss),flush=True)
    if not new:
        print('\n'.join(sorted(miss))[:5000]); print(r.stderr[-3000:]); sys.exit(2)
    srcs+=sorted(new)
open(os.path.join(OUT,'srcs.txt'),'w').write('\n'.join(srcs))
