// Original indexed artwork. Each horizontal strip uses a single 4 bpp palette.
const fs=require("fs"), font=JSON.parse(fs.readFileSync("lettres.json","utf8"))
const w=304,h=224,buf=Buffer.alloc(w*h,1)
let seed=1994
function roll(n){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return Math.floor(seed*n/4294967296)}
function dot(x,y,c){x=Math.round(x);y=Math.round(y);if(x>=0&&x<w&&y>=0&&y<h)buf[y*w+x]=c}
function rect(x,y,a,b,c){for(let j=y;j<=b;j++)for(let i=x;i<=a;i++)dot(i,j,c)}
function line(x,y,a,b,c){let n=Math.max(Math.abs(x-a),Math.abs(y-b),1);for(let i=0;i<=n;i++)dot(x+(a-x)*i/n,y+(b-y)*i/n,c)}
function label(s,y,c,step=7,x=(305-s.length*step+step-5)>>1){
  for(const ch of s){let rows=Buffer.from(font[ch],"hex")
    for(let i=0;i<7;i++)for(let j=0;j<5;j++)if(rows[i]&(16>>j))dot(x+j,y+i,c)
    x+=step}
}
function spark(x,y,r,c){line(x-r,y,x+r,y,c);line(x,y-r,x,y+r,c);dot(x,y,15)}
const pals=[
'000000 060b1e 0b1634 152449 263e71 5374b3 d0e9fb 862134 c23a21 ee6622 ffaf20 ffda53 fff5a9 218dff fe374c ffffff',
'000000 080e23 121b3c 252c59 403d72 674d86 b06082 ec7468 ff9858 ffcb6b fff8c4 404a67 78839c 4ea6df e94443 ffffff',
'000000 060b1e 0e1936 202f4b 3a4b67 6a819b 91afc0 aec6de f58431 ffb82c ffdf72 ffedbb 73c2ea 268dff f63848 ffffff']
fs.writeFileSync('couleurs.json',JSON.stringify(pals.map(p=>p.split(' '))))
// Tricolour and wind-blown chequered pennants
for(let y=0;y<64;y++)for(let x=0;x<w;x++){
  let u=Math.min(x,w-1-x)
  let m=u+0.46*y
  let c=1+(y>=40)+(y>=59)
  if(m<81){let v=Math.floor((y+5*Math.sin(m*.09))/10)
    c=(Math.floor(m/11)+v)&1 ? 2:4
    if(m>64)c=m>74?3:2
    if(m>79)c=5
  }dot(x,y,c)
}
label("V E N T U R I",7,15)
for(let i=0;i<3;i++)rect(131+i*14,18,144+i*14,19,[13,15,14][i])
// Slanted championship lettering, bevels drawn at native resolution
let glyphs=[
["11111110","11000011","11000011","11111110","11000011","11000011","11111110"],
["11111110","11000011","11000011","11111110","11001100","11000110","11000011"],
["00111100","01100110","11000011","11000011","11111111","11000011","11000011"],
["11000011","11000011","11000011","11000011","01100110","01111110","00111100"],
["01111110","11000011","11000011","11000011","11000011","11000011","01111110"],
["11","11","11","11","11","00","11"]]
const gold=[]
let u=53
for(const g of glyphs){
 for(let y=0;y<28;y++)for(let x=0;x<g[0].length*4;x++)if(g[y>>2][x>>2]=='1')gold.push([u+x+Math.floor((27-y)/4),y])
 u+=g[0].length*4+5
}
for(const [x,y] of gold)rect(x-2,24+y,x+2,59-28+y,1)
for(const [x,y] of gold)dot(x,29+y,7)
for(const [x,y] of gold)dot(x,27+y,8)
for(const [x,y] of gold)dot(x,25+y,[15,12,12,12,12,12,12,11,11,11,11,11,11,12,9,9,9,10,10,10,10,10,11,11,11,11,12,15][y])
for(let x of [65,166,224])spark(x,25,4,15)
// Distant sunset, stands and the big wheel
for(let y=64;y<144;y++)rect(0,y,303,y,y<68?3:y<76?4:y<84?5:y<91?6:y<97?7:y<104?8:y<114?9:2)
for(let i=0;i<92;i++){
 let x=roll(310)-8,y=67+roll(37)
 line(x,y,x+roll(36),y,Math.max(3,buf[Math.min(x+15,303)+304*y]-1))
}
for(let y=-13;y<=13;y++)if(y<0||y%4){let a=Math.floor(Math.sqrt(169-y*y));line(155-a,104+y,155+a,104+y,10)}
for(let x=0;x<304;x++){
 let y=113-3*Math.sin(x/12)-roll(4)
 line(x,y,x,129,4)
 if(roll(2))rect(x,116-roll(5),x+2,126,2)
}
function wheel(cx,cy,r){
  let x=cx+r,y=cy
  for(let i=1;i<=24;i++){
    let t=i*Math.PI/12,dx=Math.round(r*Math.cos(t)),dy=Math.round(r*Math.sin(t))
    line(cx,cy,cx+dx,cy+dy,5);line(x,y,cx+dx,cy+dy,2)
    x=cx+dx;y=cy+dy
    rect(x-1,y,x+1,y+2,1);dot(x,y,10)
  }
  for(const d of [-1,1])for(let n=0;n<3;n++)line(cx+n-1,cy,cx+d*11+n-1,127,1)
  rect(cx-2,cy-2,cx+2,cy+2,2);dot(cx,cy,15)
}
// The sunset stays on the horizon. Keep the structures on a separate plane.
const sky=Buffer.from(buf.subarray(64*w,128*w))
rect(0,64,303,143,0)
wheel(250,98,22)
for(let i=0;i<135;i++) {
 let x=roll(304);dot(x,118+roll(5),[9,15,13,14][roll(4)])
}
for(let i=0;i<121;i++){
 let y=79+Math.floor(i*.25)
 line(i,y,i,126,2);line(i,y,i,y+2,1);dot(i,y+3,12)
 if(i%5<3)dot(i,y+4,10)
 let s=Math.floor(13-i/13)
 line(i,y+6,i,y+6+s,i%8?3:11)
 if(i%8>1)line(i,y+6,i,y+5+s,i%3?11:12)
 if(i%8===0)line(i,y+6,i,126,1)
 if(i%4==0)dot(i,121,9)
}
for(let x=5;x<105;x+=19){
 let y=79+Math.floor(x*.25)
 line(x,y-11,x,y,1)
 for(let j=0;j<9;j++)line(x+j,y-11,x+j,y-8,[13,15,14][Math.floor(j/3)])
}
for(let j of [9,76,210,293]){
 let y=j===210?94:71
 line(j,y,j,126,1);rect(j-5,y-2,j+4,y+1,1)
 for(let d=-4;d<=4;d+=2)dot(j+d,y,15)
}
for(let j=0;j<260;j++)dot(202+roll(102),116+roll(14),[1,2,11,10][roll(4)])
// Close the left end of the grandstand where it meets the crowd.
line(0,79,0,124,1);line(1,82,1,124,3)
line(119,109,119,124,1)
rect(0,125,303,143,1)
for(let j=0;j<304;j++){
 dot(j,125,12);dot(j,126,2);dot(j,128,11)
 if(j%8==0)line(j,126,j,130,3)
}
for(let k=0;k<200;k++){let x=roll(304);let y=132+roll(12);line(x,y,x+roll(15),y,roll(2)+2)}
for(let j=0;j<3;j++)for(let i=0;i<310;i++){
 let x=i-2*j
 line(x,137+j*2,x,138+j*2,(Math.floor(i/8)+j)&1?12:2)
}
rect(0,144,303,166,3);rect(0,155,303,169,2)
for(let k=0;k<205;k++){let x=roll(304);let y=144+roll(23);line(x,y,x+roll(18),y,y>154?3:4)}
const tracking=Buffer.from(buf.subarray(64*w,176*w)); tracking.fill(0,106*w)
fs.writeFileSync("piste.idx",tracking)
sky.copy(buf,64*w)
rect(0,128,303,169,1)
// Car shadow and confetti are now animated separately.
for(let x of [29,279])spark(x,42,3,11)
for(let i=0;i<3;i++)rect(0+i*101,170,i*101+100+(i===2?1:0),170,[13,15,14][i])
label("GENTLEMEN'S RACING",192,7,8)
rect(124,204,179,204,4)

function phrase(s,y,c,step){
 let x=(305-s.length*step+step-5)>>1
 label(s.replaceAll("É","E").replaceAll("È","E"),y,c,step)
 for(const ch of s){if(ch==="É"||ch==="È"){dot(x+2,y-2,c);dot(x+(ch==="É"?3:1),y-3,c)}x+=step}
}
phrase("A  /  RÉSULTATS",211,12,7)
phrase("ENDURANCE TERMINÉE",180,10,9)
fs.writeFileSync("finale.idx",buf)
rect(0,176,303,191,1)
phrase("CARRIÈRE TERMINÉE",180,10,9)
fs.writeFileSync("titre.idx",buf.subarray(176*w,192*w))
