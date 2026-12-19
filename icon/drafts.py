# three icon drafts in the look of the VPA map (sparse version)
import cairocffi as cairo, math
from PIL import Image
W=(.95,.95,.95); G=(.25,.95,.35); R=(1,.25,.25); CY=(.3,.9,.95); Y=(1,.95,.25); M=(1,.3,1); GR=(.55,.55,.6); B=(.35,.45,1); O=(.95,.6,.2)
def base(n):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,n,n); c=cairo.Context(s); c.scale(n,n); rad=.16
    def rr():
        c.new_sub_path(); c.arc(1-rad-.02,rad+.02,rad,-math.pi/2,0); c.arc(1-rad-.02,1-rad-.02,rad,0,math.pi/2)
        c.arc(rad+.02,1-rad-.02,rad,math.pi/2,math.pi); c.arc(rad+.02,rad+.02,rad,math.pi,1.5*math.pi); c.close_path()
    rr(); c.set_source_rgb(.01,.012,.03); c.fill_preserve(); c.clip()
    return s,c,rr
def finish(s,c,rr,n):
    c.reset_clip(); rr(); c.set_source_rgb(.30,.32,.40); c.set_line_width(max(1.0/n,.012)); c.stroke()
    return Image.frombuffer('RGBA',(n,n),bytes(s.get_data()),'raw','BGRA',0,1).copy()
def lw(n,k=1.0): return max(1.2/n,.014)*k
def dot(c,col,x,y,r): c.set_source_rgb(*col); c.arc(x,y,r,0,2*math.pi); c.fill()
def ring(c,col,x,y,r,w,dash=None):
    c.set_source_rgb(*col); c.set_line_width(w)
    if dash: c.set_dash(dash)
    c.arc(x,y,r,0,2*math.pi); c.stroke(); c.set_dash([])
def flag(c,x,y,h,w):
    c.set_source_rgb(*B); c.set_line_width(w); c.move_to(x,y); c.line_to(x,y-h); c.stroke()
    c.set_source_rgb(*R); c.move_to(x,y-h); c.line_to(x+h*.6,y-h*.75); c.line_to(x,y-h*.5); c.close_path(); c.fill()
def A(n):   # the range circle with the home planet
    s,c,rr=base(n); w=lw(n)
    ring(c,W,.5,.56,.34,w*1.2)
    if n>=32: ring(c,B,.5,.56,.11,w*.9,[.02,.03])
    ring(c,G,.5,.56,.055 if n>=32 else .09,w*1.1); dot(c,W,.5,.56,.02 if n>=32 else .035)
    if n>=32:
        flag(c,.47,.47,.11,w)
        c.set_source_rgb(*GR); c.set_line_width(w*.8); c.move_to(.74,.24); c.line_to(.86,.12); c.stroke()
        dot(c,CY,.74,.24,.022); dot(c,O,.86,.12,.035)
        dot(c,M,.16,.2,.02)
    else: dot(c,O,.82,.16,.07)
    return finish(s,c,rr,n)
def Bd(n):  # map on the left, the green data panel on the right
    s,c,rr=base(n); w=lw(n)
    c.set_source_rgb(*GR); c.set_line_width(w*1.6); c.move_to(.64,0); c.line_to(.64,1); c.stroke()
    ring(c,W,.32,.62,.24,w*1.1); ring(c,G,.32,.62,.05 if n>=32 else .08,w); dot(c,W,.32,.62,.018 if n>=32 else .03)
    if n>=32:
        c.set_source_rgb(*GR); c.set_line_width(w*.8); c.move_to(.2,.16); c.line_to(.4,.3); c.stroke()
        dot(c,O,.2,.16,.03); dot(c,CY,.4,.3,.02); flag(c,.3,.54,.1,w)
    c.set_source_rgb(*Y); c.set_line_width(w*2.2); c.move_to(.70,.14); c.line_to(.92,.14); c.stroke()
    rows=[.30,.42,.54,.66,.78,.90] if n>=48 else [.36,.58,.80]
    for i,y in enumerate(rows):
        c.set_source_rgb(*(W if i==0 else G)); c.set_line_width(w*(1.6 if n>=48 else 2.0)); c.move_to(.70,y); c.line_to(.70+(.22 if i%2==0 else .15),y); c.stroke()
    return finish(s,c,rr,n)
def Cd(n):  # yellow title like "The Feds", below it planet, route and range circle
    s,c,rr=base(n); w=lw(n)
    c.select_font_face('DejaVu Sans Mono',cairo.FONT_SLANT_NORMAL,cairo.FONT_WEIGHT_BOLD)
    if n>=32:
        c.set_font_size(.25); c.set_source_rgb(*Y); xb,yb,tw,th,_,_=c.text_extents('VPA'); c.move_to(.5-tw/2-xb,.30); c.show_text('VPA')
        c.set_line_width(w*1.6); c.move_to(.5-tw/2,.36); c.line_to(.5+tw/2,.36); c.stroke()
        ring(c,W,.42,.70,.20,w*1.1); ring(c,G,.42,.70,.05,w); dot(c,W,.42,.70,.018)
        c.set_source_rgb(*GR); c.set_line_width(w*.8); c.move_to(.66,.56); c.line_to(.84,.48); c.stroke(); dot(c,CY,.66,.56,.02); dot(c,O,.84,.48,.032)
        c.set_font_size(.15); c.set_source_rgb(*G); c.move_to(.66,.88); c.show_text('64')
    else:
        c.set_font_size(.46); c.set_source_rgb(*Y); xb,yb,tw,th,_,_=c.text_extents('V'); c.move_to(.30-tw/2-xb,.50); c.show_text('V')
        ring(c,W,.62,.62,.24,w*1.2); dot(c,G,.62,.62,.07)
    return finish(s,c,rr,n)
sheet=Image.new('RGBA',(560,3*276+10),(58,58,62,255))
for row,(name,f) in enumerate((('A',A),('B',Bd),('C',Cd))):
    x=10
    for n in (256,128,48,32,16):
        im=f(n); sheet.paste(im,(x,10+row*276),im); x+=n+14
    f(256).save('entwurf-%s.png'%name)
sheet.save('entwuerfe.png')
