/* cat A 스프라이트 리컬러 → D (모카, 갈색) 세트
   회파랑 계열(hue 170~300 또는 저채도 회색) 픽셀만 따뜻한 갈색으로 hue 시프트.
   사용: node tools/recolor.js */
const zlib=require('zlib'),fs=require('fs'),path=require('path');
const SRC='assets/cats', PREFIX='A_', NEW='D_';

function readP(f){const b=fs.readFileSync(f);let p=8;const ch=[];
 const w=b.readUInt32BE(16),h=b.readUInt32BE(20);
 while(p<b.length){const l=b.readUInt32BE(p),t=b.toString('ascii',p+4,p+8);
  if(t==='IDAT')ch.push(b.slice(p+8,p+8+l));p+=12+l;}
 const raw=zlib.inflateSync(Buffer.concat(ch)),st=w*4+1,o=Buffer.alloc(w*h*4);
 for(let y=0;y<h;y++){const f2=raw[y*st],r=raw.slice(y*st+1,(y+1)*st),
  pv=y?o.slice((y-1)*w*4,y*w*4):Buffer.alloc(w*4),cu=Buffer.alloc(w*4);
  for(let x=0;x<w*4;x++){const a=x>=4?cu[x-4]:0,bb=pv[x],c=x>=4?pv[x-4]:0,v=r[x];let res;
   if(f2===0)res=v;else if(f2===1)res=v+a;else if(f2===2)res=v+bb;
   else if(f2===3)res=v+((a+bb)>>1);
   else{const pp=a+bb-c,pa=Math.abs(pp-a),pb=Math.abs(pp-bb),pc=Math.abs(pp-c);
    res=v+(pa<=pb&&pa<=pc?a:(pb<=pc?bb:c));}
   cu[x]=res&255;}
  cu.copy(o,y*w*4);}
 return {w,h,px:o};}

function rgb2hsl(r,g,b){r/=255;g/=255;b/=255;
 const mx=Math.max(r,g,b),mn=Math.min(r,g,b),l=(mx+mn)/2,d=mx-mn;
 let h=0,s=0;
 if(d>0){s=d/(1-Math.abs(2*l-1));
  if(mx===r)h=60*(((g-b)/d)%6);else if(mx===g)h=60*((b-r)/d+2);else h=60*((r-g)/d+4);}
 if(h<0)h+=360;return[h,s,l];}
function hsl2rgb(h,s,l){const c=(1-Math.abs(2*l-1))*s,x=c*(1-Math.abs((h/60)%2-1)),m=l-c/2;
 let r=0,g=0,b=0;
 if(h<60){r=c;g=x}else if(h<120){r=x;g=c}else if(h<180){g=c;b=x}
 else if(h<240){g=x;b=c}else if(h<300){r=x;b=c}else{r=c;b=x}
 return[Math.round((r+m)*255),Math.round((g+m)*255),Math.round((b+m)*255)];}

function crc(b){let t=crc.t;if(!t){t=crc.t=[];
 for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xEDB88320^(c>>>1):c>>>1;t[n]=c>>>0;}}
 let c=0xFFFFFFFF;for(let i=0;i<b.length;i++)c=t[(c^b[i])&255]^(c>>>8);
 return(c^0xFFFFFFFF)>>>0;}
function ch2(t,d){const l=Buffer.alloc(4);l.writeUInt32BE(d.length);
 const td=Buffer.concat([Buffer.from(t),d]);const cc=Buffer.alloc(4);
 cc.writeUInt32BE(crc(td));return Buffer.concat([l,td,cc]);}
function writeP(f,w,h,px){
 const ih=Buffer.alloc(13);ih.writeUInt32BE(w,0);ih.writeUInt32BE(h,4);ih[8]=8;ih[9]=6;
 const raw=Buffer.alloc((w*4+1)*h);
 for(let y=0;y<h;y++){raw[y*(w*4+1)]=0;px.copy(raw,y*(w*4+1)+1,y*w*4,(y+1)*w*4);}
 fs.writeFileSync(f,Buffer.concat([
  Buffer.from([137,80,78,71,13,10,26,10]),ch2('IHDR',ih),
  ch2('IDAT',zlib.deflateSync(raw)),ch2('IEND',Buffer.alloc(0))]));}

let n=0;
for(const f of fs.readdirSync(SRC)){
 if(!f.startsWith(PREFIX)||!f.endsWith('.png'))continue;
 const im=readP(path.join(SRC,f));
 for(let i=0;i<im.px.length;i+=4){
  if(im.px[i+3]<40)continue;
  const r=im.px[i],g=im.px[i+1],b=im.px[i+2];
  let[h,s,l]=rgb2hsl(r,g,b);
  const greyish=(h>=170&&h<=300)||s<0.12;
  if(greyish){
   // 회파랑 → 모카 브라운: hue ~24, 채도 올리고 명도 약간 조정
   const nl=Math.min(0.9,Math.max(0.08,l*1.02));
   const ns=Math.min(0.75,Math.max(s,0.32));
   const[nr,ng,nb]=hsl2rgb(24,ns,nl);
   im.px[i]=nr;im.px[i+1]=ng;im.px[i+2]=nb;
  }
 }
 writeP(path.join(SRC,f.replace(PREFIX,NEW)),im.w,im.h,im.px);
 n++;
}
console.log('recolored',n,'files A_* -> D_*');
