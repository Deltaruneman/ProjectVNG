import sys, math, random
src=open('build4.py').read().split('ROWS=35')[0]
def rep(a,b):
    global src
    assert src.count(a)==1,a; src=src.replace(a,b)
rep("F=(212,69,44); G=(156,42,40); M=(140,32,48); Lc=(92,20,38); Q=(255,154,106)","F=(90,169,240); G=(47,111,192); M=(27,63,134); Lc=(27,47,90); Q=(191,227,255)")
rep("GOLD=(255,210,74); AMB=(224,154,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,210,58); ORA=(255,138,42); RED=(255,61,46)",
    "GOLD=(230,244,255); AMB=(168,200,232); SKIN=(245,216,172); SKIN2=(252,226,185); YEL=(240,248,255); ORA=(141,234,255); RED=(74,168,255)")
rep("FIRE={RED,ORA,YEL}","FIRE=set()")
rep("H1=(255,241,222); H2=(232,212,196); H3=(176,136,120); H4=(138,74,74)","H1=(240,248,255); H2=(230,244,255); H3=(168,200,232); H4=(106,160,216)")
rep("{39:(24,40),40:(23,41),41:(23,41),42:(24,40),43:(25,39),44:(27,37),45:(30,34)}","{40:(24,40),41:(23,41),42:(23,41),43:(24,40),44:(25,39),45:(27,37)}")
rep("        if y<=39:\n            u=min","        if y<=40:\n            u=min")
rep("            if y>=44: hair[(x,y)]=H3 if t<0.7 else H4","            if y>=44: hair[(x,y)]=H3 if t<0.7 else H4")
sys.argv=['x','/mnt/user-data/uploads/ProjectVNG/art_work/player_ice_preview/tier2_ice_magenta.png','ice']
exec(src)
WHITE=(255,255,255); CY=(141,234,255)
H1=(240,248,255); H2=(230,244,255); H3=(168,200,232); H4=(106,160,216)
def back_view(s):
    """v3 back view: wide curled brim kept (6 rows), tall tapered cape: shoulders -> waist -> flared hem"""
    flare=s.get('flare',0); sway=s.get('sway',0)
    body,_=BASE[2]
    cone={p:c for p,c in body.items() if p[1]<=30}
    brim={}
    rows={31:(24,37),32:(21,40),33:(19,42),34:(19,42),35:(21,40),36:(24,37)}
    for y,(a,b) in rows.items():
        for x in range(a,b+1):
            t=(x-a)/(b-a)
            if y==31: c=Q if t<.18 else F if t<.6 else G
            elif y==32: c=Q if t<.10 else F if t<.55 else G if t<.8 else M
            elif y==33: c=F if t<.2 else G if t<.6 else M
            elif y==34: c=G if t<.3 else M if t<.75 else Lc
            elif y==35: c=M if t<.6 else Lc
            else: c=Lc
            brim[(x,y)]=c
    for (x,y,c) in ((19,32,F),(19,31,Q),(20,31,F),(19,30,Q),(18,30,F),(42,32,G),(42,31,F),(41,31,G),(42,30,F),(43,30,G)):   # curled ice tips
        brim[(x,y)]=c
    hat=outline(brim)
    for p,c in cone.items(): hat[p]=c
    for y,wd in ((31,(24,36)),(32,(26,34))):
        for x in range(wd[0],wd[1]+1):
            src=cone.get((x,30))
            if src is None or src==K: src=F if x<30 else G
            hat[(x,y)]=src
    for x in range(27,34): hat[(x,33)]=K
    for y in range(27,31):
        xs=[x for x in range(64) if hat.get((x,y)) in (F,G)]
        if len(xs)>6:
            hat[(xs[1],y)]=Q
            for x in xs[-4:]: hat[(x,y)]=G
            for x in xs[-2:]: hat[(x,y)]=M
    hair={}
    for y,(a,b) in {37:(24,39),38:(23,40),39:(23,40),40:(24,39),41:(26,37)}.items():
        for x in range(a,b+1):
            t=(x-a)/(b-a)
            if y<=38: c=M if t>.55 else G
            else: c=H2 if t<.2 else H1 if t<.42 else H2 if t<.68 else H3
            hair[(x,y)]=c
    for x,y in ((26,42),(27,42),(26,43),(28,41),(35,42),(36,42),(36,43),(32,42)):
        hair[(x,y)]=H3 if x<32 else H4
    hair=outline(hair)
    prof={40:(24,39),41:(22,41),42:(21,42),43:(22,41),44:(23,40),45:(24,39),46:(24,39),47:(23,40),48:(22,41),49:(21,42),50:(21,42),51:(20,43)}
    cape={}
    for y,(a,b) in prof.items():
        if y>=48: a-=flare; b+=flare
        d=sway if y>=49 else 0
        for x in range(a+d,b+d+1):
            t=(x-a-d)/(b-a)
            c=F if t<0.34 else G if t<0.62 else M if t<0.86 else Lc    # three clean tone bands, light from the left
            if y in (40,41): c=M if t<0.6 else Lc                      # shadow under the hair
            cape[(x,y)]=c
    for x in range(19-flare+sway,45+flare+sway):                       # hem trim: U curve, low in the middle
        u=abs(x-31.5-sway)/(13+flare)
        y=51 if u<0.5 else 50 if u<0.85 else 49
        if (x,y) in cape: cape[(x,y)]=GOLD if x<32+sway else AMB
        if (x,y+1) in cape: cape[(x,y+1)]=Lc
        if u>=0.5 and (x,y+1) in cape and y+1<=51: cape.pop((x,y+1))
    for x in range(25,39): cape[(x,46+(1 if 28<=x<=35 else 0))]=AMB    # sagging belt
    for x,y in ((28,48),(28,49),(28,50),(35,48),(35,49),(35,50)): cape[(x+sway*(y>=49),y)]=Lc   # two folds
    for y in range(43,49):                                              # rim light on the lit edge
        a=prof[y][0]
        if (a,y) in cape: cape[(a,y)]=Q
    cape=outline(cape)
    return cape,hair,hat
