// node compare-map.cjs raw/ref_map.log raw/final_map.log
const assert = require('node:assert/strict');
const fs = require('node:fs');

function load(file) {
  const log = fs.readFileSync(file, 'utf8');
  assert.doesNotMatch(log, /ERROR:|^FAIL/m, file);
  assert.match(log, /^CHECK_ERRORS 0$/m, file);
  const lines = log.split(/\r?\n/);
  const walls = lines.filter(line => line.startsWith('WALL '));
  const floors = lines.filter(line => line.startsWith('FLOOR '));
  const effects = lines.filter(line => line.startsWith('CHECK '));
  for (const group of [walls, floors, effects]) assert.equal(group.length, 4, file);
  return {walls, floors, effects};
}

const reference = load(process.argv[2]);
const candidate = load(process.argv[3]);
assert.deepEqual(reference.floors, candidate.floors, 'Floor transforms, textures or layers changed');
assert.deepEqual(reference.effects, candidate.effects, 'Checkpoint, shadow or preview counts changed');
for (const [i, line] of candidate.walls.entries()) {
  const [, name, born, covered] = line.match(/^WALL (\S+) born=(\d+) covered=(\d+) /);
  assert.equal(covered, born, name + ' walls outside cover');
  assert.equal(reference.walls[i], line.replace(/covered=\d+/, 'covered=0'), name + ' wall or camera mismatch');
  console.log(name, 'matched', born, 'walls and', candidate.floors[i].match(/marks=(\d+)/)[1], 'marks');
}
