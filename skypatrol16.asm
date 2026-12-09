; Sky Patrol (Imagic, 1982, Brad Stewart) - unreleased prototype
; 16K F6 master source (M2). Banks 2-3 are the original game; banks 0-1 are new.
; Build: dasm skypatrol16.asm -f3 -oskypatrol16.bin
	processor 6502

VSYNC   = $00
VBLANK  = $01
WSYNC   = $02
RSYNC   = $03
NUSIZ0  = $04
NUSIZ1  = $05
COLUP0  = $06
COLUP1  = $07
COLUPF  = $08
COLUBK  = $09
CTRLPF  = $0A
REFP0   = $0B
REFP1   = $0C
PF0     = $0D
PF1     = $0E
PF2     = $0F
RESP0   = $10
RESP1   = $11
RESM0   = $12
RESM1   = $13
RESBL   = $14
AUDC0   = $15
AUDC1   = $16
AUDF0   = $17
AUDF1   = $18
AUDV0   = $19
AUDV1   = $1A
GRP0    = $1B
GRP1    = $1C
ENAM0   = $1D
ENAM1   = $1E
ENABL   = $1F
HMP0    = $20
HMP1    = $21
HMM0    = $22
HMM1    = $23
HMBL    = $24
VDELP0  = $25
VDELP1  = $26
VDELBL  = $27
RESMP0  = $28
RESMP1  = $29
HMOVE   = $2A
HMCLR   = $2B
CXCLR   = $2C
SWCHA   = $0280
SWACNT  = $0281
SWCHB   = $0282
SWBCNT  = $0283
INTIM   = $0284
TIMINT  = $0285
TIM1T   = $0294
TIM8T   = $0295
TIM64T  = $0296
T1024T  = $0297
CXM0P   = $00
CXM1P   = $01
CXP0FB  = $02
CXP1FB  = $03
CXM0FB  = $04
CXM1FB  = $05
CXBLPF  = $06
CXPPMM  = $07
INPT0   = $08
INPT1   = $09
INPT2   = $0A
INPT3   = $0B
INPT4   = $0C
INPT5   = $0D

; ---- RAM ----
kObjIdx     = $80	; kernel: object list index being drawn
kCloudRow   = $81	; kernel: cloud row index
kSprLine    = $82	; kernel: sprite line counter (neg = not started)
kCloudLine  = $83	; kernel: line within cloud row
objType     = $84	; [5] sorted sky-object list: type/state, also gfx/colour ptr lo ($00 ends list)
cloudType   = $89	; [13] cloud rows: gfx/colour ptr lo
objX        = $96	; [5] object X (HMxx hi nibble | coarse lo)
cloudX      = $9B	; [13] cloud row X
objY        = $A8	; [5] object Y (sorted, top first); $AD spare
gndSlot     = $AE	; slot of the ground object / end of flak shells
worldScreen = $AF	; world screen 0-26 (start 1)
gndLine     = $B0	; scanline where ground colour starts
skyColor    = $B1	; sky colour ($80)
gaugeBlue   = $B2	; 3rd (blue) gauge - NEVER WRITTEN, stays $F0
fuel        = $B3	; fuel (green gauge), -2 per 32f of burn on diff A
heat        = $B4	; envelope heat (red gauge): +$10 burning / -2 idle / -6 venting per 32f
burnLag1    = $B5	; burner lag shift reg 1 (variation 2+)
burnLag2    = $B6	; burner lag shift reg 2 (variation 3)
scoredFlags = $B7	; [7] 2-bit-per-screen "already scored" flags for 27 screens
score       = $BE	; [3] BCD score, low byte first
cloudTop    = $C1	; index of top visible cloud row
balloonSlot = $C2	; slot of the balloon in objType list
altitude    = $C3	; altitude 0-$9B (world scroll)
objsBelow   = $C4	; objects scrolled off the bottom
sfxId       = $C5	; current sound effect (0 = none)
p0GfxPtr    = $C6	; 
p1GfxPtr    = $C8	; 
p0ColPtr    = $CA	; 
p1ColPtr    = $CC	; 
digitPtr    = $CE	; [6] score digit ptr pairs (hi=$16)
gameState   = $DA	; bit7 = attract/game over, 0 = playing
switchPrev  = $DB	; console switch history
selectTimer = $DC	; SELECT auto-repeat timer
variation   = $DD	; game variation 0-2 = burner lag
frame       = $DE	; frame counter
frameHi     = $DF	; 
windPhase   = $E0	; wind sub-pixel phase 0-7
balloonDrift= $E1	; balloon drift (wind at balloon level)
levelWind   = $E2	; wind of current level
gunAnim     = $E3	; ack-ack gun animation step 0-7
hudMode     = $E4	; bit7: 1 = gauges, 0 = score
altFine     = $E5	; altitude within level (C3 mod 15, inverted)
altLevel    = $E6	; wind level (C3 / 15)
tmp0        = $E7	; 
tmp1        = $E8	; 
tmp2        = $E9	; 
tmp3        = $EA	; 
bkColor     = $EB	; current background colour in kernel
sfxFreq     = $EC	; sfx frequency
sfxVol      = $ED	; sfx volume/timer
sfxOr       = $EE	; sfx freq OR mask
; ---- New RAM (M3+). $EF-$F9 were unused in the prototype. ----
courseFlags = $EF	; b7 running, b6 landed, b5 fire held, b3-4 course (0-3), b0-2 ballast left
timer       = gaugeBlue	; ($B2) course time left, 1 tick = 128 frames - the blue gauge shows it
		; directly. InitRam leaves $F0 there, a value the timer never reaches.
endState    = $F1	; b7 course over, b0 won, b6 soft touchdown (set while flying); $84 = next course
damage      = $F2	; b0-1 envelope tears (0-3), b4-7 grace countdown (x 8 frames)
windPtr     = $F4	; (2 bytes) -> this course's wind row for the current shift, set each
		; frame by DispatchGate
m6Flags     = $DF	; b7-6 attract phase, b5 start request, b4 other player finished,
		; b3 two-player game, b2 current player (0 = P1), b1-0 other player's course
p2Score     = $F0	; other player's BCD score: low byte $F0, middle $F3, high $F6
p2ScoreM    = $F3
p2ScoreH    = $F6
; $EF-$F6 are now all in use; $F7 is stack margin. $F7 margin; the stack reaches $F8 at worst (bank 0 hooks). frameHi ($DF) is reclaimable. Stack grows down from $FF.


	include "newbanks.asm"	; F6 banks 0 and 1 (new code)

; ======== F6 BANK 2  (original bank 0: display kernel) ========
	SEG bank2
	ORG $2000
	RORG $1000
;----------------------------------------------------------------------
; Bank 0 -> bank 1 trampoline (also reached from $1FF0 reset stub).
K_ToBank1
	LDA $1FF9
	JMP K_Entry
L0_1006
	NOP
	BEQ L0_1057
L0_1009
	CPY #$FF
	BNE L0_1013
	INC kObjIdx
	NOP
	NOP
	BNE L0_1053
L0_1013
	NOP
	NOP
	NOP
	NOP
	BNE L0_1053
L0_1019
	NOP
	BEQ L0_1091
L0_101C
	CPY #$FF
	BNE L0_1026
	INC kObjIdx
	NOP
	NOP
	BNE L0_108D
L0_1026
	NOP
	NOP
	NOP
	NOP
	BNE L0_108D
L0_102C
	JMP K_Hud
L0_102F
	NOP
	LDY kCloudLine
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
	LDA (p1GfxPtr),Y
	STA GRP1
	LDA (p1ColPtr),Y
	STA COLUP1
;----------------------------------------------------------------------
; Sky kernel: P0 = sorted object list (balloon, flak, ground object), P1 = cloud rows.
; Background switches to ground colour at gndLine. No collision registers are used.
K_SkyLoop
	DEX
	BEQ L0_102C
L0_1045
	LDY kSprLine
	BMI L0_1009
	LDA (p0GfxPtr),Y
	STA tmp1
	LDA (p0ColPtr),Y
	CPY #$0F
	BEQ L0_1006
L0_1053
	INY
	.byte $8C,$82,$00	; STY kSprLine (abs)
L0_1057
	DEC kCloudLine
	LDY kCloudLine
	BPL L0_102F
	NOP
	NOP
	NOP
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
L0_1068
	DEX
	BEQ L0_102C
	LDY kCloudRow
	INC kCloudRow
	.byte $B9,$89,$00	; LDA cloudType,Y (abs)
	STA p1GfxPtr
	STA p1ColPtr
	.byte $B9,$9B,$00	; LDA cloudX,Y (abs)
	STA HMP1
	AND #$0F
	STA tmp0
	LDY kSprLine
	BMI L0_101C
	LDA (p0GfxPtr),Y
	STA tmp1
	LDA (p0ColPtr),Y
	CPY #$0F
	BEQ L0_1019
L0_108D
	INY
	.byte $8C,$82,$00	; STY kSprLine (abs)
L0_1091
	NOP
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
L0_109A
	DEX
	BEQ L0_1109
	LDY tmp0
L0_109F
	DEY
	BPL L0_109F
	STA RESP1
	STA WSYNC
	STA HMOVE
	LDY kSprLine
	BMI L0_110C
	LDA (p0GfxPtr),Y
	STA GRP0
	LDA (p0ColPtr),Y
	STA COLUP0
	CPY #$0F
	BEQ L0_10C1
L0_10B8
	INY
	STY kSprLine
	DEX
	BEQ L0_1109
	JMP L0_1142
L0_10C1
	DEX
	BEQ L0_1109
	STA HMCLR
	LDY kObjIdx
	TXA
	CLC
	.byte $F9,$A8,$00	; SBC objY,Y (abs)
	BMI L0_1144
	EOR #$FF
	STA kSprLine
	CPY balloonSlot
	BEQ L0_111E
