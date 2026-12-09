# Player spawn and Brimstone beam

User-selected pixelfx `spawn/respawn-beam`, from `assets/vendor/pixelfx-main/pixelfx-main/src/fx/spawn/respawn-beam.js`. MIT license: `assets/effects/pixelfx/LICENSE-pixelfx.txt`. The upstream effect credits Sprite Fusion holy-light, MIT, Copyright (c) 2026 Hugo Duprez. Its beam slam, strands, rings and floor sparks are preserved.

Reproduce: run `node tools/export_respawn_beam.mjs` from repository root. Export options are in export-options.json. Width23px (stock15), glow1.15, seed12,128x450px frames,76frames at30fps, pivot(64,436), non-looping. Runtime world half extent2.8m and playback1.15x (~2.2s). Broad cyan-white pillar, floor shock rings and particles; short existing configurable camera impulse at0.32/1.15s.

The documented actor option supplies a transparent floor seed, keeping the rising scan bar and completion particles without embedding the preview's stock humanoid. The actual Foxy body is retained in Godot. No character art, upstream code, slash or ice-shield asset is modified. PNG uses RGBA transparency and nearest filtering in BattleVFX; JSON pivot/fps/frame rectangles drive playback. Final contact sheet and actual rendered evidence: docs/validation/brimstone-in-place-2026-12-03/.

Final user direction: column extends beyond the top of the screen so its cap is hidden. Exporter creates an in-memory height-only variant (TOPY -136 -> -436; retract distance150 ->450), retaining source width/rings and pixel proportions. Upstream source is unchanged; variant imports resolve to local library files. Actual rendered top-bound assertions accompany screenshots.