def clean(d): return {p:c for p,c in d.items() if 2<=p[0]<62 and 2<=p[1]<=53}

def particles(img_mask,v,phase,count,drift=0,cx=32,cy=40,rx=16,ry=13,rise=10,fade=1.0):
    """snow / ice crystals that sink slowly; cross shapes when new, shrinking to dots"""
    P={}; used=set(); rnd=random.Random(21+v); placed=0; i=0
    while placed<count and i<count*5:
        side=1 if i%2 else -1; k=i//2
        bx=cx+side*(rx-4+(k*5)%7); by=cy-ry+((k*7+(i%2)*3)%(2*ry))
        if i%7==6: bx=cx+side*(2+k%5); by=cy-ry-4-(k%3)
        off=rnd.random(); i+=1
        a=(phase+off)%1.0
        x=round(bx+math.sin(a*6.283+i)*1.5+drift*a*4); y=round(by-rise/2+rise*a)
        if a<0.3: col,shape=WHITE,([(0,0),(1,0),(-1,0),(0,1),(0,-1)] if i%2 else [(0,0),(1,1),(-1,-1),(1,-1),(-1,1)])
        elif a<0.6: col,shape=CY,[(0,0),(1,0),(0,1),(1,1)]
        elif a<0.85: col,shape=CY,[(0,0)]
        else: col,shape=RED,[(0,0)]
        for push in range(0,7):
            pts=[(x+side*push+dx,y+dy) for dx,dy in shape]
            if all(2<=px<62 and 2<=py<=51 and all((px+ax,py+ay) not in img_mask and (px+ax,py+ay) not in used for ax in(-1,0,1) for ay in(-1,0,1)) for px,py in pts):
                for p in pts: P[p]=col; used.add(p)
                if len(shape)==5: P[pts[0]]=WHITE; 
                if len(shape)==5:
                    for p in pts[1:]: P[p]=CY if col==WHITE else col
                placed+=1; break
    return P,placed

