// Run with Node from the project root. PixelFX (MIT) is vendored with the game.
// Render straight down for the floor, along the camera for the falling lance.
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { fit, Rng, TAU, sparkle } from '../assets/vendor/pixelfx-main/pixelfx-main/src/core/index.js';
import { renderFrames, spriteSheet, save } from '../assets/vendor/pixelfx-main/pixelfx-main/tools/lib/fxlib.mjs';

const polar = (a, r, side = 0) => [Math.cos(a)*r - Math.sin(a)*side, Math.sin(a)*r + Math.cos(a)*side];
const out = t => 1 - Math.pow(1 - Math.min(1, t), 3);

function dial(p, u, c, fade) {
  const r = 28 + 52*out(u*2.4);
  p.glowRing(0, 0, r, 9, c[2], fade);
  for (let i = 0; i < 12; i++) {
    const a = i*TAU/12;
    const head = polar(a, r+6);
    const left = polar(a, r-10, -5);
    const right = polar(a, r-10, 5);
    const tail = polar(a, r*(i%3 ? 0.64 : 0.25));
    p.poly([head, left, tail], c[5], fade);
    p.poly([head, right, tail], c[3], fade);
    p.glow(...head, 10, c[3], fade);
    for (let j = 1; j < 5; j++) {
      const b = a+j*TAU/60;
      p.line(...polar(b,r-5), ...polar(b,r), c[4], fade);
    }
    const b = a+u*0.9;
    p.arc(0,0,r-14,2,b,b+0.42,c[4],fade);
    p.arc(0,0,r-19,1,a+0.04,a+0.48,c[3],fade);
  }
  // Counter-rotating escapement inside the twelve stationary hour marks.
  for (let i = 0; i < 8; i++) {
    const a = i*TAU/8-u*2.4;
    p.arc(0,0,r*0.4,4,a,a+0.62,c[3],fade);
    p.arc(0,0,r*0.4+4,5,a+0.12,a+0.48,c[4],fade);
  }
}

function fracture(p, u, c, fade, rng) {
  const reach = out(u*4.5);
  for (let i = 0; i < 13; i++) {
    let a = i*TAU/13, start = polar(a, 6);
    for (let j = 1; j <= 7; j++) {
      a += rng.range(-0.14,0.14);
      const end = polar(a,(j*10+rng.range(5,15))*reach);
      const branch = polar(a+0.23, (j*10+11)*reach);
      p.beam(...start,...end,5-j*0.48,c[0],fade);
      p.glowLine(...start,...end,6,c[2],fade);
      p.beam(...start,...end,2.6-j*0.26,c[u<0.24 ? 5 : 3],fade);
      if (j%3 === 0) p.line(...start,...branch,c[4],fade);
      start = end;
    }
    const r = 14+out(u*2.6)*68;
    p.arc(0,0,r,4*fade,a,a+0.32,c[4],fade);
  }
}

function bloom(p, u, c, fade) {
  for (let layer = 0; layer < 2; layer++) {
    const r = (layer ? 56 : 86)*(0.27+0.73*out(u*(layer ? 2 : 3)));
    for (let i = 0; i < 8; i++) {
      const a = i*TAU/8 + (layer ? 0.39-u*0.8 : u*0.8);
      const tip = polar(a,r), base = polar(a,r*0.21);
      for (const sign of [-1,1]) {
        const shoulder = polar(a,r*0.66,r*0.17*sign);
        const root = polar(a,r*0.38,r*0.14*sign);
        p.poly([base,root,shoulder,tip],c[1],0.55*fade);
        p.polyline([base,root,shoulder,tip],c[sign<0 ? 4 : 3],fade);
        p.glowLine(...shoulder,...tip,7,c[2],fade);
      }
      p.line(...polar(a,r*0.55),...tip,c[5],fade);
      sparkle(p,...tip,5*fade,c[5],c[3],fade);
    }
  }
}

function collapse(p, u, c, fade) {
  const core = 6+26*(1-u);
  p.disc(0,0,core,c[0],fade);
  p.glowRing(0,0,core,10,c[3],fade);
  for (let i = 0; i < 6; i++) {
    const a = i*TAU/6+u*5;
    for (let j = 0; j < 32; j++) {
      const v = j/32;
      const r = core+(1-v)*53*(1-u*u);
      const b = a+v*1.7;
      p.beam(...polar(b,r),...polar(b+0.056,r-1.6*(1-u*u)),1+v*5,c[2+Math.floor(4*v)],fade);
      p.glow(...polar(b,r),9,c[2],fade*0.32);
    }
    p.arc(0,0,core,2,a,a+0.9,c[5],fade);
  }
}

function lance(p, u, c, fade, rng) {
  const h = 154*(1-u*u), w = 14*fade;
  p.glowLine(0,0,0,-h,20,c[2],fade);
  p.poly([[0,0],[-w,-h*0.52],[0,-h],[w,-h*0.52]],c[3],fade);
  p.beam(0,0,0,-h,5*fade,c[5],fade);
  for (let i = 0; i < 20; i++) {
    const x = rng.range(-56,56);
    const y = -out(u)*rng.range(30,155);
    p.line(x,y,x,y+Math.min(-y,18*fade),c[i%2+3],fade);
  }
  for (const sign of [-1,1]) {
    const x = sign*(16+38*out(u*2));
    p.poly([[0,0],[x,-h*0.45],[x*0.45,-h*0.09]],c[2],fade);
    p.line(0,0,x,-h*0.45,c[5],fade);
  }
  sparkle(p,0,-h*0.52,34*fade,c[5],c[3],fade);
  p.glow(0,0,18,c[3],fade);
}

export function effect(name) {
  const vertical = name === 'lance';
  const drawShape = {dial, fracture, bloom, collapse, lance}[name];
  const meta = {
    name: 'Boss '+name, desc: 'Impact on the locked target, scattering sparks as it fades.',
    tags: ['boss','impact'], size: vertical ? [128,192] : [192,192],
    origin: vertical ? [64,174] : [96,96], duration: 0.8, fps: 30, loop: false, bg: 'dark',
    options: {palette: ['#120c22','#4a365d','#a09ac2','#dad4ee','#fffaff','#ffffff'], seed: 18},
  };
  function draw(p, t, o) {
    const u = t/meta.duration;
    if (u >= 1) return;
    const c = fit(o.palette,6), rng = new Rng(o.seed), fade = 1-u*u;
    drawShape(p,u,c,fade,rng);
    if (vertical) return;
    p.glow(0,0,58,c[4],1.4*Math.max(0,1-u*5));
    for (let i = 0; i < 54; i++) {
      const a = rng.range(0,TAU);
      const d = rng.range(38,88);
      const v = Math.min(1,u*rng.range(1,2));
      const r = d*(name === 'collapse' ? 1-v : out(v));
      const end = polar(a,r);
      p.line(...polar(a,r-11*(1-v)),...end,c[4],1-v);
      p.glow(...end,5,c[3],1-v);
    }
  }
  return {meta,draw};
}

export function exportImpacts() {
  for (const name of ['dial','fracture','bloom','collapse','lance']) {
    const mod = effect(name), id = 'bosses/'+name;
    const fx = {id, mod, meta: mod.meta};
    const sheet = spriteSheet(fx, renderFrames(fx,{actor:false}), name);
    const dest = join('assets/effects/pixelfx',id,name);
    save(dest+'.png', sheet.png);
    save(dest+'.json', JSON.stringify(sheet.json,null,1)+'\n');
  }
}
if (typeof process !== "undefined" && process.argv[1] === fileURLToPath(import.meta.url)) exportImpacts();
