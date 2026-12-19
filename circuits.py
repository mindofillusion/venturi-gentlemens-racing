"""Lecture des tables de conduite, indépendante du libellé et du pilote."""
import configparser,csv,json,sys,hashlib,unicodedata,re
from pathlib import Path
import numpy as np
from prenois import shape
names=json.loads(Path('essais/circuits.json').read_text())
bases=['Montlhéry','Dijon-Prenois','Pau','Saint-Cloud','Pont Normandie','Viaduc Millau','Bords de Loire','Côte de Dinard','Vignes Bourgogne','Alpilles','Cols de Savoie','Piémont Alsace','Le Mans']
def ascii_name(name):
    return unicodedata.normalize("NFKD",name).encode("ascii","ignore").decode()
def teams(blob):
    # cp at setup + motion tables are banked independently.
    p=np.frombuffer(blob,'<u2',0x480000,4096).astype('>u2').tobytes()
    cp=[0x8c2cd0]+[int.from_bytes(p[a-4:a],'big')+0x600000 for a in range(0xeffc8,0xf098d,250)]+[0x8ff600]
    gp=[0xfccd8]+[int.from_bytes(p[a-4:a],'big')+0x300000 for a in range(0xf0022,0xf09e7,250)]
    gp.append(gp[6])
    assert len(cp)==len(gp)==13
    for i,(x,y) in enumerate(zip(cp,gp)):
        c=np.frombuffer(p,'u1',122,x).astype(int)-16
        h=np.frombuffer(p,'i1',122,y).astype(int)
        assert not (h%2).any() and not h.sum() and max(abs(h))<=6 and max(abs(c))<=8
        yield c,-h//2
def adapt(curve):
    # VTC1 classic export encodes [-6,6]. Keep signed curvature and
    # distribute the surplus in the closest segment of the same turn.
    c=curve.clip(-6,6)
    for k in np.flatnonzero(c!=curve):
        amount=abs(curve[k]-c[k])
        sign=int(np.sign(c[k]))
        for i in sorted(range(len(c)),key=lambda j:abs(j-k)):
            if np.sign(c[i])!=sign:continue
            val=min(6-abs(c[i]),amount)
            c[i]+=sign*val
            amount-=val
            if not amount:break
        assert not amount
    assert sum(c)==sum(curve) and max(abs(c))<=6
    return c
def export():
    rom=Path("film.neo").read_bytes()
    assert hashlib.sha256(rom).hexdigest()==Path("film.sha").read_text().strip()
    out=Path('Traces')
    out.mkdir(exist_ok=True)
    data=json.loads(Path('essais/courbes.json').read_text())
    plan,turns,height=shape("Dijon-Prenois",122)
    with (out/"Geometrie.csv").open("w",encoding='utf-8-sig',newline="") as f:
        writer=csv.writer(f,delimiter=";")
        writer.writerow(['ID','Nom 0.9','Nom 0.95','Segment','Courbe ROM','Pente ROM','Courbe VTC','Courbe miroir'])
        for i,(c,h) in enumerate(teams(rom)):
            assert np.array_equal(c,np.array(data[i][1])[::16])
            if i==1:
                assert np.array_equal(turns,c) and np.array_equal(height,h)
                print("Dijon-Prenois, courbes et pentes du modèle de référence, 122/122")
            v=adapt(c)
            cfg=configparser.ConfigParser()
            cfg.read("modele.vtc",encoding="utf-8-sig")
            cfg['circuit_ferme']['nom']=ascii_name(names[i])
            cfg['circuit_ferme']['decor']='ville' if i in (2,3) else 'stands' if i in (1,12) else 'beton'
            cfg['vgr095']={'index':str(i),'source':'geometrie','adaptations':','.join(map(str,np.flatnonzero(c!=v)))}
            for j in range(122):
                k=f's{j:03}'
                row=cfg['segments'][k].split(',')
                cfg['segments'][k]=','.join([str(v[j]),str(h[j])]+row[2:])
                writer.writerow([i,bases[i],names[i],j,c[j],h[j],v[j],-c[j] if i!=12 else ''])
            if any(c!=v):print(i,names[i],cfg['vgr095']['adaptations'])
            fn=out/f"{i:02}-{ascii_name(names[i]).replace(' ','-')}.vtc"
            with fn.open("w",encoding="utf8") as file:cfg.write(file,space_around_delimiters=False)
    assert len(list(out.glob("*.vtc")))==13
    print("Série vérifiée",len(names),len(names)*122)
if __name__=="__main__":export()

