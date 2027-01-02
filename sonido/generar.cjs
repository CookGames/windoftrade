// Compone la música y los efectos del juego y los escribe como WAV mono.
// Uso: node sonido/generar.cjs. El resultado es siempre el mismo.
const fs=require('fs'),path=require('path')
const RATE=22050, TAU=Math.PI*2
let seed=7
const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
const noise=()=>rnd()*2-1
const hz=m=>440*2**((m-69)/12)
const blank=s=>new Float32Array(Math.round(s*RATE))

// Suma un sonido en una posición. Lo que sobra por el final entra por el principio: los bucles no se cortan.
function mix(out,sound,at,gain=1,wrap=true){
 const from=Math.round(at*RATE)
 for(let i=0;i<sound.length;i++){
  const k=from+i
  if(k<out.length)out[k]+=sound[i]*gain
  else if(wrap)out[k%out.length]+=sound[i]*gain
 }
}
function low(x,cut){const a=1-Math.exp(-TAU*cut/RATE);let y=0;return x.map(v=>y+=a*(v-y))}
function high(x,cut){const l=low(x,cut);return x.map((v,i)=>v-l[i])}

// Cuerda pulsada de Karplus-Strong, con afinación fraccionaria.
function pluck(midi,length,bright=0.5){
 const f=hz(midi),period=RATE/f-0.5,size=Math.ceil(period)+2,ring=new Float32Array(size)
 let last=0
 for(let i=0;i<size;i++){last+=(noise()-last)*(0.25+bright*0.6);ring[i]=last}
 const out=blank(length),line=new Float32Array(out.length)
 const keep=Math.pow(0.001,1/(f*Math.min(length*1.1,2.6)))
 for(let i=0;i<out.length;i++){
  if(i<size-2)line[i]=ring[i]
  else{const p=i-period,k=Math.floor(p),t=p-k,a=line[k]*(1-t)+(line[k+1]||0)*t,b=(line[k-1]||0)*(1-t)+line[k]*t;line[i]=(a+b)/2*keep}
  out[i]=line[i]*Math.min(1,i/30)*Math.min(1,(out.length-i)/600)
 }
 return low(out,3600)
}
function flute(midi,length,soft=1){
 const out=blank(length+0.12),f=hz(midi);let phase=0,air=0
 for(let i=0;i<out.length;i++){
  const t=i/RATE,env=Math.min(1,t/0.07)*Math.min(1,Math.max(0,(length+0.1-t)/0.12))
  phase+=TAU*f*(1+0.005*Math.sin(TAU*5*t)*Math.min(1,t/0.35))/RATE
  air+=(noise()-air)*0.3
  out[i]=env*soft*(Math.sin(phase)+0.28*Math.sin(2*phase)+0.1*Math.sin(3*phase)+0.05*air)*(0.85+0.15*Math.sin(TAU*5*t+1))*0.6
 }
 return out
}
function drum(f=75,length=0.45,skin=0.25){
 const out=blank(length);let phase=0,n=0
 for(let i=0;i<out.length;i++){const t=i/RATE;phase+=TAU*f*(1+0.8*Math.exp(-t*40))/RATE;n+=(noise()-n)*0.3
  out[i]=Math.sin(phase)*Math.exp(-t*9)+n*skin*Math.exp(-t*45)}
 return out
}
// Reverberación corta. La segunda vuelta recoge la cola de la primera.
function room(x,wet=0.2){
 const sum=new Float32Array(x.length)
 for(const [d,g] of [[1116,.78],[1277,.77],[1422,.76],[1557,.75]]){
  const buf=new Float32Array(d);let k=0,l=0
  for(let turn=0;turn<2;turn++)for(let i=0;i<x.length;i++){const y=buf[k];l+=(y-l)*0.55;buf[k]=x[i]+l*g;k=(k+1)%d;if(turn)sum[i]+=y}
 }
 return x.map((v,i)=>v+sum[i]*wet*0.35)
}
function save(name,x,peak=0.8){
 let mean=0;for(const v of x)mean+=v/x.length
 x=x.map(v=>v-mean)
 // Los efectos entran y salen sin chasquido.
 if(name in effects)x=x.map((v,i)=>v*Math.min(1,i/12,(x.length-1-i)/200))
 let top=0;for(const v of x)top=Math.max(top,Math.abs(v))
 const b=Buffer.alloc(44+x.length*2)
 b.write('RIFF',0);b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22)
 b.writeUInt32LE(RATE,24);b.writeUInt32LE(RATE*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40)
 x.forEach((v,i)=>b.writeInt16LE(Math.round(v/top*peak*32767),44+i*2))
 fs.writeFileSync(path.join(__dirname,name+'.wav'),b)
 console.log(name,(x.length/RATE).toFixed(1)+' s')
}
const CHORDS={Dm:[50,57,62,65],C:[48,55,60,64],Am:[45,57,60,64],F:[41,53,60,65],G:[43,55,59,62],D:[50,57,62,66],Em:[40,55,59,64],Bm:[47,54,59,62]}

