# Sky Patrol: Completion Plan

Imagic's unreleased hot-air-balloon game for the Atari 2600 (IA3409, programmed by Brad Stewart in 1982). The goal is to finish it into a complete game on a 16K cart.

**Direction chosen:** a hybrid. The player races to a landing target against the clock, using the wind layers and a limited fuel supply. Tanks and flak become real hazards.
**Scope chosen:** full completion, on a 16K F6 cart.
**Status:** all seven milestones are done. It's complete and playable; a real-cart test and your playtest notes are the remaining steps.
**Decided (M1 review):** the fire button drops ballast. Aim for no extra RAM (plain F6, no Superchip) if possible.

## Source ROM

- `Sky Patrol.bin`: 8192 bytes, MD5 `4c9307de724c36fd487af6c99ca078f2`. The file date is 2003, so this is probably the dump used for Activision Anthology.
- Bank switching is F8 (two 4K banks). Bank 0 runs at `$1xxx` and bank 1 at `$3xxx`. The game starts in bank 1 at `$35C1`.
- Bank changes go through small stubs. Bank 1 hits `$1FF8` at `$3000`, and bank 0 hits `$1FF9` at `$1000`. The reset stub in bank 0 at `$1FF0` uses the `$0FF9` mirror and continues at `$3FF3` in bank 1.

## Milestone 0 (done): rebuildable disassembly

- `skypatrol.asm` is DASM-syntax source for both banks. It rebuilds to a ROM that is **byte-identical** to the original.
- Code was found by tracing from the reset vector and following the bank-switch stubs. About 1.2K of code was found in bank 0 and about 1.9K in bank 1. Everything else is written as `.byte` data for now.
- There is also a headless test harness: a 6502 CPU emulator with the RIOT chip and F8 bank switching. It runs the ROM frame by frame to probe input handling and RAM use.

## Milestone 1 (done): annotated source

`skypatrol.asm` now names every RAM variable, the main routines and the data tables, and has comment blocks on the key systems. It still rebuilds **byte-identical**. Everything below was confirmed by reading the code, and the control and fuel behaviour was also checked in the harness.

### Frame structure
- Bank 1 runs the game logic (`UpdateObjects`, `UpdateSound`, `StartFrame` with VSYNC and console switches, `HudInput`, `FrameDispatch`), then `PrepKernel` hands control to bank 0.
- Bank 0 draws the screen (`K_Entry`, sky kernel, ground/tree band, HUD) and returns.
- `FrameDispatch` spreads the heavy work across 4 frames: frame 0 runs `WindScroll`, frame 1 runs `CloudDrift`, and frames 2–3 run `BurnerControl`.

### Display
- P0 draws a sorted list of up to 5 sky objects: the balloon, flak shells and the current ground object. P1 draws 13 cloud rows, each 15 lines tall and repositioned row by row.
- The background colour switches to ground at `gndLine`. Below that, a 23-line parallax tree strip is drawn using per-line HMOVE and NUSIZ values.
- The HUD shows either a 6-digit score or three playfield bar gauges.

### Controls (corrects the published descriptions)
- **UP is the burner.** The fire button is never read.
- **DOWN already vents.** It lowers heat by 6 every 32 frames.
- **Left** shows the gauges and **right** shows the score.
- **SELECT** cycles 3 variations. These are not difficulty levels: they set the **burner lag**, which is 0, 1 or 2 extra 32-frame delays through the `burnLag1` and `burnLag2` shift registers. This is Stewart's "think ahead" mechanic.
- **Left difficulty:** A drains fuel and B gives unlimited fuel. On A, the burner stops completely at zero fuel, though the hiss keeps playing. The published notes say the burner still works with no fuel; that isn't true in this ROM.
- The right difficulty switch and the TV Type switch are **never read**.

### Lift
- `heat` (the red gauge) rises by $10 every 32 frames while burning and falls by 2 while idle.
- The balloon rises one line when heat is $A0 or more and sinks when it is below $60. A second check every 16 frames uses $D0 and $30.
- `Rise` and `Sink` move the balloon on screen between lines $48 and $A4, and scroll the world (`altitude` 0–$9B) beyond that.

### Wind
- `altLevel = altitude / 15` picks the wind level, 0–10, from `WindTbl` (`82 02 83 84 86 83 03 05 07 07 07`). Bit 7 means the wind blows left; the low bits are the speed.
- `WindDither` spreads sub-pixel movement over 8 phases.

### World
- `WorldMap` has 27 screens with one object type per screen. The player starts on screen 1, at the base.
- When the ground object wraps, `worldScreen` moves by one and loads the next object. `AwardPoints` runs only if the ground is visible and that screen's 2-bit flag in `scoredFlags` isn't set. Each screen's flag has a second bit. When both bits are set, the object is removed as it scrolls in, but the prototype never sets that second bit. It looks like a planned "destroyed" flag, and the M4 hazards can use it as-is.

