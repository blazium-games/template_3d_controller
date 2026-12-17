# Review: template_3d_controller (phase 2)

## What was missing or weak

- Art: the whole starter was primitives. A blue capsule walker, an orange box crate, a grey 16 m slab, and a flat blue background colour. Nothing said "crossbow" or "yard".
- The README tagline says "Orbit a walker", but the camera never orbited. It sat at (0, 4, 6) and only turned to look at the walker, so in the far corner the walker was small and half the frame was sky.
- Readability: the 12 m reach was invisible. The only way to learn you were out of range was that nothing happened.
- Feedback: no sound, no HUD, no message when a shot was refused, no pause screen (Esc froze the game silently), and a landed shot swapped to the yard in the same frame, so the hit was never seen.
- The yard was an empty slab with a box; the round refill that happens on the way there was not shown anywhere.

## What changed

- Real orbit camera: Q/E, the right stick (new actions `orbit_left/right/up/down`), or a right-button mouse drag orbit and tilt the view around the walker. Walking is relative to the view (identical to before at the starting angle, so the rules and demo distances did not move).
- Art (CC0, about 2.3 MB): KayKit Rogue with Rig_Medium idle/run/jump/throw clips and a crossbow on the hand slot, with a bolt loaded while a round is left; a deck of KayKit Prototype floor tiles with walls, barrels, boxes, and a target stand; a Quaternius wooden crate. Procedural sky in the Hub purple, filmic tonemap, SSAO, light glow and fog, shadows.
- Reach ring: a dashed 12 m circle on the deck around the crate, green while you are in reach and red outside; it flashes on a refused shot.
- HUD (m5x7, #231C37 panel with #AD41DE bar): bolts pip, live distance "in reach / too far", a notice line for every outcome ("Too far: 12.9 m. Reach is 12 m. Bolt kept.", "No bolt left.", "Hit! The crate clears."), pause veil "Paused / Esc to resume", "Made with Blazium".
- Juice: bolt flies to the crate, crate pops and bursts into tweened wood chips, short screen shake, throw animation, 0.7 s beat before the yard loads (timer pauses with the game).
- Sounds (Ninja Adventure, trimmed mono ogg, quiet): leap, launch, burst, refused, pause toggle, yard refill.
- Yard: same art, HUD titled YARD whose bolt pip pops back (the refill indicator), a spinning bolt over an accent halo, a refill chime, and a slow camera drift.
- Capture driver: hub-styled captions, `DEMO_NO_CAPTIONS=1`, real mouse drags disabled, a new orbit step with its own PASS check. Media re-recorded; header added.
- `CrateMark` is now a Node3D holding the crate model and a small collision body (the walker no longer walks through the crate). Tests did not need changes.

## Still left

- The KayKit free pack has no ranged-attack clip, so the shot uses the generic Throw clip.
- The opener's deck floats in the sky; the front edge is open so the orbit camera is never blocked. A starter user may want a fence or a fall reset.
- First import of the KayKit/Quaternius .gltf files prints `ERROR: Parameter "t" is null.` once per model (engine importer bug); a second import is clean and the models render.
- No music (kept the zip small).
