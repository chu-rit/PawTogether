// 이모티콘 미리보기 시트 생성
const zlib=require('zlib'),fs=require('fs');
const files=process.argv.slice(2);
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
const S=30,cols=6,rows=Math.ceil(files.length/cols),ow=cols*S,oh=rows*S,out=Buffer.alloc(ow*oh*4);
for(let i=0;i<ow*oh;i++){const xx=i%ow,yy=(i/ow)|0,c=((xx>>2)+(yy>>2))%2?60:40;
 out[i*4]=c;out[i*4+1]=c;out[i*4+2]=c;out[i*4+3]=255;}
files.forEach((f,idx)=>{const im=readP(f);const ox=(idx%cols)*S+3,oy=((idx/cols)|0)*S+3;
 for(let y=0;y<im.h;y++)for(let x=0;x<im.w;x++){const si=(y*im.w+x)*4;
  if(im.px[si+3]<10)continue;
  const di=((oy+y)*ow+ox+x)*4;im.px.copy(out,di,si,si+4);}});
function crc(b){let t=crc.t;if(!t){t=crc.t=[];
 for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xEDB88320^(c>>>1):c>>>1;t[n]=c>>>0;}}
 let c=0xFFFFFFFF;for(let i=0;i<b.length;i++)c=t[(c^b[i])&255]^(c>>>8);
 return(c^0xFFFFFFFF)>>>0;}
function ch2(t,d){const l=Buffer.alloc(4);l.writeUInt32BE(d.length);
 const td=Buffer.concat([Buffer.from(t),d]);const cc=Buffer.alloc(4);
 cc.writeUInt32BE(crc(td));return Buffer.concat([l,td,cc]);}
const ih=Buffer.alloc(13);ih.writeUInt32BE(ow,0);ih.writeUInt32BE(oh,4);ih[8]=8;ih[9]=6;
const raw=Buffer.alloc((ow*4+1)*oh);
for(let y=0;y<oh;y++){raw[y*(ow*4+1)]=0;out.copy(raw,y*(ow*4+1)+1,y*ow*4,(y+1)*ow*4);}
fs.writeFileSync('tools/sheet.png',Buffer.concat([
 Buffer.from([137,80,78,71,13,10,26,10]),ch2('IHDR',ih),
 ch2('IDAT',zlib.deflateSync(raw)),ch2('IEND',Buffer.alloc(0))]));
console.log('tools/sheet.png',ow+'x'+oh);
