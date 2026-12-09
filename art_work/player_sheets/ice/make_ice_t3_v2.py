import sys, os, random, math
from PIL import Image, ImageDraw
HOME=os.path.expanduser('~'); ART=HOME+'/mnt/ProjectVNG/art_work/'; PS=ART+'player_sheets/'
OUT=PS+'ice/t3_v2/'; os.makedirs(OUT,exist_ok=True)
sys.argv=['x',ART+'player_ice_preview/tier3_glacier_v2_magenta.png','ice3']
exec(open(PS+'make_ref_v4_base.py').read().split('ROWS=35')[0])        # arm, outline, feet, spec, BASE (largest part of the t3 ref)
NOFIN=bool(os.environ.get('NOFIN'))                      # test build without the 3 back ice spires (for validate_back and hat-top checks)
if os.environ.get('NOSPIKE'):                      # test build: remove the hat-tip crystal so validate_back measures the hat/body only
    BASE=[({p:c for p,c in b.items() if p[1]>=24},f) for b,f in BASE]; OUT=os.environ['NOSPIKE']; os.makedirs(OUT,exist_ok=True)
# ---- ice tier-3 palette: ONLY colours that exist in the ref ----
F=(122,192,255); G=(63,134,216); M=(27,63,134); Lc=(27,47,90); Q=(200,244,255)
GOLD=(230,244,255); AMB=(168,200,232); SKIN=(245,216,172); SKIN2=(252,226,185)
YEL=(240,248,255); ORA=(141,234,255); RED=(74,168,255)
WHITE=(255,255,255); CY=(141,234,255)
H1=(240,248,255); H2=(230,244,255); H3=(168,200,232); H4=(143,192,232); HS=(90,136,192)
# ---- helpers from the tier-2 v2 ice builder (particles, flash, spike, shard, cracks, snow, death) ----
src2=open(PS+'ice/make_ice_t2_v2.py').read()
exec(src2[src2.index("def particles("):src2.index("def render(r,v):")])
LAD=[(27,47,90),(27,63,134),(63,134,216),(74,168,255),(141,234,255),(200,244,255),(230,244,255),(255,255,255)]
N=(230,244,255)

# ---- 3 ice spires behind the back: middle straight up, the two side ones tilted 30 deg outward (side view: 15 deg, depth foreshortening) ----
# (base x, base y, angle from vertical in deg, length)   middle LAST so it is drawn on top of the side ones
SPIRES={0:[(27,47,-30,29),(37,47,30,29),(32,47,0,30)],
        1:[(24,47,-15,28),(30,47,15,28),(27,47,0,29)],
        2:[(27,46,-30,29),(37,46,30,29),(32,46,0,30)]}
def spire(x0,y0,ang,L,wob):
    th=math.radians(ang); tx=x0+L*math.sin(th)+wob; ty=y0-L*math.cos(th)
    L2=math.hypot(tx-x0,ty-y0); dx,dy=(tx-x0)/L2,(ty-y0)/L2; nx,ny=-dy,dx
    P={}
    for y in range(int(ty)-2,int(y0)+3):
        for x in range(int(min(x0,tx))-6,int(max(x0,tx))+7):
            rx,ry=x-x0,y-y0; t=(rx*dx+ry*dy)/L2; s_=rx*nx+ry*ny
            if t<0 or t>1: continue
            w=2.6 if t<0.55 else 2.6*(1-t)/0.45
            if abs(s_)>w+0.3: continue
            u=s_/max(w,0.7)
            c=Q if u<-0.55 else F if u<-0.05 else G if u<0.5 else M
            if 0.15<t<0.62 and -0.5<u<-0.22: c=WHITE                 # facet glint
            P[(x,y)]=c
    return outline(P)
def spires_layer(v,wob):
    L={}
    for i,(x0,y0,ang,ln) in enumerate(SPIRES[v]):
        w=0 if i==2 else (-wob if i==0 else wob)                  # the pair breathes open/closed by wob px, the middle one stays
        L.update(spire(x0,y0,ang,ln,w))
    return L
