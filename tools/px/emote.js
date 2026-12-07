/* 이모티콘 아이콘 생성기 — usage: node tools/px_emote.js
   각 아이콘은 24×24 투명 배경 PNG → assets/emote/<id>.png */
const {execSync}=require("child_process");
const fs=require("fs"),path=require("path");

function grid(W,H){ var g=[]; for(var y=0;y<H;y++)g.push(new Array(W).fill(".")); return g; }
function px(g,x,y,c){ x=Math.round(x); y=Math.round(y);
  if(y>=0&&y<g.length&&x>=0&&x<g[0].length) g[y][x]=c; }
function rect(g,x0,y0,w,h,c){ for(var y=y0;y<y0+h;y++)for(var x=x0;x<x0+w;x++)px(g,x,y,c); }
function circ(g,cx,cy,r,c,fill){ for(var y=0;y<g.length;y++)for(var x=0;x<g[0].length;x++){
  var d=Math.sqrt((x-cx)*(x-cx)+(y-cy)*(y-cy));
  if(fill?d<=r:(d<=r&&d>r-1.4)) px(g,x,y,c); } }
function out(g,pal,name){
  var rows=g.map(r=>r.join(""));
  var fp=path.join(__dirname,"em_"+name+".js");
  fs.writeFileSync(fp,"module.exports={w:"+g[0].length+",h:"+g.length+
    ",pal:"+JSON.stringify(pal)+",rows:"+JSON.stringify(rows)+"};\n");
  execSync("node "+path.join(__dirname,"..","px.js")+" "+fp+" "+
    path.join(__dirname,"..","..","assets","emote",name+".png"),{stdio:"inherit"});
}

/* ---- look: 눈 (👀 관찰) ---- */
(function(){
  var g=grid(24,24);
  // 아몬드 눈: 중심(11,12) 가로 반경 10 세로 6
  for(var y=0;y<24;y++)for(var x=0;x<24;x++){
    var dx=(x-11.5)/10, dy=(y-11.5)/5.5, d=dx*dx+dy*dy;
    if(d<=1.15&&d>0.8)px(g,x,y,"K"); else if(d<=0.8)px(g,x,y,"W");
  }
  circ(g,11,11,4.2,"B",true); circ(g,11,11,4.2,"K",false);
  circ(g,11,11,1.8,"K",true);
  px(g,10,9,"W"); px(g,9,10,"W");
  out(g,{".":null,K:"#26221f",W:"#f4f1ea",B:"#4d86b8"},"look");
})();

/* ---- move: 발바닥 (🐾 이동) ---- */
(function(){
  var g=grid(24,24);
  circ(g,11,15,5.5,"K",true); circ(g,11,15,4.2,"P",true);   // 큰 패드
  circ(g,5,7,2.8,"K",true);  circ(g,5,7,1.8,"P",true);
  circ(g,11,5,2.8,"K",true); circ(g,11,5,1.8,"P",true);
  circ(g,17,7,2.8,"K",true); circ(g,17,7,1.8,"P",true);
  out(g,{".":null,K:"#3a2028",P:"#e88ba0"},"move");
})();

/* ---- box: 상자 (📦) ---- */
(function(){
  var g=grid(24,24);
  rect(g,4,6,16,14,"K");
  rect(g,5,7,14,12,"M");
  for(var i=0;i<14;i++){ px(g,5+i,7+Math.round(i*11/13),"D"); px(g,18-i,7+Math.round(i*11/13),"D"); }
  rect(g,11,5,2,15,"L");            // 테이프 세로
  for(var x=5;x<19;x++)px(g,x,7,"B");
  out(g,{".":null,K:"#2a1708",M:"#8a5a30",D:"#4a2e14",L:"#d8b878",B:"#c98d4e"},"box");
})();

/* ---- push: 미는 손/힘 (💪) — 주먹 + 힘줄 + 동작선 ---- */
(function(){
  var g=grid(24,24);
  // 팔: 왼쪽 아래에서 오른쪽 위로 — 굵은 대각선
  for(var t=0;t<14;t++){ rect(g,3+t,17-t*0.55,4,5,"O"); }
  // 주먹: 오른쪽 위
  circ(g,15,9,5.5,"K",true); circ(g,15,9,4.3,"O",true);
  // 손가락 마디
  for(var i=0;i<3;i++)px(g,13+i*2,6,"K");
  // 동작선 3개 (오른쪽)
  rect(g,20,4,3,1,"Y"); rect(g,21,9,3,1,"Y"); rect(g,20,14,3,1,"Y");
  out(g,{".":null,K:"#5a2f14",O:"#e8a04c",Y:"#ffd94a"},"push");
})();