### Object states (high nibble of `objType`)
| Value | Object | Behaviour | Points |
|---|---|---|---|
| $10 | Tree | | 10 |
| $20/$30 | Flak shell | Rising | |
| $40 | Flak burst | Removed afterwards | |
| $60–$80 | Ack-ack gun | Animated; spawns a shell at $80 | 1000 |
| $90 | Waving man | Colour cycle | 7500 |
| $A0 | Factory | Rumble sound | 2500 |
| $B0/$C0 | Tank | Animated treads only | 500 |
| $D0 | Hangar | | 5000 |

### Flak
A shell **bursts when it gets within $28 lines of the object above it**, which is normally the balloon. This is effectively a proximity fuse, but no code ever damages the balloon. The burst state at `UpdateObjects`/`$3051` is the hook for M4.

### Blue gauge
The blue gauge shows `gaugeBlue` (`$B2`), which is **never written**. It stays at its init value of $F0, so it was a placeholder. That makes it free for **envelope damage**.

### Collisions
No TIA collision register is ever read.

### Code coverage
The trace found no indirect jumps or jump tables. One block is skipped: `$3536`–`$3569` is a **developer free-fly mode** where the joystick moves the balloon directly. A `JMP` jumps over it, so it never runs and can be reclaimed.

### RAM map (in the source header)
| Range | Contents |
|---|---|
| `$80`–`$83` | Kernel temporaries |
| `$84`–`$88` | `objType`: sorted sky-object list |
| `$89`–`$95` | `cloudType` |
| `$96`–`$9A` | `objX` |
| `$9B`–`$A7` | `cloudX` |
| `$A8`–`$AD` | `objY` |
| `$AE`–`$C4` | World and balloon state |
| `$B7`–`$BD` | `scoredFlags` |
| `$BE`–`$C0` | BCD score |
| `$C5`–`$CD` | Sound and kernel pointers |
| `$CE`–`$D9` | Score digit pointers |
| `$DA`–`$EE` | Game state, timers, wind and temporaries |
| `$EF`–`$FB` | **Free.** Keep `$FA`–`$FB` as stack margin, leaving about 11 usable bytes. |

### Reclaimable ROM (about 3.4K in the 8K image)
| Bank | Range | Bytes | What's there |
|---|---|---|---|
| 0 | `$1B00`–`$1FEF` | 1264 | Leftover *Shootin' Gallery* graphics (ducks, rabbits, train, digits). Nothing references it, because all sprite pointers have fixed high bytes on pages `$16`–`$1A`. |
| 0 | `$153A`–`$15FF` | 198 | Unreferenced |
| 0 | `$11D8`–`$11FF` | 40 | Dead *Shootin' Gallery* code |
| 1 | `$38C0`–`$3FEF` | 1840 | Random EPROM filler |
| 1 | `$3536`–`$3569` | 52 | The free-fly mode |
| 1 | `$3637`–`$363A` | 4 | Unreachable |

## The finished game

### Core loop

- Each course starts with a launch from the base. The landing target is the arm-waving man already in the object list. It becomes a ground crew that marks the landing zone.
- The player wins by touching down on the target pad within the time limit, under a safe descent speed.
- The game ends if fuel runs out over hostile ground, if the balloon takes too much damage, or if the clock runs out.
- The original wind design stays as the heart of the game: 9 cloud levels with a different wind at each level, and a delay before the burner takes effect. Players climb or sink to find the wind they need.

### Controls

- **Up:** burner (unchanged).
- **Down:** vent (this already exists in the prototype).
- **Fire:** **drop ballast** (decided). Each sandbag gives an instant burst of lift, and there are only a few per course.
- **Left and right:** the gauge and score views stay, but only while the game is paused or the balloon is landed.

### Hazards

- **Flak:** the ack-ack guns already fire, and their bursts appear once the balloon is three or more levels up. Add a software hit test against the burst row and column. A hit tears the envelope, which reduces lift and makes the burner less effective. The damage is shown on the unused blue gauge. Three tears forces a descent. The burst state is already a proximity fuse, so the hit test only needs a horizontal overlap check at the moment of the burst.
- **Tanks:** make them move, using the tread animation that already exists. They shoot upward when the balloon is low. Between the flak above and the tanks below, the player is pushed into the middle band, where the interesting wind choices are.
- **Factories:** smoke from the factories makes the lift unpredictable, which gives the factory windows a purpose.

### Fuel and the hangar

- Fuel is limited on difficulty A, as in the prototype. Landing at the hangar refuels the balloon, giving the hangar a purpose.
- Difficulty B keeps unlimited fuel as an easier mode.