WOB={}
for f,w in enumerate([0,1,0,-1]): WOB[f]=w
for r,w in zip([4,31,32,5,33,34],[0,1,1,0,-1,-1]): WOB[r]=w
for r,w in zip([6,7,8],[-1,-2,-1]): WOB[r]=w
WOB[9]=-1; WOB[10]=2
for r,w in zip([11,12,13,14],[0,1,2,1]): WOB[r]=w
for r,w in zip([15,16,17,18,19],[0,1,1,0,-1]): WOB[r]=w
for r,w in zip([20,21,22,23],[0,1,0,-1]): WOB[r]=w
for r,w in zip([27,28,29,30],[1,2,2,1]): WOB[r]=w

def body_front(flare,sway):
    base,_=BASE[0]; T={p:c for p,c in base.items() if 45<=p[1]<=51 and 27<=p[0]<=37}
    for y,(a,b) in zip(range(45,53),((27,37),(26,38),(24,40),(23,41),(23,41),(22,42),(22,42),(23,41))):
        if y>=49: a-=flare; b+=flare
        s=sway if y>=50 else 0
        for x in list(range(a+s,29))+list(range(36,b+1+s)):
            edge=min(x-a-s,b+s-x)
            c=Q if edge==0 and y<49 else F if edge<=1 else G if edge<=3 else M
            if x in (27,37) and y<50: c=Lc
            if 45<=y<=49 and (abs(x-26)<=1 or abs(x-38)<=1): c=H2 if x in(25,39) else H3 if y<48 else H4
            T.setdefault((x,y),c)
    return outline(T)
def body_side(flare,sway):
    base,_=BASE[1]; T={p:c for p,c in base.items() if 45<=p[1]<=51 and 29<=p[0]<=37}
    for y,a,c in zip(range(45,53),(27,25,23,21,20,19,18,19),(F,F,G,G,G,M,M,Lc)):
        a-=flare if y>=48 else 0; s=-sway if y>=49 else 0
        for x in range(a+s,30):
            e=x-a-s
            T[(x,y)]=Q if e==0 else F if e<=2 else c
    for y,(a,b) in zip(range(45,51),((25,29),(23,28),(22,26),(21,25),(20,23),(20,21))):
        s=-sway if y>=49 else 0
        for x in range(a+s,b+1+s): T[(x,y)]=H2 if x<a+s+2 else H3 if x<b+s else H4
    return outline(T)
