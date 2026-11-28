# Sovereign of Ruin

**THE CITY IS YOUR BODY.** A 2D action game where a bodiless crowned core rips the city apart to build its own giant body.

Phase 0 thesis prototype (Godot 4.4, GDScript). Source of truth: `docs/GDD.md`. Assumptions: `DECISIONS.md`.

## Play

Open the folder in Godot 4.4+ and press F5 (or run `godot` in the folder).

| Input | Action |
|---|---|
| A / D | Move |
| W / S | Hover height |
| Mouse | Aim |
| RMB (hold) | Rip the highlighted object into your body |
| LMB | Strike with the next arm (hold with a dumpster arm: block) |
| Space | Stomp (needs a leg) |
| Q | Shed (throw) the most damaged part |
| R | Restart instantly |
| F1 / F2 | Debug overlay / time scale |

Survive 90 seconds.

## Tuning

Every number is in `scripts/tuning.gd`; each part is a `PartDef` in `data/parts/*.tres`.

## Verify

```bash
godot --headless --import
godot --headless --fixed-fps 60 -- --smoke
```

Scripted run: rips 4 objects, fights, loses a part, rebuilds, reaches results, checks the socket/rubble/bounds invariants each tick. Prints `SMOKE TEST: PASS`. Add `-- --capture` on a machine with a display to save screenshots to `captures/`.

## Layout

- `scripts/game.gd`: run flow, pacing, camera, hitstop/shake, event fan-out
- `scripts/core.gd`: the crown, socket rig, rip / strike / stomp / shed
- `scripts/part_visual.gd`: all part art (swap point)
- `scripts/officer.gd`, `grenadier.gd`, `squad_car.gd`: police
- `docs/`: GDD and references