def flash(img): return {p:(c if c==K else WHITE if sum(c)>600 else N if sum(c)>380 else Q) for p,c in img.items()}
N=(230,244,255)

LAD=[(27,47,90),(27,63,134),(47,111,192),(74,168,255),(141,234,255),(191,227,255),(230,244,255),(255,255,255)]
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]
def shift(c,n):
    if c==K: return c
    i=min(range(len(LAD)),key=lambda j:abs(lum(LAD[j])-lum(c)))
    return LAD[max(0,min(7,i+n))]
def rim(img,col=(191,227,255)):
    o={}
    for (x,y) in img:
        for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in img and img.get((x,y))==K: pass
    return o
def spike(img,x,base,h,w,seed=0):
    L={}
    for i in range(h):
        half=w*(1-i/h)**0.8
        lo=math.floor(x-half+0.5); hi=math.ceil(x+half-0.5)
        for px in range(lo,hi+1):
            t=(px-lo)/max(hi-lo,1)
            L[(px,base-i)]=WHITE if t<0.3 and i>1 else N if t<0.5 else CY if t<0.8 else (74,168,255)
    L={p:c for p,c in outline(L).items()}
    for p,c in L.items():
        if 2<=p[0]<62 and 2<=p[1]<=53: img[p]=c
def shard(img,cx,cy,s,rot,seed):
    rnd=random.Random(seed); L={}
    pts=[(rnd.uniform(-s,s),rnd.uniform(-s*.6,s*.6)) for _ in range(3)]
    ca,sa=math.cos(rot),math.sin(rot)
    P=[(cx+x*ca-y*sa,cy+x*sa+y*ca) for x,y in pts]
    xs=[p[0] for p in P]; ys=[p[1] for p in P]
    def inside(px,py):
        d=[(P[(i+1)%3][0]-P[i][0])*(py-P[i][1])-(P[(i+1)%3][1]-P[i][1])*(px-P[i][0]) for i in range(3)]
        return all(v>=0 for v in d) or all(v<=0 for v in d)
    for px in range(int(min(xs))-1,int(max(xs))+2):
        for py in range(int(min(ys))-1,int(max(ys))+2):
            if inside(px,py): L[(px,py)]=WHITE if (px-cx)+(py-cy)<-s*.4 else CY if (px-cx)<s*.3 else (74,168,255)
    if not L: L[(round(cx),round(cy))]=CY
    if s>=2.5: L=outline(L)
    for p,c in L.items():
        if 2<=p[0]<62 and 2<=p[1]<=53 and p not in img: img[p]=c
def cracks(img,seed,n,y0,y1):
    rnd=random.Random(seed)
    for _ in range(n):
        x=rnd.randint(24,40); y=rnd.randint(y0,y1)
        for i in range(rnd.randint(4,8)):
            if (x,y) in img and img[(x,y)]!=K: img[(x,y)]=K
            x+=rnd.choice((-1,0,1)); y+=1
def hatimg(v,bottom):
    base,_=BASE[v]
    cut=[36,36,40][v]
    hat={p:c for p,c in base.items() if p[1]<=cut or (v==1 and p[1]<=38 and p[0]<=22)}
    low=max(y for x,y in hat); return {(x,y+bottom-low):c for (x,y),c in hat.items()}
def frostbed(img,v,w,seed):
    rnd=random.Random(seed+v)
    for y,e in ((51,-2),(52,0),(53,-3)):
        for x in range(32-w-e,32+w+e+1): img[(x,y)]=rnd.choice([K,K,Lc,M,CY,N,WHITE if y==51 else K])
def snow(img,v,n,top,bot,seed,spread=22):
    rnd=random.Random(seed*13+v); placed=0; tries=0
    while placed<n and tries<n*8:
        tries+=1; x=32+rnd.randint(-spread,spread); y=rnd.randint(top,bot)
        pts=[(x,y),(x+1,y),(x-1,y),(x,y+1),(x,y-1)] if rnd.random()<.5 else [(x,y),(x+1,y),(x,y+1),(x+1,y+1)] if rnd.random()<.5 else [(x,y)]
        if all(2<=a<62 and 2<=b<=53 and (a,b) not in img for a,b in pts):
            col=rnd.choice((WHITE,CY,N,RED)); 
            for p in pts: img[p]=col
            if len(pts)==5: img[pts[0]]=WHITE
            placed+=1
