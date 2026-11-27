# SOVEREIGN OF RUIN (working title)
## Game Design & Build Handoff Document: Phase 0 Prototype

**Version:** 0.1 (Prototype scope only)
**Status:** Preproduction / Phase 0
**Last Updated:** 2026-11-27
**Primary Platform:** PC (Windows / Mac)
**Engine / Stack:** Godot 4.x, GDScript, 2D
✚ **Base Repo:** from scratch (new `mikeylambo/sovereign-of-ruin`). Justified in §29.2.
✚ **Universe:** Standalone
✚ **Pipeline Triage Score:** __ / 30 (Mike to score)

**Purpose:** This document scopes ONLY the Phase 0 thesis prototype. The full GDD follows once The Bet is answered yes. Sections not needed for Phase 0 are marked *Deferred*.

---

## 0. Executive Summary

### One-Sentence Pitch
A 2D action game where you are a bodiless crowned core that rips the city apart to build its own giant body, distinguished by a silhouette that *is* your moveset and limbs you lose and replace mid-fight.

✚ **Tagline:** THE CITY IS YOUR BODY.

### Player Fantasy
An ancient sovereign assembling itself from the ruins: terrifying, improvisational, always rebuilding.

### Core Experience
1. Ripping objects out of the city and watching them become you.
2. Losing parts under fire and improvising replacements.
3. A body that changes how you play because of what it's made of.

The player spends most of their time: **ripping, socketing, fighting, replacing.**

### ✚ The Bet
> *Does pulling the city into your body, and losing it again under fire, feel great with gray boxes?*

Phase 0 exists to answer this and nothing more.

### ✚ Competitive Position
| | Closest existing game | How we differ |
|---|---|---|
| Verb | Carrion (consume, grow) | You assemble discrete parts with distinct properties |
| Payoff | Katamari (scale up) | Growth is a silhouette you author and lose |
| Space / structure | Rampage (city destruction) | Destruction is your resource, not the goal |

### Target Experience (Prototype)
- **Session length:** 60–120 s
- **Players:** 1
- **Perspective:** 2D side-view
- **Genre:** Action / body-building brawler
- **Complexity:** Midcore
- **Primary input:** KBM (gamepad deferred)

---

## 1. Design Pillars

### Pillar 1: The Silhouette Is the Build
- **Meaning:** What you're made of decides what you can do.
- **Player consequence:** Every rip is a build decision.
- **Reject features that:** give stats or abilities not tied to a visible part.

### Pillar 2: Loss Is Play
- **Meaning:** Losing a limb is a moment of improvisation, not a punishment screen.
- **Player consequence:** Damage creates decisions (what do I grab next?).
- **Reject features that:** make limb loss feel like a fail state or a menu.

### Pillar 3: Heavy but Responsive
- **Meaning:** Parts feel massive; the core never feels sluggish.
- **Player consequence:** Weight lives in limb swings and impacts, never in input lag.
- **Reject features that:** add input delay to sell weight.

### ✚ Design Laws
- Every part has a job. No part type duplicates another's role.
- Sockets, not simulation. Parts snap to authored sockets; no freeform physics bodies.
- The core is always readable: brightest thing on screen, never hidden behind parts.
- Every incoming threat is telegraphed ≥0.4 s.
- Verified, not reported.

---

## 2. Anti-Pillars
- physics jank (wobbling ragdoll bodies)
- sluggish controls
- unreadable clutter at large body sizes
- stat menus / inventory screens
- the city as background instead of resource

---

## 3. Reference DNA
| Reference | Take | Do Not Take |
|---|---|---|
| KH2 "Ultra-Giant Nobody: King" concept art | Buildings lifting to form a crowned silhouette; violet night; lit windows | Name, crowned design, any KH framing (IP) |
| Carrion | Fast, fluid core despite mass; satisfying tendril grab | Horror tone, maze structure |
| Katamari Damacy | The joy of absorbing objects | Rolling; camera scale (deferred) |
| Besiege | Parts change capability | Freeform physics building |