### Scoring

- Keep the original "spotting" points for each object type: trees, tanks, guns, factories, hangar and the target.
- At the end of a course, add a bonus for time left, a bonus for fuel left, and a landing bonus that is higher for a softer touchdown.

### Courses

- There are four courses. Each has its own object sequence and wind table.
- From course 3 on, the winds shift during the flight. Brad Stewart planned shifting winds but never built them.

### Two players

- Two players take turns flying, and the faster time wins. This is a lighter version of Stewart's head-to-head balloon race.

### Presentation

- A title screen with a "Sky Patrol" logo and Imagic-style credits, an attract mode, a course intro card, and a results screen.
- New sound effects for flak, tears, venting and landing. The existing sound engine (`$C5`, `$EC`, `$ED`) is reused.

## Cart layout (16K F6, no extra RAM)

| F6 bank | Contents | Free |
|---|---|---|
| 0 | New gameplay (M3–M5): goal, landing, timer, fuel and hangar, ballast, flak hits, tanks, damage, courses, shifting winds. Entry points `B0_Overscan` and `B0_VBlank`. | about 4K |
| 1 | Presentation (M6): title, attract mode, intro and results screens, two-player mode, sound. Entry point `B1_Dispatch`, with a function number in A. | about 4K |
| 2 | The original bank 0 (kernel and graphics), **byte-for-byte unchanged**. | 1.5K of dead *Shootin' Gallery* data |
| 3 | The original bank 1 (logic), with two `JMP`s redirected and the hook code in the old filler. | about 1.7K |

The original kernel and logic banks sit in F6 banks 2 and 3. That way the existing hotspot reads (`$1FF8` for the kernel, `$1FF9` for the logic) still pick the right banks, so the original code needed no changes for the move.

## Milestone 2 (done): 16K F6 port

