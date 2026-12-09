import sys, os, math, random
from PIL import Image, ImageDraw
HOME=os.path.expanduser('~'); ART=HOME+'/mnt/ProjectVNG/art_work/'; PS=ART+'player_sheets/'
OUT=PS+'lightning/t3_v4/'
sys.argv=['x',ART+'player_lightning_preview/tier3_thunderstorm_v2_magenta.png','lt3']
# ---- base builder with the tier-3 lightning palette (ONLY colours that exist in the t3 ref) ----
src=open(PS+'make_ref_v4_base.py').read().split('ROWS=35')[0]
def rep(a,b):
    global src
    assert src.count(a)==1,a; src=src.replace(a,b)
rep("F=(212,69,44); G=(156,42,40); M=(140,32,48); Lc=(92,20,38); Q=(255,154,106)","F=(76,58,168); G=(53,40,138); M=(44,35,112); Lc=(42,34,80); Q=(106,92,184)")
rep("GOLD=(255,210,74); AMB=(224,154,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,210,58); ORA=(255,138,42); RED=(255,61,46)",
    "GOLD=(255,225,74); AMB=(224,184,48); SKIN=(255,201,160); SKIN2=(255,241,222); YEL=(255,237,122); ORA=(255,246,160); RED=(224,184,48)")
rep("FIRE={RED,ORA,YEL}","FIRE=set()")
# 4-connected component: the ref's loose sparks (squares, arcs) are only diagonal-adjacent to the body and stay out of BASE
rep("""            for dx in (-1,0,1):
                for dy in (-1,0,1):
                    q=(x+dx,y+dy)
                    if q in d and q not in seen: seen.add(q); st.append(q)""",
"""            for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
                    if q in d and q not in seen: seen.add(q); st.append(q)""")
exec(src)
if os.environ.get('NOSPIKE'):                         # test build: remove the bolt above the hat so validate_back measures the hat/body only
    BASE=[({p:c for p,c in b.items() if p[1]>=24},f) for b,f in BASE]; OUT=os.environ['NOSPIKE']
os.makedirs(OUT,exist_ok=True)
WHITE=(255,255,255)
HF=(155,123,255); HG=(96,72,208); HM2=(76,58,168); HT=(224,212,255)            # hat purples (ref)
LP=(255,237,122); LG=(255,225,74); LE=LP; LA=(224,184,48); LD=LA; LF=(255,246,184)   # gold family
LV=(224,212,255); LH=(240,234,255); LS=(184,168,224); LM=(106,92,184); LQ=LV      # lavender family
HL=(255,255,255); HM=(240,234,255); HS=(184,168,224); HD=(106,92,184)               # hair
def clean(d): return {p:c for p,c in d.items() if 2<=p[0]<62 and 2<=p[1]<=53}
LAD=[(42,34,80),(44,35,112),(76,58,168),(106,92,184),(155,123,255),(184,168,224),(224,212,255),(240,234,255),(255,255,255)]
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]
def ladder(c): return min(range(len(LAD)),key=lambda j:abs(lum(LAD[j])-lum(c)))
def negative(img): return {p:(c if c==K else LAD[8-ladder(c)]) for p,c in img.items()}
def flash(img): return {p:(c if c==K else WHITE if sum(c)>600 else LH if sum(c)>380 else LV) for p,c in img.items()}

# ---- body: front / side torso with a dark cape (ref), gold trim at the hem; hair wings come from the ref head ----
def torso_front(flare,sway):
    base,_=BASE[0]; T={p:c for p,c in base.items() if 45<=p[1]<=51 and 27<=p[0]<=37}
    for y,(a,b) in zip(range(45,53),((27,37),(26,38),(24,40),(23,41),(23,41),(22,42),(22,42),(23,41))):
        if y>=49: a-=flare; b+=flare
        s=sway if y>=50 else 0
        for x in list(range(a+s,29))+list(range(36,b+1+s)):
            edge=min(x-a-s,b+s-x)
            c=Q if edge==0 and y<49 else F if edge<=1 else G if edge<=3 else M
            if x in (27,37) and y<50: c=Lc
            if y>=51 and edge<=6: c=GOLD if x<32 else AMB
            T.setdefault((x,y),c)
    return outline(T)
