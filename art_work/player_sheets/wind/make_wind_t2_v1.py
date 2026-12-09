"""Wind tier 2, sheet v1 (38 rows x 4 cols of 64x64).  Nothing is held or drawn in the hands; attack rows only carry a gust-cut EFFECT.
Needs make_ref_v4_base.py next to it (reads it directly).  Colours come only from tier2_wind_magenta.png.
Env: VNG_ART=<.../art_work/> (default ~/mnt/ProjectVNG/art_work/), WIND_OUT=<output dir> (default player_sheets/wind/t2_v1/)."""
import sys, os, math, random
from PIL import Image, ImageDraw
HOME=os.path.expanduser('~'); ART=os.environ.get('VNG_ART',HOME+'/mnt/ProjectVNG/art_work/'); PS=ART+'player_sheets/'
OUT=os.environ.get('WIND_OUT',PS+'wind/t2_v1/')
os.makedirs(OUT,exist_ok=True)
REF=ART+'player_wind_preview/tier2_wind_magenta.png'
sys.argv=['x',REF,OUT]
src=open(PS+'make_ref_v4_base.py').read().split('ROWS=35')[0]
def rep(a,b):
    global src
    assert src.count(a)==1,a; src=src.replace(a,b)
rep("F=(212,69,44); G=(156,42,40); M=(140,32,48); Lc=(92,20,38); Q=(255,154,106)","F=(63,201,168); G=(31,143,134); M=(20,90,102); Lc=(30,58,90); Q=(125,255,208)")
rep("GOLD=(255,210,74); AMB=(224,154,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,210,58); ORA=(255,138,42); RED=(255,61,46)",
    "GOLD=(255,232,138); AMB=(217,192,96); SKIN=(234,181,129); SKIN2=(252,226,185); YEL=(184,255,230); ORA=(125,255,208); RED=(63,201,168)")
rep("FIRE={RED,ORA,YEL}","FIRE=set()")
exec(src)
WHITE=(255,255,255); MINT=(184,255,230); AQ=(125,255,208); BRIGHT=(191,255,240); PALE=(228,251,241); PALE2=(232,255,246)
SEA=(159,216,200); SIL=(156,203,192); DEEP=(111,184,176); LEAF=(126,224,138); TEAL=(63,201,168)
HL=PALE2; HM=PALE; HS=SIL; HD=DEEP                       # silver hair (ref)
def clean(d): return {p:c for p,c in d.items() if 2<=p[0]<62 and 2<=p[1]<=53}
SW=lambda v:-1 if v==1 else 1                            # the one direction everything is swept to: screen right (side view: trailing = left)