// --- Música ---
function plaza(){ // Danza en tres tiempos para los pueblos.
 const beat=60/126,half=beat/2,out=blank(32*3*beat)
 const A=[[74,2],[77,1],[76,1],[74,2],[76,2],[72,2],[67,2],[65,1],[67,1],[69,2],[74,2],[72,3],[71,1],[69,2],[74,2],[77,1],[76,1],[74,2],[76,2],[79,2],[76,2],[72,1],[74,1],[76,2],[73,2],[74,6]]
 const B=[[77,2],[81,2],[79,1],[77,1],[76,3],[74,1],[72,2],[74,2],[77,2],[76,1],[74,1],[76,4],[69,2],[77,2],[81,2],[79,1],[77,1],[79,3],[77,1],[76,2],[72,2],[76,1],[74,1],[72,1],[71,1],[74,6]]
 const chords=['Dm','C','Dm','Am','Dm','C','Am','Dm','Dm','C','Dm','Am','Dm','C','Am','Dm','F','C','Dm','Am','F','C','Am','Dm','F','C','Dm','Am','F','C','Am','Dm']
 chords.forEach((c,i)=>{const n=CHORDS[c],t=i*3*beat
  mix(out,pluck(n[0]-(n[0]>45?12:0),1.3,0.25),t,0.75)
  for(const b of [1,2])n.slice(1).forEach((m,j)=>mix(out,pluck(m,0.7,0.35),t+b*beat+j*0.014,0.24))
  mix(out,drum(95,0.3,0.3),t,0.3);mix(out,drum(150,0.16,0.6),t+2*beat,0.12)
  if(i%2)mix(out,drum(150,0.16,0.6),t+2.5*beat,0.09)})
 ;[A,A,B,B].forEach((line,part)=>{let t=part*8*3*beat
  for(const [m,n] of line){
   mix(out,pluck(m,Math.min(1.5,n*half+0.5),0.75),t+rnd()*0.008,part%2?0.34:0.6)
   if(part%2)mix(out,flute(m,n*half*0.9),t,0.3)
   t+=n*half}})
 return room(out,0.22)
}
function camino(){ // Paseo tranquilo.
 const beat=60/78,out=blank(16*4*beat)
 const chords=['G','D','Em','C','G','D','C','G','Em','Bm','C','G','Am','C','D','G']
 const tune=[[71,2],[74,2],[69,3],[71,1],[67,2],[71,2],[76,3],[74,1],[71,2],[74,1],[79,1],[78,2],[74,2],[76,2],[72,2],[71,4],[79,3],[78,1],[74,2],[71,2],[72,2],[76,2],[74,4],[72,2],[76,1],[74,1],[72,2],[67,2],[69,3],[66,1],[67,4]]
 chords.forEach((c,i)=>{const n=CHORDS[c],t=i*4*beat
  mix(out,pluck(n[0],2.6,0.2),t,0.7)
  ;[1,2,3,2,1,3,2].forEach((k,j)=>mix(out,pluck(n[k]+(j==5?12:0),1.5,0.4),t+(j+1)*beat/2+rnd()*0.012,0.34))})
 let t=0
 for(const [m,n] of tune){mix(out,flute(m,n*beat*0.93,0.8),t,0.26);t+=n*beat}
 return room(out,0.35)
}
function peligro(){ // Tensión fuera de los caminos.
 const beat=60/88,length=16*4*beat,out=blank(length)
 // Zumbido grave con ciclos enteros para que el bucle encaje.
 for(const [m,g] of [[40,0.2],[47,0.11],[52,0.05]]){
  const f=Math.round(hz(m)*length)/length,slow=Math.round(0.11*length)/length
  for(let i=0;i<out.length;i++){const t=i/RATE,p=TAU*f*t;out[i]+=g*(Math.sin(p)+0.5*Math.sin(2*p)+0.3*Math.sin(3*p)+0.15*Math.sin(5*p))*(0.65+0.35*Math.sin(TAU*slow*t+m))}}
 for(let bar=0;bar<16;bar++){const t=bar*4*beat
  for(const [b,g] of bar%4==3?[[0,.8],[1.5,.4],[2,.5],[2.5,.45],[3,.6],[3.5,.5]]:[[0,.8],[1.5,.35],[3,.5]])mix(out,drum(62,0.6,0.15),t+b*beat,g*0.8)
  const motif=[[[52,0],[53,1],[52,2]],[[47,0.5],[50,1.5]],[[52,0],[55,1],[53,2],[52,3]],[[48,0],[47,2]]][bar%4]
  if(bar%8!=7)for(const [m,b] of motif)mix(out,pluck(m+(bar>=8&&bar%2==0?12:0),2.2,0.3),t+b*beat,0.5)
  if(bar%8==4)mix(out,flute(64,beat*3,0.7),t,0.14)
  if(bar%8==5)mix(out,flute(65,beat*3,0.7),t,0.14)}
 return room(out,0.4)
}
// --- Ambiente ---
function campo(){
 const length=18,out=blank(length);let a=0,b=0
 for(let i=0;i<out.length;i++){const t=i/RATE;a+=(noise()-a)*0.06;b+=(a-b)*0.1;out[i]=b*(0.55+0.3*Math.sin(TAU*2*t/length)+0.15*Math.sin(TAU*5*t/length))*1.2}
 smooth(out)
 for(const [at,f,n,g] of [[1.2,3100,4,.1],[3.9,4200,2,.06],[6.1,2700,3,.09],[8.8,3600,6,.05],[11.5,3100,4,.1],[13.4,4600,3,.05],[16.0,2500,2,.08]])
  for(let k=0;k<n;k++){const s=blank(0.1);let p=0;for(let i=0;i<s.length;i++){const t=i/s.length;p+=TAU*f*(1+0.16*Math.sin(t*Math.PI*(1+k%2)))/RATE;s[i]=Math.sin(p)*Math.sin(Math.PI*t)**2};mix(out,s,at+k*0.15,g)}
 return room(out,0.3)
}
// Une el final con el principio de un ruido.
function smooth(x){const n=Math.round(RATE*0.8);for(let i=0;i<n;i++){const t=i/n;x[x.length-n+i]=x[x.length-n+i]*Math.cos(t*Math.PI/2)+x[n-1-i]*Math.sin(t*Math.PI/2)}}
function mar(){
 const length=14,out=blank(length);let a=0,b=0
 for(let i=0;i<out.length;i++){const t=i/RATE,wave=(0.5-0.5*Math.cos(TAU*2*t/length))**2;a+=(noise()-a)*(0.05+0.3*wave);b+=(a-b)*0.5;out[i]=b*(0.25+0.75*wave)}
 smooth(out);return out
}
function grillos(){
 const length=12,out=blank(length)
 for(const [f,every,shift,g] of [[4300,0.75,0,.5],[3850,1,0.33,.35],[4750,0.6,0.21,.22]])
  for(let t=shift;t<length;t+=every)for(let k=0;k<3;k++){const s=blank(0.045);for(let i=0;i<s.length;i++)s[i]=Math.sin(TAU*f*i/RATE)*Math.sin(Math.PI*i/s.length)**2;mix(out,s,t+k*0.06,g*(0.8+0.2*Math.sin(t*2)))}
 return room(out,0.3)
}
function lluvia(){
 const length=12,base=blank(length).map(()=>noise()),out=low(high(base,500),4200).map(v=>v*0.5)
 smooth(out)
 for(let k=0;k<500;k++){const f=900+rnd()*2200,s=blank(0.03);for(let i=0;i<s.length;i++)s[i]=Math.sin(TAU*f*(1+i/s.length*0.3)*i/RATE)*Math.exp(-i/RATE*150);mix(out,s,rnd()*length,0.1+rnd()*0.2)}
 return out
}
// --- Efectos ---
const shape=(s,f)=>{const o=blank(s);for(let i=0;i<o.length;i++)o[i]=f(i/RATE,i/o.length);return o}
const bell=(f,s=0.5)=>shape(s,t=>(Math.sin(TAU*f*t)+0.5*Math.sin(TAU*f*2.76*t)*Math.exp(-t*9)+0.25*Math.sin(TAU*f*5.4*t)*Math.exp(-t*18))*Math.exp(-t*8)*Math.min(1,t*900))
function sweep(from,to,s,tone=1){let p=0;return shape(s,(t,u)=>{p+=TAU*(from*(to/from)**u)/RATE;return (Math.sin(p)+tone*0.3*Math.sin(2*p))*Math.sin(Math.PI*Math.min(1,u*1.0))**0.6*(1-u)})}
function tune(notes,step,make,s){const o=blank(s);notes.forEach((m,i)=>mix(o,make(m),i*step,0.5,false));return o}
const effects={
 paso1:()=>low(shape(0.11,t=>noise()*Math.exp(-t*55)+0.5*Math.sin(TAU*95*t)*Math.exp(-t*50)),900),
 paso2:()=>low(shape(0.11,t=>noise()*Math.exp(-t*48)+0.5*Math.sin(TAU*80*t)*Math.exp(-t*46)),700),
 tajo:()=>high(low(shape(0.2,(t,u)=>noise()*Math.sin(Math.PI*u)**2),2600),700),
 golpe:()=>shape(0.2,t=>noise()*0.6*Math.exp(-t*45)+Math.sin(TAU*(150-260*t)*t)*Math.exp(-t*20)),
 critico:()=>{const o=shape(0.45,t=>noise()*0.7*Math.exp(-t*30)+Math.sin(TAU*(120-120*t)*t)*Math.exp(-t*12));mix(o,bell(1250,0.4),0,0.35,false);return o},
 muerte:()=>{const o=sweep(330,70,0.5);mix(o,low(shape(0.4,t=>noise()*Math.exp(-t*9)),900),0.05,0.8,false);return o},
 dano:()=>{const o=sweep(230,110,0.24);mix(o,low(shape(0.15,t=>noise()*Math.exp(-t*30)),1400),0,0.9,false);return o},
 moneda:()=>{const o=blank(0.5);mix(o,bell(1870,0.25),0,0.6,false);mix(o,bell(2490,0.42),0.07,0.7,false);return o},
 boton:()=>low(shape(0.06,t=>Math.sin(TAU*620*t)*Math.exp(-t*80)+0.3*noise()*Math.exp(-t*160)),2400),
 nivel:()=>room(tune([62,66,69,74,78,81],0.09,m=>pluck(m+5,0.9,0.8),1.5),0.3),
 logro:()=>{const o=blank(2);[[67,0],[67,.14],[67,.28],[72,.42],[76,.42],[79,.7],[84,.7],[76,.7]].forEach(([m,t])=>{mix(o,pluck(m,1.2,0.85),t,0.5,false);mix(o,flute(m,t<.42?0.1:t<.7?0.22:0.7),t,0.22,false)});return room(o,0.3)},
 pieza:()=>room(tune([79,83,86,91,95],0.055,m=>bell(hz(m),0.5),0.9),0.3),
 derrota:()=>room(tune([62,58,55,50],0.24,m=>pluck(m,1.4,0.4),2),0.35),
 obra:()=>{const o=blank(0.75);for(const t of [0,0.2,0.4]){mix(o,bell(540,0.2),t,0.3,false);mix(o,shape(0.1,u=>noise()*Math.exp(-u*60)+Math.sin(TAU*210*u)*Math.exp(-u*40)),t,0.8,false)}return o}
}
for(const [name,make] of Object.entries({plaza,camino,peligro,campo,mar,...effects,grillos,lluvia}))save(name,make())