def torso_side(flare,sway):
    base,_=BASE[1]; T={p:c for p,c in base.items() if 45<=p[1]<=51 and 29<=p[0]<=37}
    for y,a,c in zip(range(45,53),(27,25,23,21,20,19,18,19),(F,F,G,G,G,M,M,Lc)):
        a-=flare if y>=48 else 0; s=-sway if y>=49 else 0
        for x in range(a+s,30):
            e=x-a-s
            T[(x,y)]=Q if e==0 else F if e<=2 else (GOLD if y==51 and x%2==0 else c)
    return outline(T)
TORSO=[torso_front,torso_side,torso_back]

# ---- back view: thin curled brim under the bolt-topped dome, lavender hair with two pointed wings, tall waisted cape ----
def back_view(s):
    flare=s.get('flare',0)+(2 if s.get('lift') else 0); sway=s.get('sway',0); body,_=BASE[2]
    cone={p:c for p,c in body.items() if p[1]<=30}                  # dome + moon side + bolt from the ref
    brim={}
    for y,(x0,x1) in {31:(24,37),32:(21,40),33:(19,42),34:(19,42),35:(21,40)}.items():
        for x in range(x0,x1+1):
            t=(x-x0)/(x1-x0)
            if y==31: c=HT if t<.18 else HF if t<.6 else HG
            elif y==32: c=HT if t<.10 else HF if t<.55 else HG if t<.8 else HM2
            elif y==33: c=GOLD if t<.5 else AMB                       # gold band, as on the ref brim
            elif y==34: c=HG if t<.3 else HM2 if t<.75 else M
            elif y==35: c=M if t<.6 else Lc
            else: c=Lc
            brim[(x,y)]=c
    for (x,y,c) in ((19,32,HF),(19,31,HT),(20,31,HF),(42,32,HG),(42,31,HF),(41,31,HG)): brim[(x,y)]=c     # curled tips
    hat=outline(brim)
    for p_,c in cone.items(): hat[p_]=c
    for y,wd in ((31,(24,36)),(32,(26,34))):
        for x in range(wd[0],wd[1]+1):
            src_=cone.get((x,30))
            if src_ is None or src_==K: src_=HF if x<30 else HG
            hat[(x,y)]=src_
    for x in range(27,34): hat[(x,33)]=K
    cape={}
    for y,(a_,b_) in zip(range(42,53),((25,38),(25,38),(25,38),(24,39),(25,38),(25,38),(24,39),(24,39),(23,40),(23,41),(25,38))):
        if y>=48: a_-=flare; b_+=flare
        d=sway if y>=49 else 0
        for x in range(a_+d,b_+d+1):
            t=(x-a_-d)/(b_-a_)
            cape[(x,y)]=F if t<0.30 else G if t<0.48 else M if t<0.76 else Lc
            if y<=43: cape[(x,y)]=M if t<0.6 else Lc
    for x in range(23-flare+sway,42+flare+sway):
        u=abs(x-32-sway)/(9+flare); y=52 if u<0.4 else 51 if u<0.8 else 50
        if (x,y) in cape: cape[(x,y)]=GOLD if x<34 else AMB
    for x,y in ((27,49),(27,50),(26,51),(37,49),(37,50),(38,51)): cape[(x+sway,y)]=Lc
    for y in range(45,50):
        a_=min(x for x,yy in cape if yy==y); cape[(a_,y)]=Q
    cape=outline(cape)
    crown={}
    for y,(a_,b_) in {37:(24,39),38:(23,40),39:(23,40),40:(23,40),41:(24,39),42:(25,38)}.items():
        for x in range(a_,b_+1):
            t=(x-a_)/(b_-a_)
            crown[(x,y)]=(HD if t>.55 else HS) if y<=38 else HM if t<.2 else HL if t<.42 else HM if t<.68 else HS
    hair=outline(crown)
    wing={}                                                         # two pointed wings, swept sideways (as the ref)
    for y,l in ((40,4),(41,5),(42,4),(43,3)):
        for i in range(l):
            wing[(22-i,y)]=HM if i<2 else HS if i<l-2 else HD
            wing[(41+i,y)]=HS if i<2 else HD if i<l-2 else HD
    hair.update({p_:(HS if c==K else c) for p_,c in outline(wing).items()})
    return cape,hair,hat