L0_10D7
	.byte $B9,$84,$00	; LDA objType,Y (abs)
	STA p0GfxPtr
	STA p0ColPtr
	.byte $B9,$96,$00	; LDA objX,Y (abs)
	STA HMP0
	STA HMOVE
	STY kObjIdx
	AND #$0F
	TAY
	NOP
	DEX
	BEQ L0_1109
L0_10EE
	DEY
	BPL L0_10EE
	STA RESP0
	STA WSYNC
	STA HMOVE
	STY tmp1
	STY tmp1
	INC tmp1
	LDA #$0A
	STA kCloudLine
	DEX
	BEQ L0_1109
	STA HMCLR
	JMP L0_1045
L0_1109
	JMP K_Hud
L0_110C
	CPY #$FF
	BEQ L0_1116
	JSR K_Rts
	JMP L0_10C1
L0_1116
	INC kObjIdx
	NOP
	NOP
	BNE L0_10B8
	BEQ L0_10C1
L0_111E
	JMP K_Balloon
L0_1121
	STA WSYNC
	STA HMOVE
	CPY #$FF
	BNE L0_112D
	INC kObjIdx
	BNE L0_115C
L0_112D
	STA tmp0
	NOP
	BNE L0_115C
L0_1132
	LDA #$0A
	BNE L0_1160
L0_1136
	LDA #$00
	STA tmp0
	CPY #$FF
	BNE L0_117D
	INC kObjIdx
	BNE L0_117D
L0_1142
	STA HMCLR
L0_1144
	LDY kSprLine
	BMI L0_1121
	LDA (p0GfxPtr),Y
	STA tmp1
	LDA (p0ColPtr),Y
	STA WSYNC
	STA HMOVE
	STA COLUP0
	LDA tmp1
	STA GRP0
	CPY #$0F
	BEQ L0_1132
L0_115C
	INY
	LDA #$0A
	NOP
L0_1160
	STA kCloudLine
	DEX
	BEQ L0_1109
	LDA #$D4
	CPX gndLine
	BCS L0_116D
	STA bkColor
L0_116D
	CPY #$00
	BMI L0_1136
	LDA (p0GfxPtr),Y
	STA tmp0
	LDA (p0ColPtr),Y
	STA tmp1
	CPY #$0F
	BEQ L0_117E
L0_117D
	INY
L0_117E
	STY kSprLine
	STA WSYNC
	STA HMOVE
	LDA tmp0
	STA GRP0
	LDA tmp1
	STA COLUP0
	LDA bkColor
	.byte $8D,$09,$00	; STA $09 (abs)
	JMP K_SkyLoop
BalloonGfx
	.byte $30,$3C,$7E,$7F,$7F,$FF,$FF,$7F,$7F,$7E,$7E,$7C,$7C,$3C,$30,$24
	.byte $3C,$24,$24,$7E,$7E,$7E,$00
BalloonColors
	.byte $44,$38,$C8,$C8,$B6,$D4,$D4,$D4,$1A,$1C,$38,$38,$22,$22,$08,$08
	.byte $08,$08,$2A,$2A,$2A,$2A
BalloonShape
	.byte $05,$25,$05,$15,$05,$F5,$05,$15,$05,$F5,$05,$F5,$05,$15,$E5,$D0
	.byte $00,$00,$00,$00,$00,$00,$00,$A9,$1E,$85,$A2,$A5,$80,$29,$03,$D0
	.byte $11,$E6,$A3,$A6,$A3,$E0,$0A,$90,$04,$A2,$00,$86,$A3,$BD,$84,$1D
	.byte $85,$A1,$A9,$1C,$85,$DA,$A4,$E1,$A5,$80,$29,$03,$D0,$07,$88
;----------------------------------------------------------------------
; Balloon: when the list reaches balloonSlot, the envelope is drawn as a 23-line P0
; with per-line colour (BalloonColors) and width/offset (BalloonShape), so it looks round
; and striped. Ground trees are ordinary list objects (type $10).
K_Balloon
	.byte $B9,$96,$00	; LDA objX,Y (abs)
	STA HMP0
	STA WSYNC
	STA HMOVE
	AND #$0F
	TAY
	PHP
	PLP
	NOP
L0_120F
	DEY
	BPL L0_120F
	STA RESP0
	STA WSYNC
	STA HMOVE
	TXA
	LDX kSprLine
	SEC
	SBC #$0F
	STA kSprLine
	LDY #$0A
	NOP
	NOP
	NOP
	JMP L0_125B
L0_1228
	LDA #$00
	STA tmp1
	PHP
	PLP
	NOP
	NOP
	NOP
	BEQ L0_1270
L0_1233
	BEQ L0_1272
L0_1235
	LDA #$00
	STA tmp1
	PHP
	PLP
	NOP
	NOP
	NOP
	BEQ L0_12AC
L0_1240
	BEQ L0_12AE
L0_1242
	NOP
	.byte $8D,$20,$00	; STA $20 (abs)
	STA NUSIZ0
	LDA tmp2
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
	LDA (p1GfxPtr),Y
	STA GRP1
	LDA (p1ColPtr),Y
	.byte $8D,$07,$00	; STA $07 (abs)
L0_125B
	CPX #$00
	BMI L0_1228
	LDA BalloonGfx,X
	STA tmp1
	LDA BalloonColors,X
	STA tmp2
	LDA BalloonShape,X
	CPX #$16
	BEQ L0_1233
L0_1270
	INX
	NOP
L0_1272
	DEY
	BPL L0_1242
	LDY kCloudRow
	.byte $8D,$20,$00	; STA $20 (abs)
	STA NUSIZ0
	LDA tmp2
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
	STY kCloudRow
	.byte $B9,$89,$00	; LDA cloudType,Y (abs)
	STA p1GfxPtr
	STA p1ColPtr
	.byte $B9,$9B,$00	; LDA cloudX,Y (abs)
	STA HMP1
	AND #$0F
	TAY
	CPX #$00
	BMI L0_1235
	LDA BalloonGfx,X
	STA tmp1
	LDA BalloonColors,X
	STA tmp2
	LDA BalloonShape,X
	CPX #$16
	BEQ L0_1240
L0_12AC
	INX
	NOP
L0_12AE
	.byte $8D,$20,$00	; STA $20 (abs)
	STA NUSIZ0
	LDA tmp2
	STA COLUP0
	STA HMOVE
	LDA tmp1
	STA GRP0
	STA GRP0
	CPY #$06
	BCS L0_12E9
L0_12C3
	DEY
	BPL L0_12C3
	STA RESP1
	CPX #$00
	BMI L0_12DB
	LDA BalloonGfx,X
	STA tmp1
	LDA BalloonShape,X
	STA tmp2
	STA HMP0
	JMP L0_131F
L0_12DB
	LDA #$00
	STA WSYNC
	STA HMOVE
	STA GRP0
	STA GRP0
	PHP
	PLP
	BEQ L0_132E
L0_12E9
	TYA
	SEC
	SBC #$06
	TAY
	CPX #$00
	BMI L0_12FF
	LDA BalloonGfx,X
	STA tmp1
	LDA BalloonShape,X
	STA HMP0
	JMP L0_131A
L0_12FF
	LDA #$00
	STA tmp1
	STA tmp2
	NOP
	NOP
	NOP
	NOP
L0_1309
	DEY
	BPL L0_1309
	STA RESP1
	STA WSYNC
	STA HMOVE
	STA GRP0
	STA GRP0
	PHP
	PLP
	BMI L0_132E
L0_131A
	DEY
	BPL L0_131A
	STA RESP1
L0_131F
	STA WSYNC
	STA HMOVE
	STA NUSIZ0
	LDA tmp1
	STA GRP0
	LDA BalloonColors,X
	STA COLUP0
L0_132E
	INC kCloudRow
	LDY kObjIdx
	STA HMCLR
	CPX #$16
	BEQ L0_133C
	INX
	JMP L0_134E
L0_133C
	INY
	LDA kSprLine
	CLC
	.byte $F9,$A8,$00	; SBC objY,Y (abs)
	BMI L0_1352
	EOR #$FF
	LDX kSprLine
	STA kSprLine
	JMP L0_10D7
L0_134E
	CPX #$00
	BPL L0_1362
L0_1352
	LDA #$00
	STA WSYNC
	STA HMOVE
	STA GRP0
	STA GRP0
	NOP
	NOP
	NOP
	NOP
	BEQ L0_137A
L0_1362
	LDA BalloonShape,X
	STA HMP0
	LDA BalloonGfx,X
	STA WSYNC
	STA HMOVE
	STA GRP0
	LDA BalloonColors,X
	STA COLUP0
	LDA BalloonShape,X
	STA NUSIZ0
L0_137A
	CPX #$16
	BEQ L0_13B6
	INX
	NOP
L0_1380
	LDA kSprLine
	SEC
	SBC #$0F
	STA kSprLine
	STY kObjIdx
	NOP
	CPX #$00
	BMI L0_13B8
	LDA BalloonGfx,X
	TAY
	LDA BalloonColors,X
	.byte $8D,$E9,$00	; STA tmp2 (abs)
	LDA BalloonShape,X
	STA HMP0
L0_139D
	CPX #$16
	BEQ L0_13C5
	INX
	NOP
L0_13A3
	STA HMOVE
	STA NUSIZ0
	STY GRP0
	LDA tmp2
	STA COLUP0
	LDY #$0A
	LDA skyColor
	STA bkColor
	JMP L0_125B
L0_13B6
	BEQ L0_1380
L0_13B8
	LDY #$00
	STY tmp1
	STY tmp2
	STY HMP0
	NOP
	NOP
	NOP
	BEQ L0_139D
L0_13C5
	BEQ L0_13A3
