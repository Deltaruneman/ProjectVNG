"""Back-view validator for 64x64 sprite sheets (cell col 2 = back).
usage: python validate_back.py sheet.png [rows...]"""
import sys
from PIL import Image
OUT=(14,17,34)
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]
def cell(im,r,c=2):
    cl=im.convert('RGBA').crop((c*64,r*64,c*64+64,r*64+64)); px=cl.load(); d={}
    for y in range(64):
        for x in range(64):
            p=px[x,y]
            if p[3]>128 and not (p[0]>240 and p[1]<20 and p[2]>240): d[(x,y)]=p[:3]
    return d
def main_body(d):
    """largest 8-connected blob = the character without floating particles"""
    seen=set(); best=set()
    for s in d:
        if s in seen: continue
        st=[s]; seen.add(s); comp={s}
        while st:
            x,y=st.pop()
            for dx in (-1,0,1):
                for dy in (-1,0,1):
                    q=(x+dx,y+dy)
                    if q in d and q not in seen: seen.add(q); comp.add(q); st.append(q)
        if len(comp)>len(best): best=comp
    return {p:d[p] for p in best}
def widths(d):
    w={}
    for (x,y) in d: a,b=w.get(y,(99,-1)); w[y]=(min(a,x),max(b,x))
    return {y:b-a+1 for y,(a,b) in w.items()}
def measure(d):
    d=main_body(d); W=widths(d); top=min(W)
    zone=[y for y in range(top+5,top+14) if y in W]
    bw=max(W[y] for y in zone)
    bb=max(y for y in zone if W[y]>=bw-3)                     # last brim row
    thick=sum(1 for y in zone if W[y]>=bw-3)
    body=[y for y in range(bb+1,52) if y in W and W[y]>=8]   # skip boots (lifted frames)
    shoulder=max(W[y] for y in body[:8])
    waist=min(W[y] for y in body); hem=W[body[-1]]
    cols=set(c for (x,y),c in d.items() if bb<y<52 and c!=OUT)
    L=[lum(c) for (x,y),c in d.items() if bb<y<52 and x<32 and c!=OUT]
    R=[lum(c) for (x,y),c in d.items() if bb<y<52 and x>=32 and c!=OUT]
    lr=abs(sum(L)/max(len(L),1)-sum(R)/max(len(R),1))
    row=lambda y:[lum(c) for (x,yy),c in d.items() if yy==y and c!=OUT]
    first=next((y for y in range(bb+1,52) if len(row(y))>=3),bb+1)       # first row below the brim that is not just its outline
    r1=row(first); nxt=[l for y in range(first+2,first+5) for l in row(y)]
    shadow=(sum(nxt)/len(nxt))-(sum(r1)/len(r1)) if r1 and nxt else 0   # first row under the brim must be darker than the rows just below it
    return dict(brim_w=bw,brim_thick=thick,body_h=51-bb,shoulder_w=shoulder,waist_w=waist,hem_w=hem,
                bands=len(cols),lr_contrast=round(lr,1),shadow_under_brim=round(shadow,1))
RULES=[('body_h>=14',lambda m:m['body_h']>=14),
       ('brim_thick<=6',lambda m:m['brim_thick']<=6),
       ('shoulder>=0.8*brim',lambda m:m['shoulder_w']>=0.8*m['brim_w']),
       ('waist<=shoulder-5',lambda m:m['waist_w']<=m['shoulder_w']-5),
       ('hem>=waist+4',lambda m:m['hem_w']>=m['waist_w']+4),
       ('bands>=8',lambda m:m['bands']>=8),
       ('lr_contrast>=18',lambda m:m['lr_contrast']>=18),
       ('shadow_under_brim>=8',lambda m:m['shadow_under_brim']>=8)]
SKIP={7:'hurt flash (flat colour on purpose)',9:'crouch before jump',11:'sword touches the brim',12:'attack effect touches the body',13:'attack effect touches the body',14:'attack effect touches the body'}
def verdict(m): return [n for n,f in RULES if not f(m)]
if __name__=='__main__':
    im=Image.open(sys.argv[1]); rows=[int(a) for a in sys.argv[2:]] or [0,1,2,3,4,5,31,32,33,34]
    tot=0
    for r in rows:
        m=measure(cell(im,r)); b=verdict(m)
        if r in SKIP and b: print(r,m,'SKIP: '+SKIP[r]); continue
        tot+=len(b); print(r,m,'OK' if not b else 'FAIL '+','.join(b))
    print('total failed rules',tot)
