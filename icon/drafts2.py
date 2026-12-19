# icon drafts made from real VPA64 screen pixels (shot.png, 640x480)
from PIL import Image, ImageDraw, ImageChops
S=Image.open('shot.png').convert('RGB')
def crop(x,y,w,h): return S.crop((x,y,x+w,y+h))
def rounded(im):                      # 256x256 RGB -> RGBA with round corners and a thin frame
    n=im.width; big=4
    m=Image.new('L',(n*big,n*big),0); d=ImageDraw.Draw(m); d.rounded_rectangle((big*4,big*4,n*big-big*4-1,n*big-big*4-1),radius=40*big,fill=255)
    m=m.resize((n,n),Image.LANCZOS); out=im.convert('RGBA'); out.putalpha(m)
    f=Image.new('RGBA',(n*big,n*big),(0,0,0,0)); d=ImageDraw.Draw(f); d.rounded_rectangle((big*4,big*4,n*big-big*4-1,n*big-big*4-1),radius=40*big,outline=(78,82,100,255),width=big*3)
    return Image.alpha_composite(out,f.resize((n,n),Image.LANCZOS))
def up(c): return c.resize((256,256),Image.NEAREST)
def D():                              # the map around the home planet, as it is
    return up(crop(175,175,128,128))
def E():                              # map on the left, the data panel on the right
    c=Image.new('RGB',(128,128),(0,0,0)); c.paste(crop(196,172,84,128),(0,0))
    ImageDraw.Draw(c).rectangle((84,0,86,127),fill=(96,96,96)); c.paste(crop(494,18,41,128),(87,0)); return up(c)
def F():                              # condensed: pieces of the map moved together
    c=Image.new('RGB',(128,128),(0,0,0))
    def put(x,y,w,h,dx,dy):
        p=Image.new('RGB',(128,128),(0,0,0)); p.paste(crop(x,y,w,h),(dx,dy)); return ImageChops.lighter(c,p)
    c=put(197,197,84,84,6,38)          # home planet, flag, range circle
    c=put(340,356,74,42,50,2)          # the fleet with its course lines
    c=put(98,344,80,60,46,66)          # three planets joined by routes
    c=put(294,92,24,26,6,6)            # a group of ships
    c=put(300,296,32,36,94,44)         # a ship under way
    return up(c)
sheet=Image.new('RGBA',(560,3*276+10),(58,58,62,255))
for row,(name,f) in enumerate((('D',D),('E',E),('F',F))):
    big=rounded(f()); big.save('entwurf-%s.png'%name); x=10
    for n in (256,128,48,32,16):
        im=big if n==256 else big.resize((n,n),Image.LANCZOS); sheet.paste(im,(x,10+row*276),im); x+=n+14
sheet.save('entwuerfe2.png')
