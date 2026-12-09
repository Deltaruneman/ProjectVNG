# Evolved skeleton assets

Built-in ImageGen, two calls, transparent_background=true. Exact prompts: prompts.md. References: existing assets/monsters/skeleton/Fantasy Skeleton Enemies/Skeleton Warrior.png and Skeleton Mage.png. No external assets downloaded or license claims added.

Final project images:
- assets/monsters/skeleton/evolved/skeleton_grandwarrior.png
- assets/monsters/skeleton/evolved/skeleton_grandmage.png

Both1586x992transparent sheets use8columns×5rows,8frames per idle/walk/attack/hurt/death state. Generated PNGs copied unchanged from ImageGen outputs; no raster postprocessing. grid-analysis.json records80nonempty frame bounds/alpha counts. author-resources.ps1 scans existing PNGs and writes text Godot scenes/libraries; it does not generate/edit images. For a changed sheet, regenerate through ImageGen and rerun authoring after inspecting the new grid.

Native consuming scenes: scenes/enemies/skeleton/skeleton_grandwarrior.tscn and skeleton_grandmage.tscn. These inherit existing AI/stats/colliders. Optional B2 SealedArchive encounter includes both forms. They are separately authored visual variants; there is no automatic evolution/progression trigger.

Native results/limits/visuals: docs/validation/skeleton-parry-2026-12-04/README.md. Human aesthetic acceptance remains pending; no teammate sign-off claimed.
