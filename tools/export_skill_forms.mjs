// Run with node tools/export_skill_forms.mjs. Uses the bundled pixelfx library (MIT).
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadEffect, renderFrames, spriteSheet, save, contactSheet } from '../assets/vendor/pixelfx-main/pixelfx-main/tools/lib/fxlib.mjs';
import { fit, sparkle } from '../assets/vendor/pixelfx-main/pixelfx-main/src/core/index.js';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const forms = {
  wind: ['nature/tornado', 'nature/leaf-storm', 'ice/blizzard-vortex',
    '042735 086472 17b3bc 8ef7dd e4ffed', '102441 007664 00cd85 b4ff68 fff284 fffff4'],
  fire: ['arcane/rune-circle', 'arcane/spell-charge', 'fire/fire-tornado',
    '30071e b31542 ff402a ff9740 fff3a0', '310623 9c0d30 f57905 ffd028 fff7ad ffffff'],
  ice: ['ice/ice-crystal', 'ice/frost-breath', 'ice/ice-crystal',
    '100e49 3237b9 8165fc b59aff cafbff', '09285c 006bd9 05d5ff 80fff8 dafffe ffffff'],
  lightning: ['lightning/tesla-coil', 'lightning/zap-hit', 'lightning/ball-lightning',
    '230742 7023bd c247fa ffa7fa fff2ff', '391663 9c3bcb f7a01b fff054 fffff9'],
};

// Orbiting stars leave curved wakes. Directional X effects carry the sparks down the beam.
function ornament(fx, form, slot, tier, palette) {
  const C = fit(palette, 8);
  const beam = slot === 'x' && ['ice', 'lightning'].includes(form);
  const sigil = slot === 'z' && form === 'fire';
  const [w,h] = fx.meta.size;
  const { sin, cos, PI } = Math;
  const mod = {meta: fx.meta, create(o) {
    const original = fx.mod.create ? fx.mod.create(o) : fx.mod;
    return {...original, draw(p,t,opts) {
      original.draw(p,t,opts);
      const u = t / fx.meta.duration;
      if (tier === 1 || (!fx.meta.loop && u >= 0.55)) return;
      const full = tier === 3 || slot === 'c';
      const count = full ? 8 : 3;
      const cy = sigil ? 0 : -h * (form === 'lightning' && slot === 'z' ? 0.46 : 0.36);
      for (let i=0; i<count; ++i) {
        const a = (i/count + u) * 2*PI;
        const r = w * (sigil ? 0.36 : 0.28);
        const at = k => {
          if (beam) {
            const x = form === 'ice' ? ((u*3 + i/count)%1)*158 : -63 + u*120;
            return [x-k*22, sin(a*3 + k*3) * (form === 'ice' ? 3+x*0.08 : 11)];
          }
          return [cos(a-k)*r, cy + sin(a-k)*r*(sigil ? 0.26 : 0.39) +
            (sigil ? 0 : sin(a*2-k) * h * 0.13)];
        };
        const [x,y] = at(0);
        const length = full ? 15 : 6;
        for (let j=1; j<=length; ++j)
          p.line(...at((j-1)*0.04), ...at(j*0.04), C[5], 0.8*(1-j/length));
        sparkle(p,x,y, (full ? 4 : 2) + cos(a*3), C[7], C[4]);
        p.glow(x,y,full ? 10 : 6,C[4],0.48);
      }
    }};
  }};
  return {...fx, mod};
}

for (const [form, sources] of Object.entries(forms)) {
  for (const [index, slot] of ['z','x','c'].entries()) {
    const source = sources[index];
    const fx = await loadEffect(source);
    for (const tier of slot === 'c' ? [1,2] : [2,3]) {
      const name = slot + tier;
      const palette = sources[slot === 'c' ? tier+2 : tier+1].split(' ').map(c => '#'+c);
      const options = {palette, seed: 20+tier};
      if (source === 'nature/leaf-storm') options.leaves = palette;
      if (source === 'ice/frost-breath') options.power = tier === 3 ? 1.6 : 1.2;
      if (source === 'ice/ice-crystal') options.height = slot === 'c' ? 54 : 34 + 5*tier;
      if (source === 'lightning/tesla-coil') options.copper = palette;
      if (source.startsWith('lightning/')) options.sparks = [...palette].reverse();
      const variant = ornament(fx,form,slot,tier,palette);
      const r = renderFrames(variant, {actor:false, fps:20, options});
      const sheet = spriteSheet(variant,r,name);
      const dest = join(root,'assets/effects/pixelfx',form,name,name);
      save(dest+'.png',sheet.png);
      save(dest+'.json',JSON.stringify(sheet.json)+'\n');
      save(join(root,'.tile-art-trial/skill1228',form+'-'+name+'.png'),contactSheet(variant,r,{zoom:1,max:4}));
    }
  }
}