# ---- electric particles (lifted from the t2 v2 builder; flicker in place), t3: 4 ref squares + arcs + bolts + dots ----
t2=open(PS+'lightning/make_lightning_t2_v2.py').read()
exec(t2[t2.index("def zig("):t2.index("def particles(")])                   # zig, put
ARC_6=[(2,0),(1,1),(0,2),(0,3),(1,4),(2,5)]
SQ_HI={(-1,-1):LG,(0,-1):LG,(1,-1):LG,(-1,0):LG,(0,0):WHITE,(1,0):LG,(-1,1):LG,(0,1):LG,(1,1):LG}
SQ_LO={(0,-1):LP,(-1,0):LP,(0,0):WHITE,(1,0):LP,(0,1):LP}                  # nested in SQ_HI: a twinkle only adds / removes the 4 corners
SQ_POS={0:[(17,25),(48,25),(15,45),(50,45)],1:[(14,25),(44,25),(13,45),(47,44)],2:[(15,25),(47,25),(15,45),(49,45)]}
def particles(mask,v,phase,count,cx=32,cy=40,rx=16,ry=13,feet=False,**kw):
    P={}; used=set(); placed=0
    ys=lambda a,b:[x for (x,y) in mask if a<=y<=b]
    # 1) four ref squares: stand where they are, twinkle by nesting (ring+corners <-> cross)
    for j,(sx,sy) in enumerate(SQ_POS[v]):
        a=(phase+j*0.25)%1.0; hi=(a<0.5)
        shape=SQ_HI if hi else SQ_LO
        for push in range(0,5):
            side=1 if sx>=cx else -1
            pts=[(sx+side*push+dx,sy+dy) for (dx,dy) in shape]
            if all(2<=x<62 and 2<=y<=53 and (x,y) not in mask for x,y in pts):
                for (dx,dy),c in shape.items(): P[(sx+side*push+dx,sy+dy)]=c
                used.update(pts); placed+=1; break
    # 2) side arcs "(" ")" from the ref, always there, only change shape
    hat_l=min(ys(29,34) or [26]); hat_r=max(ys(29,34) or [38])
    for side,ax,off in ((-1,hat_l-7,0.0),(1,hat_r+5,0.5)):
        st=[0,0,1,0,2,0][int(((phase+off)%1)*6)%6]
        sh=[0,1,0,0][st]*(-side)
        pts=[((a if side<0 else 2-a)+sh,b) for a,b in ARC_6]
        if st==2: pts=pts[1:5]
        cols=[WHITE if st==0 else LP]+[LP,LG,LG,LP,LP][:len(pts)-1]
        if put(P,used,mask,pts,cols,ax,30,margin=0): placed+=1
    # 3) bolts near the shoulders: zigzag that grows and shrinks
    rnd=random.Random(300+v)
    for i in range(0):
        a=(phase+i/3+rnd.random()*0.1)%1.0; life=0.7
        if a>=life: continue
        g=a/life; n=3+round(2*math.sin(math.pi*g)); var=0
        side=-1 if i%2==0 else 1
        ox=cx+side*(rx-2+i*2); oy=cy+1+i*4
        pts=zig(n,900+i*7+var*13); cols=[WHITE]+[LP]*(n-1)
        for push in range(0,10):
            if put(P,used,mask,[(x*side,y) for x,y in pts],cols,ox+side*push,oy): placed+=1; break
    # 4) static dots: one pixel, colour ladder = fade
    N=count-1
    for i in range(N):
        ang=i*2.399963; f=math.sqrt((i+.5)/N)
        bx=cx+math.cos(ang)*(rx+3)*(0.55+0.55*f); by=cy+math.sin(ang)*(ry+2)*(0.6+0.5*f)-2
        a=(phase+(i*0.6180339)%1.0)%1.0; life=0.95
        if a>=life: continue
        g=a/life; gold=(i%3!=0)
        if gold: col=LP if g<.33 else LG if g<.66 else LA
        else: col=LV if g<.33 else WHITE if g<.66 else LH
        x=round(bx); y=round(by)
        if 0.85<math.hypot((x-32)/21,(y-33)/13)<1.75: continue      # keep the halo band clear
        shape=[(0,0)]
        for push in range(0,7):
            side=1 if bx>=cx else -1
            if put(P,used,mask,shape,col,x+side*push,y): placed+=1; break
    # 5) hat sparks: dome top + brim ends
    top=min(y for (x,y) in mask if y>=22)
    tipx=[x for (x,y) in mask if y==top]; tx=sum(tipx)//len(tipx)
    spots=[(tx-4,top-2),(hat_l-3,top+10),(hat_r+3,top+10)]
    for j,(sx,sy) in enumerate(spots):
        a=(phase+j*0.37)%1.0
        if a>=0.85: continue
        g=a/0.85; col=WHITE if g<.4 else LP if g<.75 else LA
        shape=[(0,0),(1,0),(-1,0),(0,1),(0,-1)] if g<.4 else [(0,0)]
        for push in range(0,4):
            if put(P,used,mask,shape,[col]+[LP]*4,sx+(push if j==2 else -push if j==1 else 0),sy-(push if j==0 else 0),margin=0): placed+=1; break
    if feet:
        for j,sx in enumerate((cx-7,cx+7)):
            a=(phase*2+j*0.5)%1.0
            if a<0.5: put(P,used,mask,[(0,0),(1,-1)] if a<0.25 else [(0,0)],[LP,WHITE],sx,52,margin=0)
    return P,placed