;----------------------------------------------------------------------
; HUD: 6-digit score (VDEL 48px) or, with hudMode bit7, three PF bar gauges.
K_Hud
	STA WSYNC
	LDA #$00
	STA GRP0
	STA GRP1
	STA GRP0
	STA PF0
	STA COLUBK
	LDA #$66
	STA COLUP1
	STA COLUP0
	LDA #$03
	STA NUSIZ0
	STA NUSIZ1
	STA HMCLR
	STA RESP0
	STA RESP1
	LDA #$F0
	STA HMP0
	LDY #$01
	STY VDELP0
	STY VDELP1
	BIT hudMode
	BMI K_Gauges
	STA WSYNC
	STA HMOVE
	LDA #$09
	STA tmp1
K_ScoreLoop
	LDY tmp1
	LDA (digitPtr+10),Y
	STA GRP0
	STA WSYNC
	LDA (digitPtr+8),Y
	STA GRP1
	LDA (digitPtr+6),Y
	STA GRP0
	LDA (digitPtr+4),Y
	STA tmp2
	LDA (digitPtr+2),Y
	TAX
	LDA (digitPtr),Y
	TAY
	LDA tmp2
	STA GRP1
	STX GRP0
	STY GRP1
	STY GRP0
	DEC tmp1
	BPL K_ScoreLoop
L0_1425
	LDA #$00
	STA GRP0
	STA GRP1
	STA VDELP0
	STA VDELP1
	BEQ K_Exit
;----------------------------------------------------------------------
; Gauges, top to bottom: blue=gaugeBlue (time left since M3), green=fuel, red=heat.
K_Gauges
	LDY #$02
	STA WSYNC
L0_1435
	STA WSYNC
	LDA GaugeColors,Y
	STA COLUPF
	.byte $B9,$B2,$00	; LDA gaugeBlue,Y (abs)
	LSR
	LSR
	LSR
	LSR
	TAX
	LDA GaugePF1,X
	STA PF1
	LDA GaugePF2,X
	STA PF2
	STA WSYNC
	STA WSYNC
	DEY
	BPL L0_1435
	STA WSYNC
	INY
	STY PF1
	STY PF2
	STA WSYNC
	BEQ L0_1425
K_Exit
	STA WSYNC
	LDA #$23
	STA TIM64T
	LDA #$02
	STA VBLANK
	JMP K_ToBank1
;----------------------------------------------------------------------
; Display kernel entry: picks the starting band by altitude, waits for VBLANK timer.
K_Entry
	LDX #$B4
	LDA altFine
	CMP #$0A
	BCS L0_1499
	EOR #$FF
	ADC #$0A
	STA kCloudLine
	TAY
	LDA (p1GfxPtr),Y
	STA GRP1
	LDA (p1ColPtr),Y
	STA COLUP1
L0_1485
	BIT TIMINT
	BPL L0_1485
	STA WSYNC
	STA HMOVE
	LDA #$00
	STA VBLANK
	JSR K_Rts
	NOP
	JMP K_SkyLoop
L0_1499
	LDY #$0A
	STY kCloudLine
	CMP #$0A
	BNE L0_14B1
	LDA #$00
L0_14A3
	BIT TIMINT
	BPL L0_14A3
	STA WSYNC
	STA HMOVE
	STA VBLANK
	JMP L0_1068
L0_14B1
	CMP #$0B
	BNE L0_14CD
	LDA cloudX
	STA HMP1
	AND #$0F
	STA tmp0
	LDA #$00
L0_14BF
	BIT TIMINT
	BPL L0_14BF
	STA WSYNC
	STA HMOVE
	STA VBLANK
	JMP L0_109A
L0_14CD
	CMP #$0C
	BNE L0_14E7
	LDA #$00
L0_14D3
	BIT TIMINT
	BPL L0_14D3
	STA WSYNC
	STA HMOVE
	.byte $8D,$01,$00	; STA $01 (abs)
	JSR K_Rts
	PHP
	PLP
	JMP L0_10C1
L0_14E7
	CMP #$0D
	BNE L0_1502
L0_14EB
	BIT TIMINT
	BPL L0_14EB
	STA WSYNC
	STA HMOVE
	LDA #$00
	STA VBLANK
	LDY kSprLine
	LDY kSprLine
	NOP
	LDA kCloudLine
	JMP L0_1160
L0_1502
	BIT TIMINT
	BPL L0_1502
	STA WSYNC
	STA HMOVE
	LDA #$00
	STA VBLANK
	JSR K_Rts
	NOP
	JMP K_SkyLoop
K_Rts
	RTS
GaugeColors
	.byte $A2,$C6,$44
