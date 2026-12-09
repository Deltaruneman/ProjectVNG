import sys, math, random
src=open('build4.py').read().split('ROWS=35')[0]
def rep(a,b):
    global src
    assert src.count(a)==1,a; src=src.replace(a,b)
rep("F=(212,69,44); G=(156,42,40); M=(140,32,48); Lc=(92,20,38); Q=(255,154,106)","F=(123,92,240); G=(76,58,168); M=(44,35,112); Lc=(42,34,80); Q=(200,184,255)")
rep("GOLD=(255,210,74); AMB=(224,154,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,210,58); ORA=(255,138,42); RED=(255,61,46)",
    "GOLD=(255,225,74); AMB=(224,184,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,237,122); ORA=(255,228,106); RED=(201,154,32)")
rep("FIRE={RED,ORA,YEL}","FIRE=set()")
sys.argv=['x','lt/tier2_lightning_magenta.png','lt']
exec(src)
WHITE=(255,255,255)
LP=(255,237,122); LG=(255,225,74); LE=(255,228,106); LA=(224,184,48); LD=(201,154,32); LF=(255,246,184)   # gold family (all from the ref)
LV=(200,184,255); LH=(240,234,255); LS=(184,168,224); LM=(106,92,184); LQ=(219,194,255)               # lavender family
HL=(255,255,255); HM=(240,234,255); HS=(184,168,224); HD=(106,92,184)
def clean(d): return {p:c for p,c in d.items() if 2<=p[0]<62 and 2<=p[1]<=53}
# ---------------------------------------------------------------- back view (proportion rules: thin brim, tall waisted cape)
def back_view(s):
    flare=s.get('flare',0); sway=s.get('sway',0)
    body,_=BASE[2]
    cone={p:c for p,c in body.items() if p[1]<=31}
    brim={}
    rows={32:(22,39),33:(19,42),34:(19,42),35:(21,40)}
    for y,(a_,b_) in rows.items():
        for x in range(a_,b_+1):
            t=(x-a_)/(b_-a_)
            if y==32: c=Q if t<.18 else F if t<.6 else G
            elif y==33: c=Q if t<.08 else F if t<.5 else G if t<.8 else M
            elif y==34: c=GOLD if t<.5 else AMB                  # gold trim, as on the ref brim
            else: c=Lc if t>.5 else M
            brim[(x,y)]=c
    for (x,y,c) in ((19,32,GOLD),(19,31,AMB),(20,32,F),(42,32,AMB),(42,31,AMB),(41,32,G)):   # ends tilt up a little
        brim[(x,y)]=c
    hat=outline(brim)
    for p,c in cone.items(): hat[p]=c
    for x in range(24,37):                                       # cone dips over the brim (U contact line)
        src_=cone.get((x,31))
        if src_ is None or src_==K: src_=F if x<30 else G
        hat[(x,32)]=src_
    for x in range(27,34): hat[(x,33)]=K
    hair={}
    for y,(a_,b_) in {37:(24,39),38:(23,40),39:(23,40),40:(24,39),41:(26,37)}.items():
        for x in range(a_,b_+1):
            t=(x-a_)/(b_-a_)
            if y<=38: c=HD if t>.55 else HS                      # brim shadow falls on the hair
            else: c=HM if t<.2 else HL if t<.42 else HM if t<.68 else HS
            hair[(x,y)]=c
    for x,y in ((26,42),(27,42),(26,43),(28,41),(35,42),(36,42),(36,43),(32,42)):
        hair[(x,y)]=HS if x<32 else HD
    hair=outline(hair)
    prof={40:(24,39),41:(22,41),42:(21,42),43:(22,41),44:(23,40),45:(24,39),46:(24,39),47:(23,40),48:(22,41),49:(21,42),50:(21,42),51:(20,43)}
    cape={}
    for y,(a,b) in prof.items():
        if y>=48: a-=flare; b+=flare
        d=sway if y>=49 else 0
        for x in range(a+d,b+d+1):
            t=(x-a-d)/(b-a)
            c=F if t<0.30 else G if t<0.55 else M if t<0.80 else Lc
            if y in (40,41): c=M if t<0.6 else Lc                # shadow under the hair
            cape[(x,y)]=c
    for x in range(20-flare+sway,44+flare+sway):                 # hem trim: U curve, low in the middle
        u=abs(x-31.5-sway)/(12+flare)
        y=51 if u<0.5 else 50 if u<0.85 else 49
        if (x,y) in cape: cape[(x,y)]=GOLD if x<32+sway else AMB
        if (x,y+1) in cape: cape[(x,y+1)]=Lc
        if u>=0.5 and (x,y+1) in cape and y+1<=51: cape.pop((x,y+1))
    for x in range(25,39): cape[(x,46+(1 if 28<=x<=35 else 0))]=GOLD if x<32 else AMB   # sagging gold belt
    for x,y in ((28,48),(28,49),(28,50),(35,48),(35,49),(35,50)): cape[(x+sway*(y>=49),y)]=Lc            # two folds
    for y in range(43,49):                                       # rim light on the lit edge
        a=prof[y][0]
        if (a,y) in cape: cape[(a,y)]=Q
    cape=outline(cape)
    return cape,hair,hat

