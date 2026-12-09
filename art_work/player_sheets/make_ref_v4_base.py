from PIL import Image, ImageDraw
import math, random, sys
SRC=sys.argv[1]; OUT_DIR=sys.argv[2]
ref=Image.open(SRC).convert('RGB').resize((192,64),0)
MAG=(255,0,255); K=(14,17,34); F=(212,69,44); G=(156,42,40); M=(140,32,48); Lc=(92,20,38); Q=(255,154,106)
GOLD=(255,210,74); AMB=(224,154,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,210,58); ORA=(255,138,42); RED=(255,61,46)
FIRE={RED,ORA,YEL}

def load(v):
    d={(x,y):ref.getpixel((v*64+x,y)) for y in range(64) for x in range(64) if ref.getpixel((v*64+x,y))!=MAG}
    seen=set(); comps=[]
    for p in d:
        if p in seen: continue
        st=[p]; seen.add(p); c=[]
        while st:
            x,y=st.pop(); c.append((x,y))
            for dx in (-1,0,1):
                for dy in (-1,0,1):
                    q=(x+dx,y+dy)
                    if q in d and q not in seen: seen.add(q); st.append(q)
        comps.append(c)
    body={p:d[p] for p in max(comps,key=len)}
    flame={p:c for p,c in body.items() if c in FIRE and p[1]<=31}
    for p in flame: del body[p]
    return body,flame
BASE=[load(v) for v in range(3)]
HEADCUT=[44,44,45]

def outline(layer):
    o={}
    for (x,y) in layer:
        for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in layer: o[q]=K
    o.update(layer); return o

def arm(a,b,hand=True):
    (x0,y0),(x1,y1)=a,b; n=max(abs(x1-x0),abs(y1-y0),1); L={}
    for i in range(n+1):
        x=round(x0+(x1-x0)*i/n); y=round(y0+(y1-y0)*i/n)
        L[(x,y)]=F if i<n*0.5 else G
        L.setdefault((x,y+1),M)
    if hand: L[(x1,y1)]=SKIN2; L[(x1,y1+1)]=SKIN
    else: L[(x1,y1)]=G
    return outline(L)

def span(L,y,x0,x1,fn):
    for x in range(x0,x1+1): L[(x,y)]=fn(x,x0,x1)

def torso_front(flare,sway):
    body,_=BASE[0]; T={}
    for (x,y),c in body.items():
        if 45<=y<=50 and 29<=x<=35: T[(x,y)]=c
    # cape sides, widening toward hem
    for y,w in zip(range(46,51),(1,1,2,2,2)):
        w+= flare if y>=48 else 0
        s=sway if y>=49 else 0
        for i in range(1,w+1):
            T[(29-i+s,y)]=G if i==w else M
            T[(35+i+s,y)]=M if i==w else Lc
    return outline(T)

def torso_side(flare,sway):
    body,_=BASE[1]; T={}
    for (x,y),c in body.items():
        if 45<=y<=50 and 28<=x<=35: T[(x,y)]=c
    # trailing cape (behind = left)
    for y,w,c in zip(range(45,52),(1,2,3,4,4,5,4),(G,G,G,M,M,M,Lc)):
        w+= flare if y>=48 else 0
        s=-sway if y>=49 else 0
        for i in range(1,w+1):
            T[(28-i+s,y)]=F if i==w else (c if i<w-1 or w<3 else G)
    return outline(T)

def torso_back(flare,sway):
    T={}
    rows=[(45,27,37),(46,27,37),(47,28,36),(48,27,37),(49,26,38),(50,25,39)]
    for y,a,b in rows:
        if y>=48: a-=flare; b+=flare
        s=sway if y>=49 else 0
        def sh(x,x0,x1):
            t=(x-x0)/(x1-x0)
            return F if t<0.12 else Q if t<0.2 and y<47 else G if t<0.48 else F if t<0.56 else G if t<0.72 else M if t<0.9 else Lc
        span(T,y,a+s,b+s,sh)
    for x in range(29,36): T[(x,47)]=AMB if x in(29,35) else GOLD     # belt
    for x in (28,36): T[(x,47)]=Lc
    # curved hem: sides higher than the middle gives a rounded cone
    a,b=25-flare+sway,39+flare+sway
    for x in range(a+2,b-1): T[(x,51 if a+3<x<b-3 else 50)]=AMB if x>32+sway else GOLD
    for x in (a+4,b-4): T[(x,49)]=Lc; T[(x,50)]=M
    return outline(T)
