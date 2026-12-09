"""check_no_weapon.py - kiem tra tu dong BAT BUOC truoc khi giao sheet.
Cach dung:  python check_no_weapon.py sheet_rgba.png builder_script.py
Gioi han (noi that): script KHONG the nhan ra hinh luoi kiem bang hinh hoc. No chi bat:
  1) builder co ham/loi goi ve vu khi (sword, blade, weapon, staff, wand, kiem, gay)
  2) mau nau cua cai chuoi/cai cap (138,90,58) xuat hien o hang danh nhieu hon hang dung yen
Viec bat buoc con lai: NHIN 4 hang danh (11-14) phong to 5x va xac nhan khong co hinh luoi/can/gay."""
import sys,re
from PIL import Image
WORDS=re.compile(r'\b(sword|blade|weapon|staff|wand|saber|katana|kiem|gay)\b',re.I)
BROWN=(138,90,58)
def scan_source(path):
    bad=[]
    for i,l in enumerate(open(path,encoding='utf8'),1):
        code=l.split('#')[0]
        if WORDS.search(code) and not re.search(r'NO weapon|no weapon',l): bad.append((i,l.strip()[:110]))
    return bad
def brown_count(im,v,r):
    c=im.crop((v*64,r*64,v*64+64,r*64+64)).convert('RGBA'); return sum(1 for p in c.getdata() if p[3]>0 and p[:3]==BROWN)
if __name__=='__main__':
    sheet,src=sys.argv[1],sys.argv[2]; ok=True
    for i,l in scan_source(src): print('NGUON',i,l); ok=False
    im=Image.open(sheet).convert('RGBA')
    for v in range(3):
        base=brown_count(im,v,4)
        for r in (11,12,13,14):
            n=brown_count(im,v,r)
            if n>base+2: print('MAU NAU tang o hang',r,'huong',v,':',n,'so voi',base,'khi dung yen'); ok=False
    print('PASS (con phai nhin tay hang 11-14)' if ok else 'FAIL: co dau hieu ve vu khi')
    sys.exit(0 if ok else 1)