# ---------------------------------------------------------------- colour helpers
LAD=[(42,34,80),(44,35,112),(76,58,168),(106,92,184),(123,92,240),(184,168,224),(200,184,255),(240,234,255),(255,255,255)]
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]
def ladder(c):
    return min(range(len(LAD)),key=lambda j:abs(lum(LAD[j])-lum(c)))
def negative(img): return {p:(c if c==K else LAD[8-ladder(c)]) for p,c in img.items()}
def flash(img): return {p:(c if c==K else WHITE if sum(c)>600 else LH if sum(c)>380 else LV) for p,c in img.items()}

# ---------------------------------------------------------------- electric particles
ARC_L=[(1,0),(0,1),(0,2),(0,3),(1,4)]          # "(" ; mirrored for ")"
def zig(n,seed,spread=1):
    rnd=random.Random(seed); pts=[(0,0)]; x=0
    for i in range(1,n):
        if i%2==0: x+=rnd.choice((-spread,spread))
        pts.append((x,i))
    return pts
def put(P,used,mask,pts,cols,ox,oy,margin=1):
    pts=[(ox+a,oy+b) for a,b in pts]
    if all(2<=x<62 and 2<=y<=53 and all((x+i,y+j) not in mask and (x+i,y+j) not in used for i in (-margin,0,margin) for j in (-margin,0,margin)) for x,y in pts):
        for k,p in enumerate(pts): P[p]=cols[min(k,len(cols)-1)] if isinstance(cols,list) else cols
        used.update(pts); return True
    return False