---

## 4. Core Loop

### Moment-to-Moment Loop
Aim at object → Hold Rip (it tears loose, flies to you) → Snaps to a socket → Use it (swing / stomp / block) → Police shoot a limb → Limb breaks off → Rip a replacement → REPEAT

### Prototype Run Loop
1. Core spawns bare on a city street.
2. Rips 2–4 objects into a body.
3. Police waves arrive, targeting limbs.
4. Player fights, loses parts, rebuilds.
5. Run ends: survive 90 s (win) or core destroyed (loss). Results: time, parts ripped, parts lost, units destroyed.

### Session / Long-Term Loop
*Deferred.*

### ✚ Fiction ↔ Mechanics Map
| Mechanic | Fiction meaning |
|---|---|
| Core | The crown: the sovereign's will, bodiless |
| Rip | Telekinetic claim; the city obeys its king |
| Sockets | The body the crown remembers having |
| Limb loss | The city resisting being claimed |
| Lit windows on parts | Part health: life the crown holds in it |

---

## 5–6. Goals & Rules
- **Win:** survive 90 s.
- **Loss:** core HP reaches 0.
- **Reset:** R restarts instantly.
- **Score:** units destroyed ×100, parts ripped ×10, −50 per part lost.

✚ **Rule budget:** 3 rules (rip to build; parts take hits for you; protect the core).

---

## 7. Player Verbs
| Verb | Input | Function | Commitment | Major Interaction |
|---|---|---|---|---|
| Float/Move | A/D (+ W/S hover height) | Navigate | Low | Speed set by legs |
| Rip | Hold RMB on object | Tear loose, pull, socket | Medium (0.5 s pull, core vulnerable) | Object → part |
| Strike | LMB | Use arm parts (alternates L/R) | Per part | Part property |
| Stomp | Space | Legs slam ground (AoE) | High | Requires ≥1 leg |
| Shed | Q | Eject most damaged part (thrown as projectile) | Low | Frees socket; dmg on impact |

---

## 8. Controls (KBM)
| Input | Context | Action |
|---|---|---|
| A / D | Always | Move |
| W / S | Always | Raise / lower hover height (±60 px) |
| Mouse | Always | Aim |
| RMB (hold) | Object in range & highlighted | Rip |
| LMB | Arm attached | Strike with next arm |
| Space | Leg attached | Stomp |
| Q | Any part attached | Shed (throw) most damaged part |
| R | Always | Restart |

**Input philosophy:** 5-frame buffer on Strike/Stomp. Rip releases cancel cleanly (object drops). Gamepad deferred.

---

## 9. Movement Specification
| Body state | Top speed | Accel time | Notes |
|---|---|---|---|
| Bare core | 520 px/s | 0.08 s | Fast, darting, fragile |
| Arms only | 420 px/s | 0.12 s | Floats; arm mass slows |
| ≥1 leg | 340 px/s | 0.18 s | Walks; body stands taller (+80 px height); stomp enabled |
| Full (4 parts) | 300 px/s | 0.2 s | Heaviest |

- Core hovers; legs ground it. With legs, the core rides at leg height.
- Turn is instant (no turn lag; Pillar 3).
- Bounds: horizontal camera scroll inside a 3-screen-wide street.

**Should feel:** a predator that gets heavier, never slower to respond.
**Must not feel:** floaty-drifty or animation-locked.

---

## 10. Game Feel Bible

### RIP (the defining action)
- **Fantasy:** the city obeying you.
- **Startup:** object shakes, cracks appear, a cyan tether draws from core to object (0.15 s).
- **Active:** object tears loose with debris burst, flies along an arc to the core (0.35 s).
- **Impact:** snap-in: 4f hitstop, 3 px shake, socket flash, heavy thunk.
- **Success should feel:** like a magnet slamming home.
- **Failure (released early):** object drops, cracked, still rippable.
- **Must never feel:** like an inventory pickup.

