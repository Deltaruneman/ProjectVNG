// Inspect the unencrypted Godot 4.7 (PCK format 4) Web pack without running it.
// Usage: node tools/audit_web_pack.mjs <pack.pck> [report.json]
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const [, , filename, output] = process.argv;
if (!filename) throw new Error('Usage: node tools/audit_web_pack.mjs <pack.pck> [report.json]');
const root = path.resolve(import.meta.dirname, '..');
const bytes = fs.readFileSync(filename);
if (bytes.toString('ascii', 0, 4) !== 'GDPC' || bytes.readUInt32LE(4) !== 4) {
  throw new Error('Expected a Godot PCK format 4 file');
}
if (bytes.readUInt32LE(20) & 1) throw new Error('Encrypted pack directory is not supported');
const fileBase = Number(bytes.readBigUInt64LE(24));
let cursor = Number(bytes.readBigUInt64LE(32));
const count = bytes.readUInt32LE(cursor);
cursor += 4;
const entries = [];
for (let i = 0; i < count; i++) {
  const length = bytes.readUInt32LE(cursor);
  cursor += 4;
  const packedPath = bytes.toString('utf8', cursor, cursor + length).replaceAll('\0', '');
  cursor += length;
  const offset = Number(bytes.readBigUInt64LE(cursor)) + fileBase;
  const size = Number(bytes.readBigUInt64LE(cursor + 8));
  const md5 = bytes.toString('hex', cursor + 16, cursor + 32);
  const flags = bytes.readUInt32LE(cursor + 32);
  cursor += 36;
  if (offset < fileBase || offset + size > bytes.length) throw new Error(`Invalid entry: ${packedPath}`);
  entries.push({ path: packedPath, source: packedPath, offset, size, md5, flags });
}
if (cursor !== bytes.length) throw new Error('Unexpected bytes after pack directory');

const sources = new Map();
function scanImports(directory) {
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    if (['.git', '.godot', '.agents', '.codex', 'builds', 'exported'].includes(entry.name)) continue;
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) scanImports(absolute);
    else if (entry.name.endsWith('.import')) {
      const source = path.relative(root, absolute.slice(0, -7)).replaceAll('\\', '/');
      const text = fs.readFileSync(absolute, 'utf8');
      for (const match of text.matchAll(/res:\/\/(\.godot\/imported\/[^"\r\n]+)/g)) {
        sources.set(match[1], source);
      }
    }
  }
}
scanImports(root);
for (const entry of entries.filter(entry => entry.path.endsWith('.remap'))) {
  const text = bytes.toString('utf8', entry.offset, entry.offset + entry.size);
  const destination = text.match(/path="res:\/\/([^"\r\n]+)"/);
  if (destination) sources.set(destination[1], entry.path.slice(0, -6));
}
const groups = {};
for (const entry of entries) {
  entry.source = sources.get(entry.path) || entry.path;
  const depth = entry.source.startsWith('assets/') ? 3 : 2;
  const group = entry.source.split('/').slice(0, depth).join('/');
  groups[group] = (groups[group] || 0) + entry.size;
}
const report = {
  filename: path.resolve(filename),
  bytes: bytes.length,
  sha256: crypto.createHash('sha256').update(bytes).digest('hex'),
  entries: entries.length,
  groups: Object.fromEntries(Object.entries(groups).sort((a, b) => b[1] - a[1])),
  files: entries.sort((a, b) => a.source.localeCompare(b.source)),
};
if (output) fs.writeFileSync(output, JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify({
  ...report,
  groups: Object.fromEntries(Object.entries(report.groups).slice(0, 25)),
  files: undefined,
}, null, 2));
