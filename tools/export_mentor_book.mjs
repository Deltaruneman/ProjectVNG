// Bake the mentor's hinged covers and page turns. Run with node tools/export_mentor_book.mjs.
import { writeFileSync } from 'node:fs'
import { encodePNG } from '../assets/vendor/pixelfx-main/pixelfx-main/tools/lib/png.mjs'

const width = 80, height = 58, scale = 4
const stride = width * scale * 4
const pixels = Buffer.alloc(stride * height * scale * 4 * 4)
const ink = 0x100f23, leather = 0x1a3268, blue = 0x315bac, gold = 0xe99b37
const cream = 0xffeab3, edge = 0x734339
function pose(index, degrees, turn = 0, light = 0) {
  const left = (index % 4) * width, top = Math.floor(index / 4) * height
  function bar(x, y, bottom, color) {
    for (let row = y; row <= bottom; row++) {
      if (x < 0 || x >= width || row < 0 || row >= height) throw Error('Clipped pose ' + index)
      for (let dy = 0; dy < scale; dy++) {
        const start = ((top + row) * scale + dy) * stride + (left + x) * scale
        for (let dx = 0; dx < scale; dx++) pixels.writeUInt32BE(color * 256 + 255, 4 * (start + dx))
      }
    }
  }

  // Orthographic projection. Both boards and their page blocks rotate together
  // around the spine. The exposed binding is confined to the foot and fore-edge.
  const angle = degrees * Math.PI / 180
  const span = Math.round(32 * Math.cos(angle))
  const rise = 21 * Math.sin(angle)
  for (const sign of [-1, 1]) {
    for (let i = 0; i <= span + 3; i++) {
      const x = sign < 0 ? 39 - i : 40 + i
      const u = Math.min(1, i / span)
      const curve = Math.sin(Math.PI * u)
      const foot = 44 - Math.round(rise * u + 4 * curve)
      const head = foot - 20 + Math.round(2 * u ** 3)
      const rim = i - span
      if (rim > 0) {
        // Edge-on leather ends below the top corner of the paper.
        bar(x, head + rim, foot + 6 - rim, ink)
        if (rim < 3) {
          bar(x, head + rim + 1, foot + 4 - rim, rim === 1 ? leather : blue)
          bar(x, foot - 3, foot + 3 - rim, gold)
          bar(x, foot - 3, foot - 3, 0xffe381)
        }
        continue
      }
      bar(x, head - 1, foot + 6, ink)
      bar(x, foot + 3, foot + 5, leather)
      bar(x, foot + 3, foot + 3, i > span - 5 ? gold : blue)
      bar(x, foot - 3, foot + 2, edge)
      bar(x, foot - 2, foot - 1, 0xe3b373)
      bar(x, foot + 1, foot + 1, 0xca885c)
      bar(x, head, foot - 4, edge)
      if (i && i < span) {
        const page = i < 3 ? 0xeaba7b : i === span - 1 ? 0xf7d798 : cream
        bar(x, head + 1, foot - 5, page)
        bar(x, head + 1, head + 1, 0xfff7d9)
        bar(x, foot - 5, foot - 5, 0xf1c485)
        // Two short lines of faded gold ink follow the bend of the paper.
        if (u > 0.22 && u < 0.79) {
          bar(x, head + 6, head + 6, 0xeec88b)
          if (u < 0.63) bar(x, head + 9, head + 9, 0xeec88b)
        }
        // A small gold diamond set into the leather at each corner.
        if (span >= 18 && i >= span - 4) {
          const r = 2 - Math.abs(i - span + 2)
          bar(x, foot + 3 - r, foot + 3 + r, 0xffd465)
          if (r === 2) bar(x, foot + 3, foot + 3, 0x873f2a)
        }
      }
    }
  }
  // Bookmark fixed to the hinge, independent of wing angle.
  for (let x = 36; x <= 43; x++) {
    const d = Math.min(x - 36, 43 - x)
    bar(x, 45, 56 - d, ink)
    if (d) bar(x, 46, 54 - d, d === 1 ? 0x912137 : 0xe43849)
  }

  // A single cream leaf turns from right to left, lifting clear of the block.
  if (turn) {
    const extent = Math.round(31 * Math.cos(turn))
    let previous = 40
    for (let i = 0; i <= Math.abs(extent); i++) {
      const u = i / Math.abs(extent)
      const x = extent > 0 ? 40 + i : 39 - i
      const end = 40 - Math.round(18 * Math.sin(turn) * u + 4 * Math.sin(Math.PI * u))
      bar(x, end - 17, Math.max(previous, end), ink)
      previous = end
      if (i < Math.abs(extent)) {
        bar(x, end - 16, end - 1, extent > 0 ? 0xfff4cd : 0xffdda1)
        bar(x, end - 1, end - 1, 0xd79864)
      }
    }
  }
  if (light) {
    const center = 20 - light * 2
    for (let x = 0; x < light + 4; x++) {
      const r = x === 0 ? light + 5 : Math.round((light + 4) / (x + 0.7))
      for (const col of [39 - x, 40 + x]) {
        bar(col, center - r, center + r, ink)
        if (r) bar(col, center - r + 1, center + r - 1, 0x13cedb)
        if (r > 1) bar(col, center - r + 2, center + r - 2, x < 1 ? 0xffffff : 0x6ffdf4)
      }
    }
  }
}

// Closed to open, page turn, then a pulse of light while speaking.
;[78, 66, 54, 42, 29, 18, 9, 4].forEach((angle, i) => pose(i, angle))
;[0.55, 1.28, 1.90, 2.65].forEach((angle, i) => pose(8 + i, 4, angle))
for (let i = 0; i < 4; i++) pose(12 + i, 4 + 3 * i, 0, i + 1)
writeFileSync(new URL('../levels/level_1/space_castle/book_hinge.png', import.meta.url),
  encodePNG(stride, height * scale * 4, pixels))
