"""Indexed animation data for the final podium. No changes to the garage."""
import numpy as np
from codec import decode
def compile_motion(art,tile):
    profile=decode(art[0x4b710:0x4b740]).reshape(12,64,16).transpose(1,0,2).reshape(64,192)
    y,x=np.indices(profile.shape)
    # Keep a sharp contact patch under the tyres and the sill.
    profile[(profile==0)&(((x-95.5)/95)**2+((y-57)/5)**2<=1)]=1
    np.array([tile(a) for a in np.split(profile[48:],12,axis=1)],'>u2').tofile('sol.bin')
    phases=[]
    for phase in range(32):
        face=profile.copy()
        angle=phase*np.pi/16
        cs,sn=np.cos(angle),np.sin(angle)
        for cx in (32.5,144.5):
            dx,dy=x-cx,y-46
            radius=dx*dx+dy*dy
            drum=radius<=8.65**2
            # Only the spokes rotate. Tyre shading and the contact patch stay put.
            u=np.rint(cx+dx[drum]*cs+dy[drum]*sn).astype(int)
            v=np.rint(46-dx[drum]*sn+dy[drum]*cs).astype(int)
            face[drum]=profile[v,u]
            side=(radius>8.65**2)&(radius<=13.3**2)
            face[side&(profile>=14)]=3
            # Two red tyre markings follow the rim.
            for phi,length in [(.87,2.1),(-1.28,1.7)]:
                ang=angle+phi
                mark=side & (np.abs(dx*np.cos(ang)+dy*np.sin(ang)-11.55)<.68) & (np.abs(dy*np.cos(ang)-dx*np.sin(ang))<length)
                face[mark]=14
        assert np.all((face==0)==(profile==0))
        for col in (1,2,8,9):
            for row in (2,3):
                phases.append(tile(face[row*16:(row+1)*16,col*16:(col+1)*16]))
    np.array(phases,'>u2').tofile('rotation.bin')
    # 8 mixtures, 4 flutter phases. Palette 12 already contains the tricolour.
    papers=[]
    for i,(c,k) in enumerate([(10,15),(13,11),(14,15),(11,13),(15,14),(12,10),(14,13),(13,15)]):
        for frame in range(4):
            block=np.zeros((16,16),'u1')
            for j,(xx,yy,col) in enumerate(((2,2+i%4,c),(10+i%3,11-i%3,k))):
                p=(frame+i+2*j)%4
                pts=(((0,0),(1,0),(2,0),(0,1),(1,1)),((0,0),(1,1),(2,2)),((1,0),(1,1),(0,2),(1,2)),((0,1),(1,0),(2,0)))[p]
                for a,b in pts:
                    block[yy+b,xx+a]=col
                    if not j or i%3==0:
                        block[yy+b,xx+a+1]=col
                if not j and p in (0,2):
                    block[yy,xx+(p==2)]=15 if col in (11,10,12) else col
            papers.append(tile(block))
    np.array(papers,'>u2').tofile('papier.bin')
    # X centre, Y delay, sway offset and paper type. Layers of 16 sprites.
    seeds=[]
    for i in range(48):
        seeds.extend((3+((i%16)*15+(i//16)*6)%240,(i*97+11*(i//16))%256,(i*43)%128,8*((5*i+i//16)%8)))
    np.array(seeds,'u1').tofile('averses.bin')
    t=np.arange(128)*np.pi/64
    np.rint(5*np.sin(t)+2*np.sin(3*t)).astype('i1').tofile('vent.bin')

