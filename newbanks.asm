;======================================================================
; F6 BANK 0: new gameplay (M3-M5): goal, landing, timer, fuel/hangar,
; ballast, flak hits, tanks, damage, courses, shifting winds.
;======================================================================
	SEG bank0
	ORG $0000
	RORG $5000

;---- M3 tuning -------------------------------------------------------
GROUND_Y     = $48	; balloon line when resting at altitude 0
NEAR_PX      = 14	; landing tolerance, pixels either side
SOFT_HEAT    = $30	; heat below this at touchdown = fast descent (hard)
BALLAST_N    = 3	; sandbags per course
BALLAST_HEAT = $40	; heat added per sandbag (bypasses burner lag)
START_HEAT   = $58	; below the $60 lift threshold
TYPE_MAN     = $90	; landing target (the waving ground crew)
TYPE_HANGAR  = $D0	; refuel point
SFX_BALLAST  = 4
SFX_TICK     = 7
SFX_LOSE     = 5
OVER_STATE   = $40	; gameState value for "game over, show score"
;---- M4 tuning -------------------------------------------------------
HIT_PX       = 8	; burst this close (horizontally) tears the envelope
SKY_COLOUR   = $80
FLASH_COLOUR = $44	; sky colour while the hit flash runs
TANK_AIM_PX  = 24	; tank fires when the balloon is this close
TANK_SHOT_Y  = $10	; shell starts this far above the tank
TANK_MIN_PX  = 20	; keep tanks away from the world-wrap edges
TANK_MAX_PX  = 140
SFX_HIT      = 3
;---- M6 tuning -------------------------------------------------------
INTRO_STEPS  = 8	; course intro card: 8 x 16 frames
LOSE_PAUSE   = $30	; frames/2 to linger after a loss
JINGLE_LEN   = $20	; game-over jingle: 4 notes x 8 frames

; Runs every frame after the kernel (overscan), before UpdateObjects.
; A shell that reached the balloon last frame is now in state $40 (burst);
; UpdateObjects removes it this frame, so each burst is seen exactly once.
B0_Overscan
	BIT courseFlags
	BPL OS_Rts		; no course running
	LDA endState
	BMI OS_Rts
	LDX #$03		; UpdateObjects only handles slots 0-3
OS_Loop
	LDA objType,X
	CMP #$40
	BNE OS_Next
	LDA damage		; no new tear while the last hit is flashing
	CMP #$10
	BCS OS_Next
	STX tmp0
	JSR DistToBalloon
	LDX tmp0
	CMP #HIT_PX+1
	BCS OS_Next
	JSR AddTear
	LDX #SFX_HIT
	JSR SfxStart
	LDX tmp0
OS_Next
	DEX
	BPL OS_Loop
OS_Rts
	RTS

; Runs every frame after the original logic (VBLANK), before PrepKernel.
B0_VBlank
	LDA gameState
	BEQ VB_Playing
	JMP Attract
VB_Playing
	LDA gaugeBlue		; InitRam leaves $F0 here, a value the timer never
	CMP #$F0		; reaches: the world was just (re)built
	BNE VB_Running
	LDA endState
	CMP #$85
	BEQ VB_Init		; next turn: course/player already set up
	LDA courseFlags		; RESET or fire: new game from course 1
	AND #$E7
	STA courseFlags
	LDA m6Flags		; keep only the 1/2-player choice
	AND #$08
	BNE VB_TwoP
	ORA #$10		; one player: the "other player" is already out
VB_TwoP
	STA m6Flags
	LDA #$00
	STA p2Score
	STA p2ScoreM
	STA p2ScoreH
VB_Init
	JSR CourseInit
VB_Running
	LDA endState
	AND #$F0
	CMP #$A0
	BNE VB_NotIntro
	JMP Intro
VB_NotIntro
	LDA endState
	BMI VB_Ended
	JSR Ballast
	JSR CapHeat
	JSR CheckGround
	LDA endState
	BMI VB_Show
	JSR TickTimer
	JSR Tanks
	JMP VB_Show
VB_Ended
	JSR Tally
