import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const library = join(root, 'assets/vendor/pixelfx-main/pixelfx-main');
const fxlib = await import(pathToFileURL(join(library, 'tools/lib/fxlib.mjs')).href);

const PALETTES = {
  lightningBlade: ['#1c1133', '#432078', '#7c3aed', '#a855f7', '#e879f9', '#facc15', '#fef08a', '#ffffff'],
  fireMagma: ['#260a08', '#6b180e', '#b93110', '#ea580c', '#f97316', '#fbbf24', '#fef08a', '#ffffff'],
  iceCryo: ['#061b33', '#0b3c5d', '#0284c7', '#38bdf8', '#7dd3fc', '#bae6fd', '#e0f2fe', '#ffffff'],
  windEmerald: ['#05261b', '#065f46', '#059669', '#10b981', '#34d399', '#6ee7b7', '#d1fae5', '#ffffff'],
  windWave: ['#052e22', '#047857', '#10b981', '#34d399', '#a7f3d0', '#fef08a', '#fef9c3', '#ffffff'],
};

const EXPORTS = [
  // Basic attacks
  { source: 'ice/ice-lance', destCat: 'projectiles', destName: 'lightning-sword', opts: { palette: PALETTES.lightningBlade } },
  { source: 'lightning/spark-arc', destCat: 'lightning', destName: 'spark-arc', opts: { palette: PALETTES.lightningBlade } },
  { source: 'arcane/spell-charge', destCat: 'fire', destName: 'fire-charge', opts: { palette: PALETTES.fireMagma } },
  { source: 'fire/fireball', destCat: 'fire', destName: 'fireball', opts: {} },
  { source: 'explosions/small-explosion', destCat: 'explosions', destName: 'small-explosion', opts: {} },
  { source: 'fire/meteor', destCat: 'fire', destName: 'meteor', opts: {} },
  { source: 'arcane/arcane-beam', destCat: 'ice', destName: 'cryo-beam', opts: { palette: PALETTES.iceCryo } },
  { source: 'ice/ice-lance', destCat: 'ice', destName: 'ice-lance', opts: {} },
  { source: 'ice/ice-crystal', destCat: 'ice', destName: 'ice-crystal', opts: {} },
  { source: 'projectiles/energy-disc', destCat: 'wind', destName: 'wind-chakram', opts: { palette: PALETTES.windEmerald } },
  { source: 'projectiles/plasma-shot', destCat: 'wind', destName: 'sound-wave', opts: { palette: PALETTES.windWave, size: 7 } },
  // Redesigned Z skills
  { source: 'nature/tornado', destCat: 'wind', destName: 'wind-vortex', opts: { palette: PALETTES.windEmerald } },
  { source: 'arcane/rune-circle', destCat: 'fire', destName: 'magma-sigil', opts: { palette: PALETTES.fireMagma } },
  { source: 'fire/flame-pillar', destCat: 'fire', destName: 'flame-pillar', opts: {} },
  { source: 'lightning/tesla-coil', destCat: 'lightning', destName: 'tesla-coil', opts: { palette: PALETTES.lightningBlade } },
];

const lines = [];
for (const entry of EXPORTS) {
  const fx = await fxlib.loadEffect(entry.source);
  const r = fxlib.renderFrames(fx, {
    actor: false,
    options: entry.opts && Object.keys(entry.opts).length > 0 ? entry.opts : undefined,
  });
  const dstDir = join(root, 'assets/effects/pixelfx', entry.destCat, entry.destName);
  mkdirSync(dstDir, { recursive: true });
  const sheet = fxlib.spriteSheet(fx, r, entry.destName);
  fxlib.save(join(dstDir, `${entry.destName}.png`), sheet.png);
  fxlib.save(join(dstDir, `${entry.destName}.json`), JSON.stringify(sheet.json, null, 2) + '\n');
  fxlib.save(join(dstDir, 'contact.png'), fxlib.contactSheet(fx, r, { max: 16 }));
  writeFileSync(
    join(dstDir, 'palette.json'),
    JSON.stringify({ source: entry.source, opts: entry.opts || {} }, null, 2) + '\n'
  );
  const msg = `Exported ${entry.destCat}/${entry.destName} (${r.frames.length}f, ${r.w}x${r.h}) from ${entry.source}`;
  lines.push(msg);
  console.log(msg);
}
writeFileSync(join(root, 'assets/effects/pixelfx/arcane-export-manifest.txt'), lines.join('\n') + '\n');