GaugePF1
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$07,$0F,$1F,$3F,$7F
GaugePF2
	.byte $00,$80,$C0,$E0,$F0,$F8,$FC,$FE,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	.byte $1C,$85,$1B,$85,$1C,$85,$25,$85,$26,$85,$04,$85,$05,$85,$0C,$A0
	.byte $08,$85,$02,$88,$10,$FD,$85,$10,$A9,$20,$85,$20,$85,$02,$85,$2A
	.byte $A9,$05,$85,$0A,$A2,$1F,$9A,$A0,$07,$A2,$8A,$86,$02,$A9,$00,$85
	.byte $0F,$B1,$A1,$85,$1B,$8A,$E5,$AF,$29,$FC,$08,$68,$CA,$88,$10,$EB
	.byte $85,$02,$86,$C2,$A9,$00,$85,$1B,$85,$1C,$A5,$DB,$85,$BD,$A5,$D6
	.byte $85,$C1,$A9,$96,$85,$BF,$A9,$0F,$85,$BB,$A5,$CE,$A2,$FF,$9A,$20
	.byte $0C,$1A,$A9,$06,$85,$0E,$A9,$18,$85,$0F,$A5,$D8,$85,$C1,$A9,$1B
	.byte $85,$DA,$A9,$40,$85,$D9,$A9,$C6,$85,$BF,$A9,$0B,$85,$BB,$A5,$DD
	.byte $85,$BD,$A5,$D0,$A2,$FF,$9A,$20,$0C,$1A,$A9,$FF,$85,$0E,$A9,$00
	.byte $85,$0F,$A2,$1F,$9A,$C6,$C2,$C6,$C2,$A9,$70,$8D,$95,$02,$A5,$CD
	.byte $4A,$4A,$4A,$4A,$AA,$BD,$D2,$1D,$85,$CB,$A9,$16,$85,$CC,$A9,$4A
	.byte $85,$06,$85,$07,$A5,$D5,$85,$0B,$85,$0C,$A9,$01,$85,$04,$85,$05
	.byte $A5,$CD,$85,$20,$85,$02,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $6C,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$6C,$3C,$18,$18,$18,$18,$18
	.byte $18,$18,$18,$38,$FE,$1E,$62,$30,$18,$0C,$06,$66,$66,$34,$6C,$C6
	.byte $C6,$06,$0E,$38,$0E,$C6,$C6,$6C,$1E,$0C,$0C,$0C,$EE,$8C,$CC,$6C
	.byte $0C,$1C,$6C,$C6,$C6,$06,$6E,$4C,$40,$00,$7C,$7E,$6C,$E6,$C6,$C6
	.byte $DC,$C0,$C0,$C6,$C6,$6C,$E0,$E0,$70,$30,$18,$0C,$06,$82,$FC,$DE
	.byte $6C,$C6,$C6,$C6,$C6,$6C,$C6,$C6,$C6,$6C,$6C,$C6,$C6,$06,$06,$66
	.byte $F6,$C6,$C6,$6C,$38,$44,$44,$92,$A2,$A2,$92,$44,$44,$38,$00,$00
	.byte $45,$45,$45,$5D,$55,$5D,$00,$00,$00,$00,$DC,$50,$50,$DC,$44,$DC
	.byte $00,$00,$00,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$94,$00,$00,$93,$94,$94
	.byte $95,$F4,$94,$94,$63,$00,$00,$26,$A9,$A8,$A8,$28,$28,$A9,$26,$00
	.byte $85,$BB,$A5,$CF,$A2,$FF,$9A,$20,$0C,$1A,$85,$02,$A5,$AC,$29,$0F
	.byte $A8,$EA,$EA,$EA,$A5,$AC,$88,$10,$FD,$85,$20,$85,$10,$85,$02,$85
	.byte $2A,$85,$02,$A9,$00,$85,$0B,$85,$0C,$85,$BB,$A9,$58,$85,$06,$A2
	.byte $1F,$9A,$A6,$C2,$86,$02,$A5,$BB,$85,$1B,$8A,$38,$E5,$AF,$29,$FC
	.byte $08,$68,$E0,$14,$B0,$0A,$8A,$38,$E9,$08,$A8,$B9,$48,$1E,$85,$BB
	.byte $CA,$E0,$08,$B0,$DF,$85,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$08,$1C,$3A,$58,$18,$3C,$5A,$39,$7C,$DE
	.byte $19,$38,$58,$1C,$18,$00,$10,$10,$10,$10,$10,$00,$10,$00,$10,$00
	.byte $10,$10,$00,$10,$00,$00,$10,$10,$10,$10,$10,$10,$10,$10,$00,$10
	.byte $10,$00,$10,$00,$10,$00,$00,$80,$00,$11,$40,$04,$50,$08,$20,$04
	.byte $A0,$02,$48,$00,$00,$00,$00,$00,$00,$00,$24,$3C,$18,$18,$18,$3C
	.byte $3C,$18,$00,$00,$00,$00,$10,$10,$10,$10,$10,$10,$10,$38,$6C,$6C
	.byte $7C,$7C,$FF,$45,$C7,$00,$00,$00,$10,$10,$10,$10,$10,$38,$7C,$6C
	.byte $7C,$7C,$FF,$45,$C7,$00,$28,$00,$10,$00,$10,$10,$10,$38,$FC,$FC
	.byte $7C,$7C,$FF,$55,$C7,$00,$33,$3F,$1E,$0C,$0C,$6C,$6C,$6C,$EC,$CD
	.byte $CD,$F5,$77,$1F,$7E,$00,$00,$30,$30,$30,$30,$30,$F8,$36,$01,$FF
	.byte $AB,$FF,$49,$49,$CF,$00,$03,$06,$FC,$E4,$FC,$FC,$78,$FE,$FF,$FE
	.byte $14,$22,$8A,$44,$F8,$00,$03,$06,$FC,$E4,$FC,$FC,$78,$FE,$FF,$FE
	.byte $24,$12,$46,$8C,$F8,$00,$04,$1C,$3C,$74,$64,$04,$84,$84,$C4,$44
	.byte $64,$24,$24,$24,$2E,$00,$38,$68,$5C,$5C,$DE,$BE,$BF,$7F,$FE,$FF
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$87,$CF
	.byte $FF,$FF,$FE,$02,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$E2
	.byte $E2,$E2,$E2,$E2,$E2,$E2,$1E,$1E,$1C,$1C,$1A,$1A,$2A,$2A,$28,$28
	.byte $38,$38,$48,$48,$44,$44,$1E,$1E,$1C,$1C,$1A,$1A,$2A,$2A,$28,$28
	.byte $38,$38,$48,$48,$44,$44,$00,$FF,$00,$9F,$4F,$6F,$3F,$00,$AF,$5F
	.byte $4F,$FF,$FF,$FF,$FF,$FF,$02,$02,$02,$02,$02,$02,$02,$02,$02,$02
	.byte $02,$02,$02,$02,$02,$02,$28,$28,$28,$28,$28,$28,$28,$00,$00,$00
	.byte $00,$00,$08,$08,$08,$08,$28,$28,$28,$28,$28,$28,$28,$00,$00,$00
	.byte $00,$00,$08,$08,$08,$08,$FF,$FF,$FF,$28,$28,$28,$28,$00,$00,$00
	.byte $00,$00,$08,$08,$08,$08,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$44,$44,$44,$44,$44,$44,$6A,$4A,$4A,$4A
	.byte $FF,$4A,$A8,$A8,$A8,$A8,$0C,$0A,$FA,$06,$04,$02,$00,$08,$E2,$08
	.byte $00,$00,$00,$00,$00,$00,$0C,$0A,$FA,$06,$04,$02,$00,$08,$E2,$08
	.byte $00,$00,$00,$00,$00,$00,$FF,$44,$44,$44,$44,$08,$08,$08,$08,$08
	.byte $08,$08,$08,$08,$08,$08,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	.byte $FF,$FF,$FF,$FF,$FF,$FF,$46,$46,$46,$46,$46,$46,$46,$46,$2A,$46
	.byte $44,$42,$40,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$0C,$56,$AF,$FF,$6F,$46,$00,$00,$00,$00,$0C,$3A,$F7
	.byte $7F,$EE,$0C,$00,$00,$00,$00,$18,$3E,$FF,$7F,$FE,$18,$00,$00,$00
	.byte $00,$6E,$FF,$5F,$2F,$16,$1A,$0C,$00,$05,$05,$0D,$08,$0E,$0A,$02
	.byte $00,$00,$00,$05,$04,$05,$0C,$0F,$05,$01,$00,$00,$00,$05,$05,$05
	.byte $0C,$0F,$04,$00,$00,$00,$00,$86,$89,$BF,$E0,$BF,$88,$9E,$08,$3F
	.byte $00,$06,$09,$3F,$E0,$3F,$08,$1E,$08,$3F,$00,$AA,$FE,$FE,$FE,$FE
	.byte $83,$7F,$7F,$3F,$00,$07,$1E,$7A,$EB,$AA,$AF,$B8,$E0,$FF,$00,$07
	.byte $1E,$7A,$EF,$BA,$EF,$B8,$E0,$FF,$00,$1F,$24,$48,$A2,$91,$FF,$FF
	.byte $FF,$3E,$00,$0F,$18,$24,$51,$A2,$FF,$FF,$FF,$3E,$00,$14,$14,$1C
	.byte $18,$18,$7E,$5A,$5A,$42,$00,$14,$14,$1C,$18,$18,$7E,$DB,$99,$00
	.byte $00,$14,$14,$1C,$18,$7E,$DB,$18,$18,$00,$00,$00,$00,$00,$00,$00
	.byte $7F,$FF,$3F,$01,$00,$45,$45,$22,$12,$11,$7F,$FF,$3F,$01,$00,$22
	.byte $2A,$2A,$3E,$2A,$3E,$3E,$22,$7F,$00,$10,$10,$54,$38,$10,$58,$30
	.byte $18,$10,$00,$1C,$08,$08,$18,$74,$EE,$7F,$3E,$38,$00,$3C,$18,$18
	.byte $18,$3E,$69,$4C,$DA,$92,$10,$05,$A9,$00,$85,$B3,$60,$A9,$08,$85
	.byte $9B,$85,$9C,$60,$F8,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E
	.byte $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E
	.byte $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$00,$90,$90,$90,$44,$44,$2A,$38
	.byte $00,$00,$00,$90,$90,$90,$44,$44,$2A,$38,$00,$00,$00,$90,$90,$90
	.byte $44,$44,$2A,$38,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	.byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$28,$28,$28,$28,$28,$28
	.byte $28,$28,$28,$28,$A8,$A8,$38,$38,$38,$38,$38,$38,$38,$68,$A8,$A8
	.byte $38,$38,$38,$38,$38,$38,$38,$68,$00,$00,$00,$00,$00,$00,$08,$E2
	.byte $08,$0A,$00,$00,$00,$00,$00,$00,$08,$E2,$08,$0A,$00,$66,$66,$66
	.byte $00,$44,$44,$1A,$1A,$1A,$00,$66,$66,$66,$00,$44,$44,$1A,$1A,$1A
	.byte $00,$66,$66,$66,$00,$44,$44,$1A,$1A,$1A,$00,$FF,$FF,$FF,$FF,$FF
	.byte $FF,$FF,$FF,$FF,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$1A
	.byte $1A,$1A,$46,$3A,$46,$46,$46,$46,$00,$E2,$E2,$E2,$E2,$E2,$E2,$E2
	.byte $E2,$E2,$00,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$E2,$00,$E2,$E2,$E2
	.byte $E2,$E2,$E2,$E2,$E2,$E2,$0F,$38,$E9,$07,$49,$FF,$0A,$0A,$0A,$0A
	.byte $05,$B9,$60,$00,$00,$00,$72,$EF,$7E,$7E,$52,$F2,$00,$04,$72,$DF
	.byte $7E,$7E,$52,$F2,$02,$10,$66,$FF,$7E,$5A,$7E,$FF,$20,$00,$66,$FF
	.byte $AA,$FE,$AA,$AA,$FE,$00,$66,$FF,$00,$00,$00,$00,$00,$00,$FE,$7F
	.byte $3D,$1B,$02,$02,$02,$05,$FE,$7F,$79,$33,$02,$02,$05,$00,$7F,$7F
	.byte $3E,$1A,$02,$05,$00,$00,$00,$00,$1F,$38,$78,$BF,$9C,$8C,$9E,$8C
	.byte $A0,$60,$7B,$F6,$7C,$3E,$0E,$1C,$34,$24,$7B,$F6,$7C,$3E,$0E,$1C
	.byte $1A,$32,$7B,$76,$FC,$3E,$0E,$1C,$34,$24,$E3,$C2,$7E,$3C,$7E,$EB
	.byte $7E,$5A,$8C,$88,$EC,$7C,$7E,$EB,$7E,$5A,$30,$26,$3C,$64,$7E,$EB
	.byte $7E,$5A,$24,$7C,$FE,$87,$44,$20,$00,$00,$42,$7C,$FF,$46,$24,$10
	.byte $00,$00,$18,$7C,$FF,$86,$64,$10,$00,$00,$FB,$F2,$FE,$7E,$7F,$30
	.byte $1F,$14,$FB,$FE,$FF,$7F,$70,$30,$1F,$00,$FB,$F2,$FE,$7E,$7F,$30
	.byte $1F,$14,$68,$6B,$7D,$7F,$FF,$FD,$7F,$3C,$29,$E5,$7D,$7F,$FF,$FD
	.byte $7F,$3C,$55,$6D,$FD,$7F,$FF,$FD,$7F,$3C,$7C,$FE,$D6,$7C,$38,$10
	.byte $10,$7C,$7C,$FE,$D6,$7C,$38,$10,$10,$10,$44,$FE,$D6,$7C,$38,$10
	.byte $10,$10,$EE,$AA,$AA,$AA,$AA,$3B,$03,$00,$EE,$AA,$AA,$2A,$2A,$2A
	.byte $2B,$3B,$EF,$A9,$29,$2B,$2A,$3A,$03,$03,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$66,$3C,$34,$34,$34,$B5,$F7,$7E,$3C,$18
	.byte $1C,$18,$00,$00,$00,$00,$63,$3E,$34,$34,$34,$34,$34,$7E,$7E,$DB
	.byte $9D,$18,$00,$00,$00,$00,$36,$3C,$34,$34,$34,$B5,$FF,$7E,$18,$1C
	.byte $18,$00,$00,$00,$00,$00,$7D,$FF,$FF,$BE,$9E,$0E,$0C,$1C,$18,$10
	.byte $00,$38,$7C,$38,$00,$00,$7D,$FF,$FF,$BE,$9E,$1E,$0E,$0C,$1C,$18
	.byte $10,$00,$00,$38,$7C,$38,$7D,$FF,$FF,$BE,$9E,$1E,$0E,$0C,$1C,$18
	.byte $10,$38,$7C,$38,$00,$00,$EE,$A8,$24,$6C,$7E,$7E,$3D,$3F,$1E,$0E
	.byte $06,$06,$06,$07,$04,$04,$EE,$AC,$AC,$7E,$7E,$3D,$3F,$1E,$0E,$06
	.byte $06,$06,$07,$04,$04,$00,$00,$00,$EE,$AC,$AC,$7E,$7E,$3E,$3E,$1E
	.byte $0E,$06,$06,$06,$07,$04,$38,$70,$78,$F8,$FC,$FE,$FC,$DE,$CF,$C7
	.byte $C2,$E0,$60,$6C,$3C,$38,$00,$38,$70,$78,$F8,$FC,$FE,$FC,$DE,$CF
	.byte $E7,$62,$6C,$3C,$38,$00,$20,$40,$60,$70,$F8,$FE,$FC,$DC,$DE,$CF
	.byte $67,$62,$70,$30,$3C,$1C,$01,$01,$01,$01,$01,$01,$01,$39,$41,$49
	.byte $51,$59,$01,$09,$11,$19,$21,$29,$31,$31,$31,$31,$31,$31,$F1,$F1
	.byte $F1,$F1,$F1,$99,$91,$89,$81,$F1,$F1,$F1,$F1,$F1,$B9,$B1,$A9,$A1
	.byte $F1,$D1,$C9,$C1,$A1,$A1,$A1,$A1,$A1,$F1,$E9,$E1,$D9,$81,$81,$81
	.byte $81,$81,$00,$00,$00,$00,$18,$3C,$3C,$24,$24,$24,$24,$24,$24,$3C
	.byte $3C,$18,$1C,$1C,$1C,$08,$08,$08,$08,$08,$18,$18,$18,$08,$3C,$3C
	.byte $3C,$24,$20,$10,$08,$24,$24,$3C,$38,$18,$18,$3C,$3C,$24,$04,$04
	.byte $18,$08,$24,$3C,$3C,$3C,$1C,$1C,$1C,$08,$08,$3C,$28,$28,$28,$18
	.byte $18,$08,$18,$3C,$3C,$24,$24,$04,$34,$2C,$20,$3C,$3C,$3C,$18,$3C
	.byte $3C,$24,$24,$34,$2C,$20,$24,$3C,$3C,$18,$18,$18,$18,$18,$18,$08
	.byte $08,$24,$24,$3C,$3C,$3C,$18,$3C,$3C,$24,$24,$24,$18,$24,$24,$3C
	.byte $3C,$18,$18,$3C,$3C,$24,$04,$04,$1C,$24,$24,$3C,$3C,$18,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$AE,$B6,$BE,$C6,$CE,$D6
	.byte $CE,$C6,$BE,$B6,$28,$0E,$38,$48,$08,$8A,$38,$6A,$28,$0C,$0E,$4A
	.byte $9E,$A1,$A4,$C7,$60,$70,$80,$30,$40,$50,$00,$10,$20,$AF,$B2,$BB
	.byte $B5,$B8,$BE,$C1,$C4,$28,$30,$38,$4C,$54,$5C,$64,$6C,$74,$7C,$84
	.byte $8C,$94,$9C,$A4,$C4,$CC,$D4,$DC,$E4,$EC,$AC,$B4,$BC,$90,$A0,$B0
	.byte $31,$31,$69,$71,$79,$71,$69,$31,$21,$21,$21,$22,$22,$22,$23,$23
	.byte $1E,$1E,$1F,$1F,$1F,$20,$20,$20,$78,$90,$90,$90,$01,$01,$05,$10
	.byte $15,$02,$02,$04,$06,$08,$1C,$2C,$34,$44,$54,$64,$6C,$7C,$2A,$4A
	.byte $A8,$BA,$5A,$6A,$AA,$4A,$00,$38,$44,$44,$92,$A2,$A2,$92,$44,$44
	.byte $38,$00,$00,$00,$00,$45,$45,$45,$5D,$55,$5D,$00,$00,$00,$00,$00
	.byte $00,$DC,$50,$50,$DC,$44,$DC,$00,$00,$00,$00,$00,$AA,$AA,$AA,$AA
	.byte $AA,$AA,$AA,$94,$00,$00,$00,$00,$93,$94,$94,$95,$F4,$94,$94,$63
	.byte $00,$00,$00,$00,$26,$A9,$A8,$A8,$28,$28,$A9,$26,$00,$00,$03,$07
	.byte $2F,$3F,$14,$1C,$18,$18,$10,$10,$10,$30,$6E,$6F,$30,$2F,$30,$31
	.byte $72,$73,$74,$73,$71,$73,$34,$33,$34,$35,$77,$78,$7A,$78,$73,$3A
	.byte $3A,$7B,$7A,$73,$3A,$3A,$7B,$7A,$3F,$3D,$3B,$3A,$38,$37,$35,$34
	.byte $33,$32,$31,$2F,$71,$73,$80,$0E,$09,$13,$00,$09,$00,$0E,$09,$13
	.byte $09,$0E,$09,$13,$00,$09,$00,$0E,$09,$13,$09,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	.byte $00,$00,$00,$00,$C0,$C0,$C0,$40,$60,$20,$A1,$E3,$60,$60,$60,$20
	.byte $20,$30,$91,$D3,$30,$30,$30,$10,$10,$10,$91,$D3,$0C,$0C,$0C,$08
	.byte $08,$08,$89,$CB,$06,$06,$06,$04,$04,$0C,$89,$CB,$03,$03,$03,$02
	.byte $06,$04,$85,$C7,$08,$04,$02,$01,$01,$10,$10,$50,$20,$30,$6E,$32
	.byte $5A,$00,$01,$01,$02,$02,$80,$00,$80,$00,$01,$A9,$0F,$85,$B5,$A9
	.byte $E0,$85,$AF,$60,$00,$00,$00,$01,$04,$01,$09,$09,$01,$04,$01,$01
	.byte $04,$01,$09,$09,$01,$04,$00,$01,$04,$01,$09,$09,$01,$00,$00,$01
	.byte $04,$01,$09,$01,$01,$00,$00,$01,$04,$01,$01,$01,$01,$00,$00,$01
	.byte $00,$01,$01,$01,$01,$00,$00,$00,$00,$01,$01,$01,$01,$00,$00,$00
	.byte $04,$01,$09,$09,$01,$04,$01,$00,$00,$01,$09,$09,$01,$04,$01,$00
	.byte $00,$01,$01,$09,$01,$04,$01,$00,$00,$01,$01,$01,$01,$04,$01,$00
	.byte $00,$01,$01,$01,$01,$00,$01,$00,$00,$01,$01,$01,$01,$00,$00,$00
	.byte $18,$3D,$07,$3D,$19,$00,$00,$00,$60,$F1,$1F,$F1,$61,$00,$00,$00
	.byte $60,$31,$1F,$31,$61,$00,$00,$00,$00,$AA,$AA,$AA,$AA,$00,$00,$00
	.byte $00,$2A,$2A,$2A,$2A,$00,$00,$00,$00,$0A,$0A,$0A,$0A,$00,$00,$00
	.byte $00,$02,$02,$02,$02,$00,$00,$00,$00,$55,$55,$55,$55,$00,$00,$00
	.byte $00,$15,$15,$15,$15,$00,$00,$00,$00,$05,$05,$05,$05,$00,$00,$00
	.byte $00,$01,$01,$01,$01,$00,$00,$00,$00,$54,$54,$54,$54,$00,$00,$00
	.byte $00,$50,$50,$50,$50,$00,$00,$00,$00,$40,$40,$40,$40,$00,$00,$00
	.byte $00,$A8,$A8,$A8,$A8,$00,$00,$00,$00,$A0,$A0,$A0,$A0,$00,$00,$00
	.byte $00,$80,$80,$80,$80,$00
	LDA $1FF9		; M7 fix: was LDA $0FF9, which is not a hotspot (A12
				; clear), so powering up in this bank looped forever
	.byte $4C,$F0,$1F,$00,$00
