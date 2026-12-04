# Sky Patrol: Completion Plan

Imagic's unreleased hot-air-balloon game for the Atari 2600 (IA3409, programmed by Brad Stewart in 1982). The goal is to finish it into a complete game on a 16K cart.

**Direction chosen:** a hybrid. The player races to a landing target against the clock, using the wind layers and a limited fuel supply. Tanks and flak become real hazards.
**Scope chosen:** full completion, on a 16K F6 cart.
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

## RAM budget (no Superchip)

**Free now:**
- `$EF`–`$F9`: 11 bytes.
- `gaugeBlue` (`$B2`): never written, and becomes the damage gauge.
- `frameHi` (`$DF`): incremented but never read. Reusing it means removing one `INC`.

**Total: 13 bytes.** (`skyColor` can't be taken back cheaply, because the kernel reads it in a cycle-counted spot.)

**Planned use:**

| Purpose | Bytes | Notes |
|---|---|---|
| Course timer | 1 | ✅ `$F0` |
| Packed flags | 1 | ✅ `$EF`: bits 0–2 ballast, bits 3–4 course, bit 5 fire held, bit 6 landed, bit 7 running (the player number moves to the two-player bytes) |
| Course end state | 1 | ✅ `$F1`: over / won / soft landing |
| Wind shift offset | 1 | |
| ~~Descent-speed sample~~ | 0 | Not needed: the heat at touchdown is the measure |
| Other player's score and time | 4 | For two-player mode |
| Damage | 1 | `gaugeBlue` now shows time |
| Tanks and tank shells | 0 | Reuse the existing object list and states, the same way flak shells do |

That is **9 of 13 bytes**, leaving 4 spare, so plain F6 still looks achievable.

## Milestones

| # | Milestone | Done when |
|---|---|---|
| M0 | Rebuildable disassembly and test harness | ✅ byte-identical |
| M1 | Annotated source: RAM map, kernel, wind physics, object scroller, gauges, and an audit of the reclaimable ROM | ✅ every RAM byte named |
| M2 | Move the game to F6 16K with identical behaviour; add hooks into the new banks | ✅ display output identical, cycle for cycle |
| M3 | Goal: the landing target, safe-descent check, course timer, fuel and hangar refueling, ballast on fire | ✅ a course can be won or lost |
| M4 | Hazards: flak hit test, moving and firing tanks, the tear/damage model | Hazards force altitude choices |
| M5 | Four courses and shifting winds | All courses can be completed |
| M6 | Title, attract mode, results screen, two-player mode, sound, polish | Ships as **Sky Patrol** (finished) |
| M7 | Balance pass and real-hardware test on a Harmony or other flash cart | No frame-timing glitches |

## Open questions

- What should the fire button do: drop ballast (proposed), or something else?
- The full course needs about 12 new RAM bytes: timer, damage, ballast, course, tank X and state, tank shell Y and X, landing flags, and two-player bookkeeping. That fits in about 11 bytes plus the two repurposed ones only with careful packing. The packing should be confirmed at the start of M3 before deciding against F6SC.
