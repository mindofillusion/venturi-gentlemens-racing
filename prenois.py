"""Centre lines measured in the direction of travel; game units are 16 samples per segment."""
from pathlib import Path
import configparser
import numpy as np
from PIL import Image,ImageDraw,ImageFont

# Digitised landmarks of the 3.801 km course, taken from the organiser's plan.
# Start is on the uninterrupted race lane, alongside the pit wall.
DIJON=[(317,479),(317,618),(317,714),(315,731),(307,746),(295,758),(281,766),(261,769),
 (243,765),(228,755),(216,739),(210,725),(207,698),(203,680),(194,659),(184,639),(181,624),
 (182,613),(188,595),(201,572),(212,549),(213,538),(210,527),(201,518),(188,514),(121,508),
 (99,505),(86,502),(79,495),(75,487),(75,476),(79,467),(87,459),(99,454),(143,446),
 (173,437),(190,429),(200,420),(204,410),(203,400),(197,389),(186,379),(166,362),
 (154,348),(149,334),(148,317),(150,303),(157,287),(169,274),(184,259),(203,242),
 (222,226),(240,216),(256,211),(269,212),(283,217),(296,226),(307,241),(314,257),
 (317,273),(317,335),(317,400)]
CASES=('Dijon-Prenois','Montlhery','Pau-ville')
def smooth(values,radius):
 weights=np.exp(-.5*(np.arange(-radius,radius+1)/(radius/2.5))**2);weights/=weights.sum()
 return sum(w*np.roll(values,i-radius,axis=0) for i,w in enumerate(weights))
def resample(points,count):
 p=np.vstack((points,points[0]));dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
 q=np.arange(count)*dist[-1]/count
 return np.stack([np.interp(q,dist,p[:,i]) for i in (0,1)],axis=1)
def shape(name,n):
 if name=='Dijon-Prenois':points=DIJON
 elif name=='Montlhery':
  a=np.linspace(0,np.pi,60);points=[(335,420),(335,250),*zip(255+80*np.cos(a),250-80*np.sin(a)),(175,570),*zip(255-80*np.cos(a),570+80*np.sin(a)),(335,420)]
 else: # Urban evocation: a square, a boulevard and two narrower streets.
  points=[(200,510),(200,300),(200,220),(212,194),(240,180),(330,180),(350,191),(358,214),(358,251),(382,270),(411,272),(430,284),(432,310),(420,326),(343,355),(319,390),(320,510),(309,534),(280,545),(224,543),(203,532)]
 center=smooth(resample(points,n*16),6)
 tangent=np.roll(center,-1,axis=0)-np.roll(center,1,axis=0)
 angle=np.arctan2(tangent[:,1],tangent[:,0]);turn=np.angle(np.exp(1j*(np.roll(angle,-1)-angle)))
 curvature=np.clip(-np.rint(np.rad2deg(turn.reshape(n,16).sum(1))/2.7),-6,6).astype(int)
 grade=np.zeros(n,dtype=int)
 if name=='Dijon-Prenois':
  # Bound the gradients to the native three levels; the signed integral closes.
  landmarks=[((317,715),-1),((207,692),-2),((183,614),-2),((211,547),-1),
             ((100,505),-1),((76,482),3),((143,446),2),((199,421),1),((157,346),0),
             ((148,316),-1),((185,258),1),((255,211),1),((317,273),2),((317,385),0)]
  changes=sorted((int(np.argmin(np.sum((center-np.array(pt))**2,axis=1)))//16,v) for pt,v in landmarks)
  for j,(start,v) in enumerate(changes):grade[start:changes[j+1][0] if j+1<len(changes) else n]=v
  # Return to the finish at the starting elevation along the long Fouine straight.
  allowed=[i for i in range(n) if curvature[i]==0 and abs(grade[i])<2]
  for i in allowed:
   if not grade.sum():break
   grade[i]-=int(np.sign(grade.sum()))
  assert grade.sum()==0
 return center,curvature,grade