L0_1FF8
	.byte $00,$00,$F0,$1F,$F0,$1F,$F0,$1F

; ======== F6 BANK 3  (original bank 1: game logic) ========
	SEG bank3
	ORG $3000
	RORG $3000
L_ToBank0
	LDA L0_1FF8		; -> bank 2 (kernel); the kernel returns to $3003
	JMP OverscanHook	; M2: was JMP UpdateObjects
;----------------------------------------------------------------------
; Per-frame object state machine over objType[]. States (hi nibble):
;  $10 tree  $20/$30 flak shell rising (toggles)  $40 shell burst -> removed
;  $50 idle  $60-$80 ack-ack gun (anim, $80 = fire + spawns shell)
;  $90 man (colour cycle, 7500)  $A0 factory (rumble, 2500)  $B0/$C0 tank treads (500)
;  $D0 hangar (5000). A shell bursts when it rises to within $28 lines of the object above it,
;  which is usually the balloon - but nothing ever damages the balloon (M4 hook).
UpdateObjects
	LDX #$00
L1_3008
	CPX balloonSlot
	BNE L1_300F
L1_300C
	JMP UO_Next
L1_300F
	LDA objType,X
	BNE L1_3034
L1_3013
	CPX gndSlot
	BNE L1_300C
	LDY cloudTop
	CPY #$0D
	BCS L1_300C
	LDA worldScreen
	CMP #$01
	BNE L1_302C
	LDA objX,X
	.byte $99,$9B,$00	; STA cloudX,Y (abs)
	LDA #$C8
	BNE L1_302E
L1_302C
	LDA #$00
L1_302E
	.byte $99,$89,$00	; STA cloudType,Y (abs)
	JMP L1_300C
L1_3034
	CMP #$10
	BEQ L1_3013
	CMP #$40
	BCS L1_3051
	EOR #$10
	STA objType,X
	INC objY,X
	LDA objY,X
	CLC
	ADC #$28
	CMP objY-1,X
	BCC L1_300C
	LDA #$40
	STA objType,X
	BNE L1_300C