ENABLE={'arc','bolt','dot','hat','feet'}
def particles(mask,v,phase,count,cx=32,cy=40,rx=16,ry=13,feet=False,**kw):
    """electric sparks: they flicker in place instead of drifting. Every slot is a pure function of (phase+offset)
    so loops close and consecutive frames stay coherent: colour steps down a gold or lavender ladder as a spark ages."""
    P={}; used=set(); placed=0
    ys=lambda a,b:[x for (x,y) in mask if a<=y<=b]
    # 1) side arcs from the ref, always present, they only change shape: full / shifted / short
    hat_l=min(ys(29,34) or [26]); hat_r=max(ys(29,34) or [38])
    for side,ax,off in (((-1,hat_l-7,0.0),(1,hat_r+6,0.5)) if 'arc' in ENABLE else ()):
        st=[0,0,1,0,2,0][int(((phase+off)%1)*6)%6]
        sh=[0,1,0,0][st]*(-side)                       # st1: arc shifted 1px outward
        pts=[(( a if side<0 else 1-a)+sh,b) for a,b in ARC_L]
        if st==2: pts=pts[1:4]                          # short arc
        if st==3: pts=[pts[1],pts[2]]                   # barely there
        cols=[WHITE if st==0 else LP]+[LP,LG,LG,LP][:len(pts)-1]
        if put(P,used,mask,pts,cols,ax,31+ (0 if side<0 else 0),margin=0): placed+=1
    # 2) bolts: 3 slots near shoulders / hat; short zigzag whose length grows and shrinks, shape alternates between 2 variants
    rnd=random.Random(300+v)
    for i in range(3 if 'bolt' in ENABLE else 0):
        a=(phase+i/3+rnd.random()*0.1)%1.0
        life=0.7
        if a>=life: continue
        g=a/life; n=2+round(4*math.sin(math.pi*g)); var=int(g*3)%2
        side=-1 if i%2==0 else 1
        ox=cx+side*(rx-2+i*2); oy=cy+1+i*4
        pts=zig(n,900+i*7+var*13)
        cols=[WHITE]+[LP]*(n-1)
        for push in range(0,10):
            if put(P,used,mask,[(x*side,y) for x,y in pts],cols,ox+side*push,oy): placed+=1; break
    # 3) static dots: many slots, one pixel, colour ladder = fade, one-pixel hop
    N=(count-1) if 'dot' in ENABLE else 0
    for i in range(N):
        ang=i*2.399963; f=math.sqrt((i+.5)/N)
        bx=cx+math.cos(ang)*(rx+3)*(0.55+0.55*f); by=cy+math.sin(ang)*(ry+2)*(0.6+0.5*f)-2
        off=(i*0.6180339)%1.0
        a=(phase+off)%1.0
        life=0.78
        if a>=life: continue
        g=a/life
        gold=(i%3!=0)
        if gold: col=LP if g<.2 else LG if g<.5 else LA if g<.8 else LD
        else: col=LV if g<.2 else WHITE if g<.5 else LH if g<.8 else LS
        x=round(bx); y=round(by)                          # a spark stays where it was born; only its colour ages
        shape=[(0,0),(1,0)] if (gold and 0.2<=g<0.5 and i%2==0) else [(0,0)]
        for push in range(0,7):
            side=1 if bx>=cx else -1
            if put(P,used,mask,shape,col,x+side*push,y): placed+=1; break
    # 4) hat sparks: tip + brim ends, hug the hat
    top=min(y for (x,y) in mask)
    tipx=[x for (x,y) in mask if y==top]; tx=sum(tipx)//len(tipx)
    spots=[(tx+1,top-3),(hat_l-3,top+10),(hat_r+3,top+10)]
    for j,(sx,sy) in enumerate(spots if 'hat' in ENABLE else []):
        a=(phase+j*0.37)%1.0
        if a>=0.7: continue
        g=a/0.7; col=WHITE if g<.4 else LP if g<.75 else LA
        shape=[(0,0),(1,0),(-1,0),(0,1),(0,-1)] if g<.4 else [(0,0)]
        for push in range(0,4):
            if put(P,used,mask,shape,[col]+[LP]*4,sx+(push if j==2 else -push if j==1 else 0),sy-(push if j==0 else 0),margin=0): placed+=1; break
    # 5) boot sparks while walking
    if feet:
        for j,sx in enumerate((cx-7,cx+7)):
            a=(phase*2+j*0.5)%1.0
            if a<0.5:
                put(P,used,mask,[(0,0),(1,-1)] if a<0.25 else [(0,0)],[LP,WHITE],sx,52,margin=0) and None
    return P,placed

