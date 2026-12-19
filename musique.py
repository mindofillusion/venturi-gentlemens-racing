from pathlib import Path
from collections import Counter
import hashlib,subprocess,os


def read(name, intro, end, digest):
    """The listening file includes the whole repeat twice. Keep one copy."""
    d=Path(name).read_bytes()
    assert hashlib.sha256(d).hexdigest()==digest
    rows=[]
    i=0
    while i<len(d):
        n=d[i];i+=1
        rows.append(tuple(tuple(d[j:j+3]) for j in range(i,i+3*n,3)))
        i+=3*n
    print(name,len(rows),i,hashlib.sha256(d).hexdigest(),len(d)-sum(1+len(r)*3 for r in rows[end:]))
    assert i==len(d) and rows[end:]==rows[intro:end]
    return rows[:intro],rows[intro:end]


def tracks():
    # Boundaries include the initial programming ticks.
    return [
        read('01-Tour-d-honneur.reg',409,5017,
             '231e15634d32c6eff3c6eba87410786af0d61ba7215a287dcda8103cee81a428'),
        read('02-Aube-sur-la-Sarthe.reg',473,4953,
             '78d4870a6690e5ca689378ae213c324b12717973f201b7485b70b64dddd38a02'),
    ]


# A literal costs one byte. A match costs two. Find the cheapest path
# including short matches around a longer phrase, without a greedy cutoff.
def pack(x):
    assert max(x)<191
    n=len(x)
    cost=[0]*(n+1)
    take=[None]*n
    for i in reversed(range(n)):
        cost[i]=cost[i+1]+1
        take[i]=x[i:i+1],1
        for k in range(3,min(18,n-i)+1):
            j=x.rfind(x[i:i+k],max(0,i-1024),i+k-1)
            if j<0:break
            if cost[i+k]+2<=cost[i]:
                cost[i]=cost[i+k]+2
                take[i]=bytes((192+4*(k-3)+(j>>8&3),j&255)),k
    out=bytearray()
    i=0
    while i<n:
        part,k=take[i]
        out.extend(part)
        i+=k
    assert len(out)==cost[0]
    return bytes(out)

def test(block,entries,expected):
    it=iter(block)
    seq=[]
    for a in it:
        if a<191:seq.append(a)
        else:
            j=256*(a&3)+next(it)
            for _ in range(3+(a-192)//4):
                d=(len(seq)-j-1)%1024+1
                assert d<=len(seq)
                seq.append(seq[-d])
                j+=1
    it=iter(seq)
    rows=[]
    r=[]
    for a in it:
        if a==0:
            rows.append(tuple(r));r=[]
        else:
            idx=a if a<189 else 189*(a-188)+next(it)
            r.append(entries[idx-1])
    assert not r and rows==expected

def partitions():
    songs=tracks()
    rows=sum([a+b for a,b in songs],[])
    assert sum(1+len(r)*3 for r in rows)==59917 and max(map(len,rows))<=14
    entries=[e for e,n in Counter(e for r in rows for e in r).most_common()]
    assert len(entries)<567 and all(p in (0,2) for p,r,v in entries)
    dic=b''.join(bytes([p+4,r,v])for p,r,v in entries)
    Path('dict.bin').write_bytes(dic)
    # 0 terminates a tick. 1..188 are single-byte indices, 189..190
    # select the extended table, 191 restarts a block, 192..255 copy.
    lookup={e:bytes([i]) if i<189 else bytes([188+i//189,i%189]) for i,e in enumerate(entries,1)}
    size=len(dic)+12
    for name,pair in zip(('tour','aube'),songs):
        for suffix,part in zip(('','-loop'),pair):
            data=b''.join(b''.join(lookup[e] for e in r)+b'\0' for r in part)
            block=pack(data)
            test(block,entries,part)
            size+=len(block)
            Path(name+suffix+'.bin').write_bytes(block)
    return size


def integrate(cart):
    size=partitions()
    sj=os.environ.get('SJASMPLUS','sjasmplus')
    subprocess.run([sj,'--nologo','--raw=audio.bin','finales.asm'],check=True)
    b=Path('audio.bin').read_bytes()
    m=memoryview(cart)[0x921000:0x961000]
    assert bytes(m[0x8fb:0x8fe])==bytes.fromhex('c30006')
    assert bytes(m[0x9bf:0x9c9])==bytes.fromhex('3a23f8feffc82a02f87e')
    assert len(b)<=0x8000-0xb00 and not any(m[0xb00:0x8000])
    m[0x8fb:0x8fe]=bytes.fromhex('c3000b')
    m[0x9c5:0x9c8]=bytes.fromhex('c3030b')
    m[0xb00:0xb00+len(b)]=b
    print('Partitions',size,'lecteur',len(b)-size,'total',len(b),'libre',0x7500-len(b))

if __name__ == '__main__':
    size=partitions()
    assert size==14194
    print('Lossless YM2610 streams OK, bytes:',size)