L1_3051
	BNE L1_3079
	STX tmp0
	LDX #$05
	JSR PlaySfx
	LDX tmp0
	LDA #$00
	STA gunAnim
	DEC gndSlot
	STX tmp2
L1_3064
	LDA objX+1,X
	STA objX,X
	LDA objY+1,X
	STA objY,X
	LDA objType+1,X
	STA objType,X
	BEQ L1_3075
	INX
	BPL L1_3064
L1_3075
	LDX tmp2
	BPL L1_300C
L1_3079
	CMP #$50
	BNE L1_307F
	BEQ L1_300C
L1_307F
	LDY cloudTop
	CPY #$0D
	BCS L1_300C
	LDA objX,X
	JSR StepXRight8
	.byte $99,$9B,$00	; STA cloudX,Y (abs)
	LDA objType,X
	CMP #$90
	BCS L1_3108
	LDA objY,X
	CMP #$08
	BCC L1_30C3
	LDY gunAnim
	LDA GunAnimTbl,Y
	STA objType,X
	CMP #$80
	BNE L1_30AD
	STX tmp0
	LDX #$03
	JSR PlaySfx
	LDX tmp0
L1_30AD
	LDA FlakSpawnY,Y
	LDY cloudTop
	.byte $99,$89,$00	; STA cloudType,Y (abs)
	LDA gunAnim
	CMP #$07
	BEQ L1_30C6
	LDA frame
	AND #$07
	BNE L1_30C3
	INC gunAnim
L1_30C3
	JMP UO_Next
L1_30C6
	LDA objType-1,X
	CMP #$20
	BCC L1_30D0
	CMP #$50
	BCC L1_30C3
L1_30D0
	LDA objY,X
	CLC
	ADC #$30
	CMP objY-1,X
	BCC L1_30DF
	LDA #$00
	STA gunAnim
	BEQ L1_30C3
L1_30DF
	STA tmp3
	STX tmp2
L1_30E3
	INX
	LDA objType,X
	BNE L1_30E3
	STA objType+1,X
L1_30EA
	LDA objType-1,X
	STA objType,X
	LDA objX-1,X
	STA objX,X
	LDA objY-1,X
	STA objY,X
	DEX
	CPX tmp2
	BNE L1_30EA
	LDA #$20
	STA objType,X
	LDA tmp3
	STA objY,X
	INC gndSlot
	INX
	BNE UO_Next
L1_3108
	BNE L1_311E
	STX tmp0
	LDA frame
	LSR
	LSR
	LSR
	AND #$03
	TAX
	LDA ManColors,X
	.byte $99,$89,$00	; STA cloudType,Y (abs)
	LDX tmp0
	BPL UO_Next
L1_311E
	CMP #$A0
	BNE L1_313B
	STX tmp0
	LDX #$01
	JSR PlaySfx
	LDA frame
	LSR
	LSR
	LSR
	AND #$01
	TAX
	LDA FactoryColors,X
	.byte $99,$89,$00	; STA cloudType,Y (abs)
	LDX tmp0
	BPL UO_Next
L1_313B
	CMP #$D0
	BCS L1_3161
	STX tmp0
	LDX #$02
	JSR PlaySfx
	LDX tmp0
	LDA frame
	AND #$03
	BNE UO_Next
	LDA objType,X
	EOR #$70
	STA objType,X
	LDX #$82
	CMP #$B0
	BEQ L1_315C
	LDX #$8C
L1_315C
	STX cloudType,Y
	JMP UO_Next
L1_3161
	BNE UO_Next
	LDA #$64
	.byte $99,$89,$00	; STA cloudType,Y (abs)
	BNE UO_Next
UO_Next
	INX
	CPX #$04
	BCS UpdateSound
	JMP L1_3008
GunAnimTbl
	.byte $60,$60,$60,$60,$70,$80,$70,$60
FlakSpawnY
	.byte $32,$3C,$46,$46,$46,$46,$46,$46
ManColors
	.byte $96,$A0,$AA,$A0
FactoryColors
	.byte $6E,$78
;----------------------------------------------------------------------
; Burner hiss on AUDV0 while UP held; one-shot effects on channel 1 by sfxId.
UpdateSound
	LDX #$00
	LDA gameState
	BNE L1_3197
	LDA SWCHA
	AND #$10
	BNE L1_3197
	LDX #$0A
L1_3197
	STX AUDV0
	LDY sfxId
	BEQ L1_3213
	DEY
	BNE L1_31CD
	LDA sfxFreq
	CMP #$04
	BNE L1_31C2
	DEC sfxVol
	BEQ L1_31B0
	LDA sfxVol
	STA AUDV1
	BNE WaitOverscan
L1_31B0
	LDA #$1F
	STA sfxFreq
	STA AUDF1
	LDA #$0F
	STA sfxVol
	STA AUDV1
	LDA #$07
	STA AUDC1
	BNE WaitOverscan
L1_31C2
	DEC sfxVol
	BEQ L1_3213
	EOR #$03
	STA AUDV1
	JMP WaitOverscan
L1_31CD
	DEY
	BNE L1_31D8
	LDA frame
	AND #$07
	BEQ L1_3213
	BNE WaitOverscan
L1_31D8
	DEY
	BNE L1_31EC
L1_31DB
	INC sfxFreq
	LDA sfxFreq
	STA AUDF1
	DEC sfxVol
	BEQ L1_3213
	LDA sfxVol
	LSR
	STA AUDV1
	BNE WaitOverscan
L1_31EC
	DEY
	BNE L1_31FC
	INC sfxFreq
	BEQ L1_3213
	LDA sfxFreq
	ASL
	ASL
	STA AUDF1
	JMP WaitOverscan
L1_31FC
	DEY
	BEQ L1_31DB
	INC sfxFreq
	LDA sfxFreq
	LSR
	ORA sfxOr
	STA AUDF1
	DEC sfxVol
	BEQ L1_3213
	LDA sfxVol
	LSR
	STA AUDV1
	BPL WaitOverscan
L1_3213
	LDA #$00
	STA AUDV1
	STA sfxId
WaitOverscan
	BIT TIMINT
	BPL WaitOverscan
;----------------------------------------------------------------------
; VSYNC, frame counter, console switches (RESET starts, SELECT cycles variation).
StartFrame
	LDA #$02
	STA VBLANK
	STA WSYNC
	STA VSYNC
	STA WSYNC
	STA WSYNC
	STA WSYNC
	LDA #$00
	STA VSYNC
	LDA #$2C
	STA TIM64T
	INC frame
	BNE L1_323B
	NOP			; M6: was INC frameHi (never read); $DF is now m6Flags
	NOP
L1_323B
	LDA #$30
	STA PF0
	LDA #$00
	STA COLUPF
	LDA SWCHB
	ROR switchPrev
	BCS L1_324E
	LSR
	BCS StartGame
	ROL
L1_324E
	LSR
	ROL switchPrev
	LSR
	BIT selectTimer
	BCC L1_325A
	ROL selectTimer
	BNE HudInput
L1_325A
	BPL L1_3270
L1_325C
	LDA frame
	AND #$1F
	STA selectTimer
	INC variation
	LDA variation
	CMP #$03
	BNE EnterAttract
	LDA #$00
	STA variation
	BEQ EnterAttract
L1_3270
	LDA selectTimer
	EOR frame
	AND #$1F
	BEQ L1_325C
	BNE EnterAttract
StartGame
	LDX #$01
	STX switchPrev
	DEX
	STX gameState
	LDX #$42
	JSR InitRam
	JSR CalcAltLevel
	JMP HudInput
EnterAttract
	LDA #$80
	STA gameState
	LDA #$00
	STA hudMode
;----------------------------------------------------------------------
; Joystick right = score view, left = gauge view.
HudInput
	BIT gameState
	BMI ShowVariation
	BVS BuildScoreDigits
	LDA SWCHA
	AND #$F0
	CMP #$70
	BNE L1_32A9
	LDA #$00
	STA hudMode
	BEQ BuildScoreDigits
L1_32A9
	CMP #$B0
	BNE BuildScoreDigits
	LDA #$80
	STA hudMode
	BNE FrameDispatch
BuildScoreDigits
	LDA #$00
	STA tmp2
	LDX #$02
	LDY #$0A
L1_32BB
	LDA score,X
	PHA
	LSR
	LSR
	LSR
	LSR
	JSR SetDigitPtr
	PLA
	AND #$0F
	JSR SetDigitPtr
	DEX
	BPL L1_32BB
	LDA digitPtr
	CMP #$00
	BNE FrameDispatch
	LDA #$0A
	STA digitPtr
	BNE FrameDispatch
ShowVariation
	BVS FrameDispatch
	LDX variation
	INX
	TXA
	JSR SetDigitPtr
	STA digitPtr
	LDA #$00
	LDX #$08
L1_32E9
	STA digitPtr+2,X
	DEX
	DEX
	BPL L1_32E9
FrameDispatch
	JMP DispatchGate	; M3: was LDA frame / AND #$03
	NOP
FD_Branch
	BEQ WindScroll
	CMP #$01
	BNE L1_32FC
	JMP CloudDrift
L1_32FC
	JMP BurnerControl
;----------------------------------------------------------------------
; Every 4th frame: wind at the balloon level drifts clouds and scrolls the ground.
; When the ground object wraps ($CA), worldScreen +/-1, a new object comes from WorldMap
; and AwardPoints runs if the ground is visible and the screen was not scored before.
WindScroll
	INC windPhase
	LDA windPhase
	AND #$07
	STA windPhase
	LDX balloonSlot
	LDA objY,X
	SEC
	SBC #$40
	CLC
	ADC altitude
	JSR DivBy15
	TAY
	TXA
	LSR
	TAX
	BCC L1_331F
	CPY #$0B
	BCS L1_331F
	INX
