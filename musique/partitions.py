from puce import Song, RATE
from pathlib import Path
import numpy as np,sys,json
# The numbers following a pitch are durations in sixteenths.
# "-" is a rest, "^" a scoop, "~" a held vibrato, "*" an accent.
def midi(s):
 return 12*(1+int(s[-1]))+{'C':0,'C#':1,'D':2,'D#':3,'Eb':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'A':9,'Bb':10,'B':11}[s[:-1]]
def lead(s,t,line,volume=0,j=3):
 pos=0
 for token in line.split():
  n,d=token.split(':')
  d=int(d)
  if n!='-':
   start=t+pos*s.sp+2
   s.play(start,j,midi(n.strip('^~*')),d*s.sp-(1 if d<=2 else 3),volume-2*('*' in n),-1.6 if '^' in n else 0,'~' in n)
  pos+=d
 assert pos==16,(line,pos)

# Four-bar fanfare. The refrain rephrases the title's 0,5,7,14 pickup.
honour=[
('F','C5:3 F5:3 A5:2 C6~:6 A5:2'),
('G','B5:3 A5:3 G5:2 D5:4 G5:4'),
('Am','^E5~:7 -:1 A4:2 C5:2 E5:2 G5:2'),
('G','D5:3 B4:3 G4:2 -:2 G4:2 A4:2 B4:2'),
# Refrain
('C','*E5:5 F5:2 ^G5~:7 B5:2'),
('G','C6:3 B5~:5 G5:3 D5:3 -:2'),
('Am','E5:3 -:1 G5:3 A5:4 C6:3 B5:2'),
('Em','G5~:6 -:1 E5:5 B4:2 D5:2'),
('F','^A5~:6 G5:3 E5:3 F5:4'),
('C','E5:3 G5:3 C6~:7 -:3'),
('Dm','A5:4 F5:3 D5:4 E5:2 F5:3'),
('G','G5~:8 -:2 D5:2 E5:2 D5:2'),
# Response
('C','C5:3 E5:3 G5:2 B5:3 A5:3 G5:2'),
('Em','E5~:6 B4:2 D5:2 E5:3 -:3'),
('F','F5:3 A5:3 C6:2 D6~:5 C6:3'),
('G','^B5~:7 G5:3 D5:3 B4:3'),
('Am','C5:2 E5:2 A5:3 B5:1 C6:4 B5:2 A5:2'),
('D','F#5:6 E5:2 D5~:6 -:2'),
('F','A4:2 C5:2 F5:3 G5:1 A5:4 G5:2 F5:2'),
('G','^G5:5 D5:3 B4:3 D5:3 -:2'),
# Half-time, piano and bass
('Am','-:2 E5:2 G5:3 C6~:8 -:1'),
('Em','B5~:6 -:2 G5:3 E5:3 D5:2'),
('F','C5:4 -:2 A4:2 C5~:6 -:2'),
('C','G4~:9 -:3 G4:2 E4:2'),
('Dm','F4:3 A4:3 D5:2 E5:4 F5:4'),
('Am','E5:3 C5:3 A4~:8 -:2'),
('Bb','F5:4 D5:2 F5:2 Bb5:5 A5:3'),
('G','G5~:6 -:2 D5:2 G5:2 A5:2 B5:2'),
# Ascending pre-chorus
('F','C6~:7 -:1 A5:3 C6:2 A5:3'),
('G','B5:4 G5:3 D5:2 G5~:6 -:1'),
('Em','E5:3 G5:3 B5:2 D6:3 B5:3 G5:2'),
('Am','^C6~:9 -:1 B5:3 A5:3'),
('Dm','F5:4 E5:2 D5:2 A4:2 D5:2 F5:2 A5:2'),
('Em','G5:3 B5:3 E6~:6 D6:2 B5:2'),
('F','A5:2 G5:2 F5:2 E5:2 D5:2 C5:2 A4:2 G4:2'),
('G','B4:3 D5:3 G5:2 A5:2 B5:2 D6:2 -:2'),
# Guitar solo
('Am','^E6~:7 C6:2 B5:1 A5:2 G5:2 E5:2'),
('G','D5:2 E5:2 G5:2 A5:1 B5:1 D6:4 B5:2 G5:2'),
('F','A5:3 -:1 ^C6~:6 A5:2 F5:2 E5:2'),
('Em','G5:3 E5:3 B4:2 D5:2 E5:2 G5:2 B5:2'),
('Dm','A5:2 F5:2 E5:1 D5:1 C5:2 D5~:6 -:2'),
('F','A4:2 C5:1 D5:1 F5:2 A5:2 C6:3 A5:3 F5:2'),
('G','G5~:6 B5:2 D6:2 E6:2 D6:2 B5:2'),
('G','G5:3 D5:3 B4:2 -:4 G4:2 B4:2'),
# Reprise and turnaround
('C','*E5:5 F5:2 ^G5~:7 B5:2'),
('G','C6:3 B5~:5 G5:3 D5:3 -:2'),
('Am','E5:3 -:1 G5:3 A5:4 C6:3 B5:2'),
('Em','G5~:6 -:1 E5:5 B4:2 D5:2'),
('F','F5:3 A5:3 C6:2 D6:3 C6:3 A5:2'),
('G','B5:3 D6:3 G5~:8 -:2'),
('C','^C6~:11 -:1 E5:2 G5:2'),
('G','D5:3 B4:3 G4:2 -:2 G4:2 B4:2 D5:2')]
sarthe=[
# Dawn, stadium fanfare
('Em','*E4:3 B4:3 E5~:8 D5:2'),
('C','^G5~:7 -:1 E5:4 D5:2 C5:2'),
('Am','A4:3 C5:3 E5:2 A5:4 G5:2 E5:2'),
('B','F#5:4 D#5:2 B4:2 -:4 F#4:2 B4:2'),
# Main motif in minor
('Em','^G4:5 A4:2 B4~:7 D5:2'),
('D','E5:3 D5~:5 A4:4 F#4:2 A4:2'),
('C','G4:3 -:1 B4:3 D5:4 E5:3 D5:2'),
('G','B4~:7 -:1 G4:4 D4:4'),
('Am','A4:3 C5:3 E5~:7 D5:3'),
('Em','B4~:6 G4:2 B4:3 E5:3 B4:2'),
('C','C5:4 B4:2 G4:2 E4:2 G4:2 C5:2 E5:2'),
('B','D#5~:7 -:1 F#5:3 D#5:3 B4:2'),
# Open road
('Em','^E5~:8 -:2 B4:2 E5:2 F#5:2'),
('C','G5:5 E5:2 B4:1 C5~:6 -:2'),
('G','D5:3 G5:3 B5~:6 A5:2 G5:2'),
('D','F#5:4 D5:3 A4:3 D5:3 F#5:3'),
('Am','^A5~:7 G5:3 E5:3 C5:3'),
('C','G5:4 E5:2 C5:2 G4:2 C5:2 E5:2 G5:2'),
('D','F#5:3 A5:3 D6~:8 A5:2'),
('B','^B5~:7 -:1 F#5:2 D#5:2 B4:2 F#4:2'),
# Night crossing
('Em','E4~:10 -:2 B4:2 D5:2'),
('Bm','F#5~:6 D5:2 B4:4 -:4'),
('C','E5:6 D5:2 C5:4 B4:2 G4:2'),
('G','D4~:10 -:2 D4:2 B3:2'),
('Am','C4:4 E4:3 A4:1 C5:4 E5:4'),
('Em','B4:5 G4:2 B4:1 E5~:7 -:1'),
('F','F5:3 E5:3 C5:2 A4:2 C5:2 F5:2 A5:2'),
('B','F#5:3 D#5:3 B4:2 -:2 F#4:2 A4:2 B4:2'),
# Last lap, relative major
('G','D5:3 G5:3 B5~:8 A5:2'),
('D','A5:3 F#5:3 D5:2 F#5:4 A5:4'),
('Em','^B5:5 A5:2 G5:3 F#5:2 E5:4'),
('C','G5~:8 -:2 E5:2 G5:2 A5:2'),
('Am','C6:3 A5:3 E5:2 C5:2 E5:2 A5:2 C6:2'),
('G','B5:4 G5:3 D5:1 B4:4 D5:2 G5:2'),
('C','E5:3 G5:3 C6:2 B5:2 A5:2 G5:2 E5:2'),
('D','^A5~:7 -:1 F#5:2 G5:2 A5:2 B5:2'),
# Home
('Em','*G5:5 A5:2 B5~:7 D6:2'),
('D','E6:3 D6~:5 A5:4 F#5:2 A5:2'),
('C','G5:3 -:1 B5:3 D6:4 E6:3 D6:2'),
('G','B5~:7 -:1 G5:4 D5:4'),
('Am','C6:4 B5:2 A5:2 G5:3 E5:3 D5:2'),
('B','F#5:3 B5:3 D#6~:6 B5:2 F#5:2'),
('Em','^E6~:8 B5:2 G5:2 E5:4'),
('B','D#5:3 B4:3 F#4:2 -:2 B3:2 D#4:2 F#4:2')]


