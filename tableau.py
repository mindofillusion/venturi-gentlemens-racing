from pathlib import Path
import numpy as np,json
from codec import encode,ink
def build(art,free):
    frame=np.fromfile("finale.idx","u1").reshape(14,16,19,16).transpose(2,0,1,3)
    spare=np.fromfile("titre.idx","u1").reshape(16,19,16).transpose(1,0,2)
    pal=json.loads(Path("couleurs.json").read_text())
    rgb=lambda hexcode:list(bytes.fromhex(hexcode))
    np.array([ink(rgb(x)) for row in pal for x in row],'>u2').tofile('couleurs.bin')
    base=np.array(rgb(pal[0][11]))
    np.array([ink(base+(255-base)*min(i,15-i)//7) for i in range(16)],'>u2').tofile('eclat.bin')
    ids=iter(sorted(i for i in free if i>>16==1))
    cache={}
    def tile(grid):
        assert grid.min()>=0 and grid.max()<=15
        packed=encode(grid[None])
        if packed not in cache:
            i=next(ids)
            free.remove(i)
            art[i]=np.frombuffer(packed,'u1')
            cache[packed]=i&65535
        return cache[packed]
    np.array([tile(a) for a in spare],'>u2').tofile('variante.bin')
    np.array([tile(a) for column in frame for a in column],'>u2').tofile('tableau.bin')
    scenery=np.fromfile('piste.idx','u1').reshape(7,16,19,16).transpose(2,0,1,3)
    np.array([tile(a) for crop in (scenery[:,:4],scenery[:,4:]) for column in crop for a in column],'>u2').tofile('suivi.bin')
    from animer import compile_motion
    compile_motion(art,tile)
    print("Finale",len(cache),"motifs, réserve",len(free))
