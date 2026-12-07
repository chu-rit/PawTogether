// 정적 서버 — build/web 서빙 (웹 export 로컬 테스트용)
const http=require('http'),fs=require('fs'),path=require('path');
const ROOT=process.argv[2]||'build/web';
const PORT=+(process.argv[3]||8570);
const MIME={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm',
 '.pck':'application/octet-stream','.png':'image/png','.ico':'image/x-icon',
 '.json':'application/json','.css':'text/css','.worklet.js':'text/javascript'};
http.createServer((req,res)=>{
 let p=decodeURIComponent(req.url.split('?')[0]);
 if(p==='/')p='/index.html';
 const f=path.join(ROOT,p);
 fs.readFile(f,(e,d)=>{
  if(e){res.writeHead(404);res.end('nf');return;}
  res.writeHead(200,{'Content-Type':MIME[path.extname(f)]||'application/octet-stream',
   'Cross-Origin-Opener-Policy':'same-origin',
   'Cross-Origin-Embedder-Policy':'require-corp'});
  res.end(d);
 });
}).listen(PORT,()=>console.log('http://localhost:'+PORT));