### STRIKE
- **Fantasy:** swinging a building-scale limb.
- **Startup / Active / Recovery:** per part (§13 table).
- **Impact:** hitstop per §Impact Scale; target flung.

### LIMB LOSS
- **Fantasy:** the city fighting back.
- **Telegraph:** part windows flicker red at ≤25% HP.
- **Moment:** part detaches with spark burst, tumbles, lands as rubble (non-rippable). 6f hitstop, 5 px shake, low crunch.
- **Must never feel:** like a death; the core keeps full control.

### ✚ Impact Scale
| Tier | Hitstop | Shake | Flash | Audio |
|---|---|---|---|---|
| Light (lamp strike, socket snap) | 4f | 3 px | part only | thunk |
| Heavy (car/dumpster strike, limb lost) | 7f | 5 px | part + target | crunch |
| Climax (stomp, core hit) | 10f | 8 px | screen edge | boom |

---

## 11. Combat / Interaction Model
**Core relationship:** build → absorb damage with parts → strike → rebuild.

Incoming fire targets **parts first** (nearest part to the shooter). Core takes damage only when bare on the facing side, or from grenades (AoE).

### ✚ Counter Matrix
| Option | Beats | Loses to |
|---|---|---|
| Strike | Officers, cars in reach | Ranged fire from outside reach |
| Stomp | Groups at your feet | Ranged/airborne |
| Shed (throw) | Ranged units, at a distance | Leaves you exposed |
| Rip | Rebuilding after loss | Being punished during the 0.5 s pull |

### ✚ Tell Table
| Threat | Windup | Visual tell | Audio tell | Counterplay |
|---|---|---|---|---|
| Officer pistol | 0.4 s | Arm raises, laser line | click | Block with a part / strike |
| Squad car charge | 0.6 s | Headlights flare, rev | siren spike | Stomp / move |
| Grenade | 0.7 s | Arc preview line | pin ping | Move core away |

---

## 12. Resources
### Part HP
- **Range:** per part (§13). **Lost by:** enemy hits. **Regen:** none. **Purpose:** your armor is your body; damage spends it.

### Core HP
- **Range:** 100. **Lost by:** hits on bare core, grenades (20). **Regen:** +2/s while ≥3 parts attached. **Purpose:** makes being bare dangerous.

---

## 13. Parts (the content unit)

### ✚ Content Unit Definition
Every part = one object sprite + one socket type it prefers + HP + one property that changes a verb. Nothing else.

### Sockets
`ArmL`, `ArmR`, `LegL`, `LegR`. Auto-assign: arm-preferred parts → free arm; leg-preferred → free leg; else any free socket; if full, replaces the most damaged part (old one shed).

### Street-Tier Parts (prototype set: 4)
| Part | Prefers | HP | Property | Strike (startup/active/recovery) |
|---|---|---|---|---|
| Streetlamp | Arm | 30 | Long reach (220 px), light dmg 10 | 6f / 4f / 10f |
| Car | Arm | 60 | Heavy swing, dmg 25, knockback | 12f / 6f / 18f |
| Dumpster | Arm | 80 | Dmg 15; holding LMB = block (front 80% reduction) | 10f / 5f / 14f |
| Bus-stop shelter | Leg | 50 | Leg; stomp radius 160 px, dmg 30 | — |
| *Any arm-part as leg* | Leg | as listed | Leg; stomp radius 110 px, dmg 20 | — |

✚ **Readability test:** core identifiable at 32 px; every part identifiable by silhouette at 48 px.

---

## 14. AI (Prototype)
| Unit | HP | Behavior |
|---|---|---|
| Officer | 20 | Keeps 300–500 px range, fires at nearest part every 1.6 s |
| Squad car | 60 | Charges along ground every 5 s; parks as cover; is **rippable** when destroyed? No: wreck is rubble |
| Grenadier (from 45 s) | 30 | Lobs grenade at core every 4 s |