# ---- helpers (bolt, starburst, scorch, radial) and death: t2 sequence, tier-3 body; the bolt above the hat snaps off and falls last ----
exec(t2[t2.index("def bolt("):t2.index("def hatimg(")])
exec(t2[t2.index("def radial("):t2.index("def death(v,st):")])
def hatimg(v,bottom,spike=True):
    base,_=BASE[v]; cut=[36,36,40][v]
    drop={SKIN,SKIN2,(255,226,194),(217,154,120),HM,HS,HL,HT if False else (0,0,1)}
    hat={p:c for p,c in base.items() if (p[1]<=cut or (v==1 and p[1]<=38 and p[0]<=22)) and c not in drop}
    if not spike: hat={p:c for p,c in hat.items() if p[1]>=24}
    for x in set(x for x,y in hat):
        low=max(y for (xx,y) in hat if xx==x)
        if hat[(x,low)]!=K and (x,low+1) not in hat: hat[(x,low+1)]=K
    low=max(y for x,y in hat); return {(x,y+bottom-low):c for (x,y),c in hat.items()}
def spikelie(v,y0,dx):
    base,_=BASE[v]; sp={p:c for p,c in base.items() if p[1]<=23}
    if not sp: return {}
    xs=[x for x,y in sp]; ys=[y for x,y in sp]; cx=(min(xs)+max(xs))//2; cy=(min(ys)+max(ys))//2
    rot={(round(dx+32+(y-cy)),round(y0+(x-cx))):c for (x,y),c in sp.items()}
    low=max(y for x,y in rot); return {(x,y+(52-low)):c for (x,y),c in rot.items()} if y0>=50 else rot