TORSO=[torso_front,torso_side,torso_back]

def feet(v,pose):
    """pose: ((dx,dy) left, (dx,dy) right)"""
    body,_=BASE[v]
    raw={p:c for p,c in body.items() if p[1]>=51} if v!=2 else {}
    if v==2:
        for x0 in (28,34):
            raw.update({(x,y):K for x in range(x0,x0+3) for y in (52,53)})
    out=[]
    for i,(dx,dy) in enumerate(pose):
        part={(x+dx,y+dy):c for (x,y),c in raw.items() if (x<32)==(i==0)}
        # leg stub so a raised or spread foot never detaches
        if v==2: part=outline(part) if False else part
        xs=[x for x,y in part]
        if xs:
            top=min(y for x,y in part)
            for yy in range(50,top):
                for xx in range(min(xs)+1,max(xs)): part[(xx,yy)]=K
        out.append(part)
    return {**out[0],**out[1]}

def head(v,dx,dy,tip,flick,closed=False):
    body,flame=BASE[v]; H={}
    for (x,y),c in body.items():
        if y<=HEADCUT[v]:
            ex = tip if y<=29 else 0
            H[(x+dx+ex,y+dy)]=c
    if tip:   # close the 1px seam left by the bent tip
        for y in (29,30):
            xs=sorted(x for x,yy in H if yy==y+dy)
            for a,b in zip(xs,xs[1:]):
                if b-a==2: H[(a+1,y+dy)]=H[(a,y+dy)]
    if v==2:  # light the cone from the left, shade the right
        for y in range(27,35):
            xs=[x for x in range(64) if H.get((x,y+dy)) in (F,G)]
            if len(xs)>6:
                H[(xs[1],y+dy)]=Q
                for x in xs[-3:]: H[(x,y+dy)]=G
                H[(xs[-1],y+dy)]=M
    if closed and v<2:
        for (x,y),c in list(H.items()):
            if c==K and 39+dy<=y<=40+dy and H.get((x,y-1)) not in (None,K) and 28<x-dx<39:
                if y==39+dy: H[(x,y)]=SKIN
    # hat flame, 3 flicker shapes
    fl={}
    for (x,y),c in flame.items():
        px,py=x+dx+tip,y+dy
        if flick==1 and y<=25: py-=1
        if flick==2 and y<=25: px+=1 if v==0 else -1
        fl[(px,py)]=c if flick!=1 else {RED:ORA,ORA:YEL,YEL:YEL}[c]
    if flick==1:
        low=[p for p in fl if p[1]<=26+dy]
        for x,y in low: fl.setdefault((x,y+1),ORA)
    for p,c in fl.items():
        if H.get(p) in (None,K): H[p]=c
    return H

