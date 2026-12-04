// Independent push-BFS over the authored fixture boards; never writes scenes or maps.
const fs = require('node:fs');
const path = require('node:path');
const key = a => a.join(',');
const add = (a, b) => [a[0] + b[0], a[1] + b[1]];
const inside = a => a.every(v => v >= 0 && v < 5);
const directions = [[0, 1], [1, 0], [0, -1], [-1, 0]];

function solve(board) {
  function reach(player, boxes) {
    const queue = [player], seen = new Set([key(player)]);
    for (let i = 0; i < queue.length; i++) {
      for (const direction of directions) {
        const next = add(queue[i], direction), id = key(next);
        if (inside(next) && !seen.has(id) &&
            !board.walls.some(x => key(x) === id) && !boxes.some(x => key(x) === id)) {
          seen.add(id);
          queue.push(next);
        }
      }
    }
    return seen;
  }
  const queue = [{ boxes: board.boxes, player: board.start, pushes: 0 }], seen = new Set();
  for (let i = 0; i < queue.length; i++) {
    const { boxes, player, pushes } = queue[i];
    if (board.goals.every(goal => boxes.some(box => key(box) === key(goal)))) {
      return { tier: board.tier, min_pushes: pushes, explored: seen.size };
    }
    const available = reach(player, boxes);
    const state = boxes.map(key).sort().join(';') + '|' + [...available].sort()[0];
    if (seen.has(state)) continue;
    seen.add(state);
    boxes.forEach((box, index) => {
      for (const direction of directions) {
        const behind = add(box, direction.map(v => -v)), target = add(box, direction), id = key(target);
        if (!available.has(key(behind)) || !inside(target) ||
            board.walls.some(x => key(x) === id) || boxes.some(x => key(x) === id)) continue;
        const next = boxes.map(x => [...x]);
        next[index] = target;
        queue.push({ boxes: next, player: box, pushes: pushes + 1 });
      }
    });
  }
  throw new Error(`Unsolvable board ${board.tier}`);
}

const boards = JSON.parse(fs.readFileSync(path.join(__dirname, 'box_puzzle_reference.json'), 'utf8'));
for (const board of boards) {
  const result = solve(board);
  if (result.min_pushes !== board.min_pushes || board.solution.length !== result.min_pushes) {
    throw new Error(`Reference mismatch for tier ${board.tier}`);
  }
  console.log(JSON.stringify(result));
}