AI uses the same tells as listed; no hitscan without windup.

---

## 15. Camera
- Side-view, follows core with 0.15 s smoothing, 20% look-ahead toward aim.
- Zoom: 1.0 bare → 0.85 with 4 parts (prototype of scale feel).
- Special: limb lost → 0.1 s punch-in 3%; core at ≤25% HP → vignette.

---

## 16. Level (Prototype Street)
- 3 screens wide, one street: sidewalk, road, storefronts as backdrop.
- **Rippable objects:** 8 streetlamps, 6 cars, 4 dumpsters, 3 bus shelters. Respawn none (scarcity matters); 2 cars drive in every 20 s as fresh supply.
- Backdrop: violet night, building silhouettes with lit windows (non-interactive in prototype).

---

## 19. Pacing Curve
| Time | Active-enemy cap | Spawn cadence | New threats | Player learning |
|---|---|---|---|---|
| 0:00–0:15 | 0 | — | none | Rip, socket, move |
| 0:15–0:45 | 4 | 1 officer / 4 s | Officers, squad cars | Parts absorb fire; strike |
| 0:45–1:15 | 7 | 1 / 3 s | Grenadiers | Protect core; replace parts |
| 1:15–1:30 | 10 | 1 / 2 s | All | Survive the crescendo |

**Spawn rules:** enter from screen edges only, never within 400 px of the core; 0.5 s siren/headlight telegraph on entry.

---

## 20–22. UX / HUD / Onboarding
- **Flow:** Boot → Title ("press any key") → Play → Results (Retry / Quit).
- **HUD budget:** core HP ring around the core; part HP shown as lit windows on each part; timer top-center. Nothing else.
- **Onboarding:** 3 prompts that fade once done: "Hold RMB on a lamp", "LMB to strike", "Space to stomp (needs a leg)".

### ✚ Glossary
| Term | Meaning |
|---|---|
| Core | The crown, the player |
| Part | Any object socketed into the body |
| Rip | Claim an object into a socket |
| Shed | Throw a part away |

---

## 23. Visual Direction (Prototype)
- Graybox shapes, but with the palette locked: deep midnight blue/violet background, near-black parts, **cyan lit windows** as part health, **white/silver core with crown spikes** as the brightest element.
- ✚ **Value rule:** core brightest; parts dark with lit windows; enemies warm-colored (amber/red) so they never read as parts.
- ✚ **Asset pipeline:** procedural shapes in code; every visual behind a `PartVisual` scene so art swaps without touching logic.

## 24–27. Animation / VFX / Audio / Haptics
*Prototype minimum:* tween-based swings; debris particles on rip/loss; synthesized placeholder SFX (thunk, crunch, boom, siren). ✚ **Signature effect:** the rip tether + tear-loose burst. Reduce-flashes toggle deferred.

---

## 29. Technical Design

### 29.1 Technology
Godot 4.x · GDScript · 2D renderer · CharacterBody2D for core and enemies · no RigidBody parts (sockets only) · no networking · no persistence.

### ✚ 29.2 Foundation & Reuse
**Base:** from scratch. Justification: physics/scale/particle-heavy 2D action fits Godot over the web shell; no existing Godot donor covers socket bodies.
**Contributes back:** the Socket/Part system should be built generic (data-driven part definitions) for reuse.

### 29.3 Architecture
1. `Core` owns HP, movement, and a `SocketRig` (4 Marker2D sockets).
2. `PartDef` = Resource (`.tres`): name, preferred socket, HP, property id, strike frames, visual scene.
3. `Rippable` component on world objects references a `PartDef`.
4. All tuning in `tuning.gd` (autoload) / `.tres` files.
5. Events (`part_attached`, `part_lost`, `ripped`, `core_hit`) drive VFX/audio.
6. Debug overlay (F1): socket states, part HP, enemy count, FPS. Time scale (F2).

---

