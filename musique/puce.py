import math
from pathlib import Path
HZ=8000000/144
RATE=HZ/928
# Operators are stored as 1,3,2,4, in register order.
# Feedback/algorithm, ratios, TLs, attack, decay, secondary decay, sustain/release.
patch={
'bass':(0x29,[1,1,1,1],[25,28,26,8],[31]*4,[6]*4,[4]*4,[0x39]*4),
'drive':(0x34,[2,3,2,3],[13,16,10,14],[31]*4,[9,8,7,7],[1]*4,[0x1c]*4),
'lead':(0x24,[1,0x71,1,0x31],[20,25,14,17],[31,31,31,31],[10,12,5,5],[2,2,1,1],[0x29,0x29,0x19,0x19]),
'horn':(0x24,[1,0x71,1,0x31],[23,23,13,16],[22,20,21,20],[8,7,6,6],[1]*4,[0x17]*4),
'hero':(0x10,[1,1,1,1],[26,28,25,10],[29,29,25,27],[8,5,7,6],[1]*4,[0x17]*4),
'string':(0x24,[1,0x72,1,0x31],[22,24,16,19],[18,18,18,18],[7,7,7,7],[1]*4,[0x16]*4),
'keys':(0x14,[1,0x33,1,0x31],[24,28,17,23],[30]*4,[13,15,12,11],[4]*4,[0x57,0x57,0x47,0x47]),
'bell':(12,[2,99,35,97],[26,50,12,12],[24,17,25,25],[10,6,17,24],[8,13,9,27],[10,25,100,105]),
}
voices=[(0,1,1),(0,2,2),(2,1,5),(2,2,6)]
def pitch(m):
 hz=440*2**((m-69)/12)
 f=hz*144*2**20/8000000
 b=max(0,math.ceil(math.log2(f/1930)))
 return (b<<11)|round(f/2**b)
class Song:
 def __init__(self,id,sp,measures=48,intro=4):
  self.id=id
  self.sp=sp
  self.intro=sp*16*intro
  self.end=sp*16*(intro+measures)
  self.frames=[[] for _ in range(self.end)]
  self.druminit()
  self.notes=[[] for i in range(4)]
  self.prog=[[] for i in range(4)]
 def add(self,t,p,r,v):
  if 0<=t<self.end:
   assert 0<=v<256
   self.frames[t].append((p,r,int(v)))
 def druminit(self):
  self.add(0,2,1,0x39)
  for ch,ad in enumerate([0x7a0,0x7ad,0x7ba],1):
   for j,val in enumerate([ad%256,ad>>8,(ad+12)%256,(ad+12)>>8]):
    self.add(0,2,16+ch+8*j,val)
   self.add(0,2,8+ch,[0,221,220,153][ch])
  for r,v in [(7,0x1e),(6,2),(8,0),(9,0),(10,0),(0x22,0)]:self.add(0,0,r,v)
 def crash(self,t,lv=12):
  for j,att in enumerate([0,2,3,4,5,6,7,8,9,10,14]):
   self.add(t+[0,1,3,6,10,15,20,27,34,41,49][j],0,10,max(0,lv-att))
 def drums(self,t,k=False,s=False,h=False,accent=False):
  mask=2*k+4*s+8*h
  if mask:
   if h:self.add(t,2,11,0x80+(25 if accent else 21))
   self.add(t,2,0,mask)
 def instrument(self,t,j,name,pan=192):
  self.prog[j].append((t,name,pan))
 def play(self,t,j,m,dur,vel=0,bend=0,vib=False):
  self.notes[j].append((t,int(dur),m,vel,bend,vib))
 def compile(self):
  for j,(p,c,key) in enumerate(voices):
   params={}
   pending=[]
   for time,name,pan in sorted(self.prog[j]):
    alg,*ops=patch[name]
    writes=[]
    for base,row in zip([48,64,80,96,112,128],ops):
     for i,v in enumerate(row):writes.append((base+4*i+c,v))
    writes.extend([(176+c,alg),(180+c,pan)])
    pending.append((time,name,writes))
   notes=sorted(self.notes[j])
   for a,(t,d,m,vel,bend,vib) in enumerate(notes):
    off=min(t+d,notes[a+1][0]-1 if a+1<len(notes) else self.end-1)
    assert off>t,(t,d,m,a)
    while pending and pending[0][0]<=t:
     time,name,writes=pending.pop(0)
     for aidx,(r,v) in enumerate(writes):
      self.add(time+(aidx//7 if time>15 else 0),p,r,v)
     prior=0
    if j==3:
     vel+=int(m>=79)+int(m>=83)*2
     # SSG echo placed on top of the picked note's tail.
     delay=t+int(3*self.sp)
     stop=min(self.end-1,off+int(3*self.sp))
     hz=440*2**((m-69)/12)
     period=round(125000/hz)
     self.add(delay,0,0,period%256)
     self.add(delay,0,1,period>>8)
     self.add(delay,0,8,7 if name=='hero' else 6)
     if stop>delay+4:self.add(delay+4,0,8,5)
     if stop>delay+10:self.add(delay+10,0,8,4)
     self.add(stop,0,8,0)
    if vel!=prior:
     for op in ([3] if name in ('hero','bass') else [2,3]):
      self.add(t,p,64+4*op+c,patch[name][2][op]+vel)
     prior=vel
    def tune(i,nn):
     val=pitch(nn+12-(12 if name=='drive' else 0))
     self.add(i,p,164+c,val>>8);self.add(i,p,160+c,val%256)
    tune(t,m+bend)
    self.add(t,0,40,240+key)
    if bend:
     for k in (1,2,3,4):
      if t+k<off:tune(t+k,m+bend*(4-k)/4)
    if vib:
     for k in range(t+11,off,2):tune(k,m+0.135*math.sin(math.pi*(k-t-10)/5))
    self.add(off,0,40,key)
  return self.frames
 def render(self,extra=0):
  ticks=self.compile()
  # Build a compact stream for the audition. Group register changes over spare
  # ticks on setup, silence outputs before the first note.
  def packet(row):
   return bytes([len(row)])+b''.join(bytes(r) for r in row)
  data=[]
  for t,row in enumerate(ticks):
   if len(row)>18 and t<20:
    for i in range(0,len(row),12):data.append(packet(row[i:i+12]))
   else:
    assert len(row)<=30,(t,len(row))
    data.append(packet(row))
  self.skip=len(data)-len(ticks)
  if extra: data+=data[self.intro+self.skip:self.intro+self.skip+extra]
  name=self.id
  Path(name+'.reg').write_bytes(b''.join(data))
