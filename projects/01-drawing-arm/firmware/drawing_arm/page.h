// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
// Interface locale sans ressource externe. Un envoi correspond à un trait.
static const char PAGE[] PROGMEM = R"HTML(<!doctype html>
<html lang="fr"><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">
<title>Rwenz Lab • Bras 01</title>
<style>body{font:16px system-ui;max-width:680px;margin:auto;padding:18px;background:#f1f1f1;color:#222}
canvas{width:100%;background:white;touch-action:none;border:1px solid #aaa}
button{padding:12px;margin:4px 1px;border:0;background:#333;color:white;border-radius:5px}#stop{background:#a11}p{min-height:24px}</style>
<h2>RWENZ LAB / BRAS 01</h2>
<p id="state">Connexion…</p>
<canvas width="1000" height="650"></canvas>
<p id="note">Dessiner un trait de gauche à droite ou dans le sens voulu.</p>
<button id="home">Initialiser</button> <button id="erase">Effacer</button>
<button id="send">Tracer</button> <button id="square">Carré 40 mm</button> <button id="stop">ARRÊT</button>
<script>
const $=id=>document.getElementById(id), c=document.querySelector('canvas'),g=c.getContext('2d');
let pts=[],pen=null;
function clearPad(){g.clearRect(0,0,1000,650);pts=[];pen=null}
function add(e){
 let r=c.getBoundingClientRect(),x=Math.round(Math.min(1000,Math.max(0,(e.clientX-r.left)*1000/r.width))),y=Math.round(Math.min(650,Math.max(0,(e.clientY-r.top)*650/r.height)));
 if(pts.length&&Math.hypot(x-pts.at(-1)[0],y-pts.at(-1)[1])<3)return;
 if(pts.length>=2048)return;
 pts.push([x,y]);g.lineWidth=4;g.lineTo(x,y);g.stroke()
}
c.onpointerdown=e=>{clearPad();pen=e.pointerId;c.setPointerCapture(pen);g.beginPath();add(e)};
c.onpointermove=e=>{if(e.pointerId===pen)add(e)};
c.onpointerup=e=>{if(e.pointerId===pen){add(e);pen=null}};
c.onpointercancel=clearPad;
function simplify(a){
 if(a.length<3)return a;
 let [x,y]=a[0],[u,v]=a.at(-1),dx=u-x,dy=v-y,m=4,k=0;
 for(let j=1;j<a.length-1;j++){
 let [p,q]=a[j],t=Math.max(0,Math.min(1,((p-x)*dx+(q-y)*dy)/(dx*dx+dy*dy||1)));
 let d=Math.hypot(p-x-t*dx,q-y-t*dy);if(d>m){m=d;k=j}}
 return k?simplify(a.slice(0,k+1)).slice(0,-1).concat(simplify(a.slice(k))):[a[0],a.at(-1)]
}
async function cmd(body){try{let r=await fetch('/cmd',{method:'POST',headers:{'Content-Type':'text/plain','X-Rwenz':'1'},body});$('note').textContent=await r.text()}catch(e){$('note').textContent='Connexion perdue. Vérifier le bras.'}}
$('send').onclick=()=>{let a=simplify(pts);if(a.length<2||a.length>160){$('note').textContent='Tracer un trait plus simple (2 à 160 points).';return}
 cmd('path '+a.map(([x,y])=>[(x-500)/10,(1220-y)/10].join(' ')).join(' '))};
$('erase').onclick=clearPad;
for(let name of ['home','square','stop'])$(name).onclick=()=>cmd(name);
setInterval(async()=>{try{$('state').textContent=await(await fetch('/state',{cache:'no-store'})).text()}catch(e){$('state').textContent='Hors ligne'}},1200)
</script></html>)HTML";