def death(v,st):
    if st==0:   # flinch, ice creeps up from the feet
        img=frame(v,dict(hy=1,ty=1,flare=1,arms='limp',closed=True,tip=-1,lean=-1))
        img={p:shift(c,1) for p,c in img.items()}
        for x,h,w in ((25,3,2),(33,4,2.5),(39,3,2),(21,2,1.6),(44,2,1.6)): spike(img,x,53,h,w)
    elif st==1: # frozen solid: pale body, cracks, tall ice
        img=frame(v,dict(hy=2,ty=2,arms='limp',closed=True))
        img={p:shift(c,2) for p,c in img.items()}
        for x,h,w in ((24,12,3.5),(29,17,4),(35,15,4),(40,10,3.5),(20,5,2),(44,6,2)): spike(img,x,53,h,w)
        cracks(img,st+v,4,40,50); snow(img,v,8,20,45,2,18)
    elif st==2: # it bursts: shards fly out, hat thrown up
        img={}
        for (x,y),c in hatimg(v,36).items(): img[(x,y)]=c
        rnd=random.Random(30+v)
        for i in range(26):
            a=rnd.uniform(0,6.283); d=rnd.uniform(6,24)
            shard(img,32+math.cos(a)*d*1.2,40+math.sin(a)*d*0.8-4,rnd.choice((1.5,2,2.5,3,3.5)),rnd.uniform(0,6.28),i*7+v)
        for x,h,w in ((26,4,2.5),(32,6,3),(38,4,2.5)): spike(img,x,53,h,w)
        snow(img,v,14,6,48,3,24)
    elif st==3: # hat falls, shards rain down
        img={}; frostbed(img,v,13,30)
        img.update(hatimg(v,46)); rnd=random.Random(40+v)
        for i in range(16): shard(img,32+rnd.randint(-22,22),rnd.randint(30,50),rnd.choice((1.5,2,2.5)),rnd.uniform(0,6.28),i*5+v)
        for x,h,w in ((16,5,2),(48,6,2.5),(24,3,2)): spike(img,x,53,h,w)
        snow(img,v,12,10,48,5,24)
    elif st==4: # hat bounces once, snow puff
        img={}; frostbed(img,v,14,40)
        img.update(hatimg(v,45)); rnd=random.Random(50+v)
        for i in range(8): shard(img,32+rnd.randint(-22,22),rnd.randint(44,52),rnd.choice((1.5,2)),rnd.uniform(0,6.28),i*3+v)
        for x,h,w in ((14,4,2),(50,5,2)): spike(img,x,53,h,w)
        snow(img,v,16,14,50,7,24)
    else:       # hat rests on a frost patch, last flakes
        img={}; frostbed(img,v,13,20)
        img.update(hatimg(v,50)); rnd=random.Random(60+v)
        for i in range(5): shard(img,32+rnd.randint(-20,20),rnd.randint(46,52),rnd.choice((1.5,2)),rnd.uniform(0,6.28),i*3+v)
        for x,h,w in ((15,3,1.6),(49,4,2)): spike(img,x,53,h,w)
        snow(img,v,7,22,48,9,18)
    return clean(img)

