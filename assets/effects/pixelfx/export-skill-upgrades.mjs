// Reproducible project exports; bundled pixelfx sources remain unchanged (MIT).
// node assets/effects/pixelfx/export-skill-upgrades.mjs
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadEffect, renderFrames, spriteSheet, contactSheet, save } from '../../vendor/pixelfx-main/pixelfx-main/tools/lib/fxlib.mjs';
const root = dirname(fileURLToPath(import.meta.url));
const exports = [
  ['ui/skill-select', 'pickups/collect-burst', {seed: 24, palette: ['#5a3f40','#926d52','#cda878','#ead7a0','#fff0ce','#fff8e4']}],
  ['ui/skill-upgrade', 'arcane/mana-burst', {seed: 24, palette: ['#56334d','#9a684e','#d6a05d','#f7cd7b','#ffeab6','#fff9dd']}],
  ['fire/fire-god-impact', 'impacts/hit-spark', {seed: 24, palette: ['#431522','#8e2430','#cb3831','#fa7135','#ffbc51','#fff0a2','#fff7d4']}],
  ['wind/upgrade-gust', 'nature/leaf-storm', {seed: 24, palette: ['#123d3c','#22605d','#45978a','#70cfb2','#aeecd6','#efffec'], leaves: ['#15494a','#308675','#77d8b3','#d3ffe2']}],
  ['ice/upgrade-shatter', 'ice/snowflake-burst', {seed: 24}],
  ['lightning/upgrade-zap', 'lightning/zap-hit', {seed: 24, palette: ['#483566','#7654a0','#ac79bb','#e7bd62','#ffe291','#fff5ca','#ffffff']}],
];
for (const [id, source, options] of exports) {
  const fx = await loadEffect(source);
  const r = renderFrames(fx, {fps: 20, actor: false, options});
  const name = id.split('/')[1];
  const s = spriteSheet(fx, r, name);
  s.json.meta.projectSource = {library: 'bundled pixelfx (MIT)', source, options};
  save(join(root, id, name + '.png'), s.png);
  save(join(root, id, name + '.json'), JSON.stringify(s.json, null, 2));
  save(join(root, '../../../.tile-art-trial/skill-upgrade-fx/final', name + '.png'), contactSheet(fx, r, {max: 8, zoom: 3}));
  const repeated = renderFrames(fx, {fps: 20, actor: false, options});
  if (!Buffer.from(s.png).equals(Buffer.from(spriteSheet(fx, repeated, name).png))) throw new Error('Non-deterministic export ' + id);
  console.log(`PASS ${id}: ${r.n} frames, ${r.w}x${r.h}, deterministic, source ${source}`);
}
