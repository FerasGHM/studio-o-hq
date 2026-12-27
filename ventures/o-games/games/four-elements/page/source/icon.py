import sys,math
from PIL import Image,ImageDraw,ImageEnhance,ImageFilter
D='f/';N=1024
# eye midpoint and mouth in 960-wide pictures
P={'F':((553,186.5),(557,310)),'W':((540.5,183.5),(561,295)),'E':((548,212),(547,312)),'A':((554,171.5),(564,293))}
TINT={'F':(255,92,50),'W':(70,150,255),'E':(205,140,72),'A':(205,248,240)}
eye=(545,430);mouth=(553,430+N*110/300)
def face(k):
    im=Image.open(D+k+'.png').convert('RGB');s=im.width/960
    a,b=[complex(x*s,y*s) for x,y in P[k]];A,B=complex(*eye),complex(*mouth)
    m=(b-a)/(B-A);t=a-m*A
    o=im.transform((N,N),Image.AFFINE,(m.real,-m.imag,t.real,m.imag,m.real,t.imag),Image.BICUBIC)
    from PIL import ImageChops
    t=ImageChops.multiply(ImageEnhance.Brightness(o).enhance(1.12),Image.new('RGB',(N,N),TINT[k]))
    # keep the glow and the teeth bright, as the game's light does
    lum=o.convert('L').point(lambda v:0 if v<243 else min(255,(v-243)*21))
    soft=lum.filter(ImageFilter.GaussianBlur(16)).point(lambda v:min(255,int(v*1.15)))
    soft.paste(lum.crop((0,640,N,N)),(0,640))
    t=Image.composite(o,t,soft)
    return ImageEnhance.Contrast(t).enhance(1.1)
c=(560,590)
def make(order,ang,name):
    out=Image.new('RGB',(N,N));L=3000
    for i,k in enumerate(order):           # TL,TR,BR,BL
        m=Image.new('L',(N,N),0);a=math.radians(180+90*i+ang)
        pts=[c]+[(c[0]+L*math.cos(a+j*math.pi/4),c[1]+L*math.sin(a+j*math.pi/4)) for j in(0,1,2)]
        ImageDraw.Draw(m).polygon(pts,fill=255);out.paste(face(k),(0,0),m)
    d=ImageDraw.Draw(out)
    for i in(0,1):
        a=math.radians(90*i+ang);v=(L*math.cos(a),L*math.sin(a))
        d.line([(c[0]-v[0],c[1]-v[1]),(c[0]+v[0],c[1]+v[1])],fill='white',width=14)
    out.resize((512,512),Image.LANCZOS).save(name)
make('FWAE',8,'icon1.png');make('WFAE',-10,'icon2.png')
s=Image.new('RGB',(1230,512),'#222')
for i in(0,1):
    im=Image.open(f'icon{i+1}.png');s.paste(im,(i*520,0));s.paste(im.resize((150,150),3),(1060,i*180))
s.save('icons.png')