chunk=t2[t2.index("def death(v,st):"):t2.index("# ---------------------------------------------------------------- slash EFFECT")]
a1="img.update(hatimg(v,41)); rnd=random.Random(50+v)"; a2="img.update(hatimg(v,50)); rnd=random.Random(60+v)"
assert chunk.count(a1)==1 and chunk.count(a2)==1
chunk=chunk.replace(a1,"img.update(hatimg(v,41,False)); img.update(spikelie(v,40,12)); rnd=random.Random(50+v)")
chunk=chunk.replace(a2,"img.update(hatimg(v,50,False)); img.update(spikelie(v,51,14)); rnd=random.Random(60+v)")
exec(chunk)

# ---- slash EFFECT only (rows 11-14), thicker than t2 v2. no hand-held item is ever drawn: the game attaches it. ----
sl=t2[t2.index("BR=(138,90,58)"):t2.index("def render(r,v):")]
b1="slash(img,H,s,18,8,-100,10,v+3)"; b2="slash(img,H,s,17,5,-40,48,v+9,lead=False)"
assert sl.count(b1)==1 and sl.count(b2)==1
sl=sl.replace(b1,"slash(img,H,s,19,10,-100,10,v+3)").replace(b2,"slash(img,H,s,17,5,5,75,v+9,lead=False)")
exec(sl)


# ---- halo behind the body: 8 short zigzag bolts pointing outward (sketch by the user). Static, all drawn BEHIND the body;
# alternate bolts flicker long/short (nested: the short bolt is the first 3 px of the long one), so only the outer pixels change ----
def ringbolts(img,v,phase,cy=33,n=8,cx=32,rx=21,ry=13):
    P={}; vis=0; step=int(phase*2)%2
    for i in range(n):
        th=2*math.pi*i/n+0.39
        c=math.cos(th); sn=math.sin(th)
        L=7 if (i+step)%2==0 else 4
        nx,ny=c*ry,sn*rx; ln=math.hypot(nx,ny); nx/=ln; ny/=ln
        x0=cx+rx*c; y0=cy+ry*sn; shown=0
        for k in range(L):
            off=(0,0,1,1,0,0,-1)[k]
            px=round(x0+nx*k-ny*off); py=round(y0+ny*k+nx*off)
            if not(2<=px<62 and 2<=py<=53) or (px,py) in img: continue
            if any(abs(px-gx)<=1 and 44<=py<=47 for gx in (25,39)): continue
            P[(px,py)]=WHITE if k==L-1 else (LG if k%2 else LP); shown+=1
        vis+=shown>=2
    return P,vis
PALL={}
STAND_MASK=[set(clean(frame(v,{}))) for v in range(3)]
def render(r,v):
    s,pk=spec(r,v); img=frame(v,s)
    if r==7: img=flash(img)
    img=clean(img)
    count=pk.pop('count'); ph=pk.pop('phase')
    pk.pop('rise',None); pk.pop('drift',None)
    if r<4 or 20<=r<=23: pk['feet']=True
    m=set(img)
    if not (11<=r<=14):                       # place against the standing silhouette too (and its 1px bob shifts), so bobbing never re-routes a spark
        for dy in (-1,0,1):
            m|={(x,y+dy-s.get('lift',0)) for x,y in STAND_MASK[v]}
    P,n=particles(m,v,ph,count+1,**pk)
    if not os.environ.get('NORING'):
        Pr,mr=ringbolts(img,v,ph,cy=33-s.get('lift',0))
        for p_,c_ in Pr.items(): P.setdefault(p_,c_)
        n+=mr
    img.update(P)
    PALL[(r,v)]=P
    if 11<=r<=14: strike(img,v,r-11)
    return img,n
ROWS=38; DEATH={24:0,25:1,26:2,35:3,36:4,37:5}
sheet=Image.new('RGB',(256,64*ROWS),MAG); counts=[]
for r in range(ROWS):
    for v in range(3):
        if r in DEATH: img=death(v,DEATH[r])
        else: img,n=render(r,v); counts.append(n)
        for (x,y),c in img.items(): sheet.putpixel((v*64+x,r*64+y),c)
