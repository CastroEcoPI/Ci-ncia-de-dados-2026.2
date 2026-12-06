function iniciarAtlas(D){
 const $=s=>document.querySelector(s), ns="http://www.w3.org/2000/svg";
 const fmt=(v,n=1)=>v==null?"—":Number(v).toLocaleString("pt-BR",{minimumFractionDigits:n,maximumFractionDigits:n});
 const pct=p=>fmt(p*100)+"%";
 const C=D.cities, byId=new Map(C.map(c=>[c.id,c])), polygons=new Map();
 const age=$("#idade"), mode=$("#camada"), city=$("#cidade");
 age.min=D.ages[0];age.max=D.ages[1];age.value=35;
 for(const c of [...C].sort((a,b)=>a.name.localeCompare(b.name,"pt-BR")))city.add(new Option(c.name,c.id));
 city.value=C.find(c=>c.name==="Teresina").id;
 function prob(c,a){let eta=D.b[0]*a/10+D.b[1]*c.income/100+D.b[2]*c.motos/10;return 1/(1+Math.exp(D.cut[1]-eta))}
 function value(c){return !c.n?null:mode.value==="observado"?c.k/c.n:prob(c,+age.value)}
 function cor(v){if(v===null)return "#d2d4ce";return "rgb("+[228,244,228].map((x,i)=>Math.round(x+v*([0,104,45][i]-x))).join(",")+")"}
 function svg(tag,attrs){const e=document.createElementNS(ns,tag);for(const [k,v] of Object.entries(attrs))e.setAttribute(k,v);return e}
 const map=$("#mapa"),xx=C.map(c=>c.x),yy=C.map(c=>c.y);
 map.setAttribute("viewBox",[Math.min(...xx)-12,Math.min(...yy)-12,Math.max(...xx)-Math.min(...xx)+24,Math.max(...yy)-Math.min(...yy)+24].join(" "));
 for(const c of C){
  const points=Array.from({length:6},(_,i)=>{const a=(i*60-90)*Math.PI/180;return [c.x+10*Math.cos(a),c.y+10*Math.sin(a)].join(",")}).join(" ");
  const e=svg("polygon",{points,"class":"hex"});const t=svg("title",{});e.appendChild(t);
  e.onclick=()=>{city.value=c.id;update()};map.appendChild(e);polygons.set(c.id,e);
 }
 function update(){
  const c=byId.get(city.value);age.disabled=mode.value==="observado";$("#anos").textContent=age.value+" anos";
  for(const v of C){const e=polygons.get(v.id),p=value(v);e.setAttribute("fill",cor(p));e.classList.toggle("on",v.id===c.id);e.firstChild.textContent=v.name+" · "+(p===null?"sem observações utilizáveis":pct(p))}
  $("#detalhe").innerHTML="<h3>"+c.name+"</h3><p><b>"+(c.n?pct(value(c)):"Sem estimativa")+"</b> · "+(mode.value==="observado"?"proporção observada":"probabilidade estimada aos "+age.value+" anos")+"</p><p>"+c.n+" condutores na amostra · "+c.k+" graves ou mortos<br>Renda per capita: R$ "+fmt(c.income,2)+"<br>Motocicletas por mil habitantes: "+fmt(c.motos)+"</p>";
 }
 [age,mode,city].forEach(el=>el.addEventListener("input",update));update();
 const g=$("#curva");const med=vals=>{vals.sort((a,b)=>a-b);let m=Math.floor(vals.length/2);return vals.length%2?vals[m]:(vals[m-1]+vals[m])/2};
 const ref={income:med(C.flatMap(c=>Array(c.n).fill(c.income))),motos:med(C.flatMap(c=>Array(c.n).fill(c.motos)))};
 const sx=a=>55+(a-D.ages[0])/(D.ages[1]-D.ages[0])*575,sy=p=>180-150*p;
 const label=(x,y,s)=>{let t=svg("text",{x,y,"font-size":13});t.textContent=s;g.appendChild(t)};
 for(let i=0;i<=4;i++){const p=i/4;g.appendChild(svg("line",{x1:55,x2:632,y1:sy(p),y2:sy(p),stroke:"#ccd6cf"}));label(9,sy(p)+4,Math.round(p*100)+"%")}
 const pts=[];for(let a=D.ages[0];a<=D.ages[1];a++){pts.push(sx(a)+","+sy(prob(ref,a)));if(a%10===0)label(sx(a)-8,201,a)}
 g.appendChild(svg("polyline",{points:pts.join(" "),fill:"none",stroke:"#124f88","stroke-width":4}));label(278,225,"Idade (anos)");
}