## 31. Tuning Table
| Group | Name | Value | Status | Why |
|---|---|---|---|---|
| Rip | range | 280 px | provisional | Close enough to require positioning |
| Rip | hold time | 0.5 s total | provisional | Long enough to be punishable, short enough to feel powerful |
| Core | max HP | 100 | provisional | |
| Core | regen | 2/s at ≥3 parts | provisional | Rewards being built |
| Move | speeds | §9 table | provisional | Weight via speed tiers, not lag |
| Feel | hitstop | §10 table | provisional | |
| Run | length | 90 s | provisional | Long enough to lose and rebuild ≥2 times |

---

## 39. Production Scope (Prototype)
**Must ship:** core, rip, 4 sockets, 4 part types, strike/stomp/shed, 3 enemy types, 90 s run, results.
**Explicitly out of scope:** District/Skyline tiers, story, camera scale beyond 0.85, art pass, gamepad, menus beyond title/results, saving.

---

## 40. Build Order

### ✚ Phase 0 — Thesis Proof (this document)
1. Core movement + socket rig visible.
2. Rip any object into a socket with full feel (§10).
3. Strike with arms; stomp with legs.
4. Officers shoot parts; limb loss; rebuild.
5. Squad cars, grenadiers, pacing curve, results screen.

- **Exit condition:** Mike plays 3 runs and answers The Bet. A clip of rip → lose limb → rip replacement exists.

---

## 41. Verification
- Project opens and runs with no errors.
- ✚ Smoke test: scripted run spawns core, rips 4 objects, kills enemies, loses a part, reaches results.
- Invariants: a socket never holds 2 parts; a lost part can't be ripped again; core never leaves bounds.
- ✚ Acceptance: each Phase 0 step proven in a running build with a screenshot or short capture.

---

## 43. Definition of Great (Prototype)
1. The first rip makes a playtester say something out loud.
2. Losing an arm makes the player immediately look for a replacement, not feel defeated.
3. Players choose parts on purpose by run two (e.g. dumpster for blocking).
4. A full 4-part body visibly plays differently from a bare core.
5. ✚ Five-second clip test: a silent clip of rip → snap → strike identifies this game.

---

## 44–45. Autonomous Decision Rules & Builder Instructions
Template defaults apply. Prototype specifics:
- Never replace sockets with physics joints.
- If a part property is hard, keep the part and simplify the property; log it.
- Report only what's verified.

---

## 46. Open Questions
| Question | Importance | Working default | Blocks? |
|---|---|---|---|
| Final title | Med | "Sovereign of Ruin" | No |
| Aim-based or auto-target rip? | High | Aim-based (mouse highlight) | No |
| Socket choice: auto or manual? | High | Auto-assign (§13) | No |
| Wrecked enemy cars rippable? | Med | No (rubble) | No |

---

## 47. Decisions Log
| Date | Decision | Reason |
|---|---|---|
| 2026-11-27 | Pursue #7 "Sovereign of Ruin" | Strongest fantasy; matches the image |
| 2026-11-27 | Scope: Street → District → Skyline; planetary = ending moment only | Continental abstracts away tactile parts; avoid asset explosion |
| 2026-11-27 | Tone: revenge on the surface, mystery reveal by Skyline | Clean early motivation, weight later |
| 2026-11-27 | Sockets, not physics | Avoid jank and cost |
| 2026-11-27 | Godot 2D | Physics, scale and particles fit better than web |
| 2026-11-27 | Own creature identity; no KH name/design | IP |

---

## 50. Final Handoff

### ✚ Handoff Prompt (paste into Claude Code)
```
Build the Phase 0 prototype of Sovereign of Ruin from docs/GDD.md in this repo (Godot 4, GDScript, 2D).
Follow §40 Phase 0 steps in order without stopping, keeping the game playable after each.
Sockets, not physics. All numbers live in tuning resources. Use working defaults from §46 and log
assumptions in DECISIONS.md. Prove each step in a running build. Done when §40's exit condition and
§43 can be evaluated by playing.
```