L1_331F
	JSR WindAtX		; M5: was LDA WindTbl,X (per-course winds)
	STA levelWind
	LDY windPhase
	CLC
	ADC WindDither,Y
	ASL
	AND #$10
	BNE L1_3332
L1_332F
	JMP WS_Done
L1_3332
	PHP
	LDX balloonSlot
	LDY #$00
	BCC L1_333B
	LDY #$02
L1_333B
	LDA objX,X
	AND #$0F
	CMP ScrollLimits,Y
	BEQ L1_3352
L1_3344
	LDA objX,X
	PLP
	JSR StepX
	STA objX,X
	LDA #$00
	STA balloonDrift
	BEQ L1_332F
L1_3352
	LDA objX,X
	AND #$F0
	INY
	CMP ScrollLimits,Y
	BNE L1_3344
	LDA levelWind
	STA balloonDrift
	TSX
	INC VBLANK,X
	LDX #$04
L1_3365
	CPX balloonSlot
	BEQ L1_3389
	LDA objX,X
	PLP
	PHP
	JSR StepX
	STA objX,X
	CPX gndSlot
	BNE L1_3389
	LDY cloudTop
	CPY #$0D
	BCS L1_3389
	LDA objType,X
	BEQ L1_3389
	CMP #$10
	BEQ L1_3389
	PLP
	PHP
	JSR ScrollCloudRow
L1_3389
	DEX
	BPL L1_3365
	LDY cloudTop
	INY
	CPY #$0D
	BCS L1_339D
	PLP
	PHP
	JSR ScrollCloudRow
	PLP
	PHP
	JSR ScrollCloudRow
L1_339D
	LDX gndSlot
	INX
	LDY #$03
	LDA objX,X
L1_33A4
	PLP
	PHP
	JSR StepX
	DEY
	BNE L1_33A4
	STA objX,X
	DEX
	LDA objX,X
	CMP #$CA
	BNE L1_3408
	PLP
	PHP
	BCS L1_33C1
	DEC worldScreen
	BPL L1_33CB
	INC worldScreen
	BEQ L1_33CB
L1_33C1
	INC worldScreen
	LDA worldScreen
	CMP #$1B
	BCC L1_33CB
	DEC worldScreen
L1_33CB
	LDY worldScreen
	JSR MapAtY		; M5: was LDA WorldMap,Y (per-course map)
	STA objType,X
	LDA objY,X
	BMI L1_3408
	CMP #$10
	BCC L1_3408
	STX tmp0
	TYA
	AND #$03
	TAX
	TYA
	LSR
	LSR
	TAY
	.byte $B9,$B7,$00	; LDA scoredFlags,Y (abs)
	AND ScoredMask,X
	BNE L1_33FD
	.byte $B9,$B7,$00	; LDA scoredFlags,Y (abs)
	ORA ScoredBit,X
	.byte $99,$B7,$00	; STA scoredFlags,Y (abs)
	LDX tmp0
	JSR AwardPoints
	JMP L1_3408
L1_33FD
	CMP ScoredMask,X
	BNE L1_3408
	LDX gndSlot
	LDA #$00
	STA objType,X
L1_3408
	PLP
WS_Done
	JMP LogicDone
ScrollCloudRow
	.byte $B9,$9B,$00	; LDA cloudX,Y (abs)
	JSR StepX
	.byte $99,$9B,$00	; STA cloudX,Y (abs)
	CMP #$CA
	BNE L1_3421
	.byte $B9,$89,$00	; LDA cloudType,Y (abs)
	EOR #$34
	.byte $99,$89,$00	; STA cloudType,Y (abs)
L1_3421
	RTS
CloudDrift
	LDA altLevel
	LSR
	PHP
	CLC
	ADC #$04
	TAY
	PLP
	BCC L1_3434
	LDA altFine
	CMP #$0B
	BCS L1_3434
	INY
L1_3434
	LDX #$00
L1_3436
	LDA cloudType,X
	BEQ L1_3495
	CMP #$32
	BCS L1_3495
	LDA #$80
	STA tmp3
	LDA (windPtr),Y		; M5: was LDA WindTbl,Y (per-course, shifting winds)
	NOP			; (keeps the original length)
	EOR balloonDrift
	BMI L1_3489
	LDA (windPtr),Y		; M5: was LDA WindTbl,Y (per-course, shifting winds)
	NOP			; (keeps the original length)
	SEC
	SBC balloonDrift
	BMI L1_3481
	PHA
	LDA #$00
	STA tmp3
	PLA
L1_3457
	STY tmp2
	LDY windPhase
	CLC
	ADC WindDither,Y
	AND #$18
	BEQ L1_3492
	AND #$10
	STA tmp0
	LDA balloonDrift
	EOR tmp3
	ASL
	PHP
	LDA cloudX,X
	JSR StepX
	LDY tmp0
	BEQ L1_347B
	PLP
	PHP
	JSR StepX
L1_347B
	STA cloudX,X
	PLP
	JMP L1_3492
L1_3481
	EOR #$FF
	CLC
	ADC #$01
	JMP L1_3457
L1_3489
	LDA (windPtr),Y		; M5: was LDA WindTbl,Y (per-course, shifting winds)
	NOP			; (keeps the original length)
	CLC
	ADC balloonDrift
	JMP L1_3457
L1_3492
	LDY tmp2
	DEY
L1_3495
	INX
	CPX #$0D
	BCC L1_3436
	JMP LogicDone
;----------------------------------------------------------------------
; DOWN = vent (heat -6 / 32f). UP = burner (fuel -2 / 32f on left difficulty A;
; no burn when fuel = 0). Heat passes through variation-dependent lag (burnLag1/2),
; then heat >= $A0 rises, < $60 sinks (and $D0/$30 thresholds every 16f).
BurnerControl
	LDX #$00
	LDA SWCHA
	ASL
	ASL
	BMI L1_34BB
	PHA
	LDA frame
	AND #$1F
	CMP #$02
	BNE L1_34BA
	LDA heat
	SEC
	SBC #$06
	BCS L1_34B8
	LDA #$00
L1_34B8
	STA heat
L1_34BA
	PLA
L1_34BB
	ASL
	BMI L1_34DC
	BIT SWCHB
	BVC L1_34DA
	LDA fuel
	BEQ L1_34DC
	LDA frame
	AND #$1F
	CMP #$02
	BNE L1_34DA
	LDA fuel
	SEC
	SBC #$02
	BCS L1_34D8
	LDA #$00
L1_34D8
	STA fuel
L1_34DA
	LDX #$01
L1_34DC
	STX tmp1
	LDA frame
	AND #$1F
	CMP #$02
	BEQ L1_34F8
	AND #$0F
	CMP #$02
	BNE LogicDone
	LDA heat
	CMP #$D0
	BCS L1_352A
	CMP #$30
	BCC L1_3530
	BCS LogicDone
L1_34F8
	ROR tmp1
	LDX variation
	BEQ L1_3505
	ROL burnLag1
	DEX
	BEQ L1_3505
	ROL burnLag2
L1_3505
	LDA heat
	BCS L1_3515
	SEC
	SBC #$02
	BCS L1_3510
	LDA #$00
L1_3510
	STA heat
	JMP L1_351E
L1_3515
	CLC
	ADC #$10
	BCC L1_351C
	LDA #$FF
L1_351C
	STA heat
L1_351E
	LDA heat
	CMP #$A0
	BCS L1_352A
	CMP #$60
	BCC L1_3530
	BCS LogicDone
L1_352A
	JSR Rise
	JMP LogicDone
L1_3530
	JSR Sink
;----------------------------------------------------------------------
; (Dead code follows, $3536-$3569: a developer free-fly mode - joystick moves the balloon
;  directly. Skipped by the JMP; reclaimable.)
LogicDone
	JMP VBlankHook		; M2: was JMP PrepKernel
	.byte $A5,$DE,$A6,$C2,$29,$00,$D0,$2C,$AD,$80,$02,$30,$0A,$B5,$96,$20
	.byte $EF,$35,$95,$96,$4C,$57,$35,$0A,$30,$07,$B5,$96,$20,$15,$36,$95
	.byte $96,$AD,$80,$02,$0A,$0A,$30,$06,$20,$D2,$36,$4C,$6A,$35,$0A,$30
	.byte $03,$20,$65,$36
;----------------------------------------------------------------------
; Set up kernel pointers/positions, then hand over to bank 0.
PrepKernel
	LDA skyColor		; M4: was LDA #$80 (lets the sky flash on a hit)
	STA COLUBK
	STA bkColor
	LDA #$00
	STA kObjIdx
	LDA #$01
	STA kCloudRow
	LDA #$E8
	STA kSprLine
	LDA #$0A
	STA kCloudLine
	LDA #$00
	STA p0GfxPtr
	STA p1GfxPtr
	STA p0ColPtr
	STA p1ColPtr
	STA NUSIZ0
	STA NUSIZ1
	STA HMCLR
	STA tmp1
	LDA objType
	STA p0GfxPtr
	STA p0ColPtr
	LDX #$00
	LDA objX
	JSR PositionObj
	LDA objY
	CLC
	SBC #$B4
	STA kSprLine
	BMI L1_35B1
	TAY
	LDA (p0GfxPtr),Y
	STA GRP0
	LDA (p0ColPtr),Y
	STA COLUP0
L1_35B1
	LDA cloudType
	STA p1GfxPtr
	STA p1ColPtr
	LDX #$01
	LDA cloudX
	JSR PositionObj
	JMP L_ToBank0
;----------------------------------------------------------------------
; Power-on: clear TIA/RAM, copy RamInitTbl to $84-$DC, attract mode.
Reset
	SEI
	CLD
	LDX #$FF
	TXS
	INX
	TXA