# ---------------------------------------------------------------- back view: thin brim, tall waisted cape, hair and hem swept to the right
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
            elif y==34: c=GOLD if t<.5 else AMB
            else: c=Lc if t>.5 else M
            brim[(x,y)]=c
    for (x,y,c) in ((19,32,GOLD),(19,31,AMB),(20,32,F),(42,32,AMB),(42,31,AMB),(41,32,G)):
        brim[(x,y)]=c
    hat=outline(brim)
    for p,c in cone.items(): hat[p]=c
    for x in range(24,37):
        src_=cone.get((x,31))
        if src_ is None or src_==K: src_=F if x<30 else G
        hat[(x,32)]=src_
    for x in range(27,34): hat[(x,33)]=K
    hair={}
    for y,(a_,b_) in {37:(24,39),38:(23,40),39:(23,40),40:(24,39),41:(26,37)}.items():
        for x in range(a_,b_+1):
            t=(x-a_)/(b_-a_)
            if y<=38: c=HD if t>.55 else HS
            else: c=HM if t<.2 else HL if t<.42 else HM if t<.68 else HS
            hair[(x,y)]=c
    for x,y in ((26,42),(27,42),(26,43),(28,41),(35,42),(36,42),(36,43),(32,42)):
        hair[(x,y)]=HS if x<32 else HD
    # the wind drags two locks out to the right: they leave the hair mass and thin out
    for x,y,c in ((40,40,HM),(41,40,HM),(42,41,HS),(43,41,HS),(44,42,HS),(45,42,HD),(41,41,HM),(40,41,HS),(39,42,HS),(40,42,HD),(41,42,HD),(42,43,HD)):
        hair[(x,y)]=c
    hair=outline(hair)
    prof={40:(24,39),41:(22,41),42:(21,42),43:(22,41),44:(23,40),45:(24,39),46:(24,39),47:(23,40),48:(22,41),49:(21,42),50:(21,42),51:(20,43)}
    cape={}
    for y,(a,b) in prof.items():
        k=max(0,(y-44)//3)                                  # the whole lower cape leans to the right a little more at every step
        a+=k; b+=k
        if y>=48: a-=flare; b+=flare
        d=sway if y>=49 else 0
        for x in range(a+d,b+d+1):
            t=(x-a-d)/(b-a)
            c=F if t<0.30 else G if t<0.55 else M if t<0.80 else Lc
            if y in (40,41): c=M if t<0.6 else Lc
            cape[(x,y)]=c
    for x in range(20-flare+sway,46+flare+sway):             # hem trim: U curve, low in the middle
        u=abs(x-33.5-sway)/(12+flare)
        y=51 if u<0.5 else 50 if u<0.85 else 49
        if (x,y) in cape: cape[(x,y)]=GOLD if x<33+sway else AMB
        if (x,y+1) in cape: cape[(x,y+1)]=Lc
        if u>=0.5 and (x,y+1) in cape and y+1<=51: cape.pop((x,y+1))
    for x in range(25,39): cape[(x+1,46+(1 if 28<=x<=35 else 0))]=GOLD if x<32 else AMB
    for x,y in ((28,48),(28,49),(29,50),(36,48),(36,49),(37,50)): cape[(x+sway*(y>=49),y)]=Lc
    for y in range(43,49):
        a=min(x for (x,yy) in cape if yy==y)
        cape[(a,y)]=Q
    cape=outline(cape)
    return cape,hair,hat

_spec=spec
IDLE=[4,31,32,5,33,34]
def spec(r,v):
    s,pk=_spec(r,v); s=dict(s)
    if r in IDLE: s['sway']=[1,1,2,2,1,1][IDLE.index(r)]       # a slow gust every idle loop
    else: s['sway']=s.get('sway',0)+1
    if 'tip' in s: s['tip']=-abs(s['tip']) if v==1 else abs(s['tip'])   # the hat tip only ever bends with the wind
    if r==9: s.update(hy=2,ty=2)                                # crouch: head and body drop by the same 2 px
    return s,pk

# ---------------------------------------------------------------- colour helpers
def flash(img): return {p:(c if c==K else WHITE if sum(c)>600 else MINT if sum(c)>430 else AQ) for p,c in img.items()}

# ---------------------------------------------------------------- wind particles: streaks that slide one way 1 px per frame, tumbling leaves, hat twinkles
def put(P,used,mask,pts,cols,ox,oy,margin=1):
    pts=[(ox+a,oy+b) for a,b in pts]
    if all(2<=x<62 and 2<=y<=53 and all((x+i,y+j) not in mask and (x+i,y+j) not in used for i in (-margin,0,margin) for j in (-margin,0,margin)) for x,y in pts):
        for k,p in enumerate(pts): P[p]=cols[min(k,len(cols)-1)] if isinstance(cols,list) else cols
        used.update(pts); return True
    return False
# lane = (offset from centre in sweep direction (negative = upwind), y); the streaks are spread evenly in phase.
# Every particle is at most 2x2 px: a streak is a 2x1 dash (bright head, darker tail) that fades in and out as a single pixel.
LANES=[(-21,28),(-17,31),(-22,36),(-20,41),(-16,45),(-21,49),(15,26),(19,32),(23,38),(18,44),(21,49),(14,51)]
LANEC=[(WHITE,MINT),(MINT,AQ),(BRIGHT,SEA),(AQ,SIL)]
LEAFLANES=[(-19,34,0.05),(17,36,0.38),(-14,47,0.71)]
SP=float(os.environ.get('WIND_SP','0.25'))                  # px slid per frame (a particle holds still for the other frames)
def particles(mask,v,phase,count,T=4,**kw):
    P={}; used=set(); placed=0; s=SW(v); cx=32
    ys=lambda a,b:[x for (x,y) in mask if a<=y<=b]
    # 1) streaks
    for i,(off,y) in enumerate(LANES):
        a=(phase+i/len(LANES)+(i%3)*0.013)%1.0
        lo,hi=0.05,0.95
        if not lo<a<hi: continue
        n=2
        h=int(a*T*SP+0.5)
        head=cx+s*off+s*h
        c0,c1=LANEC[i%4]
        if put(P,used,mask,[(0,0),(-s,0)][:n],c0,head,y): placed+=1
    # 2) leaves: tumble (flat <-> upright) while sliding and sinking a little
    for i,(off,y,o) in enumerate(LEAFLANES):
        a=(phase+o)%1.0
        if not 0.06<a<0.94: continue
        h=int(a*T*SP+0.5); x=cx+s*off+s*h; yy=y+int(a*T*SP*0.5)
        shape=[(0,0),(1,0)] if h%2==0 else [(0,0),(0,1)]
        if put(P,used,mask,shape,[LEAF,MINT] if i%2==0 else [MINT,LEAF],x,yy): placed+=1
    # 3) twinkles hugging the hat: tip, brim ends. X-shaped pair -> dot -> gone; they stay where they were born
    top=min(y for (x,y) in mask)
    tipx=[x for (x,y) in mask if y==top]; tx=sum(tipx)//len(tipx)
    hat_l=min(ys(33,38) or [20]); hat_r=max(ys(33,38) or [44])
    for j,(sx,sy) in enumerate([(tx+s*3,top-3),(hat_l-3,top+11),(hat_r+3,top+11)]):
        a=(phase+j*0.33)%1.0
        if a>=0.75: continue
        g=a/0.75; col=WHITE if g<.45 else MINT
        shape=[(0,0),(1,1)] if g<.45 else [(0,0)]
        for push in range(0,4):
            if put(P,used,mask,shape,[col]+[MINT],sx+(push if j==2 else -push if j==1 else 0),sy): placed+=1; break
    return P,placed

# ---------------------------------------------------------------- death: the wind erodes the body from the windward side, the hat floats down onto a drift of leaves
def hatimg(v,bottom):
    """the hat alone: drops skin and hair under the brim, closes the bottom edge with an outline, moves its lowest row to `bottom`"""
    base,_=BASE[v]
    if v==0: hat={p:c for p,c in base.items() if p[1]<=36}
    elif v==1: hat={p:c for p,c in base.items() if p[1]<=36 or (p[0]<=24 and 37<=p[1]<=39)}
    else: hat={p:c for p,c in base.items() if p[1]<=40}
    for x in set(x for x,y in hat):
        low=max(y for (xx,y) in hat if xx==x)
        if hat[(x,low)]!=K and (x,low+1) not in hat: hat[(x,low+1)]=K
    low=max(y for x,y in hat); return {(x,y+bottom-low):c for (x,y),c in hat.items()}
MOTE=[LEAF,MINT,AQ,WHITE,SEA,LEAF,BRIGHT]
def mote(img,x,y,col,s,long=False):
    pts=[(x,y)]+([(x+s,y)] if long else [])
    for p in pts:
        if 2<=p[0]<62 and 2<=p[1]<=53 and img.get(p) is None: img[p]=col
def erode(img,v,p,seed,cut):
    """remove body pixels below `cut`, windward side first; every second one flies off downwind as a leaf or a gust mote"""
    s=SW(v); rnd=random.Random(seed*131+v)
    low=[(x,y) for (x,y),c in img.items() if y>cut]
    if not low: return img
    x0=min(x for x,y in low); x1=max(x for x,y in low)
    out={}; fly=[]
    for (x,y),c in sorted(img.items()):
        if y<=cut: out[(x,y)]=c; continue
        u=(x-x0)/max(x1-x0,1); u=u if s==1 else 1-u
        if rnd.random()*0.45+u*0.55<p:
            if c!=K and rnd.random()<0.6: fly.append((x,y))
        else: out[(x,y)]=c
    for (x,y),c in list(out.items()):                         # drop outline pixels that no longer border anything
        if c==K and y>cut and not any(out.get((x+i,y+j)) not in (None,K) for i in (-1,0,1) for j in (-1,0,1)): del out[(x,y)]
    for (x,y) in fly:
        d=2+int(rnd.random()*(4+7*p)); yy=y+rnd.choice((-2,-1,-1,0,0,1))
        mote(out,x+s*d,yy,MOTE[rnd.randrange(len(MOTE))],s,long=rnd.random()<0.5)
    return out
def drift(img,v,n,seed,x0,x1,y0,y1):
    s=SW(v); rnd=random.Random(seed*17+v)
    for i in range(n):
        x=32+s*rnd.randint(x0,x1); y=rnd.randint(y0,y1); mote(img,x,y,MOTE[rnd.randrange(len(MOTE))],s,long=i%2==0)
def litter(img,v,seed):
    s=SW(v); rnd=random.Random(seed)
    for i in range(26):
        x=32+s*rnd.randint(-7,17); y=rnd.choice((51,52,52,53,53)); col=[DEEP,SIL,LEAF,MINT,SEA,DEEP][rnd.randrange(6)]
        mote(img,x,y,col,s,long=rnd.random()<0.45)
    for k,(dx,y) in enumerate(((14,52),(19,53),(10,51))):      # a few swept streaks lying on the ground
        for j in range(5+k):
            if j%3!=2: mote(img,32+s*(dx+j),y,[SIL,MINT,SEA][k],s)
def death(v,st):
    s=SW(v)
    if st==0:        # hit: body flashes white, the first leaves tear off downwind
        img=flash(frame(v,dict(hy=1,ty=1,flare=1,arms='limp',closed=True,tip=1 if v!=1 else -1,lean=-1,sway=1)))
        img=clean(img); rnd=random.Random(5+v)
        body=[(x,y) for (x,y),c in img.items() if c!=K and y>38]
        for (x,y) in rnd.sample(body,min(9,len(body))):
            mote(img,x+s*rnd.randint(3,8),y+rnd.choice((-2,-1,0,1)),MOTE[rnd.randrange(len(MOTE))],s,long=rnd.random()<0.5)
    elif st==1:      # the body starts to come apart from the windward edge
        img=frame(v,dict(hy=2,ty=2,arms='limp',closed=True,sway=2,tip=1 if v!=1 else -1))
        img=erode(clean(img),v,0.34,st+v,cut=36 if v!=2 else 35)
        drift(img,v,5,1,-4,18,32,50)
    elif st==2:      # only the hat and a few shreds are left; the hat comes loose
        img=frame(v,dict(hy=2,ty=2,arms='limp',closed=True,sway=2,tip=1 if v!=1 else -1))
        img={p:c for p,c in clean(img).items() if p[1]>(37 if v!=2 else 36)}
        img=erode(img,v,0.80,st+v,cut=36)
        img.update({p:c for p,c in hatimg(v,41).items() if p not in img or True})
        drift(img,v,9,2,-6,20,30,51)
    elif st==3:      # the hat floats down, the last leaves sweep away
        img={}; litter(img,v,30+v)
        img.update(hatimg(v,47)); drift(img,v,8,3,-4,22,34,50)
    elif st==4:      # a gust lifts it a little
        img={}; litter(img,v,40+v)
        img.update(hatimg(v,43)); drift(img,v,6,4,-2,24,36,50)
    else:            # the hat rests on the drift, a last mote or two
        img={}; litter(img,v,50+v)
        img.update(hatimg(v,50)); drift(img,v,3,5,2,22,40,50)
    return clean(img)

# ---------------------------------------------------------------- slash EFFECT only (attack rows 11-14). NO weapon is ever drawn: the game attaches it.
def _rnd(i,seed): return random.Random(i*7919+seed).random()
RIM=TEAL
def slash(img,H,s,R,w,t0,t1,seed,lead=True,jag=0.3):
    """crescent between angle t0 (thin tail) and t1 (thick head): hard pixels, teal rim, white core, mint inside, smooth edge"""
    pts={}
    for dx in range(-R-3,R+4):
        for dy in range(-R-3,R+4):
            r=math.hypot(dx,dy)
            if r<R-w-2 or r>R+2: continue
            th=math.degrees(math.atan2(dy,dx*s))
            if not (t0<=th<=t1): continue
            u=(th-t0)/max(t1-t0,1)
            wid=w*(u**0.55)*(1-0.12*u**8) if lead else w*math.sin(math.pi*u**0.9)
            ro=R+(_rnd(int(th/6),seed)-0.5)*2*jag; ri=ro-wid
            if ri<=r<=ro and wid>0.6:
                f=(r-ri)/max(wid,1e-6)
                col=RIM if f>0.7 else WHITE if f>0.3 else MINT
                if wid<2.2: col=RIM if f>0.5 else WHITE
                pts[(round(H[0]+dx),round(H[1]+dy))]=col
    for p,c in pts.items():
        if 2<=p[0]<62 and 2<=p[1]<=53 and img.get(p) is None: img[p]=c
def hairline(img,H,s,R,t0,t1,col):
    """1 px curved line, a separate cut of the gust that trails the main crescent"""
    th=t0
    while th<=t1:
        x=round(H[0]+s*R*math.cos(math.radians(th))); y=round(H[1]+R*math.sin(math.radians(th)))
        if 2<=x<62 and 2<=y<=53 and img.get((x,y)) is None: img[(x,y)]=col
        th+=1.6
def strike(img,v,k):
    gx=GRIP[v][0]; H=(gx,45); s=-1 if v==0 else 1
    if k==0:         # gather: a small whirl of motes around the hand
        for i,(ox,oy) in enumerate(((2,-9),(-2,-12),(4,-6),(-4,-8),(6,-10))):
            p=(H[0]+s*ox,H[1]+oy)
            if 2<=p[0]<62 and img.get(p) is None: img[p]=(WHITE,MINT,AQ,MINT,SEA)[i]
    if k==1:
        slash(img,H,s,18,7,-120,12,v+3); hairline(img,H,s,23,-112,-28,MINT); hairline(img,H,s,13,-60,-8,SEA)
    if k==2:
        slash(img,H,s,17,5,-30,50,v+9); hairline(img,H,s,21,-68,-24,AQ); hairline(img,H,s,12,8,46,SEA)
    if k==3:         # the cut dissolves into motes that slide away along the same curve
        for i,(ox,oy) in enumerate(((11,6),(14,9),(9,11),(16,4),(13,13))):
            p=(H[0]+s*ox,H[1]+oy)
            if 2<=p[0]<62 and p[1]<=53 and img.get(p) is None: img[p]=(WHITE,MINT,AQ,SEA,SIL)[i]
            q=(p[0]+s,p[1])
            if i%2==0 and 2<=q[0]<62 and q[1]<=53 and img.get(q) is None: img[q]=SIL

GROUPT={}
for rows in (IDLE,[0,1,2,3],[6,7,8],[9,10],[11,12,13,14],[15,16,17,18,19],[20,21,22,23],[27,28,29,30]):
    for k,r in enumerate(rows): GROUPT[r]=(len(rows),k)
PL={}                                                      # particle layers, kept for the smoothness measure
def render(r,v):
    s,pk=spec(r,v); img=frame(v,s)
    if r==7: img=flash(img)
    img=clean(img)
    T,k=GROUPT[r]; ph=k/T                                  # one phase step per frame, always the same sense, so loops close
    P,n=particles(set(img),v,ph,0,T=T); img.update(P); PL[(r,v)]=P
    if 11<=r<=14: strike(img,v,r-11)
    return img,n
ROWS=38; DEATH={24:0,25:1,26:2,35:3,36:4,37:5}
sheet=Image.new('RGB',(256,64*ROWS),MAG); counts=[]; CELL={}
for r in range(ROWS):
    for v in range(3):
        if r in DEATH: img=death(v,DEATH[r])
        else: img,n=render(r,v); counts.append(n)
        CELL[(r,v)]=img
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save(OUT+'wind_t2_ref_sheet_v1.png')
def rgba(im):
    r=im.convert('RGBA'); r.putdata([(0,0,0,0) if p[:3]==MAG else p for p in r.getdata()]); return r
al=rgba(sheet); al.save(OUT+'wind_t2_ref_v1_sheet.png')
def cell(r,v):
    bg=Image.new('RGBA',(64,64),(70,62,56,255)); bg.alpha_composite(al.crop((v*64,r*64,v*64+64,r*64+64))); return bg
def strip(rows,name,z):
    c=Image.new('RGBA',(64*len(rows),192))
    for i,r in enumerate(rows):
        for v in range(3): c.paste(cell(r,v),(i*64,v*64))
    c.resize((c.width*z,c.height*z),0).save(name)
strip([4,0,12,20,27],OUT+'live_v1.png',5); strip([24,25,26,35,36,37],OUT+'death_v1.png',4)
strip([11,12,13,14],OUT+'attack_v1.png',5); strip([6,7,8,9,10],OUT+'hurt_v1.png',5)
groups=[('idle',IDLE,100),('walk',[0,1,2,3],150),('hurt',[6,7,8],150),('jump',[9,10,27,28,29,30],130),('attack',[11,12,13,14],110),('push',[15,16,17,18,19],140),('carry',[20,21,22,23],150),('dead',[24,25,26,35,36,37,37,37],160)]
fr=[]
for t in range(120):
    f=Image.new('RGBA',(768,148),(30,30,40,255)); d=ImageDraw.Draw(f)
    for i,(nm,rows,step) in enumerate(groups):
        x,y=(i%4)*192,(i//4)*74; r=rows[(t*50//step)%len(rows)]; d.text((x+4,y),nm,fill='white')
        for v in range(3): f.paste(cell(r,v),(x+v*64,y+10))
    fr.append(f.resize((1536,296),0).convert('RGB'))
fr[0].save(OUT+'wind_t2_anims_v1.gif',save_all=True,append_images=fr[1:],duration=50,loop=0)
# comparison: ref (top) against rows 4 / 0 / 12 of the new sheet (bottom), 5x
cmp=Image.new('RGBA',(192*5,64*5*2+8),(40,40,52,255))
refc=Image.open(REF).convert('RGBA').resize((192,64),0); refc.putdata([(70,62,56,255) if p[:3]==MAG else p for p in refc.getdata()])
cmp.paste(refc.resize((960,320),0),(0,0))
row=Image.new('RGBA',(192,64))
for v in range(3): row.paste(cell(4,v),(v*64,0))
cmp.paste(row.resize((960,320),0),(0,328)); cmp.convert('RGB').save(OUT+'compare_ref_vs_v1.png')

# ---------------------------------------------------------------- measurements
allowed=set(c for _,c in Image.open(REF).convert('RGB').resize((192,64),0).getcolors(999))|{MAG}
print("size",sheet.size,"colors not in ref",sorted(set(c for _,c in sheet.getcolors(999))-allowed))
print("particles per frame (items)",min(counts),max(counts))
bad=[]
for r in list(range(0,15))+list(range(27,31)):
    for v in range(3):
        if sheet.getpixel((v*64+GRIP[v][0],r*64+45)) not in (SKIN,SKIN2): bad.append((r,v))
print("grip not skin rows",sorted(set(r for r,v in bad)))
tops=lambda rows,v:[min(y for y in range(18,40) for x in range(28,37) if sheet.getpixel((v*64+x,r*64+y))==K) for r in rows]
for v in range(3): print("hat top walk",tops([0,1,2,3],v),"idle",tops(IDLE,v))
mn=[99,99]; mx=[0,0]
for (r,v),img in CELL.items():
    for (x,y) in img: mn=[min(mn[0],x),min(mn[1],y)]; mx=[max(mx[0],x),max(mx[1],y)]
print("pixel extent in cell: x",mn[0],"..",mx[0]," y",mn[1],"..",mx[1],"(need >=2 and <=61)")
sole=[]
for r in range(ROWS):
    if r in DEATH or r in (10,27,28,29,30): continue
    for v in range(3):
        img=CELL[(r,v)]; ys=[y for (x,y),c in img.items() if c==K and 26<=x<=38]; low=max(ys)
        if low!=53: sole.append((r,v,low))
print("sole not 53:",sole)
def smooth(rows,v):
    out=[]
    for a,b in zip(rows,rows[1:]+rows[:1]):
        A,B=PL[(a,v)],PL[(b,v)]; u=set(A)|set(B)
        out.append(round(sum(1 for p in u if A.get(p)!=B.get(p))/max(len(u),1),2))
    return out
for nm,rows in (('idle',IDLE),('walk',[0,1,2,3]),('carry',[20,21,22,23]),('fly',[27,28,29,30]),('push',[15,16,17,18,19])):
    sm=[smooth(rows,v) for v in range(3)]
    print("particle change",nm,"max",[max(x) for x in sm],"mean",[round(sum(x)/len(x),2) for x in sm],"(frame to frame incl. last->first)")
def diff(a,b,v): return sum(1 for y in range(2,62) for x in range(2,62) if sheet.getpixel((v*64+x,a*64+y))!=sheet.getpixel((v*64+x,b*64+y)))
for nm,rows,loop in (('walk',[0,1,2,3],True),('idle',IDLE,True),('attack',[11,12,13,14],False),('carry',[20,21,22,23],True),('fly',[27,28,29,30],True)):
    pairs=list(zip(rows,rows[1:]+(rows[:1] if loop else [])))
    print("frame diff px",nm,[[diff(a,b,v) for a,b in pairs] for v in range(3)])