/* ---- together: 두 고양이 머리 (🤝 함께) ---- */
(function(){
  var g=grid(24,24);
  // 왼쪽 고양이(주황)
  px(g,4,4,"K");px(g,9,4,"K");
  rect(g,3,5,8,1,"K");
  for(var y=6;y<15;y++)for(var x=3;x<11;x++)px(g,x,y,"O");
  for(var x=3;x<11;x++){px(g,x,5,"K");px(g,x,15,"K");}
  for(var y=5;y<16;y++){px(g,3,y,"K");px(g,10,y,"K");}
  px(g,4,5,"O");px(g,9,5,"O");
  px(g,5,9,"K");px(g,8,9,"K"); px(g,6,12,"P");px(g,7,12,"P");
  // 오른쪽 고양이(회색)
  px(g,14,6,"K");px(g,19,6,"K");
  rect(g,13,7,8,1,"K");
  for(var y=8;y<17;y++)for(var x=13;x<21;x++)px(g,x,y,"G");
  for(var x=13;x<21;x++){px(g,x,7,"K");px(g,x,17,"K");}
  for(var y=7;y<18;y++){px(g,13,y,"K");px(g,20,y,"K");}
  px(g,14,7,"G");px(g,19,7,"G");
  px(g,15,11,"K");px(g,18,11,"K"); px(g,16,14,"P");px(g,17,14,"P");
  out(g,{".":null,K:"#26221f",O:"#e8a04c",G:"#8a8da0",P:"#e88ba0"},"together");
})();

/* ---- heart: 하트 (❤️) ---- */
(function(){
  var g=grid(24,24);
  var rows=["..KK....KK..",".KRRK..KRRK.","KRRRRKKRRRRK","KRRWRRRRRRRK",
            "KRRRRRRRRRRK",".KRRRRRRRRK.","..KRRRRRRK..","...KRRRRK...","....KRRK....",".....KK....."];
  for(var y=0;y<rows.length;y++)for(var x=0;x<rows[y].length;x++)px(g,x+6,y+7,rows[y][x]);
  out(g,{".":null,K:"#7a1420",R:"#e84a5f",W:"#ffb3c0"},"heart");
})();

/* ---- door: 문/출구 (🚪) ---- */
(function(){
  var g=grid(24,24);
  rect(g,7,3,10,18,"K");
  rect(g,8,4,8,16,"M");
  for(var x=8;x<16;x++)px(g,x,4,"L");
  px(g,9,12,"Y");px(g,9,13,"Y");       // 손잡이
  rect(g,9,6,6,4,"D");                 // 상단 패널
  out(g,{".":null,K:"#2a1708",M:"#8a5a30",L:"#c98d4e",D:"#5a3418",Y:"#ffd94a"},"door");
})();

/* ---- arrow: 위쪽 화살표 (방향키 공용) ---- */
(function(){
  var g=grid(24,24);
  for(var i=0;i<9;i++){ var w=1+i*2;
    for(var x=12-w/2;x<12+w/2;x++)px(g,Math.round(x),4+i,"Y"); }
  rect(g,9,13,6,7,"Y");
  for(var i=0;i<9;i++){ var w=1+i*2;
    px(g,Math.round(12-w/2),4+i,"K"); px(g,Math.round(12+w/2-1),4+i,"K"); }
  out(g,{".":null,K:"#7a5a10",Y:"#ffd94a"},"arrow");
})();

/* ---- confused: 물음표 ---- */
(function(){
  var g=grid(24,24);
  var rows=["...KKKKK...","..KK...KK..","..K.....K..","........K..",
            ".......K...",".....KKK...","....KK.....","....K......",
            "....K......","...........","....KK.....","....KK....."];
  for(var y=0;y<rows.length;y++)for(var x=0;x<rows[y].length;x++)
    if(rows[y][x]!==".")px(g,x+6,y+6,rows[y][x]);
  out(g,{".":null,K:"#4d86b8"},"confused");
})();

/* ---- cat: 고양이 얼굴 (관찰 보고용) ---- */
(function(){
  var g=grid(24,24);
  px(g,5,4,"K");px(g,6,4,"K");px(g,17,4,"K");px(g,18,4,"K");
  rect(g,4,5,16,1,"K");
  for(var y=6;y<19;y++)for(var x=4;x<20;x++)px(g,x,y,"G");
  for(var x=4;x<20;x++){px(g,x,5,"K");px(g,x,19,"K");}
  for(var y=5;y<20;y++){px(g,4,y,"K");px(g,19,y,"K");}
  px(g,6,5,"G");px(g,17,5,"G");
  px(g,8,10,"K");px(g,15,10,"K");
  px(g,11,14,"P");px(g,12,14,"P");
  px(g,10,15,"K");px(g,13,15,"K");
  out(g,{".":null,K:"#26221f",G:"#8a8da0",P:"#e88ba0"},"cat");
})();

/* ---- button: 눌림판 (관찰 보고용) ---- */
(function(){
  var g=grid(24,24);
  rect(g,4,9,16,10,"K");
  rect(g,5,10,14,8,"M");
  circ(g,11,14,4.5,"K",true); circ(g,11,14,3.4,"P",true);
  out(g,{".":null,K:"#2a1708",M:"#8a5a30",P:"#a06a35"},"button");
})();

/* ---- empty: 텅 빔 (…) ---- */
(function(){
  var g=grid(24,24);
  circ(g,5,12,1.6,"K",true); circ(g,11,12,1.6,"K",true); circ(g,17,12,1.6,"K",true);
  out(g,{".":null,K:"#8a8da0"},"empty");
})();

console.log("done");