- `skypatrol16.asm` is now the **master source**. It includes `newbanks.asm` (banks 0–1) and `bank3hooks.asm` (new code placed in bank 3's old filler). `skypatrol.asm` stays as the 8K reference.
- **Only two `JMP`s in the original code changed:**
  - `$3003`: `JMP UpdateObjects` became `JMP OverscanHook`.
  - `$3533`: `JMP PrepKernel` became `JMP VBlankHook`.
- Both hooks far-call bank 0 once per frame, through same-offset trampolines at `$xFC0`–`$xFDD`:
  1. Bank 3 hits the hotspot.
  2. The other bank `JSR`s its routine and switches back.
  3. Bank 3 does the `RTS`.
- `Far1_Call` does the same for bank 1.
- Every bank has a reset stub at `$xFF0` that reaches the original `Reset`, so the cart starts correctly whichever bank is selected at power-up.
- **How it was checked:** the 8K original and the 16K port ran on the same scripted input: reset, select, burner, vent, both HUD views, and both difficulty settings. A second run was a **19,833-frame flight** (about 5½ minutes) that climbed to wind level 9, drifted across screens, came back down and scored two trees.
  - Every TIA write while the screen is being drawn matched the original, including its exact cycle position, in every frame.
  - The only RAM differences were the stack bytes holding return addresses.
  - The hooks cost about 35 cycles each. The tightest frame dropped from 563 to 488 spare cycles, which is still plenty.

## Milestone 3 (done): a course can be won or lost

### How a course plays
- **Start.** After RESET, the balloon sits at the base (screen 1) with heat just below the lift point. Nothing happens until you use the burner.
- **Goal.** Drift across 25 screens to the **waving ground crew** on screen 25 and touch down within 10 pixels of him. You win the course.
- **Soft landing.** If heat is $30 or more at touchdown, the landing counts as soft and earns a bonus. Venting all the way down gives a hard landing.
- **Hangar** (screen 22). Land within 10 pixels and the fuel refills while you sit there.
- **Landed balloons stay put.** While you're down, the wind no longer drags you along the ground. Lift off with the burner or ballast.
- **Ballast (fire button).** You have 3 sandbags per course. Each press adds $40 heat instantly, bypassing the burner delay. Holding the button doesn't repeat.
- **Time.** 200 ticks of 128 frames, about 7 minutes, shown on the **blue gauge** (push left for the gauges). This is a change from the plan: blue now shows time, and damage will be shown some other way in M4, for example by the balloon's colour.

### Ways to lose
- **Time runs out.**
- **Stranded:** you land somewhere other than the target or hangar with no fuel, on difficulty A.

Either way, the screen freezes and shows the score. RESET starts a new course.

### End-of-course tally
Bonuses count up into the score with a tick sound:
- **Time left:** 10 points per tick.
- **Fuel left:** 100 points per 1/16 of a tank, on difficulty A only.
- **Soft landing:** 1,000 points.

The original "spotting" points still apply as you fly, including 7,500 for the ground crew.

### How it's built
All of it lives in bank 0 (`B0_VBlank`) except for one more patch to the original code. At `FrameDispatch`, `LDA frame / AND #3` became `JMP DispatchGate`, a small gate in bank 3. The gate:
- freezes the flight logic once the course is over, and
- skips the wind step while the balloon is landed.

"Game over" uses `gameState = $40`. The original code already treats that as "show the score, mute effects, ignore the joystick", and RESET still works from it.

### Tested in the harness
- Course start
- Waiting at the base
- Ballast, including one sandbag per press and running out
- Lift-off, and a hard landing from venting
- A win, with all three bonuses tallied
- A soft-landing win
- Hangar refuel, plus no refuel when 30 pixels away
- Stranded on difficulty A but not on B
- Time running out
- RESET after game over
- **An autopilot run from screen 23** that drifted in the low right-blowing wind, spotted the ground crew on screen 25 and touched down softly beside him. It scored 7,500 + bonuses and won.

The tightest frame still has 412 spare cycles.

### Pacing, for the M7 balance pass
The original winds are slow.
- The low right-blowing band near the ground takes about 36 seconds to cross one screen.
- The fastest right wind is at the top of the sky and takes about 10 seconds per screen.
- A good run is roughly 5 minutes, so 7 minutes on the clock is generous for course 1.
- M5 may scale the wind speeds per course.

### Free space after M3
| Bank | Free |
|---|---|
| 0 | about 3.5K |
| 1 | about 4K |
| 3 | about 1.7K |

New RAM used so far: `courseFlags` (`$EF`), `timer` (`$F0`), `endState` (`$F1`). That leaves `$F2`–`$F9` (8 bytes) plus `$DF`.

## Milestone 4 (done): hazards and damage

### Corrections to the M1 notes (found while building M4)
- **`balloonSlot` really is the balloon.** When the kernel's object list reaches it, the kernel draws the envelope as a 23-line P0 sprite, using a colour and a width/offset for every line. That's what makes it round and striped. The tables I had labelled as a "tree strip" are the balloon (now `BalloonGfx`, `BalloonColors` and `BalloonShape`, drawn by `K_Balloon`). Ground trees are ordinary list objects, type `$10`.
- **The balloon moves across a fixed screen** (confirmed in Stella). When it reaches an edge, the world flips one screen. All the distance checks compare screen positions, so they were already correct.
- Some indexed operands showed up as `cloudX+12,X` and similar. They are really `objY-1,X`, `objX-1,X` and `objType-1,X`, and are now labelled that way. These were label fixes only; the ROM bytes are unchanged.

### Damage
The envelope can take up to 3 **tears**, kept in `damage` bits 0–1.

| Cause | Effect |
|---|---|
| Flak or tank shell bursting within **8 pixels** horizontally of the balloon | +1 tear |
| Hard landing (heat below $30 at touchdown) | +1 tear |

- **Tears cap the heat.**

  | Tears | Heat cap | Effect |
  |---|---|---|
  | 0 | $FF | Full lift |
  | 1 | $CF | No fast climb |
  | 2 | $A7 | Slow climb only |
  | 3 | $5F | Can't stay up |

  The red gauge can't fill past the cap, so damage shows as a shortened red bar.
- **After a hit:** about 2 seconds of grace with no new tears. The sky flashes red for the first half-second, and the hit sound plays.
- **Hangar:** mends one tear every 64 frames while you're landed there, as well as refuelling.
- **Wrecked:** with 3 tears, landing anywhere other than the target or the hangar ends the course.

### Flak (the original guns)
- The prototype's guns already fired shells that burst near the balloon. Now a burst can hurt you.
- `B0_Overscan` checks each burst (state `$40`) exactly once, just before the original code removes it.
- Guns fire only when the ground is visible, so high altitude is safe and pays for it in fuel.
- In testing, drifting slowly straight across a gun cost 2 tears, about 3 seconds apart.

### Tanks
- **Movement:** when on screen, tanks creep toward the balloon at 1 pixel every 8 frames, staying away from the screen edges.
- **Firing:** when the balloon is within 24 pixels, the tank fires straight up every 4 seconds or so. It never has more than one shell in the air.
- **The shells are ordinary flak shells** (type `$20`) inserted into the object list. The original code makes them climb, burst and disappear, and they get the same hit check.
- **Spawn height:** shells start `$10` lines above the tank, so you see them climb before they burst (18–51 frames, depending on height).

### Other changes
- **Bank 3:** `PrepKernel`'s `LDA #$80` became `LDA skyColor`, so the sky colour can change. Everything else is in bank 0.
- **Stack fix:** the first M4 build overflowed the stack into the new variables.
  - The per-frame hooks now **JMP** through their trampolines instead of JSR-ing to them.
  - The new routines nest at most 2 levels.
  - The lowest stack pointer measured is now **`$F7`**, so variables must stay at `$F6` or below.

### Tested
**In the harness:**
- Burst over the balloon versus 30 pixels away
- All four heat caps
- Hangar repair
- Wrecked off target
- Hard versus soft landing
- Tank chase and hits from both sides
- Gun directly below versus off to the side
- A natural drift across a gun
- All the M3 regression tests, including the autopilot win from screen 23

**In Stella**, using test builds with a tank or gun on the start screen:
- The tank follows the balloon and sits right underneath it.
- The tank sprite blinks as it fires.
- The whole sky flashes red on the hit.
- The gun animates and fires, but its flak doesn't hurt a balloon off to the side.

The tightest frame still has 260 spare cycles.

## Milestone 5 (done): four courses, shifting winds, pacing

### Courses
After a win's bonus tally, the next course begins with the **score carried over**, a fresh clock, 3 sandbags and a mended envelope. Winning course 4 ends the game. RESET always starts again at course 1.

| Course | Ground crew on screen | Hangars | Winds | Time |
|---|---|---|---|---|
| 1 | 11 | 9 | Imagic's original, steady | 100 ticks (~3.6 min) |
| 2 | 15 (gun alleys) | 10 | Steady; the quick right-blowing band is low, over the guns | 125 (~4.4 min) |
| 3 | 19 (tank country) | 8, 14 | Two patterns, swapping every 32 ticks (~68 s) | 200 (~7.1 min) |
| 4 | 25 (the whole world) | 13 | Four patterns, changing every 16 ticks (~34 s) | 225 (~8 min) |

### How it works
- **Course data** (`courses.asm`, bank 3): `CourseMaps` (4 × 32) and `CourseWinds` (4 courses × 4 shift rows × 16).
- **Patched reads:**
  - The original `LDA WorldMap,Y` became `JSR MapAtY`.
  - The balloon-drift `LDA WindTbl,X` became `JSR WindAtX`.
  - The cloud code's three `LDA WindTbl,Y` became `LDA (windPtr),Y` + `NOP`.
  - All are the same length as the original instructions, so no code moved.
- **`windPtr`** (`$F4`/`$F5`) is set every frame by `DispatchGate` to `CourseWinds + course×64 + (timer AND $30)`, so the shift follows the clock with no extra state.
- **Course change:** bank 0 sets `endState = $84`. Bank 3 then saves the score on the stack, reruns the original `InitRam`, and restores the score.
- **Fresh-world detection:** bank 0 spots a rebuilt world because `InitRam` always leaves `$F0` in the timer/gauge byte, a value the timer never reaches. It then tells RESET apart from a course change by checking for `$84`.

### Pacing: why the courses got shorter and the balloon faster
The autopilot showed the original physics are too slow for a race:
- The balloon climbs or sinks at most 2 lines every 32 frames, so a full climb takes over a minute.
- The best wind crosses a screen in about 730 frames.
- Only wind levels 0–8 can actually be reached.

Even a perfect run of the whole world took more than 7 minutes, mostly waiting. While a course is running (attract mode keeps the original pace):
- **Twice the wind speed:** the wind step also runs on frames that are 3 mod 4. `BurnerControl` does nothing on those frames, since all its timed work is on frames that are 2 mod 4.
- **About 3× the vertical speed:** `DispatchGate` adds a climb or sink step on frames that are 6 mod 8 (heat $A0 or more climbs, under $60 sinks). A full climb now takes about 20 seconds.
- **Shorter courses:** 10/14/18/24 screens, growing toward the full world.
- **Winds rebuilt** so the meaningful layers sit in the reachable levels 0–8. Every pattern has a right-blowing layer near the ground (level 1 or 2) for the final approach, and the ground layer (level 0) always blows left, for correcting an overshoot.
- **Landing zone** widened from 10 to 14 pixels.

### Bugs found and fixed
- **Invisible tanks stopped the world.** When the ground was off screen, a tank's height is negative, but the "on screen?" check read it as a large positive number. So off-screen tanks kept chasing the balloon, cancelling the scroll and freezing the world on any tank screen. Tanks now check the sign, and they move every 16 frames, never faster than the slowest wind.
- **Frame overruns.** The per-course wind lookups made the cloud code run up to 270 cycles past the frame budget. The fix is the `LDA (windPtr),Y` approach above. There are now 0 overruns, and the tightest frame has 260 spare cycles, the same as M4.

### RAM rearranged to stay on plain F6
- `timer` now lives in the blue-gauge byte (`$B2`), which only ever showed a copy of it. That frees `$F0`.
- Tanks fire on a fixed beat (once every 256 frames, about 4 seconds) instead of keeping a reload counter. That frees `$F3`.
- `windPtr` uses `$F4`/`$F5`.
- **Free for M6:** `$F0`, `$F3`, `$F6` and `frameHi` (`$DF`), exactly the 4 bytes two-player mode needs.

### Tested
**In the harness:**
- Course 1 matched M4 exactly over 10,000 frames, before the pacing change.
- Progression across all four courses, with the score carried over.
- RESET from course 2 goes back to course 1.
- Course 2's own map (a gun on screen 2).
- Course 4's wind pointer changes with the clock.
- All the M3 and M4 regression tests.
- The stack bottoms out at `$F7`.

**The autopilot:**
- It reached the target screens of courses 1–4 at about 1.5, 2.1, 4.0 and 4.7 minutes. The time limits are those arrival times plus a landing allowance, plus 40%.
- From two screens out, it rode the low wind in and **won courses 1 and 4** (45 s and 95 s).
- It didn't land on courses 2 and 3, but the traces show its own steering logic failing, not the game blocking a landing. **Please playtest those two.**

**In Stella:** the faster climb and the drift through the wind layers render cleanly.

### For the balance pass (M7)
- Tanks are weaker than in M4. With doubled wind you pass a tank in a few seconds, so it gets about one shot. Shooting more often, or aiming ahead, are the obvious knobs.
- The time limits come from a bot, not a person. Play will tell whether 100/125/200/225 ticks feels right.
- The ground layer always blows left. That makes the final approach a skill: come in on the low right breeze, then drop through the left-blowing ground layer.

## Milestone 6 (done): title, attract mode, cards, two players, jingles

### What the player sees
- **Title** (power-on, or after SELECT): `SKY PATROL` / `IMAGIC 1982` / `1 PLYR` or `2 PLYR` / `LAG n` (the burner-lag variation). Left/right chooses 1 or 2 players. **Fire starts the game**, and RESET still works too.
- **Attract cycle:** title for about 13 seconds, then about 4 seconds of the game view (the floating balloon), then repeat.
- **Course intro:** `COURSE n`, or `PLAYER p / COURSE n` in a two-player game. It stays up for about 2 seconds while a rising four-note jingle plays and the world waits.
- **After a loss:** a short pause of about 1.6 seconds, then the next turn.
- **Game over:** a falling four-note jingle, then the results card. Results and title alternate with the frozen last scene.

  | Card | Shown when |
  |---|---|
  | `GAME OVER` + score | One player lost |
  | `WELL DONE` + score | One player finished course 4 |
  | `RESULT / PLYR 1` score `/ PLYR 2` score | Two-player game |

  Leading zeros are blanked.

### Two-player rules
Players take turns, one course flight each.
- A player who wins moves on to their next course.
- A player who loses, or finishes course 4, is out.
- Turns alternate while both are in. Once one is out, the other carries on alone.
- The game ends when both are out.

Each player has their own score and course. The player not flying keeps theirs in `p2Score` and `m6Flags`, and they are swapped at each change of turn.

### How it works
- **Bank 1 card kernel.** A 48-pixel, six-character text kernel: two sprites, three copies each, vertical delay, and four stores at cycles 45/48/51/54 with P0 at x = 55. That position and timing were swept in Stella until the text was correct and centred.
  - Each glyph row is drawn on two scanlines.
  - The six text pointers borrow the score-digit pointers, which the game rebuilds every frame. Their page bytes are restored afterwards.
  - The visible area is timed with `TIM64T` (228), so the card frame is exactly **264 lines, like the game**. Stella stays in NTSC; an early build that ran 328 lines flipped it into PAL colours.
- **Font** (`font.asm`, generated by `tools/mkfont.py`): 31 glyphs (digits, 20 letters, space), 5×7 in 8×8 cells, on one aligned page. There are 19 text strings.
- **Cards** are 8 rows × (string, colour, value source). The value sources are course, player, lag, P1 score, P2 score, and the player-count text.
- **Picture selection, bank 3:**
  - The VBlank trampoline now ends `JMP KernelSelect`.
  - `KernelSelect` picks the game kernel (`PrepKernel`) or `Far1_Card` (`BIT $1FF7` at `$3FE2`, then bank 1 `JMP B1_Kernel` at `$FE5`).
  - Bank 1 leaves through `$7000` (`BIT $1FF9`), just like the game kernel, so the original overscan code runs unchanged.
- **Fire to start:** `OverscanGate`, where the overscan hook now lands, runs the original `StartGame` steps when bank 0 sets the start-request bit. It does this in overscan, where there's time for `InitRam`.
- **States:**
  - `endState $Ax`: course intro countdown, world frozen.
  - `$85`: rebuild the world for the next flight (next course or next player).
  - `gameState $40`: game over.
- **Jingles:** the original sound code's effect 5 sets `AUDF1 = sfxFreq+1` and `AUDV1 = sfxVol/2` each frame. `PlayNote` re-primes it every frame to hold a note. That avoids fighting the original code, which otherwise silences channel 1 whenever no effect is playing.
- **One original instruction changed:** `INC frameHi` became two `NOP`s, freeing `$DF` for `m6Flags`.

### Tested
**In the harness:**
- Title and player select, fire to start.
- The intro countdown.
- One player: win → next course → time out → game over → jingle.
- Two players: P1 wins → P2 flies with their own score → P2 loses → P1 continues → game over, with the scores swapped correctly each time.
- Frame budget in every mode (tightest spare cycles):

  | Attract | Intro | Flying | Game over |
  |---|---|---|---|
  | 1,096 | 564 | 262 | 490 |

- The stack still bottoms out at `$F7`.
- All the earlier regression tests pass, and the autopilot still wins courses 1 and 4.

**In Stella** (see `M6_cards_in_Stella.png`): title for 1 and 2 players, the player/course and course intro cards, the return to the game with the HUD intact, two-player results, and one-player game over.

**Not yet seen in Stella:**
- The `WELL DONE` card. Its logic is covered by the same code path as the others.
- The player-2 intro card. Its logic was verified in the harness.

## Milestone 7 (done): balance and hardware readiness

### Hardware-readiness checks
- **Frame length:** every frame across a whole session is **264 lines**. That's 4,705 frames covering the title, demo, fire-start, intro cards, tally, two-player handover, game over, results and RESET, so a real TV won't roll at any transition.
- **A prototype bug, found by randomised startup.** The kernel bank's power-on stub (inherited from the prototype) used `LDA $0FF9`. That isn't a bankswitch hotspot, because address line A12 is clear. A console that powered up in that bank looped forever, giving a black screen or garbage.
  - Stella's developer mode (random startup bank, RAM, CPU registers and TIA, plus undriven TIA bits) failed 2 of 5 boots.
  - It's now `LDA $1FF9`.
  - After the fix: 12 of 12 harness boots (every start bank, random RAM and registers) and 8 of 8 Stella developer-mode boots reach the title, start and fly at 264 lines in NTSC.
  - Stella's read-from-write-port and write-to-read-port breakpoints never fired, so the game makes no illegal accesses to the TIA or RIOT registers.
- **Reset:** the reset routine already clears decimal mode and interrupts (`SEI`/`CLD`), so random CPU flags at power-on are safe.

### Balance changes
- **Every course now shares course 1's landing layers:**
  - Level 0, right at the ground: drifts left at 2.
  - Level 1: drifts right at **3** (was 2). The ride-in now takes about 14 seconds per screen instead of 21.

  The courses still differ in the layers above.
- **Course 1's left-blowing middle layers are softened** from 3, 4, 6 and 3 to 3, 3, 4 and 2. On Imagic's originals, the descent from the fast top wind got blown back several screens, which is too harsh for the opening course.
- **Tanks fire every 128 frames** (about 2 seconds) instead of every 256. A tank you pass over now gets about two shots.

### Proof: whole-course autopilot runs (launch base to landing)
| Course | Route only | Limit | With damage |
|---|---|---|---|
| 1 | Won, 2.1 min | 3.6 min | Won, no tears |
| 2 | Won, 2.2 min | 4.4 min | Wrecked at 2.2 min (see below) |
| 3 | Won, 4.3 min | 7.1 min | Won, 2 tears |
| 4 | Won, 5.1 min | 8.0 min | Won, no tears |

- The autopilot is close to an ideal pilot. A human has the remaining 36–50% of each limit as margin.
- On course 2 the autopilot rides the fast low breeze straight through the gun alleys without ever climbing over a gun or stopping at the hangar. That's the course's intended trade-off, not a bug.
- **Autopilot bugs found along the way**, so earlier "couldn't land" results were the bot, not the game:
  - It put each wind level's centre at height 30L+15; the original code's maths puts it at about 30L.
  - It never took off again after missing on the target screen.

### Still to do on your side
- **A real-cart test** on a Harmony or other flash cart. It's 16K F6 with no Superchip, so set the bankswitch type to F6 if the cart doesn't detect it.
- **Playtest feel:** the time limits, tank meanness, how strong ballast is, and the landing zone. Each is a constant at the top of `newbanks.asm` (`CourseTime`, `TANK_*`, `BALLAST_HEAT`, `NEAR_PX`, `HIT_PX`) or a row in `courses.asm`.
- **Assembler check:** the source is DASM syntax, but I could only assemble it with my own compatible assembler. Building with real DASM (`dasm skypatrol16.asm -f3 -oskypatrol16.bin`) should give an identical ROM; worth confirming once.

## How to play (manual)
**You are a balloonist racing across hostile country to reach your ground crew.**

### Controls
| Input | Action |
|---|---|
| Up | Burner: heats the envelope. There's a short delay before it lifts you (longer on game 2 and 3). |
| Down | Vent: cools the envelope, so you sink. |
| Fire | Drop a sandbag: instant lift, 3 per course. |
| Left / right (in flight) | Show the gauges / show the score. |
| Left / right (on the title) | 1 or 2 players. |
| Fire (on the title) or RESET | Start. |
| SELECT | Choose the game: 1–3 sets the burner delay. |
| Left difficulty | A: limited fuel. B: unlimited. |

### The wind
You can't steer, only climb and sink. Each height has its own wind:
- **The top of the sky** usually blows hardest toward your goal.
- **The middle** often blows you back.
- **Right above the ground**, a gentle breeze carries you forward.
- **On the ground itself**, the drift is back toward home.

On later courses the weather changes as the clock runs down.

### Gauges (push left)
| Colour | Shows |
|---|---|
| Red | Envelope heat. Damage stops the bar from filling. |
| Green | Fuel. |
| Blue | Time left. |

### Winning a course
Touch down beside the waving ground crew. A gentle landing earns a bonus; venting all the way down does not. Bonuses are paid for time left, fuel left and a soft landing.

### Hazards
- **Ack-ack guns** fire flak whenever you're low enough to see the ground.
- **Tanks** drive under you and shoot straight up.
- **A hard landing** also tears the envelope.

Each tear limits your heat. After three tears the balloon can't stay up, and landing anywhere except the crew or a hangar ends the course.

### The hangar
Land beside it to refuel and mend tears.

### Scoring and progress
Points for every target you spot (fly over it with the ground in view):

| Target | Points |
|---|---|
| Tree | 10 |
| Tank | 500 |
| Gun | 1,000 |
| Factory | 2,500 |
| Hangar | 5,000 |
| Ground crew | 7,500 |

There are four courses, each longer and stormier than the last. Running out of time, getting stranded without fuel (difficulty A) or getting wrecked ends your run.

### Two players
Take turns, one course each. A player who loses is out, and the other carries on. Highest score wins.

## RAM budget (no Superchip) - final

| Address | Name | Contents |
|---|---|---|
| `$EF` | `courseFlags` | Running, landed, fire held, course, ballast |
| `$F1` | `endState` | Won / lost / intro countdown / rebuild |
| `$F2` | `damage` | Tears and grace countdown |
| `$F4`–`$F5` | `windPtr` | Current wind row |
| `$B2` | `timer` | Course time left, shown on the blue gauge |
| `$DF` | `m6Flags` | Attract phase, start request, other player out, 2P, current player, other player's course |
| `$F0`/`$F3`/`$F6` | `p2Score` | Other player's BCD score |

`$F7` is stack margin, and the deepest call chain measured reaches it. **The game ships on a plain 16K F6 cart with the console's 128 bytes of RAM.**

## Milestones

| # | Milestone | Done when |
|---|---|---|
| M0 | Rebuildable disassembly and test harness | ✅ byte-identical |
| M1 | Annotated source: RAM map, kernel, wind physics, object scroller, gauges, and an audit of the reclaimable ROM | ✅ every RAM byte named |
| M2 | Move the game to F6 16K with identical behaviour; add hooks into the new banks | ✅ display output identical, cycle for cycle |
| M3 | Goal: the landing target, safe-descent check, course timer, fuel and hangar refueling, ballast on fire | ✅ a course can be won or lost |
| M4 | Hazards: flak hit test, moving and firing tanks, the tear/damage model | ✅ hazards work and are survivable |
| M5 | Four courses and shifting winds | ✅ four courses, progression, retuned pacing |
| M6 | Title, attract mode, results screen, two-player mode, sound, polish | ✅ all screens and two-player mode working |
| M7 | Balance pass and hardware-readiness checks | ✅ every course completed end to end by the autopilot; randomised boots clean. A real-cart test is still yours to do. |

## Open questions

- What should the fire button do: drop ballast (proposed), or something else?
- The full course needs about 12 new RAM bytes: timer, damage, ballast, course, tank X and state, tank shell Y and X, landing flags, and two-player bookkeeping. That fits in about 11 bytes plus the two repurposed ones only with careful packing. The packing should be confirmed at the start of M3 before deciding against F6SC.
