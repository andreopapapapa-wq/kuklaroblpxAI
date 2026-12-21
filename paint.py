from PIL import Image,ImageDraw
import numpy as np
y,x=np.mgrid[:1200,:1200]/3
rng=np.random.default_rng(42)
def bruise(x0,y0,w,h):
    noise=sum(np.asarray(Image.fromarray(rng.normal(size=(k,k)).astype('f')).resize((1200,1200),3))*v for k,v in [(15,.09),(52,.045),(180,.03)])
    r=np.hypot((x-x0)/w,(y-y0)/h)+noise
    a=np.clip(1-r,0,1)
    return Image.fromarray(np.uint8(np.stack([143-89*a,63-38*a,67+21*a,225*a**.8],2)))
b=bruise(116,204,82,61)
b.alpha_composite(bruise(302,242,49,32))
b.save('Bruises.png')
bruise(200,200,125,94).save('Impact.png')
def blank():
    global im,d
    im=Image.new('RGBA',(1200,1200))
    d=ImageDraw.Draw(im)
def path(points,c='#11131c'):
    d.polygon([(round(3*i),round(3*j)) for i,j in points],c)
def dot(i,j,r,c):
    d.ellipse(tuple(3*t for t in (i-r,j-r,i+r,j+r)),fill=c)
def curve(p,c='#11131c'):
    for t in np.linspace(0,1,160):
        a=np.array(p)
        while len(a)>1:a=(1-t)*a[:-1]+t*a[1:]
        dot(*a[0],c)
blank()
for s in [-1,1]:
    def eye(p,c='#11131c'):path([(200+s*i,j) for i,j in p],c)
    def line(*p):curve([(200+s*i,j,r) for i,j,r in p])
    line((28,137,7),(68,142,10),(111,108,7),(144,151,3))
    line((122,122,1),(137,125,2),(145,140,1))
    line((42,153,1),(68,149,2),(102,152,.6))
    line((37,157,1),(25,166,5),(32,181,.8))
    eye([(39,163),(109,160),(133,180),(118,189),(42,189),(56,165)])
    eye([(63,165),(106,165),(124,179),(116,184),(51,184)],'white')
    dot(200+s*84,174,13,'#101119')
    dot(205+s*84,170,3.3,'white')
curve([(121,302,2),(155,305,4),(246,304,3),(276,302,2)])
curve([(122,295,1),(119,305,3),(123,314,.6)])
curve([(337,238,1),(310,291,2),(300,330,1)])
im.save('Expression.png')
blank()
for i,h,r in [(190,329,5),(210,279,3)]:
    curve([(i,235,r),(i-7,248,r+2),(i+6,260,2),(i-4,h,r-1)],'#a00610')
    curve([(i,234,r*.6),(i-5,249,r),(i+6,260,1),(i-4,h,r*.55)],'#ef1018')
    dot(i-4,h,r,'#c50810')
    dot(i-5,h-2,1,'#ff7465')
im.save('Nosebleed.png')