def render(r,v):
    s,pk=spec(r,v); img=frame(v,s)
    if r==7: img=flash(img)
    img=clean(img)
    count=pk.pop('count'); ph=pk.pop('phase')
    P,n=particles(set(img),v,ph,count,**pk); img.update(P)
    if 12<=r<=14:
        k=r-12
        ox,oy,dx,dy=[(22,48,-1,0),(44,45,1,0),(43,38,1,-1)][v]
        rnd=random.Random(r*5+v)
        for i in range([3,4,3][k]):
            d=3+i*[4,4,5][k]+rnd.randint(0,2); w=rnd.randint(-3,3)*(k+1)//2
            x=ox+dx*d; y=oy+dy*d//2+w//2+(2 if dx==0 else 0)
            shape=[(0,0),(1,0),(-1,0),(0,1),(0,-1)] if i%2==0 else [(0,0),(1,0),(0,1),(1,1)]
            for a,b in shape:
                if 2<=x+a<62 and 2<=y+b<=53 and (x+a,y+b) not in img: img[(x+a,y+b)]=CY if (a,b)!=(0,0) else WHITE
        for i in range([8,10,6][k]):
            d=rnd.randint(2,12+4*k); x=ox+dx*d; y=oy+rnd.randint(-5,5)+dy*d//2
            if 2<=x<62 and 2<=y<=53 and (x,y) not in img: img[(x,y)]=rnd.choice((WHITE,CY,RED))
    return img,n

ROWS=38; DEATH={24:0,25:1,26:2,35:3,36:4,37:5}
sheet=Image.new('RGB',(256,64*ROWS),MAG); counts=[]
for r in range(ROWS):
    for v in range(3):
        if r in DEATH: img=death(v,DEATH[r])
        else: img,n=render(r,v); counts.append(n)
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save('ice/ice_t2_ref_sheet_v2.png')
def rgba(im):
    r=im.convert('RGBA'); r.putdata([(0,0,0,0) if p[:3]==MAG else p for p in r.getdata()]); return r
al=rgba(sheet); al.save('ice/ice_t2_ref_v2_sheet.png')
def cell(r,v):
    bg=Image.new('RGBA',(64,64),(70,62,56,255)); bg.alpha_composite(al.crop((v*64,r*64,v*64+64,r*64+64))); return bg
def strip(rows,name,z):
    c=Image.new('RGBA',(64*len(rows),192))
    for i,r in enumerate(rows):
        for v in range(3): c.paste(cell(r,v),(i*64,v*64))
    c.resize((c.width*z,c.height*z),0).save(name)
strip([4,0,12,20,27],'ice/live_v2.png',5); strip([24,25,26,35,36,37],'ice/death_v2.png',4)
groups=[('idle',[4,31,32,5,33,34],100),('walk',[0,1,2,3],150),('hurt',[6,7,8],150),('jump',[9,10,27,28,29,30],130),('attack',[11,12,13,14],110),('push',[15,16,17,18,19],140),('carry',[20,21,22,23],150),('dead',[24,25,26,35,36,37,37,37],160)]
fr=[]
for t in range(120):
    f=Image.new('RGBA',(768,148),(30,30,40,255)); d=ImageDraw.Draw(f)
    for i,(nm,rows,step) in enumerate(groups):
        x,y=(i%4)*192,(i//4)*74; r=rows[(t*50//step)%len(rows)]; d.text((x+4,y),nm,fill='white')
        for v in range(3): f.paste(cell(r,v),(x+v*64,y+10))
    fr.append(f.resize((1536,296),0).convert('RGB'))
fr[0].save('ice/ice_t2_anims_v2.gif',save_all=True,append_images=fr[1:],duration=50,loop=0)
allowed=set(c for _,c in ref.getcolors(999))
print("size",sheet.size,"colors not in ref",sorted(set(c for _,c in sheet.getcolors(999))-allowed))
print("particles",min(counts),max(counts))
bad=[]
for r in list(range(0,15))+list(range(27,31)):
    for v in range(3):
        if sheet.getpixel((v*64+GRIP[v][0],r*64+45)) not in (SKIN,SKIN2): bad.append((r,v))
print("grip not skin",sorted(set(r for r,v in bad)))
tops=lambda rows,v:[min(y for y in range(18,40) for x in range(28,37) if sheet.getpixel((v*64+x,r*64+y))==K) for r in rows]
for v in range(3): print("hat top walk",tops([0,1,2,3],v),"idle",tops([4,31,32,5,33,34],v))
