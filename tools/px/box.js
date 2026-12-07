/* 밀 수 있는 나무 상자 (40×40, 배경 투명) — woodbtn 과 같은 나무 팔레트.
   네모 틀 + X자 보강대 + 중앙 패널. */
function gen(){
  var W=40,H=40,grid=[];
  for(var y=0;y<H;y++)grid.push(new Array(W).fill("."));
  function px(x,y,c){ if(x>=0&&y>=0&&x<W&&y<H) grid[y][x]=c; }
  /* 외곽 틀 6,7 ~ 33,32 (살짝 위쪽 무게) */
  var x0=6,y0=8,x1=33,y1=33;
  for(var x=x0;x<=x1;x++){ px(x,y0,"K"); px(x,y1,"K"); }
  for(var y=y0;y<=y1;y++){ px(x0,y,"K"); px(x1,y,"K"); }
  /* 내부 널빤지 */
  for(var y=y0+1;y<y1;y++)for(var x=x0+1;x<x1;x++){
    var c="M";
    if(y<y0+3)c="L"; else if(y>=y1-2)c="D";
    px(x,y,c);
  }
  /* X자 보강대 */
  for(var i=0;i<x1-x0-1;i++){
    var xa=x0+1+i, ya=y0+1+Math.round(i*(y1-y0-2)/(x1-x0-2));
    px(xa,ya,"d"); px(xa,ya+0,"d");
    var xb=x0+1+i, yb=y1-1-Math.round(i*(y1-y0-2)/(x1-x0-2));
    px(xb,yb,"d");
  }
  /* 중앙 패널 */
  for(var y=y0+8;y<=y1-8;y++)for(var x=x0+8;x<=x1-8;x++) px(x,y,"P");
  for(var x=x0+8;x<=x1-8;x++){ px(x,y0+8,"K"); px(x,y1-8,"K"); }
  for(var y=y0+8;y<=y1-8;y++){ px(x0+8,y,"K"); px(x1-8,y,"K"); }
  /* 상단 하이라이트 */
  for(var x=x0+1;x<x1;x++) px(x,y0+1,"B");
  return grid.map(function(r){return r.join("")});
}
module.exports={ w:40,h:40,
  pal:{ ".":null, K:"#2a1708", L:"#9a6432", M:"#6b4426", D:"#3d2410", d:"#4a2e14",
        B:"#c98d4e", P:"#7a4a20" },
  rows:gen() };