def particles(img_mask,v,phase,count,drift=0,cx=32,cy=42,rx=15,ry=12,rise=9,fade=1.0):
    """looping embers: each rises along its own lane; phase in [0,1)"""
    P={}; used=set(); rnd=random.Random(11+v)
    placed=0; i=0
    while placed<count and i<count*4:
        side=1 if i%2 else -1
        k=(i//2)
        bx=cx+side*(rx-3+(k*5)%6); by=cy+ry-((k*7+(i%2)*3)%(2*ry))
        if i%7==6: bx=cx+side*(2+k%4); by=cy-ry-3-(k%3)
        off=rnd.random(); i+=1
        a=(phase+off)%1.0
        x=round(bx+math.sin(a*6.283+i)*1.2-drift*a*5); y=round(by+rise/2-rise*a)
        if a<0.25: col,shape=YEL,[(0,0),(1,0),(0,1),(1,1)]
        elif a<0.5: col,shape=ORA,[(0,0),(1,0),(-1,0),(0,1),(0,-1)] if i%3==0 else [(0,0),(1,0),(0,1),(1,1)]
        elif a<0.75: col,shape=ORA,[(0,0),(0,1)]
        else: col,shape=RED,[(0,0)]
        if fade<1 and rnd.random()>fade: continue
        for push in range(0,7):
            pts=[(x+side*push+dx,y+dy) for dx,dy in shape]
            if all(2<=px<62 and 2<=py<62 and all((px+ax,py+ay) not in img_mask and (px+ax,py+ay) not in used for ax in(-1,0,1) for ay in(-1,0,1)) for px,py in pts):
                for p in pts: P[p]=col; used.add(p)
                if col==ORA and len(shape)==5: P[pts[0]]=YEL
                placed+=1; break
    return P,placed


def back_view(s):
    """back view built as stacked rounded volumes: bell cape, round hair, dished brim"""
    flare=s.get('flare',0); sway=s.get('sway',0); mode=s.get('arms','hold')
    body,_=BASE[2]
    cape={}
    prof={45:(27,37),46:(26,38),47:(26,38),48:(25,39),49:(24,40),50:(24,40),51:(27,37)}
    for y,(a,b) in prof.items():
        if y>=48: a-=flare; b+=flare
        d=sway if y>=49 else 0
        for x in range(a+d,b+d+1):
            t=(x-a-d)/(b-a)
            c=G if t<0.1 else F if t<0.3 else Q if t<0.36 and 46<y<50 else F if t<0.46 else G if t<0.66 else M if t<0.86 else Lc
            if y==45: c=M if t<0.6 else Lc          # shadow cast by the hair
            cape[(x,y)]=c
    for x in range(24-flare+sway,41+flare+sway):    # hem follows a U curve: low in the middle
        u=abs(x-32-sway)/(8+flare)
        y=51 if u<0.45 else 50 if u<0.85 else 49
        if (x,y) in cape: cape[(x,y)]=GOLD if x<34+sway else AMB
        if (x,y+1) in cape: cape[(x,y+1)]=Lc
    for x,y in ((29,48),(29,49),(28,50),(35,48),(35,49),(36,50)):   # folds
        cape[(x+sway*(y>=49),y)]=Lc
    for x in range(28,37): cape[(x,47 if 29<x<35 else 46)]=AMB      # curved belt
    cape=outline(cape)
    hair={}
    H1=(255,241,222); H2=(232,212,196); H3=(176,136,120); H4=(138,74,74)
    for y,(a,b) in {39:(24,40),40:(23,41),41:(23,41),42:(24,40),43:(25,39),44:(27,37),45:(30,34)}.items():
        for x in range(a,b+1):
            t=(x-a)/(b-a)
            hair[(x,y)]=H2 if t<0.2 else H1 if t<0.4 else H2 if t<0.68 else H3
            if y>=44: hair[(x,y)]=H3 if t<0.7 else H4
    for x,y in ((27,42),(27,43),(28,44),(32,43),(32,44),(32,45),(37,42),(37,43),(36,44)):  # locks
        hair[(x,y)]=H4 if x>32 else H3
    hair=outline(hair)
    hat={}
    for (x,y),c in body.items():
        if y<=39:
            u=min(abs(x-32)/14,1)
            dip=round(1.4*(1-u*u)) if y>=34 else 0
            if y>=34:
                hat[(x,y+dip)]=c
                if y==34:
                    for k in range(dip): hat[(x,y+k)]=c
            else: hat[(x,y)]=c
    for p in [p for p,c in hat.items() if c==K and p[1]>=30]:   # drop stray outline spurs
        if not any(hat.get((p[0]+dx,p[1]+dy)) not in (None,K) for dx in (-1,0,1) for dy in (-1,0,1)): del hat[p]
    for y in range(27,35):                          # light cone from the upper left
        xs=[x for x in range(64) if hat.get((x,y)) in (F,G)]
        if len(xs)>6:
            hat[(xs[1],y)]=Q
            for x in xs[-4:]: hat[(x,y)]=G
            for x in xs[-2:]: hat[(x,y)]=M
    return cape,hair,hat

GRIP=[(25,45),(39,45),(39,45)]
def frame(v,s):
    b=s.get('bob')
    if b is not None: s=dict(s,hy=0,ty=0,tip=0)
    hx,hy=s.get('hx',0),s.get('hy',0); ty=s.get('ty',0); lift=s.get('lift',0)
    flare=s.get('flare',0); sway=s.get('sway',0); lean=s.get('lean',0)
    if v!=1: lean_x,lean_y=0,abs(lean)//2
    else: lean_x,lean_y=lean,0
    img={}
    T=TORSO[v](flare,sway)
    T={(x+(lean_x//2),y+ty):c for (x,y),c in T.items() if y+ty<=52}
    ft=feet(v,s.get('feet',((0,0),(0,0))))
    H=head(v,hx+lean_x,hy+lean_y,s.get('tip',0),s.get('flick',0),s.get('closed',False))
    mode=s.get('arms','hold'); sw=s.get('swing',0); ay=ty
    ax=lean_x//2
    sh={0:((29,46),(35,46)),1:((29,46),(34,46)),2:((28,46),(36,46))}[v]
    L,R=[(x+ax,y+ay) for x,y in sh]
    g=GRIP[v]
    behind=[];front=[]
    if mode=='hold':
        if v==0: front=[arm(L,g), arm(R,(38+ax,47+ay+sw))]
        if v==1: behind=[arm(L,(26+ax-sw,48+ay))]; front=[arm(R,g)]
        if v==2: front=[arm(L,(25,47+ay+sw)), arm(R,g)]
    elif mode=='push':
        e=s.get('ext',0)
        if v==0: front=[arm(L,(28-e,48+ay)),arm(R,(36+e,48+ay))]
        if v==1: behind=[arm(L,(39+e,47+ay))]; front=[arm(R,(40+e,46+ay))]
        if v==2: behind=[arm(L,(25,44+ay-e)),arm(R,(39,44+ay-e))]
    elif mode=='carry':
        if v==0: front=[arm(L,(22,40+hy)),arm(R,(42,40+hy))]
        if v==1: behind=[arm(L,(23+lean_x,40+hy))]; front=[arm(R,(42,40+hy))]
        if v==2: front=[arm(L,(22,42+hy)),arm(R,(42,42+hy))]
    elif mode=='limp':
        front=[arm(L,(L[0]-3,49)),arm(R,(R[0]+3,49))]
    if v==2:
        cape,hair,hat=back_view(s)
        _,flame=BASE[2]
        fl={(x,y-(s.get('flick',0)==1 and y<=25)):c for (x,y),c in flame.items()}
        for p,c in fl.items():
            if hat.get(p) in (None,K): hat[p]=c
        mv=lambda d,dx,dy:{(x+dx,y+dy):c for (x,y),c in d.items()}
        upper={}
        for l in front+behind: upper.update(l)
        upper.update(mv(cape,0,ty))
        upper.update(mv(hair,hx,hy+lean_y)); upper.update(mv(hat,hx+s.get('tip',0)//2,hy+lean_y))
        img.update(ft); img.update({p:c for p,c in upper.items() if p[1]<=53-(0 if b else 1)})
    else:
        for layer in behind+[ft,T]: img.update(layer)
        img.update(H)
        for l in front: img.update(l)
    if mode=='carry' and v!=2:
        for l in front: img.update(l)
    if b:
        # shift everything above the boots together, so nothing can bob out of step
        boots={p:c for p,c in ft.items() if p[1]>=52}
        upper={(x,y+b):c for (x,y),c in img.items() if (x,y) not in boots}
        img=dict(boots); img.update({p:c for p,c in upper.items() if p[1]<=53 and not (p in boots and p[1]==53)})
    if mode=='hold': img.update({(GRIP[v][0],45):SKIN2,(GRIP[v][0],46):SKIN})
    if lift: img={(x,y-lift):c for (x,y),c in img.items()}
    return img

def dead(v,stage):
    if stage==0:
        return frame(v,dict(hy=3,ty=2,flare=1,arms='limp',closed=True,hx=-1))
    if stage==1:
        return frame(v,dict(hy=6,ty=3,flare=3,arms='limp',closed=True,hx=-2 if v==1 else 0,tip=1))
    img={}
    pool={}
    for y,w in zip(range(48,54),(6,9,11,12,12,11)):
        span(pool,y,32-w,32+w,lambda x,a,b: F if x<a+4 else G if x<32 else M if x<b-4 else Lc)
    img.update(outline(pool))
    body,_=BASE[v]
    hat={(x,y+12):c for (x,y),c in body.items() if y<=36}
    img.update({p:c for p,c in hat.items() if p[1]<=52})
    for x,y in list(img):
        if y==52 and (x,53) not in img: img[(x,53)]=K
    return img

def flash(img):
    m={K:K}
    return {p:(c if c==K else Q if sum(c)>520 else F if sum(c)>330 else G if sum(c)>200 else M) for p,c in img.items()}

STAND=((0,0),(0,0))
def walkfeet(v,f):
    if v==1: return [((3,0),(-3,0)),((1,-1),(-1,0)),((-1,0),(1,0)),((-1,0),(1,-1))][f] if f!=2 else ((-1,-0),(1,0))
    return [((0,0),(0,0)),((0,-2),(0,0)),((0,0),(0,0)),((0,0),(0,-2))][f]

def spec(r,v):
    pk=dict(count=14,rise=10,phase=0)
    s={}
    if r<4:
        f=r; low=f%2==0
        if v==1: ft=[((-2,0),(2,0)),((1,-2),(0,0)),((2,0),(-2,0)),((0,0),(-1,-2))][f]
        else: ft=walkfeet(v,f)
        s=dict(bob=1 if low else 0,feet=ft,swing=[0,-1,0,1][f],sway=[-1,0,1,0][f],tip=[0,-1,0,1][f],flick=[0,1,2,1][f],flare=0)
        pk.update(phase=f/4,drift=1 if v==1 else 0)
    elif r in (4,5,31,32,33,34):
        k=[4,31,32,5,33,34].index(r)
        s=dict(bob=[0,0,0,1,1,1][k],sway=[0,0,0,0,0,0][k],flick=[0,0,1,1,2,2][k],tip=[0,0,0,0,1,0][k])
        pk.update(phase=k/6,rise=9)
    elif r in (6,7,8):
        k=r-6
        s=dict(lean=[-2,-3,-1][k],hy=[1,2,1][k],closed=True,flare=[1,2,0][k],flick=k,feet=((-1,0),(1,0)),tip=[-1,-2,0][k])
        pk.update(phase=k/3,count=[16,18,14][k])
    elif r==9:
        s=dict(hy=3,ty=2,flare=2,feet=((-1,0),(1,0)),tip=1,flick=2); pk.update(phase=.1,cy=45)
    elif r==10:
        s=dict(hy=-2,ty=-1,lift=4,flare=0,feet=((1,1),(-1,1)),tip=-1,flick=1); pk.update(phase=.35,rise=14,cy=43)
    elif 11<=r<=14:
        k=r-11
        s=dict(lean=[-2,3,2,0][k],hy=[1,1,0,0][k],ty=[1,1,0,0][k],flare=[0,2,1,0][k],tip=[1,-2,-1,0][k],swing=[-1,1,0,0][k],
               feet=[((-1,0),(1,0)),((-2,0),(2,0)),((-2,0),(1,0)),STAND][k],flick=[0,1,2,1][k])
        pk.update(phase=k/4,count=[12,13,13,12][k])
    elif 15<=r<=19:
        k=r-15
        ft=[((-2,0),(1,0)),((-1,0),(1,-1)),((0,0),(0,0)),((1,0),(-2,0)),((0,-1),(-1,0))][k]
        s=dict(lean=2,bob=[0,1,0,0,1][k],feet=ft,arms='push',ext=[0,0,1,0,0][k],sway=[-1,0,0,1,0][k],flick=k%3)
        pk.update(phase=k/5,drift=1 if v==1 else 0)
    elif 20<=r<=23:
        f=r-20
        if v==1: ft=[((-2,0),(2,0)),((1,-2),(0,0)),((2,0),(-2,0)),((0,0),(-1,-2))][f]
        else: ft=walkfeet(v,f)
        s=dict(bob=1 if f%2==0 else 0,feet=ft,arms='carry',sway=[-1,0,1,0][f],flick=[0,1,2,1][f])
        pk.update(phase=f/4,count=13)
    elif 27<=r<=30:
        k=r-27
        s=dict(lift=5+[0,1,0,0][k],flare=[2,3,2,1][k],sway=[-1,0,1,0][k],feet=((1,0),(-1,-1)),tip=[0,-1,0,1][k],flick=[0,1,2,1][k],swing=-1)
        pk.update(phase=1-k/4,rise=12,cy=39)
    return s,pk

def render(r,v):
    if 24<=r<=26:
        img=dead(v,r-24); pk=dict(count=[10,7,5][r-24],phase=(r-24)*.3,rise=8,cy=[43,44,46][r-24],ry=[10,9,6][r-24])
        s={}
    else:
        s,pk=spec(r,v); img=frame(v,s)
    if r==7: img=flash(img)
    img={p:c for p,c in img.items() if 2<=p[0]<62 and 2<=p[1]<=53}
    count=pk.pop('count'); ph=pk.pop('phase')
    P,n=particles(set(img),v,ph,count,**pk)
    img.update(P)
    # attack: fire burst thrown from the casting hand
    if 12<=r<=14:
        k=r-12
        if v==0: ox,oy,dx,dy=22,48,-1,1
        if v==1: ox,oy,dx,dy=44,45,1,0
        if v==2: ox,oy,dx,dy=43,38,1,-1
        rnd=random.Random(r*5+v)
        for i in range([22,18,9][k]):
            d=rnd.randint(0,[7,10,12][k]); w=rnd.randint(-4-k,4+k)
            x=ox+dx*d+(w if dx==0 else 0)+(w//2 if dx and dy else 0); y=oy+dy*d+(w if dy==0 or dx else 0)
            col=YEL if d<3 and k<2 else ORA if d<8 else RED
            for a,b in ((0,0),(1,0),(0,1),(1,1))[:4 if i%2==0 and k<2 else 1]:
                if 2<=x+a<62 and 2<=y+b<62 and (x+a,y+b) not in img: img[(x+a,y+b)]=col
    return img,n

ROWS=35
sheet=Image.new('RGB',(256,64*ROWS),MAG); counts={}
for r in range(ROWS):
    for v in range(3):
        img,n=render(r,v); counts[(r,v)]=n
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save(OUT_DIR+'/b4_base.png')
# preview
def cell(r,v):
    c=sheet.crop((v*64,r*64,v*64+64,r*64+64)).convert('RGBA')
    bg=Image.new('RGBA',(64,64),(60,62,74,255))
    c.putdata([(0,0,0,0) if p[:3]==MAG else p for p in c.getdata()]); bg.alpha_composite(c); return bg
groups=[('idle',[4,31,32,5,33,34],100),('walk',[0,1,2,3],150),('hurt',[6,7,8],150),('jump+air',[9,10,27,28,29,30],130),('attack',[11,12,13,14],110),('push',[15,16,17,18,19],140),('carry',[20,21,22,23],150),('dead',[24,25,26,26],220)]
con=Image.new('RGBA',(6*192,35*64),(0,0,0,255))
allrows=[r for g in groups for r in g[1][:6]]
cont=Image.new('RGBA',(64*3*6,64*8),(30,30,40,255))
for gi,(nm,rows,ms) in enumerate(groups):
    for i,r in enumerate(rows[:6]):
        for v in range(3): cont.paste(cell(r,v),(i*192+v*64,gi*64))
cont.resize((cont.width*2,cont.height*2),0).save(OUT_DIR+'/b4_prev.png')
frames=[]
for t in range(120):
    ms=t*50
    fr=Image.new('RGBA',(192*4,(64+10)*2),(30,30,40,255)); d=ImageDraw.Draw(fr)
    for gi,(nm,rows,step) in enumerate(groups):
        x=(gi%4)*192; y=(gi//4)*74; r=rows[(ms//step)%len(rows)]
        d.text((x+4,y),nm,fill=(255,255,255))
        for v in range(3): fr.paste(cell(r,v),(x+v*64,y+10))
    frames.append(fr.resize((fr.width*2,fr.height*2),0).convert('RGB'))
frames[0].save(OUT_DIR+'/b4_anims.gif',save_all=True,append_images=frames[1:],duration=50,loop=0)
print({'particles min/max':(min(counts.values()),max(counts.values()))})
for v,g in enumerate(GRIP):
    bad=[r for r in list(range(0,15))+list(range(27,31)) if sheet.getpixel((v*64+g[0],r*64+g[1])) not in (SKIN,SKIN2)]
    print("grip view",v,"not skin rows:",bad)
bad=[]
for r in range(35):
    for v in range(3):
        img,_=render(r,v)
        low=max(y for (x,y),c in img.items() if c==K)
        if r not in (10,27,28,29,30) and low!=53: bad.append((r,v,low))
print("sole not 53:",bad)