def back3(s):
    """tier-3 back: thin curled brim (t2 v2 recipe) under the tall hat-tip crystal, long white hair, tall cape"""
    flare=s.get('flare',0)+(2 if s.get('lift') else 0); sway=s.get('sway',0); body,_=BASE[2]
    cone={p:c for p,c in body.items() if p[1]<=30}          # keeps the crystal spike and the hat dome from the ref
    brim={}
    for y,(x0,x1) in {31:(24,37),32:(21,40),33:(19,42),34:(19,42),35:(21,40),36:(24,37)}.items():
        for x in range(x0,x1+1):
            t=(x-x0)/(x1-x0)
            if y==31: c=Q if t<.18 else F if t<.6 else G
            elif y==32: c=Q if t<.10 else F if t<.55 else G if t<.8 else M
            elif y==33: c=F if t<.2 else G if t<.6 else M
            elif y==34: c=G if t<.3 else M if t<.75 else Lc
            elif y==35: c=M if t<.6 else Lc
            else: c=Lc
            brim[(x,y)]=c
    for (x,y,c) in ((19,32,F),(19,31,Q),(20,31,F),(19,30,Q),(18,30,F),(42,32,G),(42,31,F),(41,31,G),(42,30,F),(43,30,G)): brim[(x,y)]=c   # curled ice tips
    hat=outline(brim)
    for p_,c in cone.items(): hat[p_]=c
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
    cape={}
    for y,(a_,b_) in zip(range(42,53),((24,39),(22,41),(22,41),(21,42),(22,41),(22,41),(21,42),(21,42),(21,43),(21,43),(24,40))):
        if y>=48: a_-=flare; b_+=flare
        d=sway if y>=49 else 0
        for x in range(a_+d,b_+d+1):
            t=(x-a_-d)/(b_-a_)
            cape[(x,y)]=F if t<0.30 else G if t<0.48 else M if t<0.76 else Lc     # lit from the left, as t2
            if y<=43: cape[(x,y)]=M if t<0.6 else Lc                              # shadow under the hair
    for x in range(21-flare+sway,44+flare+sway):
        u=abs(x-32-sway)/(11+flare); y=52 if u<0.4 else 51 if u<0.8 else 50
        if (x,y) in cape: cape[(x,y)]=GOLD if x<34 else AMB
    for x,y in ((27,49),(27,50),(26,51),(37,49),(37,50),(38,51)): cape[(x+sway,y)]=Lc
    for y in range(45,50):
        a_=min(x for x,yy in cape if yy==y)
        cape[(a_,y)]=Q                                                              # rim light on the lit edge
    cape=outline(cape)
    def lock(x0,y0,y1,w,d):
        L={}; dark=x0>=34; mid=(w==5)
        for y in range(y0,y1+1):
            ww=w if y<y1-1 else max(1,w-2)
            off=(w-ww)//2+(d if y>y1-3 else 0)
            for i in range(ww):
                if dark: L[(x0+off+i,y)]=H4 if i==1 and y<y1-1 else HS
                elif mid: L[(x0+off+i,y)]=H1 if i==0 and y<y1-1 else H2 if i==1 else HS
                else: L[(x0+off+i,y)]=H1 if i==1 and y<y1-1 else H2 if i<ww-1 else H3
        return {p_:(H4 if c==K else c) for p_,c in outline(L).items()}
    crown={}
    for y,(a_,b_) in {37:(24,39),38:(23,40),39:(23,40),40:(23,40),41:(24,39),42:(25,38)}.items():
        for x in range(a_,b_+1):
            t=(x-a_)/(b_-a_)
            crown[(x,y)]=(M if t>.55 else G) if y<=38 else H2 if t<.2 else H1 if t<.38 else H3 if t<.6 else H4
    hair=outline(crown)
    for x0,y1,w,d in ((24,48,4,-1),(37,48,4,1),(30,50,5,0)):
        hair.update(lock(x0+(sway if w==5 else 0),42,y1,w,d))
    return cape,hair,hat

def head3(v,dx,dy,tip,closed):
    base,_=BASE[v]
    H={(x+dx+(tip if y<=29 else 0),y+dy):c for (x,y),c in base.items() if y<=44}
    if tip:
        for y in (29,30):
            xs=sorted(x for x,yy in H if yy==y+dy)
            for a,b in zip(xs,xs[1:]):
                if b-a==2: H[(a+1,y+dy)]=H[(a,y+dy)]
    if closed and v<2:   # eyes shut: the top row of each dark eye becomes skin, a lash line stays
        for (x,y),c in list(H.items()):
            if c==K and y==39+dy and 28<=x-dx<=38 and H.get((x,y-1)) not in (None,K) and H.get((x,y+1)) not in (None,K): H[(x,y)]=SKIN
    return H

