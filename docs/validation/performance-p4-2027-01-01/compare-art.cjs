// Usage: node compare-art.cjs old.log new.log
const fs = require('node:fs');
const assert = require('node:assert/strict');
const retained = ['forest_path', 'crypt', 'costumes', 'casting'];

function read(file) {
  const raw = fs.readFileSync(file, 'utf8');
  assert.doesNotMatch(raw, /ERROR:|SCRIPT ERROR|^FAIL/m, file);
  assert.match(raw, /^ART_END 131$/m, file);
  const frames = Array.from(raw.matchAll(/^ART_FRAME (\S+) (\S+) (\d+) (\d+)$/gm));
  assert.equal(frames.length, 131, file);
  const keys = frames.map(([,group,shot,hash]) => [group,shot,hash]);
  assert.equal(new Set(keys.map(([group,shot]) => group + '/' + shot)).size, 131, file);
  assert.ok(new Set(keys.map(row => row[2])).size > 100, 'Check for blank frames');
  const us = frames.map(row => Number(row[4])).sort((a,b) => a-b);
  const memory = Object.fromEntries(Array.from(raw.matchAll(/^ART_MEM (\S+) (\d+) (\[.*\])$/gm),
    ([,key,bytes,images]) => [key,{bytes:Number(bytes), images:JSON.parse(images)}]));
  console.log(file, 'n', frames.length, 'p95 ms', us[Math.ceil(0.95 * us.length)-1]/1000,
    'max ms', us.at(-1)/1000, 'start MiB', (memory.start.bytes/1048576).toFixed(2));
  return {keys,memory};
}

const baseline = read(process.argv[2]);
const final = read(process.argv[3]);
assert.deepEqual(final.keys, baseline.keys, 'Rendered sample hashes differ');
for (const group of ['story_sprites','chapter_art','void_art','ending_art']) {
  assert.ok(final.memory[group].images.length > retained.length, group + ' did not request art');
  assert.deepEqual(final.memory[group + '_freed'].images, retained, 'Textures held after ' + group);
}
assert.equal(baseline.memory.start.images.length, 11);
assert.deepEqual(final.memory.start.images, retained);
const saved = (baseline.memory.start.bytes - final.memory.start.bytes) / 1048576;
assert.ok(saved > 0, 'No reduction in texture memory');
console.log('Matched 131 samples and 4 releases. Texture MiB saved at start', saved.toFixed(2));

const path = require('node:path');
function images(name) {
  const log = fs.readFileSync(path.join(__dirname, 'raw', name + '.log'), 'utf8');
  assert.doesNotMatch(log, /ERROR:|SCRIPT ERROR|^FAIL/m, name);
  assert.match(log, /^ART_IMAGES_END 10$/m, name);
  const lines = log.split(/\r?\n/).filter(line => line.startsWith('ART_IMAGE '));
  assert.equal(lines.length, 10, name);
  return lines.map(line => line.split(' cached=')[0]);
}
const original = images('p3-pixelswin');
for (const name of ['p4-pixelswin', 'p3-pixelsweb', 'p4-pixelsweb']) {
  assert.deepEqual(images(name), original, 'Decoded images differ in ' + name);
}
console.log('Matched 10 decoded textures in all 4 packs.');
