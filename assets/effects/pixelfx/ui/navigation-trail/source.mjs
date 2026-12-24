// Original route mote, authored with the bundled MIT pixelfx painter.
import { fit, sparkle, TAU } from '../../../../vendor/pixelfx-main/pixelfx-main/src/core/index.js';
export const meta = {
  name: 'Navigation trail', desc: 'A restrained gold guiding diamond breathes in place with two orbiting pixel glints. Repeated along an existing path.',
  tags: ['ui', 'navigation', 'trail', 'loop'], size: [32, 32], origin: [16, 16],
  duration: 1.5, loop: true, fps: 12, bg: 'dark',
  options: { palette: ['#382447', '#9e663c', '#e7ae55', '#ffdc88', '#fff5ce'], seed: 24, glow: 0.2 },
};
export function draw(p, t, o) {
  const c = fit(o.palette, 5), phase = (t % meta.duration) / meta.duration * TAU;
  const breath = (1 + Math.sin(phase)) / 2;
  p.glow(0, 0, 8, c[2], o.glow * (0.6 + breath * 0.4));
  p.poly([[0,-5],[4,0],[0,5],[-4,0]], c[0]);
  p.poly([[0,-4],[3,0],[0,4],[-3,0]], c[2]);
  p.line(0,-3,-2,0,c[3]);
  sparkle(p,0,0,1 + Math.round(breath),c[4],c[3],0.15);
  for (let i=0;i<2;i++) {
    const angle=phase + i*Math.PI;
    p.dot(Math.cos(angle)*7,Math.sin(angle)*6,c[3],0.6);
  }
}
