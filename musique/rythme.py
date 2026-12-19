from partitions import *
def write(epic=False):
 chart=sarthe if epic else honour
 name='02-Aube-sur-la-Sarthe' if epic else '01-Tour-d-honneur'
 s=Song(name,7 if epic else 6,len(chart)-4)
 # Allow the YM to receive its initial programs before the one-shot pickup.
 pad=16
 s.intro+=pad;s.end+=pad
 s.frames.extend([[] for _ in range(pad)])
 for j,(prg,pan) in enumerate([('bass',192),('drive',128),('string' if epic else 'keys',64),('horn' if epic else 'hero',192)]):
  s.instrument(1+j,j,prg,pan)
 sp=s.sp
 for i,(ch,tune) in enumerate(chart):
  block=(i-4)//8;n=(i-4)%8
  minor=ch.endswith('m'); key=ch.rstrip('m')
  root=midi(key+'2')
  if root>43:root-=12
  tick=pad+i*sp*16
  third=3 if minor else 4
  triad=[0,third,7,12,12+third,19,24]
  half=block==2
  fill=n==7 or i==3
  punct=n==3 and block!=-1
  chorus=block in ([1,3,4] if epic else [0,3,5])
  ending=i==len(chart)-1
  if i==20:
   s.instrument(tick-3,3,'keys' if epic else 'lead',192)
  if i==28:
   s.instrument(tick-3,3,'hero',192)
  if epic and i==36:
   s.instrument(tick-3,3,'horn',192)
  if epic and i==12:
   s.instrument(tick+1,2,'keys',64)
  if epic and i in (28,):
   s.instrument(tick+1,2,'string',64)
  if epic and i==12:
   s.instrument(tick-3,3,'hero',192)
  lead(s,tick,tune,0 if not half else (-4 if epic else 1))
  # Upper voice has an independent rhythm from the left-hand guitar.
  if half:
   picking=[(0,0),(2,2),(4,3),(6,4),(8,5),(11,4),(13,3),(15,2)]
  elif i<4:
   picking=[(0,1),(3,2),(6,3),(8,4),(12,3),(14,2)]
  elif chorus:
   picking=[(0,1),(3,2),(6,4),(8,3),(11,2),(14,1)] if n%2==0 else [(0,4),(4,3),(7,2),(10,1),(12,2),(14,3)]
  else:
   picking=[(0,3),(2,2),(4,1),(6,2),(8,3),(10,4),(12,5),(14,4)]
  if epic and block==0:
   picking=[(0,2),(3,3),(6,4),(10,3),(12,2),(14,1)]
  if epic and (i<12 or i>=28):
   picking=[(0,1),(6,2),(12,3)] if n%2 else [(0,2),(8,1)]
  for index,(pos,deg) in enumerate(picking):
   span=(picking[index+1][0] if index+1<len(picking) else 16)-pos
   s.play(tick+pos*sp+(5 if pos==0 and epic and i in (12,28) else 3),2,root+24+triad[deg],max(3,span*sp-3),0 if half else (-1 if not epic or (12<=i<28) else 1))
  # Guitar strokes are lightly anticipated on the upbeats.
  if i<4:
   strokes=[(0,3),(3,3),(6,2),(8,7)] if i<3 else [(0,4),(6,2)]
  elif half:strokes=[(0,7),(8,6)] if n>=4 else [(0,10)]
  elif epic and block==0:strokes=[(0,5),(6,2),(8,3),(11,2),(14,2)]
  elif block==3:strokes=[(0,3),(3,3),(6,2),(8,3),(11,3),(14,2)]
  elif chorus:strokes=[(0,6),(6,2),(8,4),(12,2),(14,2)]
  elif block==1:strokes=[(0,2),(3,1),(6,2),(8,2),(11,1),(12,2),(14,1)]
  else:strokes=[(0,2),(2,1),(4,2),(6,1),(8,3),(11,2),(14,2)]
  if ending:strokes=[(0,3),(3,3),(6,2)]
  if epic and i<4:
   strokes=[(0,7),(8,5)] if i<3 else [(0,6)]
  if epic and block==0:
   strokes=[(0,7),(8,6)]
  for pos,d in strokes:
   s.play(tick+pos*sp+1,1,root+12,d*sp-(4 if d<=2 else 3),14 if half and n<4 else 8 if half else (3 if epic and i<12 else (1 if pos%4 else -1)))
  if half:
   low=[(0,0,6),(6,7,2),(8,12,4),(12,7,2),(14,0,2)]
  elif i<4 or ending:
   low=[(0,0,3),(3,0,3),(6,7,2),(8,12,3),(11,7,3),(14,0,2)]
  elif epic:
   low=[(0,0,2),(3,0,2),(6,0,2),(8,12,2),(10,7,2),(12,0,2),(14,7,2)] if n%2 else [(0,0,2),(2,0,1),(3,0,1),(4,7,2),(6,0,2),(8,0,2),(10,0,1),(11,0,1),(12,12,2),(14,7,2)]
  elif block in (1,4):
   low=[(0,0,2),(2,0,2),(4,7,2),(6,0,2),(8,12,2),(10,0,2),(12,7,2),(14,0,2)]
  else:
   low=[(0,0,3),(3,0,2),(6,7,2),(8,12,2),(10,0,2),(12,7,2),(14,0,2)]
  if epic and i<12:low=[(0,0,6),(6,7,2),(8,12,4),(12,0,2),(14,7,2)]
  for pos,deg,d in low:
   if (ending or i==3) and pos>=8:continue
   if pos==14 and (n%2 or i<4):
    dest=chart[i+1 if i+1<len(chart) else 4][0].rstrip('m')
    target=midi(dest+'2')
    if target>43:target-=12
    deg=target-root-1
   s.play(tick+pos*sp,0,root+deg,d*sp-2,(5 if half and n<4 else 1) if pos%4==0 else (7 if half and n<4 else 3))
  kicks=[0,7,10] if not epic else [0,3,6,8,11]
  snares=[4,12]
  if half:
   kicks=[0,6,11] if n%2 else [0,10]
   snares=[8]
  elif i<4 or ending:kicks=[0,3,6,8];snares=[4,12]
  elif block==3:kicks=[0,2,6,8,10,14]
  elif n%2:kicks=[0,6,8,10,14]
  if epic and i<12:kicks=[0,6,10] if i%2 else [0,3,6,12,14];snares=[8]
  if half and n<4:
   kicks=[] if n==0 else [0] if n<3 else [0,11]
   snares=[] if n<2 else [8]
  if epic and i==0:
   kicks=[0,12]
   snares=[]
  if fill:
   snares=[4,10,12,13,15] if epic else [4,10,12,14,15]
   kicks=[0,6,8,11,14] if epic else [0,6,8,13]
  elif punct:snares+=[15]
  if i==0 or n==0 or (n==4 and not half) or i==len(chart)-2:
   s.crash(tick,13 if (n==0 or i==0) else 11)
  for k in range(16):
   h=(k%(4 if (half and n<4 or epic and i<12) else 2)==0 or (k==15 and n%2 and not half))
   if epic and i==0:h=False
   s.drums(tick+k*sp,k in kicks,k in snares,h,k%4==0)
 # Repeat the whole section once, for actual audition at the loop point.
 s.render(s.end-s.intro)
 print(s.id,'intro',round(s.intro/RATE,2),'one pass',round(s.end/RATE,2))
 return s
if __name__=='__main__':
 for i in [0,1]:write(i)