sheet.save(OUT+'lightning_t3_ref_sheet_v4.png')
def rgba(im):
    r=im.convert('RGBA'); r.putdata([(0,0,0,0) if p[:3]==MAG else p for p in r.getdata()]); return r
al=rgba(sheet); al.save(OUT+'lightning_t3_ref_v4_sheet.png')
def cell(r,v):
    bg=Image.new('RGBA',(64,64),(70,62,56,255)); bg.alpha_composite(al.crop((v*64,r*64,v*64+64,r*64+64))); return bg
def strip(rows,name,z):
    c=Image.new('RGBA',(64*len(rows),192))
    for i,r in enumerate(rows):
        for v in range(3): c.paste(cell(r,v),(i*64,v*64))
    c.resize((c.width*z,c.height*z),0).save(name)
strip([4,0,12,20,27],OUT+'live_v4.png',5); strip([24,25,26,35,36,37],OUT+'death_v4.png',4)
strip([11,12,13,14],OUT+'attack_v4.png',6)
groups=[('idle',[4,31,32,5,33,34],100),('walk',[0,1,2,3],150),('attack',[11,12,13,14],110),('hover',[27,28,29,30],130),('dead',[24,25,26,35,36,37,37,37],160),('push',[15,16,17,18,19],140),('hurt',[6,7,8],150),('carry',[20,21,22,23],150)]
fr=[]
for t in range(120):
    f=Image.new('RGBA',(768,148),(30,30,40,255)); d=ImageDraw.Draw(f)
    for i,(nm,rows,step) in enumerate(groups):
        x,y=(i%4)*192,(i//4)*74; r=rows[(t*50//step)%len(rows)]; d.text((x+4,y),nm,fill='white')
        for v in range(3): f.paste(cell(r,v),(x+v*64,y+10))
    fr.append(f.resize((1536,296),0).convert('RGB'))
if not os.environ.get('NOSPIKE'): fr[0].save(OUT+'lightning_t3_anims_v4.gif',save_all=True,append_images=fr[1:],duration=50,loop=0)
allowed=set(c for _,c in ref.getcolors(999))
print("size",sheet.size,"colors not in ref",sorted(set(c for _,c in sheet.getcolors(999))-allowed))
print("particles",min(counts),max(counts))
bad=[]
for r in list(range(0,15))+list(range(27,31)):
    for v in range(3):
        if sheet.getpixel((v*64+GRIP[v][0],r*64+45)) not in (SKIN,SKIN2): bad.append((r,v))
print("grip not skin",sorted(set(r for r,v in bad)))
def top(r,v): return min(y for y in range(24,40) for x in range(28,37) if sheet.getpixel((v*64+x,r*64+y))==K)
for v in range(3): print("hat top walk",[top(r,v) for r in (0,1,2,3)],"idle",[top(r,v) for r in (4,31,32,5,33,34)])
mn=64
for r in range(ROWS):
    for v in range(3):
        for px in range(64):
            for py in range(64):
                if sheet.getpixel((v*64+px,r*64+py))!=MAG: mn=min(mn,px,63-px,py,63-py)
print("min distance to cell edge",mn)
for name,rows in (('idle',[4,31,32,5,33,34]),('walk',[0,1,2,3]),('hover',[27,28,29,30])):
    out=[]
    for v in range(3):
        a=[]
        for i in range(len(rows)):
            A=PALL[(rows[i],v)]; B=PALL[(rows[(i+1)%len(rows)],v)]
            a.append(round(sum(1 for p,c in A.items() if B.get(p)!=c)/max(len(A),1),2))
        out.append(a)
    print('particle change',name,out)
def diff(a,b,v): return sum(1 for x in range(64) for y in range(64) if sheet.getpixel((v*64+x,a*64+y))!=sheet.getpixel((v*64+x,b*64+y)))
print("attack frame diffs (col0)",[diff(a,b,0) for a,b in ((11,12),(12,13),(13,14),(14,11))])
print("walk frame diffs (col0)",[diff(a,b,0) for a,b in ((0,1),(1,2),(2,3),(3,0))])