def bolt(img,ox,oy,dx,dy,n,seed,fork=True):
    """one zigzag bolt: the path is fixed by the seed so a longer frame starts with the same path as a shorter one"""
    rnd=random.Random(seed); y=0; path=[]
    for i in range(n):
        if i%2==0: y=max(-3,min(3,y+rnd.choice((-1,1))))
        path.append((ox+dx*i,oy+dy*i//2+y))
    for k,(x,yy) in enumerate(path):
        if 2<=x<62 and 2<=yy<=53:
            img[(x,yy)]=WHITE if k%3==0 else LP
            if k%2==0 and (x,yy+1) not in img and 2<=yy+1<=53: img[(x,yy+1)]=LG
    if fork and n>8:
        bx,by=path[n//2]; rnd2=random.Random(seed+1); s=rnd2.choice((-1,1))
        for i in range(1,n//2):
            x=bx+dx*i; yy=by+s*(i//2+ (1 if i%2 else 0))
            if 2<=x<62 and 2<=yy<=53 and (x,yy) not in img: img[(x,yy)]=LP if i%2 else LG
def starburst(img,cx,cy,r):
    for dx in range(-r-1,r+2):
        for dy in range(-r-1,r+2):
            d=math.hypot(dx,dy)
            if d<=r-0.5: img[(cx+dx,cy+dy)]=WHITE
            elif d<=r+0.5: img[(cx+dx,cy+dy)]=LP
def scorch(img,w,seed):
    rnd=random.Random(seed)
    for y,e in ((51,-3),(52,0),(53,-4)):
        for x in range(32-w-e,32+w+e+1): img[(x,y)]=rnd.choice([K,K,Lc,Lc,M])
def hatimg(v,bottom):
    """the hat alone: drops skin and hair pixels under the brim and closes the bottom edge with an outline"""
    base,_=BASE[v]
    cut=[38,38,39][v]
    drop={SKIN,SKIN2,(255,226,194),(217,154,120),HM,HS,HL}
    hat={p:c for p,c in base.items() if p[1]<=cut and c not in drop}
    for x in set(x for x,y in hat):
        low=max(y for (xx,y) in hat if xx==x)
        if hat[(x,low)]!=K and (x,low+1) not in hat: hat[(x,low+1)]=K
    low=max(y for x,y in hat); return {(x,y+bottom-low):c for (x,y),c in hat.items()}
def radial(img,cx,cy,k,length,seed,start=4):
    for i in range(k):
        a=6.283*i/k+seed*0.31
        dx=math.cos(a); dy=math.sin(a)*0.8
        ox=round(cx+dx*start); oy=round(cy+dy*start)
        n=length+(i%3)*2
        rnd=random.Random(seed*11+i); y=0; pts=[]
        for t in range(n):
            wob=rnd.choice((-1,0,1)) if t%2==0 else 0
            x=round(ox+dx*t+(-dy)*wob); yy=round(oy+dy*t+dx*wob)
            if 2<=x<62 and 2<=yy<=53:
                img[(x,yy)]=WHITE if t%3==0 else LP
def death(v,st):
    if st==0:        # hit: body flashes white, bolts leap off it
        img=frame(v,dict(hy=1,ty=1,flare=1,arms='limp',closed=True,tip=-1,lean=-1))
        img=flash(img); radial(img,32,42,6,7,st+v,start=13)
    elif st==1:      # x-ray flicker: palette inverted, long bolts through the body
        img=frame(v,dict(hy=2,ty=2,arms='limp',closed=True,lean=1))
        img=negative(img)
        bolt(img,16,38,1,0,32,70+v); bolt(img,20,50,1,-1,26,81+v,fork=False)
        radial(img,32,42,4,5,3+v,start=14)
    elif st==2:      # discharge: body turns into a burst of light, hat thrown up
        img={}
        scorch(img,9,20+v); starburst(img,32,44,4)
        radial(img,32,44,8,8,5+v,start=5)
        img.update({p:c for p,c in hatimg(v,33).items() if p not in img or c!=K or True})
        starburst(img,32,44,3)
    elif st==3:      # hat falls, arcs crawl across the scorch mark
        img={}; scorch(img,12,30)
        img.update(hatimg(v,46)); rnd=random.Random(40+v)
        for x0,y0,dx in ((14,50,1),(40,50,1),(22,48,-1),(46,47,1)):
            for i in range(6):
                x=x0+dx*i; y=y0-(i%2)
                if 2<=x<62: img.setdefault((x,y),LP if i%2 else WHITE)
        for i in range(8):
            x,y=32+rnd.randint(-20,20),rnd.randint(32,48)
            if (x,y) not in img: img[(x,y)]=rnd.choice((LP,WHITE,LG))
    elif st==4:      # hat bounces, smaller arcs
        img={}; scorch(img,13,40)
        img.update(hatimg(v,41)); rnd=random.Random(50+v)
        for x0,y0,dx in ((16,50,1),(42,50,-1)):
            for i in range(4):
                x=x0+dx*i; y=y0-(i%2)
                img.setdefault((x,y),LP if i%2 else WHITE)
        for i in range(6):
            x,y=32+rnd.randint(-20,20),rnd.randint(34,50)
            if (x,y) not in img: img[(x,y)]=rnd.choice((LP,LG,LA))
    else:            # hat rests on the scorch mark, last flickers
        img={}; scorch(img,13,20)
        img.update(hatimg(v,50)); rnd=random.Random(60+v)
        top=min(y for (x,y) in img if img[(x,y)]==K and y<50 and 26<=x<=38) if any(img.get((x,y))==K for x in range(26,39) for y in range(30,50)) else 38
        for p,c in ((( 30,top-2),WHITE),((31,top-2),LP),((30,top-3),LP),((30,top-1),LP)): img.setdefault(p,c)
        for p,c in ((20,47),(44,48),(16,50)): pass
        for p,c in (((20,47),LP),((44,48),LG),((15,50),LA),((48,50),LP)): img.setdefault(p,c)
    return clean(img)


# ---------------------------------------------------------------- slash EFFECT only (attack rows 11-14). NO weapon is ever drawn: the game attaches it.
BR=(138,90,58)
def _rnd(i,seed): return random.Random(i*7919+seed).random()
def slash(img,H,s,R,w,t0,t1,seed,lead=True):
    """crescent between angle t0 (tail) and t1 (head), pixel-hard: gold rim, white core, jagged outer edge"""
    pts={}
    for dx in range(-R-3,R+4):
        for dy in range(-R-3,R+4):
            r=math.hypot(dx,dy)
            if r<R-w-2 or r>R+2: continue
            th=math.degrees(math.atan2(dy,dx*s))
            if not (t0<=th<=t1): continue
            u=(th-t0)/max(t1-t0,1)
            wid=w*(u**0.55)*(1-0.12*u**8) if lead else w*math.sin(math.pi*u**0.9)
            jag=(_rnd(int(th/5),seed)-0.5)*1.4
            ro=R+jag; ri=ro-wid
            if ri<=r<=ro and wid>0.6:
                f=(r-ri)/max(wid,1e-6)
                col=LG if f>0.72 else WHITE if f>0.28 else LP
                if wid<2.2: col=LG if f>0.5 else WHITE
                pts[(round(H[0]+dx),round(H[1]+dy))]=col
    for p,c in pts.items():
        if 2<=p[0]<62 and 2<=p[1]<=53 and img.get(p) is None: img[p]=c
    return pts
def forks(img,H,s,R,angles,seed):
    for j,a in enumerate(angles):
        ca,sa=math.cos(math.radians(a))*s,math.sin(math.radians(a))
        x0=H[0]+ca*(R+1); y0=H[1]+sa*(R+1); lat=1
        for i in range(4):
            x=round(x0+ca*i+(-sa)*lat*(i%2)); y=round(y0+sa*i+ca*lat*(i%2))
            if 2<=x<62 and 2<=y<=53 and img.get((x,y)) is None: img[(x,y)]=WHITE if i==3 else LP
def strike(img,v,k):
    gx=GRIP[v][0]; H=(gx,45); s=-1 if v==0 else 1
    th=[-62,5,42,64][k]; d=(s*math.cos(math.radians(th)),math.sin(math.radians(th)))
    if k==1: slash(img,H,s,18,8,-100,10,v+3); forks(img,H,s,18,(-50,-20),v)
    if k==2: slash(img,H,s,17,5,-40,48,v+9,lead=False); forks(img,H,s,17,(25,),v+1)
    if k==0:
        for i,(ox,oy) in enumerate(((2,-9),(-1,-13),(3,-5))):
            p=(H[0]+s*ox,H[1]+oy)
            if img.get(p) is None: img[p]=LP if i%2 else WHITE
    if k==3:
        for i,(ox,oy) in enumerate(((11,6),(14,9),(9,11),(16,4))):
            p=(H[0]+s*ox,H[1]+oy)
            if 2<=p[0]<62 and p[1]<=53 and img.get(p) is None: img[p]=(WHITE,LP,LG,LA)[i]

def render(r,v):
    s,pk=spec(r,v); img=frame(v,s)
    if r==7: img=flash(img)
    img=clean(img)
    count=pk.pop('count'); ph=pk.pop('phase')
    pk.pop('rise',None); pk.pop('drift',None)
    if r<4 or 20<=r<=23: pk['feet']=True
    P,n=particles(set(img),v,ph,count,**pk); img.update(P)
    if 11<=r<=14: strike(img,v,r-11)
    return img,n
ROWS=38; DEATH={24:0,25:1,26:2,35:3,36:4,37:5}
sheet=Image.new('RGB',(256,64*ROWS),MAG); counts=[]
for r in range(ROWS):
    for v in range(3):
        if r in DEATH: img=death(v,DEATH[r])
        else: img,n=render(r,v); counts.append(n)
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save('lt/lightning_t2_ref_sheet_v2.png')
def rgba(im):
    r=im.convert('RGBA'); r.putdata([(0,0,0,0) if p[:3]==MAG else p for p in r.getdata()]); return r
al=rgba(sheet); al.save('lt/lightning_t2_ref_v2_sheet.png')
def cell(r,v):
    bg=Image.new('RGBA',(64,64),(70,62,56,255)); bg.alpha_composite(al.crop((v*64,r*64,v*64+64,r*64+64))); return bg
def strip(rows,name,z):
    c=Image.new('RGBA',(64*len(rows),192))
    for i,r in enumerate(rows):
        for v in range(3): c.paste(cell(r,v),(i*64,v*64))
    c.resize((c.width*z,c.height*z),0).save(name)
strip([4,0,12,20,27],'lt/live_v2.png',5); strip([24,25,26,35,36,37],'lt/death_v2.png',4)
groups=[('idle',[4,31,32,5,33,34],100),('walk',[0,1,2,3],150),('hurt',[6,7,8],150),('jump',[9,10,27,28,29,30],130),('attack',[11,12,13,14],110),('push',[15,16,17,18,19],140),('carry',[20,21,22,23],150),('dead',[24,25,26,35,36,37,37,37],160)]
fr=[]
for t in range(120):
    f=Image.new('RGBA',(768,148),(30,30,40,255)); d=ImageDraw.Draw(f)
    for i,(nm,rows,step) in enumerate(groups):
        x,y=(i%4)*192,(i//4)*74; r=rows[(t*50//step)%len(rows)]; d.text((x+4,y),nm,fill='white')
        for v in range(3): f.paste(cell(r,v),(x+v*64,y+10))
    fr.append(f.resize((1536,296),0).convert('RGB'))
fr[0].save('lt/lightning_t2_anims_v2.gif',save_all=True,append_images=fr[1:],duration=50,loop=0)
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