VB_Show
	LDA damage		; after a hit: 15 x 8 frames of grace (no new
	CMP #$10		; tears), sky red for the first 4 x 8 frames
	BCC VB_Calm
	TAY
	LDA frame
	AND #$07
	BNE VB_NoTick
	TYA
	SBC #$10		; C=1 from the CMP
	STA damage
	TAY
VB_NoTick
	TYA
	LDY #FLASH_COLOUR
	CMP #$C0
	BCS VB_Sky
VB_Calm
	LDY #SKY_COLOUR
VB_Sky
	STY skyColor
	RTS

;----------------------------------------------------------------------
; New course: called on the first playing frame after RESET.
CourseInit
	LDA courseFlags		; keep the course number (bits 3-4)
	AND #$18
	ORA #$C0+BALLAST_N	; running, landed (starts at the base), 3 sandbags
	STA courseFlags
	AND #$18
	LSR
	LSR
	LSR
	TAX
	LDA CourseTime,X
	STA timer
	LDA #START_HEAT		; sit at the base until the player burns
	STA heat
	LDA #$00
	STA damage
	LDA #$A0+INTRO_STEPS	; course intro card first (bank 1)
	STA endState
	RTS

;----------------------------------------------------------------------
; Fire = drop a sandbag: instant heat, no burner lag. One per press.
Ballast
	LDA INPT4
	BMI BA_Released
	LDA courseFlags
	AND #$20
	BNE BA_Rts		; still held from last time
	LDA courseFlags
	ORA #$20
	STA courseFlags
	AND #$07
	BEQ BA_Rts		; none left
	DEC courseFlags		; ballast is in the low bits
	LDA heat
	CLC
	ADC #BALLAST_HEAT
	BCC BA_Set
	LDA #$FF
BA_Set
	STA heat
	LDX #SFX_BALLAST
	JMP SfxStart
BA_Released
	LDA courseFlags
	AND #$DF
	STA courseFlags
BA_Rts
	RTS

;----------------------------------------------------------------------
; Landing logic. Landed = altitude 0 and balloon at the ground line.
CheckGround
	LDX balloonSlot
	LDA altitude
	BNE CG_AirJ
	LDA objY,X
	CMP #GROUND_Y+1
	BCC CG_Down
CG_AirJ
	JMP CG_Air
CG_Down
	BIT courseFlags
	BVS CG_OnGround		; already down
	LDA courseFlags		; touchdown this frame
	ORA #$40
	STA courseFlags
	LDA endState
	AND #$BF
	LDY heat
	CPY #SOFT_HEAT
	BCC CG_Hard
	ORA #$40		; soft landing
	STA endState
	BNE CG_OnGround		; (always: b6 set)
CG_Hard
	STA endState
	JSR AddTear		; a hard landing tears the envelope
CG_OnGround
	LDX gndSlot		; near the ground object?
	JSR DistToBalloon
	CMP #NEAR_PX+1
	BCS CG_Away
	LDX gndSlot
	LDA objType,X
	AND #$F0
	CMP #TYPE_MAN
	BEQ CG_Win
	CMP #TYPE_HANGAR
	BNE CG_Away
	LDA frame		; at the hangar: mend one tear every 64 frames
	AND #$3F
	BNE CG_Fuel
	LDA damage
	AND #$03
	BEQ CG_Fuel
	DEC damage
CG_Fuel
	LDA fuel		; ...and refuel
	CMP #$FF
	BEQ CG_Rts
	ADC #$01		; C=0 here
	STA fuel
	RTS
CG_Away
	LDA damage		; wrecked? (3 tears, not at target/hangar)
	AND #$03
	CMP #$03
	BEQ CG_Lose
	BIT SWCHB		; stranded? (left difficulty A, no fuel)
	BVC CG_Rts
	LDA fuel
	BNE CG_Rts
CG_Lose
	LDA #$82		; course over, lost
	STA endState
	LDA #LOSE_PAUSE
	STA timer
	LDX #SFX_LOSE
	JMP SfxStart
CG_Win
	LDA endState
	AND #$40
	ORA #$81		; course over, won (+ soft bit)
	STA endState
	LDA #$00
	STA hudMode		; show the score for the tally
CG_Rts
	RTS
CG_Air
	LDA courseFlags
	AND #$BF
	STA courseFlags
	RTS

;----------------------------------------------------------------------
; A = |pixel(objX,X) - pixel(balloon)|.  SignedDist: A = pixel(X) - pixel(balloon).
; Deliberately flat (no nested JSRs): the stack bottoms out just above the new RAM.
DistToBalloon
	LDA objX,X
	JSR XToPixel
	STA tmp3
	LDX balloonSlot
	LDA objX,X
	JSR XToPixel
	EOR #$FF		; tmp3 - balloon
	SEC
	ADC tmp3
	BPL DB_Rts
	EOR #$FF
	CLC
	ADC #$01
DB_Rts
	RTS
SignedDist
	LDA objX,X
	JSR XToPixel
	STA tmp3
	LDX balloonSlot
	LDA objX,X
	JSR XToPixel
	EOR #$FF
	SEC
	ADC tmp3
	RTS

;----------------------------------------------------------------------
; One more tear (max 3) and start the hit flash.
AddTear
	LDA damage
	AND #$03
	CMP #$03
	BEQ AT_Flash
	INC damage
AT_Flash
	LDA damage
	ORA #$F0
	STA damage
	RTS

; Tears limit how hot the envelope can get: 0 = full lift, 1 = no fast
; climb, 2 = slow climb only, 3 = cannot stay up.
CapHeat
	LDA damage
	AND #$03
	TAX
	LDA HeatCap,X
	CMP heat
	BCS CH_Rts
	STA heat
CH_Rts
	RTS
HeatCap	.byte $FF,$CF,$A7,$5F

;----------------------------------------------------------------------
; Tanks creep toward the balloon and fire straight up when it is close.
; Their shells are ordinary flak shells (type $20), so the original code
; flies, bursts and removes them, and B0_Overscan scores the hits.
Tanks
	LDX gndSlot
	LDA objType,X
	AND #$F0
	CMP #$B0
	BEQ TK_Tank
	CMP #$C0
	BNE TK_Rts
TK_Tank
	LDA objY,X
	BMI TK_Rts		; ground off screen (negative Y) - M5 fix
	CMP #$08
	BCC TK_Rts		; not on screen
	LDA frame
	AND #$0F
	BNE TK_Rts		; move every 16 frames: never faster than the
				; slowest wind, so a tank can't pin the world
	JSR SignedDist		; A = tank - balloon (pixels), kept in tmp0
	STA tmp0
	LDX gndSlot
	LDA objX,X
	JSR XToPixel		; tank pixel, for the edge limits
	LDY tmp0
	BEQ TK_Fire
	BMI TK_Up		; tank pixel is below the balloon's
	CMP #TANK_MIN_PX
	BCC TK_Fire
	SEC			; StepXRight (C=1) lowers the pixel value
	BCS TK_Step
TK_Up
	CMP #TANK_MAX_PX
	BCS TK_Fire
	CLC			; C=0 raises it
TK_Step
	LDX gndSlot
	LDA objX,X
	JSR B0_StepX
	LDX gndSlot
	STA objX,X
TK_Fire
	LDA frame		; fire on a fixed beat: once every 128 frames
	AND #$70		; (we only get here when frame AND $0F = 0) - M7
	BEQ TK_Ready
TK_Rts
	RTS
TK_Ready
	LDA tmp0		; close enough to aim?
	BPL TK_Abs
	EOR #$FF
	CLC
	ADC #$01
TK_Abs
	CMP #TANK_AIM_PX+1
	BCS TK_Rts
	LDX #$03		; only one shell in the air at a time
TK_Scan
	LDA objType,X
	CMP #$20
	BCC TK_Scan2
	CMP #$50
	BCC TK_Rts
TK_Scan2
	DEX
	BPL TK_Scan
	LDX gndSlot		; find the end of the list (must leave room)
TK_End
	INX
	LDA objType,X
	BNE TK_End
	CPX #$04
	BCS TK_Rts
	LDY gndSlot		; spawn height must stay below the slot above
	LDA objY,Y
	CLC
	ADC #TANK_SHOT_Y
	CMP objY-1,Y
	BCS TK_Rts
	STA tmp3
	LDA #$00
	STA objType+1,X
TK_Shift
	LDA objType-1,X
	STA objType,X
	LDA objX-1,X
	STA objX,X
	LDA objY-1,X
	STA objY,X
	DEX
	CPX gndSlot
	BNE TK_Shift
	LDA #$20		; the new shell keeps the tank's X
	STA objType,X
	LDA tmp3
	STA objY,X
	INC gndSlot
	LDX #SFX_HIT
	JMP SfxStart

; Copy of the original StepX (C=1: StepXRight, C=0: the other way).
B0_StepX
	BCS BS_Right
	SEC
	SBC #$10
	CMP #$80
	BNE BS_1
	LDA #$21
BS_1
	CMP #$8A
	BNE BS_2
	RTS
BS_2
	CMP #$7A
	BNE BS_3
	LDA #$60
BS_3
	STA tmp1
	AND #$F0
	CMP #$80
	BNE BS_4
	LDA tmp1
	SEC
	SBC #$0F
	STA tmp1
BS_4
	LDA tmp1
	RTS
BS_Right
	CLC
	ADC #$10
	CMP #$31
	BNE BS_5
	LDA #$90
BS_5
	CMP #$70
	BNE BS_6
	LDA #$8A
	RTS
BS_6
	STA tmp1
	AND #$F0
	CMP #$80
	BNE BS_7
	LDA tmp1
	CLC
	ADC #$0F
	STA tmp1
BS_7
	LDA tmp1
	RTS

; objX format -> pixel: (lo nibble) x 15 - signed(hi nibble). Uses tmp1, tmp2.
XToPixel
	STA tmp1
	AND #$0F
	STA tmp2
	ASL
	ASL
	ASL
	ASL
	SEC
	SBC tmp2
	STA tmp2
	LDA tmp1
	LSR
	LSR
	LSR
	LSR
	CMP #$08
	BCC XP_Pos
	ORA #$F0
XP_Pos
	EOR #$FF		; tmp2 - fine
	SEC
	ADC tmp2
	RTS

;----------------------------------------------------------------------
; One tick every 128 frames. Out of time = course lost.
TickTimer
	LDA frame
	AND #$7F
	BNE TT_Rts
	DEC timer
	BNE TT_Rts
	LDA #$82
	STA endState
	LDA #LOSE_PAUSE
	STA timer
	LDX #SFX_LOSE
	JMP SfxStart
TT_Rts
	RTS

;----------------------------------------------------------------------
; After a win, count bonuses into the score, then end the game:
; 10 per time tick, 100 per 1/16 tank of fuel (difficulty A),
; 1000 for a soft landing.
Tally
	LDA endState
	LSR
	BCS TA_Won
	LDA timer		; lost: short pause, then the next turn
	BEQ TA_LostDone
	LDA frame
	AND #$01
	BNE TA_Rts
	DEC timer
	RTS
TA_LostDone
	SEC			; this player is out
	JMP NextTurn
TA_Won
	LDA frame
	AND #$01
	BNE TA_Rts
	LDA timer
	BEQ TA_Fuel
	DEC timer
	LDA #$10
	LDY #$00
	JMP TA_Add
TA_Fuel
	BIT SWCHB
	BVC TA_Land		; unlimited fuel: no fuel bonus
	LDA fuel
	CMP #$10
	BCC TA_Land
	SBC #$10
	STA fuel
	LDA #$00
	LDY #$01
	JMP TA_Add
TA_Land
	LDA endState
	AND #$40
	BEQ TA_Done
	EOR endState
	STA endState
	LDA #$00
	LDY #$10
TA_Add
	JSR AddScore
	LDX #SFX_TICK
	JMP SfxStart
TA_Done
	LDA courseFlags		; tally finished after a win
	AND #$18
	CMP #$18
	BEQ NextTurn		; that was course 4: this player is done (C=1)
	LDA courseFlags		; next course for this player
	CLC
	ADC #$08
	STA courseFlags
	CLC			; still in
	JMP NextTurn
TA_Rts
	RTS

;----------------------------------------------------------------------
; After a course: C=1 if the player who just flew is out (lost, or
; finished course 4). Hand over to the other player if they are still in,
; else carry on, else game over.
NextTurn
	ROR tmp0		; b7 = this player is out
	LDA m6Flags
	AND #$18
	CMP #$08		; two players, and the other one still in?
	BNE NT_Same
	LDX #$02		; swap scores
NT_SwapScore
	LDA score,X
	PHA
	LDA p2ScoreTbl,X
	TAY
	LDA $00,Y
	STA score,X
	PLA
	STA $00,Y
	DEX
	BPL NT_SwapScore
	LDA courseFlags		; swap courses: cur (b3-4) <-> other (m6 b0-1)
	LSR
	LSR
	LSR
	AND #$03
	STA tmp1		; current player's course
	LDA m6Flags
	AND #$03
	ASL
	ASL
	ASL
	STA tmp2		; other's course, in courseFlags position
	LDA courseFlags
	AND #$E7
	ORA tmp2
	STA courseFlags
	LDA m6Flags		; new current player = the other one
	AND #$04
	EOR #$04
	STA tmp2
	LDA m6Flags
	AND #$E8		; keep phase, start request, 2P
	ORA tmp2		; new current player
	ORA tmp1		; the player we leave: their course
	BIT tmp0
	BPL NT_InFlag
	ORA #$10		; ...and whether they are out
NT_InFlag
	STA m6Flags
	LDA #$85		; rebuild the world for the next flight
	STA endState
	RTS
NT_Same
	BIT tmp0
	BMI NT_Over
	LDA #$85		; same player, next course
	STA endState
	RTS
NT_Over
	LDA #OVER_STATE		; game over: results card, falling jingle
	STA gameState
	LDA m6Flags
	AND #$3F		; attract phase 0 = results first
	STA m6Flags
	LDA #JINGLE_LEN
	STA timer
	RTS
p2ScoreTbl	.byte p2Score,p2ScoreM,p2ScoreH

;----------------------------------------------------------------------
; Attract / game over (gameState <> 0): phases, 1/2 players, fire to start.
Attract
	LDA courseFlags		; not running
	AND #$7F
	STA courseFlags
	LDA #SKY_COLOUR		; never leave the sky stuck mid-flash
	STA skyColor
	LDA frame		; next attract phase every 256 frames
	BNE AT_Input
	LDA m6Flags
	CLC
	ADC #$40
	STA m6Flags
AT_Input
	LDA gameState		; player count only while the title is showing
	CMP #OVER_STATE
	BNE AT_Stick
	LDA m6Flags
	AND #$C0
	CMP #$80
	BNE AT_Fire
AT_Stick
	LDA SWCHA
	BMI AT_NoRight
	LDA m6Flags		; right: two players
	ORA #$08
	STA m6Flags
	BNE AT_Fire
AT_NoRight
	ASL
	BMI AT_Fire
	LDA m6Flags		; left: one player
	AND #$F7
	STA m6Flags
AT_Fire
	LDA INPT4
	BMI AT_Released
	LDA courseFlags
	AND #$20
	BNE AT_Jingle		; still held (e.g. from the last ballast drop)
	LDA courseFlags
	ORA #$20
	STA courseFlags
	LDA m6Flags		; ask bank 3 to start a game (OverscanGate)
	ORA #$20
	STA m6Flags
	BNE AT_Jingle
AT_Released
	LDA courseFlags
	AND #$DF
	STA courseFlags
AT_Jingle
	LDA gameState		; falling jingle after a game over
	CMP #OVER_STATE
	BNE AT_Rts
	LDA timer
	BEQ AT_Rts
	CMP #$F0
	BCS AT_Rts
	LDA frame
	AND #$01
	BNE AT_Rts
	DEC timer
	LDA timer
	LSR
	LSR
	LSR
	TAX
	LDA OverNotes,X
	LDY #$06
	JMP PlayNote
AT_Rts
	RTS

; Course intro: card on screen (bank 1), world frozen, rising jingle.
Intro
	LDA frame
	AND #$0F
	BNE IN_Note
	DEC endState
	LDA endState
	CMP #$A0
	BNE IN_Note
	LDA #$00		; go!
	STA endState
	RTS
IN_Note
	LDA endState
	AND #$0F
	CMP #INTRO_STEPS-3
	BCC IN_Rts		; notes on the first four steps only
	SEC
	SBC #INTRO_STEPS-3
	TAX
	LDA IntroNotes,X
	LDY #$06
	JMP PlayNote
IN_Rts
	RTS

; A = AUDF value, Y = volume. Held by re-priming the original sound
; engine's effect 5 every frame (it sets AUDF1 = sfxFreq+1, AUDV1 = sfxVol/2).
PlayNote
	SEC
	SBC #$01
	STA sfxFreq
	TYA
	ASL
	ORA #$01
	STA sfxVol
	LDA #$05
	STA sfxId
	LDA #$0C
	STA AUDC1
	RTS
IntroNotes	.byte 9,11,14,17	; indexed 3..0 as the countdown runs: rising
OverNotes	.byte 23,19,15,12	; indexed 3..0 as the timer runs down: falling

; Time per course, in ticks of 128 frames. Set from autopilot runs (first
; arrival at the target screen + a landing allowance, then +40%):
; course 1 ~3.3 min, 2 ~4.1 min, 3 ~6.6 min, 4 ~7.5 min.
CourseTime
	.byte 100,125,200,225

; score += A (ones/tens) + Y (hundreds/thousands), BCD.
AddScore
	SED
	CLC
	ADC score
	STA score
	TYA
	ADC score+1
	STA score+1
	LDA #$00
	ADC score+2
	STA score+2
	CLD
	RTS

; Start sound effect X on channel 1 (same tables as the original PlaySfx,
; without its priority and attract-mode checks).
SfxStart
	STX sfxId
	LDA B0_SfxAudc,X
	STA AUDC1
	LDA B0_SfxOr,X
	STA sfxOr
	LDA B0_SfxFreq,X
	STA sfxFreq
	STA AUDF1
	LDA B0_SfxVol,X
	STA sfxVol
	STA AUDV1
	RTS
B0_SfxAudc	.byte $0A,$03,$02,$02,$08,$03,$0C,$04
B0_SfxFreq	.byte $00,$04,$10,$00,$E0,$00,$10,$0F
B0_SfxVol	.byte $00,$0F,$0F,$1F,$0F,$1F,$1F,$1F
B0_SfxOr	.byte $00,$00,$00,$00,$00,$00,$00,$07

	DS $5FC0-*,$FF		; free

; Landing pads for the bank 3 trampolines (same offsets as bank 3).
	DS 3,$FF		; $FC0: bank 3 BIT $1FF6
	JSR B0_Overscan		; $FC3
	BIT $1FF9		; $FC6 -> bank 3 continues at $FC9
	DS 3,$FF		; $FC9: bank 3 JMP UpdateObjects
	DS 3,$FF		; $FCC: bank 3 BIT $1FF6
	JSR B0_VBlank		; $FCF
	BIT $1FF9		; $FD2 -> bank 3 continues at $FD5
	DS $5FF0-*,$FF
B0_Reset			; power-up in this bank: switch to bank 3,
	BIT $1FF9		; which carries on at $FF3 with JMP Reset
	DS $5FFC-*,$FF
	.word B0_Reset,B0_Reset

;======================================================================
; F6 BANK 1: presentation (M6) - text cards for the title, course intro
; and results, drawn by a 48-pixel six-character kernel.
;======================================================================
	SEG bank1
	ORG $1000
	RORG $7000

; The card kernel leaves through here, like the game kernel's K_ToBank1:
; bank 3 carries on at $x003 (JMP OverscanHook).
B1_Exit
	BIT $1FF9

; A = function number for Far1_Call. Nothing is defined yet.
B1_Dispatch
	RTS

;---- card kernel tuning ----------------------------------------------
TXT_X        = 55	; left edge of the six characters (P0); P1 is +8
CARD_SKY     = $80	; background, same blue as the game sky
VIS_TIMER    = 228	; TIM64T for the 193 visible lines (frame = 264, like the game)
TOP_LINES    = 10	; blank lines above the first row
ROW_LINES    = 21	; lines per row slot (16 text + setup + gap)
; Card rows: 4 bytes each - string lo, string hi, colour, value source.
;   source: 0 none, 1 course, 2 current player, 3 game variation (burner
;   lag), 4 player-1 score, 5 player-2 score, 6 "1 PLYR"/"2 PLYR", 7 skip
SRC_NONE=0
SRC_COURSE=1
SRC_PLAYER=2
SRC_LAG=3
SRC_SCORE1=4
SRC_SCORE2=5
SRC_PLAYERS=6
SRC_SKIP=7

;----------------------------------------------------------------------
; Entered from bank 3 (Far1_Card) during VBLANK, instead of PrepKernel +
; the game kernel. Must finish exactly like the game kernel: 193 visible
; lines, then TIM64T $23 and VBLANK on, then out through B1_Exit.
B1_Kernel
	JSR PickCard		; tmp2/tmp3 -> card table
	LDA #$00
	STA GRP0
	STA GRP1
	STA ENAM0
	STA ENAM1
	STA ENABL
	STA PF0
	STA PF1
	STA PF2
	STA HMCLR
	LDA #CARD_SKY
	STA COLUBK
	LDA #$03		; three copies close: 48 pixels
	STA NUSIZ0
	STA NUSIZ1
	LDA #$01
	STA VDELP0
	STA VDELP1
	LDA #>Font		; text pointers live in the score-digit slots
	STA digitPtr+1
	STA digitPtr+3
	STA digitPtr+5
	STA digitPtr+7
	STA digitPtr+9
	STA digitPtr+11
	LDX #$00
	LDA #TXT_X
	JSR B1_PosObj
	LDX #$01
	LDA #TXT_X+8
	JSR B1_PosObj
	STA WSYNC
	STA HMOVE
BK_WaitV
	BIT TIMINT
	BPL BK_WaitV
	STA WSYNC
	LDA #$00
	STA VBLANK
	LDA #VIS_TIMER
	STA TIM64T
	LDX #TOP_LINES
BK_Top
	STA WSYNC
	DEX
	BNE BK_Top
	LDA #$00
	STA kCloudRow		; row number 0-7 (kernel variable, free here)
BK_Row
	JSR SetupRow		; pointers + colour for this row (C=1: skip row)
	BCC BK_Draw
	LDX #ROW_LINES-1	; blank row: same height as a text row
BK_Blank
	STA WSYNC
	DEX
	BNE BK_Blank
	BEQ BK_Gap
BK_Draw
	LDY #$07		; glyph row (bottom row first, so count down)
	STY tmp0
	LDA (digitPtr),Y
	STA GRP0
BK_Line				; each glyph row is drawn on two scanlines
	STA WSYNC
	LDA (digitPtr+2),Y	; 5
	STA GRP1		; 8
	LDA (digitPtr+4),Y	; 13
	STA GRP0		; 16
	LDA (digitPtr+10),Y	; 21
	STA tmp1		; 24
	LDA (digitPtr+8),Y	; 29
	TAX			; 31
	LDA (digitPtr+6),Y	; 36
	LDY tmp1		; 39
	BIT tmp1		; 42 (delay: centres the text)
	STA GRP1		; 45
	STX GRP0		; 48
	STY GRP1		; 51
	STA GRP0		; 54
	LDY tmp0		; 57 same glyph row for the second scanline
	DEC tmp0		; 62
	LDA (digitPtr),Y	; 67
	STA GRP0		; 70
	STA WSYNC		; (writes at 73)
	LDA (digitPtr+2),Y
	STA GRP1
	LDA (digitPtr+4),Y
	STA GRP0
	LDA (digitPtr+10),Y
	STA tmp1
	LDA (digitPtr+8),Y
	TAX
	LDA (digitPtr+6),Y
	LDY tmp1
	BIT tmp1
	STA GRP1		; 45
	STX GRP0		; 48
	STY GRP1		; 51
	STA GRP0		; 54
	LDY tmp0		; 57 next glyph row ($FF when done)
	LDA (digitPtr),Y	; 62 (harmless read on the way out)
	STA GRP0		; 65
	CPY #$80		; 67
	BCC BK_Line		; 70 (+STA WSYNC writes at 73)
	LDA #$00		; clear both (and the delayed copies)
	STA GRP0
	STA GRP1
	STA GRP0
BK_Gap
	STA WSYNC
	INC kCloudRow
	LDA kCloudRow
	CMP #$08
	BCC BK_Row
	LDA #$16		; give the score digits their page back
	STA digitPtr+1
	STA digitPtr+3
	STA digitPtr+5
	STA digitPtr+7
	STA digitPtr+9
	STA digitPtr+11
	LDA #$00
	STA VDELP0
	STA VDELP1
	STA NUSIZ0
	STA NUSIZ1
BK_WaitEnd
	BIT TIMINT
	BPL BK_WaitEnd
	STA WSYNC		; same ending as K_Exit
	LDA #$23
	STA TIM64T
	LDA #$02
	STA VBLANK
	JMP B1_Exit

; X = object (0/1), A = x position. Standard divide-by-15 positioning.
B1_PosObj
	STA WSYNC
	SEC
BP_Div
	SBC #15
	BCS BP_Div
	EOR #$07
	ASL
	ASL
	ASL
	ASL
	STA HMP0,X
	STA RESP0,X
	RTS

;----------------------------------------------------------------------
; Row kCloudRow of the card at (tmp2): set the six text pointers and the
; colour. Returns C=1 if the row is blank (skipped).
SetupRow
	LDA kCloudRow
	ASL
	ASL
	TAY			; Y = row * 4
	LDA (tmp2),Y		; string lo
	STA tmp0
	INY
	LDA (tmp2),Y		; string hi
	STA tmp1
	INY
	LDA (tmp2),Y		; colour
	STA COLUP0
	STA COLUP1
	INY
	LDA (tmp2),Y		; value source
	CMP #SRC_SKIP
	BNE SR_Use
	SEC
	RTS
SR_Use
	CMP #SRC_SCORE1
	BEQ SR_Score
	CMP #SRC_SCORE2
	BEQ SR_Score
	CMP #SRC_PLAYERS
	BNE SR_Value
	LDA m6Flags		; "1 PLYR" / "2 PLYR" (b3 = two players)
	AND #$08
	BNE SR_TwoStr
	LDA #<Txt_PLAYR1
	LDX #>Txt_PLAYR1
	JMP SR_P1Str
SR_TwoStr
	LDA #<Txt_PLAYR2
	LDX #>Txt_PLAYR2
SR_P1Str
	STA tmp0
	STX tmp1
	LDA #$00
	BEQ SR_Copy
SR_Value			; value for the '#' glyph slot
	TAX
	LDA #$00
	CPX #SRC_COURSE
	BNE SR_V2
	LDA courseFlags
	LSR
	LSR
	LSR
	AND #$03
	BPL SR_VInc
SR_V2
	CPX #SRC_PLAYER
	BNE SR_V3
	LDA m6Flags
	LSR
	LSR
	AND #$01
	BPL SR_VInc
SR_V3
	CPX #SRC_LAG
	BNE SR_Copy
	LDA variation
SR_VInc
	CLC
	ADC #$01
SR_Copy
	STA kCloudLine		; the value (kernel variable, free during a card)
	LDY #$00
	LDX #$00
SR_Loop
	LDA (tmp0),Y
	CMP #$FF
	BNE SR_Glyph
	LDA kCloudLine
SR_Glyph
	ASL
	ASL
	ASL
	STA digitPtr,X
	INX
	INX
	INY
	CPY #$06
	BCC SR_Loop
	CLC
	RTS

SR_Score			; A = SRC_SCORE1 / SRC_SCORE2
	SEC
	SBC #SRC_SCORE1		; wanted player 0/1
	STA tmp1
	LDA m6Flags
	LSR
	LSR
	AND #$01		; current player
	EOR tmp1		; 0 = the wanted player is the one in score
	BNE SR_Other
	LDA score+2
	LDX score+1
	LDY score
	JMP SR_Digits
SR_Other
	LDA p2ScoreH
	LDX p2ScoreM
	LDY p2Score
SR_Digits
	STY tmp1		; low byte
	STX tmp0		; middle byte
	TAY			; high byte
	LSR
	LSR
	LSR
	LSR
	ASL
	ASL
	ASL
	STA digitPtr
	TYA
	AND #$0F
	ASL
	ASL
	ASL
	STA digitPtr+2
	LDA tmp0
	LSR
	LSR
	LSR
	LSR
	ASL
	ASL
	ASL
	STA digitPtr+4
	LDA tmp0
	AND #$0F
	ASL
	ASL
	ASL
	STA digitPtr+6
	LDA tmp1
	LSR
	LSR
	LSR
	LSR
	ASL
	ASL
	ASL
	STA digitPtr+8
	LDA tmp1
	AND #$0F
	ASL
	ASL
	ASL
	STA digitPtr+10
	LDX #$00		; blank leading zeros (keep the last digit)
SR_Blank
	LDA digitPtr,X
	BNE SR_BlankDone
	LDA #80			; space glyph (10 x 8)
	STA digitPtr,X
	INX
	INX
	CPX #$0A
	BCC SR_Blank
SR_BlankDone
	CLC
	RTS

;----------------------------------------------------------------------
; Choose the card for this frame: tmp2/tmp3 -> card table.
PickCard
	LDA gameState
	BEQ PC_Intro		; playing: only the course intro uses a card
	CMP #$40
	BNE PC_Title		; attract (power-on or SELECT): title
	LDA m6Flags		; game over: phases 0-1 results, 2 title
	AND #$C0
	CMP #$80
	BEQ PC_Title
	LDA m6Flags
	AND #$08
	BNE PC_Res2
	LDA endState		; one player: completed all four courses?
	CMP #$81
	BNE PC_Over1
	LDA courseFlags
	AND #$18
	CMP #$18
	BNE PC_Over1
	LDA #<Card_Done1
	LDX #>Card_Done1
	BNE PC_Set
PC_Over1
	LDA #<Card_Over1
	LDX #>Card_Over1
	BNE PC_Set
PC_Res2
	LDA #<Card_Res2
	LDX #>Card_Res2
	BNE PC_Set
PC_Intro
	LDA m6Flags
	AND #$08
	BNE PC_Intro2
	LDA #<Card_Intro1
	LDX #>Card_Intro1
	BNE PC_Set
PC_Intro2
	LDA #<Card_Intro2
	LDX #>Card_Intro2
	BNE PC_Set
PC_Title
	LDA #<Card_Title
	LDX #>Card_Title
PC_Set
	STA tmp2
	STX tmp3
	RTS

;---- cards: 8 rows x (string lo, string hi, colour, value source) ------
YELLOW = $1E
WHITE  = $0E
RED    = $46
ORANGE = $3A
GREEN  = $C8
Card_Title
	.byte <Txt_SKY,>Txt_SKY,YELLOW,SRC_NONE
	.byte <Txt_PATROL,>Txt_PATROL,YELLOW,SRC_NONE
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_IMAGIC,>Txt_IMAGIC,RED,SRC_NONE
	.byte <Txt_YEAR,>Txt_YEAR,RED,SRC_NONE
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,WHITE,SRC_PLAYERS
	.byte <Txt_LAG,>Txt_LAG,GREEN,SRC_LAG
Card_Intro1
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_COURSE,>Txt_COURSE,WHITE,SRC_NONE
	.byte <Txt_DIGIT,>Txt_DIGIT,YELLOW,SRC_COURSE
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
Card_Intro2
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_PLAYER,>Txt_PLAYER,WHITE,SRC_NONE
	.byte <Txt_DIGIT,>Txt_DIGIT,YELLOW,SRC_PLAYER
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_COURSE,>Txt_COURSE,WHITE,SRC_NONE
	.byte <Txt_DIGIT,>Txt_DIGIT,YELLOW,SRC_COURSE
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
Card_Over1
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_GAME,>Txt_GAME,RED,SRC_NONE
	.byte <Txt_OVER,>Txt_OVER,RED,SRC_NONE
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,WHITE,SRC_SCORE1
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
Card_Done1
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_WELL,>Txt_WELL,YELLOW,SRC_NONE
	.byte <Txt_DONE,>Txt_DONE,YELLOW,SRC_NONE
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,WHITE,SRC_SCORE1
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
	.byte 0,0,0,SRC_SKIP
Card_Res2
	.byte <Txt_RESULT,>Txt_RESULT,YELLOW,SRC_NONE
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_PLYR1,>Txt_PLYR1,WHITE,SRC_NONE
	.byte 0,0,YELLOW,SRC_SCORE1
	.byte 0,0,0,SRC_SKIP
	.byte <Txt_PLYR2,>Txt_PLYR2,WHITE,SRC_NONE
	.byte 0,0,YELLOW,SRC_SCORE2
	.byte 0,0,0,SRC_SKIP

	include "font.asm"

	DS $7FD8-*,$FF		; free

	DS 3,$FF		; $FD8: bank 3 BIT $1FF7 (Far1_Call)
	JSR B1_Dispatch		; $FDB
	BIT $1FF9		; $FDE
	DS 1,$FF		; $FE1: bank 3 RTS
	DS 3,$FF		; $FE2: bank 3 BIT $1FF7 (Far1_Card)
	JMP B1_Kernel		; $FE5
	DS $7FF0-*,$FF
B1_Reset
	BIT $1FF9
	DS $7FFC-*,$FF
	.word B1_Reset,B1_Reset