def frostjet(img,x,lift):
    """thrust of frost under a hovering foot: wide at the sole, narrowing to a point on the ground"""
    for k in range(lift+1):
        half=max(0,2-(k*3)//(lift+1)); y=53-lift+k
        for dx in range(-half,half+1):
            if (x+dx,y) not in img: img[(x+dx,y)]=WHITE if (k==0 and dx==0) else N if k<=1 and abs(dx)<2 else CY if k<lift else RED

def frame3(v,s,k=0):
    b=s.get('bob')
    if b is not None: s=dict(s,hy=0,ty=0,tip=0)
    hx,hy,ty=s.get('hx',0),s.get('hy',0),s.get('ty',0); lift=s.get('lift',0)
    flare,sway,lean=s.get('flare',0),s.get('sway',0),s.get('lean',0)
    lx,ly=(lean,0) if v==1 else (0,abs(lean)//2)
    mode=s.get('arms','hold'); sw=s.get('swing',0); ax=lx//2
    ft=feet(v,s.get('feet',((0,0),(0,0))))
    sh=((29,46),(35,46)) if v==0 else ((29,46),(34,46)) if v==1 else ((27,46),(37,46))
    L,R=[(x+ax,y+ty) for x,y in sh]; g=GRIP[v]; front=[]; behind=[]
    if mode=='hold':
        if v==0: front=[arm(L,g),arm(R,(38+ax,47+ty+sw))]
        if v==1: behind=[arm(L,(26+ax-sw,48+ty))]; front=[arm(R,g)]
        if v==2: front=[arm(L,(24,47+ty+sw)),arm(R,g)]
    elif mode=='push':
        e=s.get('ext',0)
        if v==0: front=[arm(L,(28-e,48+ty)),arm(R,(36+e,48+ty))]
        if v==1: behind=[arm(L,(39+e,47+ty))]; front=[arm(R,(40+e,46+ty))]
        if v==2: behind=[arm(L,(23,44+ty-e)),arm(R,(41,44+ty-e))]
    elif mode=='carry':
        if v==0: front=[arm(L,(21,40+hy)),arm(R,(43,40+hy))]
        if v==1: behind=[arm(L,(22+lx,40+hy))]; front=[arm(R,(43,40+hy))]
        if v==2: front=[arm(L,(21,42+hy)),arm(R,(43,42+hy))]
    elif mode=='limp': front=[arm(L,(L[0]-3,49)),arm(R,(R[0]+3,49))]
    FIN={} if NOFIN else spires_layer(v,s.get('wob',0))
    img={}
    if v==2:
        cape,hair,hat=back3(s)
        mv=lambda d,i,j:{(x+i,y+j):c for (x,y),c in d.items()}
        img.update(ft)
        for l in behind+front: img.update(l)
        for layer in (mv(cape,0,ty),mv(FIN,0,ty),mv(hair,hx,hy+ly),mv(hat,hx,hy+ly)): img.update({p:c for p,c in layer.items() if p[1]<=53})
    else:
        T=(body_front if v==0 else body_side)(flare,sway)
        T={(x+ax,y+ty):c for (x,y),c in T.items() if y+ty<=53}
        for layer in [{(x+ax,y+ty):c for (x,y),c in FIN.items()}]+behind+[ft,T,head3(v,hx+lx,hy+ly,s.get('tip',0),s.get('closed',False))]+front: img.update(layer)
        locks={}
        if v==0:
            for side in (-1,1):
                for y,off,w in ((44,8,3),(45,8,3),(46,9,3),(47,9,3),(48,9,2),(49,8,2),(50,8,1)):
                    for i in range(w):
                        x=32+side*(off-i)+(sway if y>=48 else 0)
                        locks[(x,y+ty)]=H2 if i==1 else H1 if i==0 and side<0 else H3 if y<49 else H4
        else:
            for y,x0,w in ((43,26,4),(44,25,4),(45,24,4),(46,23,4),(47,22,4),(48,21,4),(49,20,3),(50,19,2),(51,19,1)):
                for i in range(w):
                    locks[(x0+i+ax-(sway if y>=49 else 0),y+ty)]=H2 if i==0 else H1 if i==1 else H3 if y<49 else H4
        img.update({p:(H4 if c==K else c) for p,c in outline(locks).items()})
    if b:
        boots={p:c for p,c in ft.items() if p[1]>=52}
        up={(x,y+b):c for (x,y),c in img.items() if (x,y) not in boots or c not in (K,)}
        img=dict(boots); img.update({p:c for p,c in up.items() if p[1]<=53})
    if mode=='hold': img.update({(g[0],45):SKIN2,(g[0],46):SKIN})
    if lift:
        img={(x,y-lift):c for (x,y),c in img.items()}
        frostjet(img,{0:32,1:28,2:32}[v],lift)
    return img
def frame(v,s): return frame3(v,s,0)       # the t2 death helpers call frame()

def clean(d): return {p:c for p,c in d.items() if 2<=p[0]<62 and 2<=p[1]<=53}

# ---- particles: snow flakes that stay where they are born (only their size/colour changes, grow-then-shrink) + a ring of crystals that passes in front of / behind the body ----
SNOW_POS={}
def snowpos(v):
    """fixed master list of flake positions (same for every row of a view), away from the standing pose"""
    if v in SNOW_POS: return SNOW_POS[v]
    st=clean(frame3(v,{})); ex=set((x+a_,y+b_) for x,y in st for a_ in range(-3,4) for b_ in range(-3,4))
    rnd=random.Random(77+v); out=[]
    for _ in range(6000):
        x=rnd.randint(5,58); y=rnd.randint(5,50)
        if (x,y) in ex or any(max(abs(x-a_),abs(y-b_))<5 for a_,b_ in out): continue
        out.append((x,y))
        if len(out)>=34: break
    SNOW_POS[v]=out; return out
CROSS={(0,0):WHITE,(1,0):CY,(-1,0):CY,(0,1):CY,(0,-1):CY}
ASTER=dict(CROSS)
for a_,b_ in ((2,0),(-2,0),(0,2),(0,-2)): ASTER[(a_,b_)]=WHITE
for a_,b_ in ((1,1),(-1,1),(1,-1),(-1,-1)): ASTER[(a_,b_)]=RED
DOT={(0,0):WHITE}
def flake_px(i,tri):
    """4 kinds, nested shapes so a twinkle only adds/removes outer pixels: big twinkle (cross<->asterisk), small twinkle (dot<->cross), static cross, static dot"""
    k=i%4; hi=tri>0.62
    if k==0: return ASTER if hi else CROSS
    if k==1: return CROSS if hi else DOT
    if k==2: return CROSS
    return {(0,0):CY if i%8==3 else RED}
def snow4(img,v,phase,count):
    P={}; vis=0
    for i,(x,y) in enumerate(snowpos(v)[:count]):
        a_=(phase+(i*0.381966)%1.0)%1.0; tri=1-abs(2*a_-1)
        shown=0
        for (dx,dy),c in flake_px(i,tri).items():
            q=(x+dx,y+dy)
            if 2<=q[0]<62 and 2<=q[1]<=51 and q not in img: P[q]=c; shown+=1
        vis+=shown>0
    return P,vis
CRY_BIG=[(0,-2,WHITE),(-1,-1,CY),(0,-1,WHITE),(1,-1,RED),(-1,0,CY),(0,0,WHITE),(1,0,RED),(-1,1,CY),(0,1,WHITE),(1,1,RED),(0,2,CY)]
CRY_MID=[(0,-1,WHITE),(-1,0,CY),(0,0,WHITE),(1,0,RED),(0,1,CY)]
CRY_FAR=[(0,0,WHITE),(0,1,CY)]
def ring(img,v,phase,n=8,cx=32,cy=40,rx=22,ry=8):
    """n identical crystals; one loop turns the ring by exactly one step (closes). Depth cue: the near (lower) side is a big diamond and passes in front of the body, the side is medium, the far side is small and goes behind the body."""
    P={}; vis=0
    for i in range(n):
        th=2*math.pi*i/n+(2*math.pi/n)*phase+(0.35 if v==2 else 0)
        x=round(cx+rx*math.cos(th)); y=round(cy+ry*math.sin(th)); sn=math.sin(th)
        shape=CRY_BIG if sn>0.45 else CRY_FAR if sn<-0.45 else CRY_MID
        shown=0
        for a_,b_,c in shape:
            q=(x+a_,y+b_)
            if not(2<=q[0]<62 and 2<=q[1]<=52): continue
            if sn<=0 and q in img: continue
            P[q]=c; shown+=1
        vis+=shown>=2
    return P,vis

# ---- slash: thicker and closer than t2 v3 ----
GR={0:(25,45),1:(39,45),2:(39,45)}
SPEC={12:(-82,58,15,7.0),13:(-66,40,14,4.5)}
def slash(img,r,v):
    px,py=GR[v]; sgn=-1 if v==0 else 1
    rnd=random.Random(r*31+v)
    def put(x,y,c):
        if 2<=x<62 and 2<=y<=51 and (x,y) not in img: img[(x,y)]=c
    if r==11:
        for i,(dx,dy) in enumerate(((5,-3),(8,1),(6,5),(10,-5),(9,7),(12,2),(4,-7))):
            x=px+sgn*dx; y=py+dy
            for a,b in ([(0,0),(1,0),(-1,0),(0,1),(0,-1)] if i%3==0 else [(0,0)]): put(x+a,y+b,WHITE if (a,b)==(0,0) else CY)
        return
    if r==14:
        for i in range(8):
            x=px+sgn*rnd.randint(8,18); y=py+rnd.randint(-14,10); put(x,y,rnd.choice((WHITE,CY,RED)))
        return
    a0,a1,Rd,T=SPEC[r]
    cx=px-sgn*2; cy=py+2; pts={}
    for ang in range(a0,a1+1):
        t=(ang-a0)/(a1-a0); th=max(T*math.sin(math.pi*t)**0.8,0.0)
        rad=Rd+(2 if r==12 else 0)*math.sin(math.pi*t)
        for k in range(int(th*2)+1):
            rr=rad-k*0.5
            x=round(cx+sgn*rr*math.cos(math.radians(ang))); y=round(cy+rr*math.sin(math.radians(ang)))
            depth=k*0.5/max(th,0.5); pts[(x,y)]=min(pts.get((x,y),9),depth)
    for (x,y),d in pts.items():
        if d<0.2 and (x*7+y*3+r)%5==0: continue
        put(x,y,WHITE if 0.45<d<0.95 else N if d>=0.95 else CY if d>0.2 else RED)
    for i in range(9 if r==12 else 5):
        ang=rnd.randint(a1-10,a1+16); rad=Rd+rnd.randint(2,6)
        x=round(cx+sgn*rad*math.cos(math.radians(ang))); y=round(cy+rad*math.sin(math.radians(ang)))
        for a,b in ([(0,0),(1,0),(0,1),(1,1)] if i%3==0 else [(0,0)]): put(x+a,y+b,rnd.choice((WHITE,CY)))

PALL={}
def living(r,v):
    s,pk=spec(r,v); s=dict(s,wob=WOB.get(r,0)); img=frame3(v,s)
    if r==7: img=flash(img)
    img=clean(img)
    count=pk.pop('count'); ph=pk.pop('phase'); total=round((count+1)*1.5)
    Pn,n=snow4(img,v,ph,max(4,total-8))
    Pr,m=ring(img,v,ph,cy=40-s.get('lift',0))
    P=dict(Pn); P.update(Pr); img.update(P)
    if 11<=r<=14: slash(img,r,v)
    PALL[(r,v)]=P
    return img,n+m

# ---- death: t2 sequence, tier-3 body; the hat-tip crystal snaps off and falls last ----
def hatimg(v,bottom,spike=True):
    base,_=BASE[v]; cut=[36,36,40][v]
    hat={p:c for p,c in base.items() if p[1]<=cut or (v==1 and p[1]<=38 and p[0]<=22)}
    if not spike: hat={p:c for p,c in hat.items() if p[1]>=24}
    low=max(y for x,y in hat); return {(x,y+bottom-low):c for (x,y),c in hat.items()}
def spikelie(v,y0,dx):
    base,_=BASE[v]; sp={p:c for p,c in base.items() if p[1]<=23}
    if not sp: return {}
    xs=[x for x,y in sp]; ys=[y for x,y in sp]; cx=(min(xs)+max(xs))//2; cy=(min(ys)+max(ys))//2
    rot={(round(dx+32+(y-cy)),round(y0+(x-cx))):c for (x,y),c in sp.items()}
    low=max(y for x,y in rot); return {(x,y+(52-low)):c for (x,y),c in rot.items() if True} if y0>=50 else rot
chunk=src2[src2.index("def death(v,st):"):src2.index("def render(r,v):")]
chunk=chunk.replace("rnd=random.Random(30+v)","rnd=random.Random(30+v); [shard(img,bx,by_,4,rnd.uniform(0,6.28),90+v+bx) for bx,by_ in ((14,24),(32,14),(50,24))]")
chunk=chunk.replace("img.update(hatimg(v,46)); rnd=random.Random(40+v)","img.update(hatimg(v,46)); rnd=random.Random(40+v); [shard(img,bx,by_,3.5,rnd.uniform(0,6.28),70+v+bx) for bx,by_ in ((16,36),(32,32),(48,36))]")
chunk=chunk.replace("img.update(hatimg(v,45)); rnd=random.Random(50+v)","img.update(hatimg(v,45,False)); img.update(spikelie(v,40,12)); rnd=random.Random(50+v)")
chunk=chunk.replace("img.update(hatimg(v,50)); rnd=random.Random(60+v)","img.update(hatimg(v,50,False)); img.update(spikelie(v,51,14)); rnd=random.Random(60+v)")
assert chunk.count("spikelie")==2 and chunk.count("90+v+bx")==1 and chunk.count("70+v+bx")==1
exec(chunk)

DEATH={24:0,25:1,26:2,35:3,36:4,37:5}
sheet=Image.new('RGB',(256,64*38),MAG); counts=[]; grip=[[],[],[]]
for r in range(38):
    for v in range(3):
        if r in DEATH: img=death(v,DEATH[r])
        else:
            img,n=living(r,v); counts.append(n)
            if r<15 or 27<=r<=30:
                if img.get((GRIP[v][0],45)) not in (SKIN,SKIN2): grip[v].append(r)
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save(OUT+'ice_t3_ref_sheet_v2.png')
def rgba(im):
    r=im.convert('RGBA'); r.putdata([(0,0,0,0) if p[:3]==MAG else p for p in r.getdata()]); return r
al=rgba(sheet); al.save(OUT+'ice_t3_ref_v2_sheet.png')
def cell(r,v):
    bg=Image.new('RGBA',(64,64),(70,62,56,255)); bg.alpha_composite(al.crop((v*64,r*64,v*64+64,r*64+64))); return bg
def strip(rows,name,z):
    c=Image.new('RGBA',(64*len(rows),192))
    for i,r in enumerate(rows):
        for v in range(3): c.paste(cell(r,v),(i*64,v*64))
    c.resize((c.width*z,c.height*z),0).save(name)
strip([4,0,12,20,27],OUT+'live_v2.png',5); strip([24,25,26,35,36,37],OUT+'death_v2.png',4)
allowed=set(c for _,c in ref.getcolors(999))
print("size",sheet.size,"colors not in ref",sorted(set(c for _,c in sheet.getcolors(999))-allowed))
print("particles",min(counts),max(counts),"grip fail",sorted(set(r for v in grip for r in v)))
def top(r,v): return min(y for y in range(24,40) for x in range(28,35) if sheet.getpixel((v*64+x,r*64+y))==K)
for v in range(3): print("hat top walk",[top(r,v) for r in (0,1,2,3)],"idle",[top(r,v) for r in (4,31,32,5,33,34)])

# ---- particle smoothness (the particle layer actually drawn): share of particle pixels that differ in the next frame ----
for name,rows in (('idle',[4,31,32,5,33,34]),('walk',[0,1,2,3]),('hover',[27,28,29,30])):
    out=[]
    for v in range(3):
        a=[]
        for i in range(len(rows)):
            A=PALL[(rows[i],v)]; B=PALL[(rows[(i+1)%len(rows)],v)]
            a.append(round(sum(1 for p,c in A.items() if B.get(p)!=c)/max(len(A),1),2))
        out.append(a)
    print('particle change',name,'col0/1/2 (incl. wrap):',out)
