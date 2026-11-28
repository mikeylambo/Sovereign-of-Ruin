# Decisions & Assumptions (Phase 0)

Working defaults from GDD §46 plus every call made during the build. Newest at the bottom.

| # | Decision | Why |
|---|---|---|
| 1 | Rip is **aim-based**: the object under the reticle (or within 70 px of it) and within 280 px of the core gets cyan brackets. Out-of-range objects get dim brackets. | §46 default; dim brackets teach range without UI. |
| 2 | Socket choice is **auto** (§13): preferred socket → any free socket → replace the most damaged part (old one is thrown out). | §46 default. |
| 3 | Destroyed squad cars become **burning wrecks (rubble)**, not rippable. | §46 default. |
| 4 | Collision is authored capsules and circles (`Geo`), not physics bodies. Core and enemies are `Node2D`, not `CharacterBody2D`. | Sockets-not-simulation; nothing collides with level geometry except the flat ground, so a physics body adds cost and jitter with no benefit. |
| 5 | Stance height comes from leg length (rigid parts): lamp legs stand the core ~65 px taller, car legs ~20 px, dumpster legs make it squat. Feet always touch the ground. | §9 says "+80 px"; stretching rigid parts would break the readability rule. Lamp legs land close to +80. |
| 6 | During the 0.5 s rip the core moves at 60% speed and can't strike. | "Core vulnerable" without adding input lag (Pillar 3). |
| 7 | LMB tap = strike with next arm (alternating). Holding LMB ≥0.16 s raises every dumpster arm into block (80% front reduction, wider hitbox). | Lets the dumpster both strike and block on one button as §13 specifies. |
| 8 | Shed (Q) and replacement ejections are thrown projectiles (30 dmg) that land as rubble. They don't cost the −50 "part lost" score; only parts broken by enemies do. | Shed is a choice, not a loss (Pillar 2). |
| 9 | Officer aim tracks the nearest part during the first 0.28 s of the 0.4 s windup, then locks (laser brightens). Bullets are fast visible tracers, never hitscan. | Tell table: ≥0.4 s readable windup, counterplay exists. |
| 10 | Grenadier target locks at windup start; arc preview + target ring show the landing; airburst at 130 px radius. | "Move core away" counterplay. |
| 11 | Squad cars charge only while on-screen; they also hit hanging arms and legs (bare core floats above them). | Fair, and makes "stomp / move" the counter. |
| 12 | Officers fire only while on-screen. Enemies enter from just outside the camera edge after a 0.5 s chevron + siren tell at that screen edge. | §19 spawn rules. |
| 13 | Supply: 2 civilian cars drive in every 20 s and park near the core. | §16. |
| 14 | Hitstop/shake tiers as §10; limb loss uses the §10 limb-specific 6f/5px. Stomp and core hits are climax tier. | §10. |
| 15 | Part visuals are a `PartVisual` node selected by `PartDef.visual_kind` (procedural). Swap that node for art; logic never draws. | §23 asset pipeline. |
| 16 | Glow is real HDR bloom (`hdr_2d` + WorldEnvironment glow); parts' lit windows and the core use >1.0 colours so they bloom, the city doesn't. | Value rule: core brightest, cyan = part health. |
| 17 | SFX are synthesized at boot (no audio files). | §24-27 placeholder audio. |
| 18 | Results also show on Esc mid-run (counts as a loss). Retry = R / Enter / button. | Fast iteration. |
