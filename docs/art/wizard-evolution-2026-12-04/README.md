# Solar/Lunar evolved wizard assets

Built-in ImageGen with transparent output: two generation calls using native EvilWizard1(red caster)/EvilWizard2(violet staff fighter) references, one targeted Solar alpha-cleanup edit. Exact prompt set: prompts.md. Final unmodified PNGs:

- assets/monsters/arcane/evolved/wizard_grandsolar.png —40frames,8columns×5rows:idle/walk/attack/hurt/death.
- assets/monsters/arcane/evolved/wizard_grandlunar.png —48frames,8columns×6rows:idle/walk/attack/attack2/hurt/death.

Solar crown/shoulder rays/chest disc/sun scepter and Lunar crescent diadem/silver shoulders/blue orb staff/night robes emphasize shape as well as palette. The inherited scene sprites use alpha cut0.2, so residual near-transparent RGB noise in generated PNGs does not appear in inspected native renders.

Read-only grid-analysis.json records88nonempty crops/bounds; author-resources.ps1 reads alpha and writes Godot text resources, does not edit images or maps. Separate inherited scenes in scenes/enemies/arcane preserve native AI/kind/stats/colliders/day-night rules and original impact timing. Visible height increased approximately25percent. Main B2 waves include both; optional B2 retains N204 skeleton mix with Lunar duelist. No automatic evolution or phase-exclusive spawns.

Runtime evidence/limits: docs/validation/wizard-evolution-2026-12-04/README.md.176controlled native checks pass. Human art acceptance/independent review are not claimed.