L1_35C8
	STA VSYNC,X
	INX
	BNE L1_35C8
	LDX #$58
	JSR InitRam
	LDA #$08
	STA AUDC0
	LDA #$10
	STA AUDF0
	LDA #$05
	STA CTRLPF
	JSR CalcAltLevel
	JMP StartFrame
InitRam
	LDA RamInitTbl,X
	STA objType,X
	DEX
	BPL InitRam
	RTS
StepX
	BCS StepXRight
	SEC
	SBC #$10
	CMP #$80
	BNE L1_35F8
	LDA #$21
L1_35F8
	CMP #$8A
	BNE L1_35FD
	RTS
L1_35FD
	CMP #$7A
	BNE L1_3603
	LDA #$60
L1_3603
	STA tmp1
	AND #$F0
	CMP #$80
	BNE L1_3612
	LDA tmp1
	SEC
	SBC #$0F
	STA tmp1
L1_3612
	LDA tmp1
	RTS
StepXRight
	CLC
	ADC #$10
	CMP #$31
	BNE L1_361E
	LDA #$90
L1_361E
	CMP #$70
	BNE L1_3625
	LDA #$8A
	RTS
L1_3625
	STA tmp1
	AND #$F0
	CMP #$80
	BNE L1_3634
	LDA tmp1
	CLC
	ADC #$0F
	STA tmp1
L1_3634
	LDA tmp1
	RTS
	.byte $20,$36,$36,$60
StepXRight8
	STY tmp0
	LDY #$07
L1_363F
	JSR StepXRight
	DEY
	BPL L1_363F
	LDY tmp0
	RTS
PositionObj
	STA HMP0,X
	AND #$0F
	TAY
	STA WSYNC
	STA HMOVE
	NOP
	NOP
	NOP
	NOP
	NOP
	NOP
L1_3657
	DEY
	BPL L1_3657
	STA RESP0,X
	STA WSYNC
	STA HMOVE
	STA WSYNC
	STA HMCLR
	RTS
;----------------------------------------------------------------------
; Rise one line: move balloon up on screen, or scroll the world down past $A4.
Rise
	LDX balloonSlot
	LDA objY,X
	CMP #$A4
	BCS L1_3671
	INC objY,X
	BNE CalcGroundLine
L1_3671
	LDA altitude
	CMP #$9B
	BEQ CalcGroundLine
	INC altitude
	JSR CalcAltLevel
	LDA altFine
	CMP #$0A
	BNE L1_36AE
	LDX #$0B
L1_3684
	LDA cloudType,X
	STA cloudType+1,X
	LDA cloudX,X
	STA cloudX+1,X
	DEX
	BPL L1_3684
	INC cloudTop
	LDA altLevel
	CLC
	ADC #$0C
	TAX
	LDA CloudTypeUp,X
	STA cloudType
	LDA cloudX
	AND #$F0
	STA tmp2
	LDA cloudX
	AND #$0F
	TAX
	LDA CloudXFix,X
	ORA tmp2
	STA cloudX
L1_36AE
	LDX gndSlot
	LDA objY,X
	BPL L1_36B9
	INC objsBelow
	DEX
	BPL L1_36BB
L1_36B9
	LDX #$04
L1_36BB
	CPX balloonSlot
	BEQ L1_36C1
	DEC objY,X
L1_36C1
	DEX
	BPL L1_36BB
CalcGroundLine
	LDX gndSlot
	LDA objY,X
	SEC
	SBC #$05
	BPL L1_36CF
	LDA #$00
L1_36CF
	STA gndLine
	RTS
;----------------------------------------------------------------------
; Sink one line: move balloon down, or scroll the world up below $48.
Sink
	LDX balloonSlot
	LDA objY,X
	CMP #$48
	BCC L1_36DF
	DEC objY,X
	JMP CalcGroundLine
L1_36DF
	LDA altitude
	BEQ CalcGroundLine
	DEC altitude
	JSR CalcAltLevel
	LDA altFine
	CMP #$0B
	BNE L1_3718
	LDX #$00
L1_36F0
	LDA cloudType+1,X
	STA cloudType,X
	LDA cloudX+1,X
	STA cloudX,X
	INX
	CPX #$0C
	BCC L1_36F0
	DEC cloudTop
	LDX altLevel
	LDA CloudTypeDn,X
	STA cloudType+12
	LDA cloudX+11
	AND #$F0
	STA tmp2
	LDA cloudX+11
	AND #$0F
	TAX
	LDA CloudXFix,X
	ORA tmp2
	STA cloudX+12
L1_3718
	LDA objsBelow
	BEQ L1_3723
	DEC objsBelow
	LDX gndSlot
	DEX
	BPL L1_3725
L1_3723
	LDX #$04
L1_3725
	CPX balloonSlot
	BEQ L1_372B
	INC objY,X
L1_372B
	DEX
	BPL L1_3725
	JMP CalcGroundLine
CalcAltLevel
	LDA altitude
	JSR DivBy15
	STA altFine
	STX altLevel
	RTS
DivBy15
	LDX #$00
L1_373D
	CMP #$0F
	BCC L1_3746
	INX
	SBC #$0F
	BCS L1_373D
L1_3746
	EOR #$0F
	SEC
	SBC #$01
	RTS
;----------------------------------------------------------------------
; Add PointsBcd[PointsIdx[type]] to score (BCD) and play sfx 7.
AwardPoints
	LDA objType,X
	LSR
	LSR
	LSR
	LSR
	TAX
	LDY PointsIdx,X
	BEQ L1_3772
	LDX #$07
	JSR PlaySfx
	LDX #$00
	SED
	CLC
	PHP
L1_3762
	PLP
	LDA score,X
	ADC PointsBcd,Y
	STA score,X
	INY
	INX
	PHP
	CPX #$03
	BCC L1_3762
	PLP
L1_3772
	CLD
	RTS
SetDigitPtr
	ASL
	STA tmp1
	ASL
	ASL
	ADC tmp1
	ADC #$0A
	BIT tmp2
	BMI L1_3790
	CMP #$0A
	BNE L1_378A
	LDA #$00
	JMP L1_3790
L1_378A
	PHA
	LDA #$80
	STA tmp2
	PLA
L1_3790
	.byte $99,$CE,$00	; STA digitPtr,Y (abs)
	DEY
	DEY
	RTS
;----------------------------------------------------------------------
; Start sound effect X if higher priority than the current one.
PlaySfx
	LDA gameState
	BNE L1_37BA
	CPX sfxId
	BEQ L1_37BA
	BCC L1_37BA
	STX sfxId
	LDA SfxAudc,X
	STA AUDC1
	LDA SfxOr,X
	STA sfxOr
	LDA SfxFreq,X
	STA sfxFreq
	STA AUDF1
	LDA SfxVol,X
	STA sfxVol
	STA AUDV1
L1_37BA
	RTS
RamInitTbl
	.byte $10,$00,$10,$00,$00,$0A,$00,$28,$00,$1E,$00,$14,$00,$0A,$00,$C8
	.byte $D2,$00,$67,$57,$02,$00,$00,$E0,$73,$65,$57,$49,$B9,$B5,$E0,$73
	.byte $65,$57,$49,$00,$48,$25,$0F,$00,$00,$00,$01,$01,$2B,$80,$F0,$FF
	.byte $FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$00,$00
	.byte $00,$00,$00,$17,$00,$19,$00,$18,$00,$1A,$A0,$16,$96,$16,$8C,$16
	.byte $82,$16,$78,$16,$6E,$16,$C0,$01
CloudTypeDn
	.byte $00
CloudTypeUp
	.byte $D2,$C8,$00,$0A,$00,$14,$00,$1E,$00,$28,$00,$0A,$00,$14,$00,$1E
	.byte $00,$28,$00,$0A,$00,$00,$00,$00
CloudXFix
	.byte $05,$06,$07,$08,$09,$0A,$00,$01,$02,$03,$04
;----------------------------------------------------------------------
; 27-screen world: object type per screen. Screen 1 = launch base.
WorldMap
	.byte $10,$00,$10,$B0,$10,$60,$B0,$10,$60,$B0,$10,$A0,$B0,$10,$60,$B0
	.byte $A0,$10,$B0,$A0,$B0,$60,$D0,$60,$10,$90,$10,$01,$02,$03,$05
;----------------------------------------------------------------------
; Wind per level 0-10: bit7 = blowing left, low bits = speed.
WindTbl
	.byte $82,$02,$83,$84,$86,$83,$03,$05,$07,$07,$07
WindDither
	.byte $05,$02,$07,$04,$01,$06,$03,$00
ScrollLimits
	.byte $09,$60,$01,$00
ScoredMask
	.byte $03,$0C,$30,$C0
ScoredBit
	.byte $01,$04,$10,$40
SfxAudc
	.byte $0A,$03,$02,$02,$08,$03,$0C,$04
SfxFreq
	.byte $00,$04,$10,$00,$E0,$00,$10,$0F
SfxVol
	.byte $00,$0F,$0F,$1F,$0F,$1F,$1F,$1F
SfxOr
	.byte $00,$00,$00,$00,$00,$00,$00,$07
PointsIdx
	.byte $00,$10,$00,$00,$00,$00,$0A,$0A,$0A,$01,$07,$0D,$0D,$04,$00
PointsBcd
	.byte $00,$00,$75,$00,$00,$50,$00,$00,$25,$00,$00,$10,$00,$00,$05,$00
	.byte $10,$00,$00,$7B,$25,$11,$FC,$43,$08,$61,$6F,$B3

	include "bank3hooks.asm"	; fills $38C0-$3FEF
	.byte $A3,$39,$9A
	JMP Reset
	.byte $98,$17,$B2,$B0,$C1,$35,$C1,$35,$C1,$35
