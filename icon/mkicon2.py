# VPA64 icon, final: draft F (real VPA64 screen pixels, moved together) for 48 pixels and more,
# the drawn range circle (draft A) for the small sizes, where one-pixel lines would vanish.
import importlib.util, sys
from PIL import Image, ImageFilter
def load(name):
    spec=importlib.util.spec_from_file_location(name,name+'.py'); m=importlib.util.module_from_spec(spec)
    _save=Image.Image.save; Image.Image.save=lambda *a,**k: None      # the draft scripts save preview files: not here
    try: spec.loader.exec_module(m)
    finally: Image.Image.save=_save
    return m
d1=load('drafts'); d2=load('drafts2')
F=d2.F()                                             # 256x256 RGB
def big(n):
    if n==256: return d2.rounded(F)
    k=3 if n>=96 else 5                                # thicken the lines before making it smaller
    return d2.rounded(F.filter(ImageFilter.MaxFilter(k))).resize((n,n),Image.LANCZOS)
sizes=[256,128,64,48,40,32,24,20,16]
imgs=[big(n) if n>=48 else d1.A(n) for n in sizes]
imgs[0].save('vpa64.ico',format='ICO',sizes=[(n,n) for n in sizes],append_images=imgs[1:])
imgs[0].save('vpa64-256.png')
sheet=Image.new('RGBA',(256+128+64+48+32+16+80,270),(58,58,62,255)); x=6
for i in (0,1,2,3,5,8):
    sheet.paste(imgs[i],(x,6),imgs[i]); x+=imgs[i].width+12
sheet.save('preview.png')
