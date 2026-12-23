# Icons of the VPA64 Suite (C) 2026 by Steffen Frey, MPL 2.0
# window suite = a piece of the VPA64 star chart in a blue window, console suite = the same, dimmed, with ">_".
# suite-karte.png = real VPA64 screen pixels.  Run in this folder: python3 mksuite.py
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
BL=(47,134,255);GR=(140,151,171);YE=(255,216,74);BG=(4,7,14)
def load(f): return Image.open(f).convert('RGB')
SRC={'D':('suite-karte.png',(0,0,176))}
def thick(im,k): return im.filter(ImageFilter.MaxFilter(k)) if k>1 else im
def art(m,n):                       # map pixels, n x n
    f,(x,y,w)=SRC[m]; c=load(f).crop((x,y,x+w,y+w))
    k=1 if n>=200 else 5
    if n>=200:
        z=3; return ImageEnhance.Brightness(thick(c.resize((w*z,w*z),Image.NEAREST),3).resize((n,n),Image.LANCZOS)).enhance(1.25)
    return ImageEnhance.Brightness(thick(c,k).resize((n,n),Image.LANCZOS)).enhance(1.15)
def small(m,n):                     # the same motif redrawn with thick lines, supersampled
    q=16; im=Image.new('RGB',(n*q,n*q),(0,0,0)); d=ImageDraw.Draw(im); s=n*q/14.0
    def ring(cx,cy,r,c,w): d.ellipse([(cx-r-w/2)*s,(cy-r-w/2)*s,(cx+r+w/2)*s,(cy+r+w/2)*s],outline=c,width=int(w*s))
    def dot(cx,cy,r,c): d.ellipse([(cx-r)*s,(cy-r)*s,(cx+r)*s,(cy+r)*s],fill=c)
    G=(60,225,90);C=(85,230,255);P=(225,70,235)
    if m=='D':
        d.line([9.6*s,8.8*s,13*s,4*s],fill=(130,130,140),width=int(.8*s)); dot(12,5.2,1,(255,255,255))
        ring(3.6,4,2.1,G,.8); ring(5.4,5.2,2.1,(30,150,55),.8); ring(9.4,9,3.2,(85,255,120),1.1); dot(9.4,9,1,C)
    return im.resize((n,n),Image.LANCZOS)
def icon(m,con,n):
    q=8 if n<=64 else 4; N=n*q; col=GR if con else BL
    u=N/256 if n>=200 else N/16
    pic=art(m,n) if n>=40 else small(m,n)
    if n>=200: fr,bar,rad=9*u,30*u,34*u
    else: fr,bar,rad=(.75 if n>16 else 1)*u,(2.4 if n>16 else 3)*u,2.6*u
    base=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(base)
    d.rounded_rectangle([0,0,N-1,N-1],rad,fill=col+(255,))
    ir=max(rad-fr,0); box=[int(fr),int(bar),int(N-fr),int(N-fr)]
    w,h=box[2]-box[0],box[3]-box[1]
    p=pic.crop((0,0,pic.width,pic.width*h//w)) if m!='x' else pic
    p=pic.resize((w,w),Image.LANCZOS).crop((0,(w-h)//2,w,(w-h)//2+h))
    if con: p=ImageEnhance.Brightness(p).enhance(.62 if n>=40 else .5)
    mk=Image.new('L',(w,h),0); md=ImageDraw.Draw(mk); md.rounded_rectangle([0,-int(ir),w-1,h-1],ir,fill=255); base.paste(p,(box[0],box[1]),mk)
    if n>=40:
        r=bar*.21
        for i in(0,1):
            cx=rad*.75+i*r*3.4; cy=bar*.55; d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=(255,255,255,255 if i==0 else 170))
    if con:
        z=N/16.; x0,y0=2.6*z,6*z; t=(1.5 if n>=40 else 1.9)*z; e=3*z
        def stroke(c,t):
            d.line([(x0,y0),(x0+e,y0+e),(x0,y0+2*e)],fill=c,width=int(t),joint='curve'); d.line([(x0+e*1.15,y0+2*e),(x0+e*2.6,y0+2*e)],fill=c,width=int(t))
        stroke(BG+(255,),t+1.1*z); stroke(YE+(255,),t)
    return base.resize((n,n),Image.LANCZOS)
for con,fn in((0,'suite-gui'),(1,'suite-console')):
    S=[256,128,64,48,40,32,24,20,16]; im=[icon('D',con,n) for n in S]
    im[0].save(fn+'.ico',format='ICO',sizes=[(n,n) for n in S],append_images=im[1:])
