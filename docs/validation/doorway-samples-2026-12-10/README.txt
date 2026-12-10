Doorway sample validation — 2026-12-10

Scope: isolated visual/interaction samples only. No Castle, Castle_B2, Basement_3 or Garden map scene was changed. No teleport, unlock, encounter or save connection was made.

Files: state-check.gd.txt is the private test script; capture.gd.txt is the private rendered-capture script. state.log and render.log are the final run outputs. render-errors.log has only three KayKit texture UID fallback warnings caused by the minimal copied project; no Script Error, Shader Error or missing texture. The four PNGs are 1280x720 Compatibility rendered states from this build.

Final tests: Godot 4.7.2 headless state check, 13/13, exit 0. Initial Castle closed and solid; closed and partly-open center raycasts hit the fixed blocker; open center raycast clears; hinge reaches intermediate and fully open angles; repeated and reversed calls settle; occupying the passage defers closing, leaving it permits closing and restores collision. Independent Magic instances initialize inactive/active, activate/deactivate without changing the other. Render run exit 0, no script/shader errors; four images inspected.

Final occupied-passage fixture body uses Player's source collision layer 2 and mask 9 from scenes/player/player.tscn; SafeClosingArea uses layer 2. This is a CharacterBody3D stand-in, not the entire Player scene.

Intermediate finding: initial leaf width 1.52 m left an approximately 0.08 m center seam, and closed-center raycast failed. Updated visual and collider widths to 1.56 m; final closed and open raycasts passed.

Still to verify after design review: real Player collision/traversal and camera occlusion at production locations; swing direction relative to each room; placement into real map scene; performance with several active portals. No independent art acceptance recorded.
