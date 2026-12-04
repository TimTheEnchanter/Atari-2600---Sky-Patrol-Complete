;======================================================================
; F6 BANK 0: new gameplay (M3-M5): goal, landing, timer, fuel/hangar,
; ballast, flak hits, tanks, damage, courses, shifting winds.
;======================================================================
	SEG bank0
	ORG $0000
	RORG $5000

;---- M3 tuning -------------------------------------------------------
TIME_START   = $C8	; 200 ticks x 128 frames = about 7 minutes
GROUND_Y     = $48	; balloon line when resting at altitude 0
NEAR_PX      = 10	; landing tolerance, pixels either side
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

; Runs every frame after the kernel (overscan), before UpdateObjects.
B0_Overscan
	RTS

; Runs every frame after the original logic (VBLANK), before PrepKernel.
B0_VBlank
	LDA gameState
	BEQ VB_Playing
	LDA courseFlags		; attract or game over: not running
	AND #$7F
	STA courseFlags
	RTS
VB_Playing
	BIT courseFlags
	BMI VB_Running
	JSR CourseInit
VB_Running
	LDA endState
	BMI VB_Ended
	JSR Ballast
	JSR CheckGround
	LDA endState
	BMI VB_Show
	JSR TickTimer
	JMP VB_Show
VB_Ended
	JSR Tally
VB_Show
	LDA timer
	STA gaugeBlue		; blue gauge = time left
	RTS

;----------------------------------------------------------------------
; New course: called on the first playing frame after RESET.
CourseInit
	LDA #$C0+BALLAST_N	; running, landed (starts at the base), 3 sandbags
	STA courseFlags
	LDA #TIME_START
	STA timer
	LDA #START_HEAT		; sit at the base until the player burns
	STA heat
	LDA #$00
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
	BNE CG_Air
	LDA objY,X
	CMP #GROUND_Y+1
	BCS CG_Air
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
CG_Hard
	STA endState		; (M4: a hard landing tears the envelope)
CG_OnGround
	JSR NearGround
	BCS CG_Away
	LDX gndSlot
	LDA objType,X
	AND #$F0
	CMP #TYPE_MAN
	BEQ CG_Win
	CMP #TYPE_HANGAR
	BNE CG_Away
	LDA fuel		; at the hangar: refuel
	CMP #$FF
	BEQ CG_Rts
	ADC #$01		; C=0 here
	STA fuel
	RTS
CG_Away
	BIT SWCHB		; stranded? (left difficulty A, no fuel)
	BVC CG_Rts
	LDA fuel
	BNE CG_Rts
	LDA #$82		; course over, lost
	STA endState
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
; C=0 if the ground object is within NEAR_PX pixels of the balloon.
NearGround
	LDX gndSlot
	LDA objX,X
	JSR XToPixel
	STA tmp3
	LDX balloonSlot
	LDA objX,X
	JSR XToPixel
	SEC
	SBC tmp3
	BCS NG_Abs
	EOR #$FF
	ADC #$01
NG_Abs
	CMP #NEAR_PX+1
	RTS

; objX format -> pixel: (lo nibble) x 15 - signed(hi nibble).
XToPixel
	PHA
	AND #$0F
	STA tmp2
	ASL
	ASL
	ASL
	ASL
	SEC
	SBC tmp2
	STA tmp2
	PLA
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
	BCC TA_Over		; lost: straight to game over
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
	BEQ TA_Over
	EOR endState
	STA endState
	LDA #$00
	LDY #$10
TA_Add
	JSR AddScore
	LDX #SFX_TICK
	JMP SfxStart
TA_Over
	LDA #OVER_STATE
	STA gameState
TA_Rts
	RTS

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
	BIT $1FF9		; $FC6 -> back to bank 3 (RTS at $FC9)
	DS 1,$FF		; $FC9
	DS 3,$FF		; $FCA
	JSR B0_VBlank		; $FCD
	BIT $1FF9		; $FD0 (RTS at $FD3)
	DS 1,$FF		; $FD3
	DS $5FF0-*,$FF
B0_Reset			; power-up in this bank: switch to bank 3,
	BIT $1FF9		; which carries on at $FF3 with JMP Reset
	DS $5FFC-*,$FF
	.word B0_Reset,B0_Reset

;======================================================================
; F6 BANK 1: presentation (M6): title, attract, course intro, results,
; two-player bookkeeping, new sound.
;======================================================================
	SEG bank1
	ORG $1000
	RORG $7000

; A = function number. Nothing is defined yet.
B1_Dispatch
	RTS

	DS $7FD4-*,$FF		; free

	DS 3,$FF		; $FD4: bank 3 BIT $1FF7
	JSR B1_Dispatch		; $FD7
	BIT $1FF9		; $FDA (RTS at $FDD)
	DS $7FF0-*,$FF
B1_Reset
	BIT $1FF9
	DS $7FFC-*,$FF
	.word B1_Reset,B1_Reset
