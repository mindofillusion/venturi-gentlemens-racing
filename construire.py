"""Mise à jour 1.02, à partir de la 0.95 MVS."""
from pathlib import Path
import numpy as np, struct, hashlib, subprocess, sys
assert __debug__
sys.path.insert(0,str(Path(__file__).resolve().parent / "atelier"))
from codec import encode,decode
def sha(x):return hashlib.sha256(x).hexdigest()
original=Path(sys.argv[2]).read_bytes()
assert sha(original)=="7c3b10fbfb715b120e2686c250911f6a9f05b8a7d23dab8656caad2be33ea356"
cart=bytearray(original)
p=bytearray(np.frombuffer(cart,"<u2",0x480000,4096).astype(">u2").tobytes())
prev=bytes(p)
def put(a,d,old):
    assert len(d)==len(old) and p[a:a+len(d)]==old and old==prev[a:a+len(d)],hex(a)
    p[a:a+len(d)]=d
def asm(name):
    subprocess.run([sys.argv[1],"-quiet","-m68000","-Fbin","-o",name+".bin",name+".s"],check=True)
    return Path(name+".bin").read_bytes()
art=np.frombuffer(cart,'u1',offset=len(cart)-0x4000000).reshape(-1,128)
pool=np.fromfile('stock.bin','>u4')
assert len(pool)==20344 and not art[pool].any() and not np.intersect1d(pool,np.fromfile('atelier/reserve.bin','>u4')).size
free=set(map(int,pool))
# Positions retained by the LSPC for horizontal widths from 6 to 12.
keep=[[2,4,6,8,12,14],[2,4,6,8,10,12,14]]
keep.extend([sorted([*range(0,16,2), *[9,3,15,7][:n]]) for n in range(5)])
tables=[]
def allocate():
    for g in np.split(pool,np.where(np.diff(pool)!=1)[0]+1):
        for i in range(0,len(g)-3,4):
            if g[i]>>16==1 and g[i+3]>>16==1:
                yield int(g[i])
slots=allocate()
packed={}
def compact():
    assert max(p[0xf24f2:0xf24f2+384])==99 and max(p[0x56b36:0x56b36+800])==39
    assert min(p[0xfbe1c:0xfbe1c+50:2])>=6 and min(p[0xfbfa2:0xfbfbb])>=6
    for width,pixels in enumerate(keep,6):
        total=2 if width<=8 else 3
        assert len(pixels)==width
        tables.extend([0]*(2*total))
        for obj in range(1,40):
            for side in range(2):
                start,flags=struct.unpack_from('>HH',p,0xf3d90+obj*8+side*4)
                assert flags&255==0x40+side
                source=0x40000+start+np.arange(4)[:,None]*(-4 if side else 4)+np.arange(4)
                tiles=decode(art[source]).reshape(4,64,16)
                visible=tiles[:,:,::-1 if side else 1][:,:,pixels].transpose(1,0,2).reshape(64,-1)
                blocks=np.zeros((64,total*16),'u1')
                blocks[:,:width*4]=visible
                for col in np.split(blocks,total,axis=1):
                    raw=encode(col.reshape(4,16,16))
                    if raw not in packed:
                        idx=next(slots)
                        packed[raw]=idx
                        free.difference_update(range(idx,idx+4))
                        art[idx:idx+4]=np.frombuffer(raw,'u1').reshape(4,128)
                    tables.append(packed[raw]&65535)
                read=np.vstack([art[65536+j:65540+j] for j in tables[-total:]])
                assert np.array_equal(decode(read).reshape(total,64,16).transpose(1,0,2).reshape(64,-1),blocks)
    assert len(tables)==1440
    np.array(tables,'>u2').tofile('adresses.bin')
    b=asm('compact')
    assert len(b)<=0x200000-0x1ff150-16
    put(0x1ff150,b,bytes(len(b)))
    put(0xfbd54,bytes.fromhex('4ef9002ff150'),bytes.fromhex('41f9000f3d90'))
    print('Groupes',len(packed),'code et tables',len(b),'cases restantes',len(free))
compact()
t=0x7395a4
for n in range(1,12):
    i=t+struct.unpack_from('>H',p,t+n*2)[0]
    while struct.unpack_from('>H',p,i)[0]!=1952:
        i+=8
        assert i<t+0x10000
    z,pos,d,side=struct.unpack_from('>4H',p,i)
    assert d==0xf3c and side==0 and struct.unpack_from('>H',p,i-8)[0]<1928
    for gap in range(4,25):
        assert struct.unpack_from('>H',p,t+pos+gap*2)[0]
b=asm('portique')
assert len(b)<=144,len(b)
put(0xf2670,b,bytes(len(b)))
old=bytes.fromhex('7000302e000c4a7900100e6066220c400120641c4ef9000fbf1866144a7900100900')
# Compare before the usual course-specific path. Displacement based at EFD38.
new=old[:6]+bytes.fromhex('0c4007406400')+struct.pack('>h',0xf2670-0xefd38)+bytes.fromhex('4a7900100e60661a0c40012064144ef9000fbf18')
put(0xefd2c,new,old)
assert b[32:38]==bytes.fromhex('4a79001006dc'),b[:40].hex()
put(0x866,bytes.fromhex('4ef9000f26904e714e71'),bytes.fromhex('4a79001006dc6600fc3e'))
from tableau import build
build(art,free)
end=asm("finale")
assert len(end)<=0x2ffff0-0x2ff280
put(0x2ff280,end,bytes(len(end)))
put(0x88da,bytes.fromhex('4eb9002ff280'),bytes.fromhex('4eb9002fe610'))
print('Fin',len(end),'octets')
np.array(sorted(free),'>u4').tofile('stock-final.bin')
cart[4096:4096+len(p)]=np.frombuffer(p,'>u2').astype('<u2').tobytes()
cart[44:77]=b'VENTURI FRANCE 25 V1.02 MVS'.ljust(33,b'\0')
from musique import integrate
integrate(cart)
assert len(cart)==len(original)
Path("film.neo").write_bytes(cart)
Path("film.sha").write_text(sha(cart)+"\n")
print(sha(cart))





