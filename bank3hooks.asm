;----------------------------------------------------------------------
; M2 hooks in F6 bank 3 (the original logic bank), $38C0-$3FEF.
; This space was random EPROM filler in the prototype.
;----------------------------------------------------------------------
; The two per-frame hooks JMP (not JSR) into their trampolines and the
; trampolines JMP on to the original code, so they cost no stack.
OverscanHook = OverscanGate	; after the kernel, before UpdateObjects
VBlankHook   = Far0_VBlank	; after the original logic, before PrepKernel

; M3: replaces "LDA frame / AND #$03" at FrameDispatch.
; - Freezes all flight logic once the course is over.
; - Stops the wind dragging the balloon along the ground while landed.
; - M5 pacing (only while a course is running; attract mode keeps the
;   original pace): an extra climb/sink step on frames 6 mod 8, and the
;   wind step also on frames 3 mod 4 (BurnerControl does nothing on those
;   frames - all its timed work is on frames 2 mod 4).
DispatchGate
	LDA courseFlags		; windPtr = CourseWinds + course*64 + shift*16 (M5)
	ASL
	ASL
	ASL
	AND #$C0
	STA windPtr
	LDA timer
	AND #$30
	ORA windPtr
	CLC
	ADC #<CourseWinds
	STA windPtr
	LDA #>CourseWinds
	ADC #$00
	STA windPtr+1
	LDA endState
	CMP #$85
	BEQ DG_NextCourse	; M5/M6: next course or next player's turn
	TAY
	BMI DG_Skip		; course over: no wind, burner or lift
	BIT courseFlags
	BPL DG_Orig		; no course running: original behaviour
	LDA frame
	AND #$07
	CMP #$06
	BNE DG_NoLift
	LDA heat		; extra vertical step
	CMP #$A0
	BCC DG_TrySink
	JSR Rise
	JMP DG_NoLift
DG_TrySink
	CMP #$60
	BCS DG_NoLift
	JSR Sink
DG_NoLift
	LDA frame
	AND #$03
	BEQ DG_Phase0
	CMP #$03
	BNE DG_Go		; frames 1-2: clouds / burner as normal
	BIT courseFlags
	BVS DG_Go		; landed: frame 3 stays a do-nothing burner frame
	JMP WindScroll		; frame 3: second wind step
DG_Phase0
	BIT courseFlags		; frame 0: wind step unless landed
	BVS DG_Skip
DG_Wind
	LDA #$00		; Z=1 -> WindScroll
DG_Go
	JMP FD_Branch
DG_Orig
	LDA frame
	AND #$03
	JMP FD_Branch
DG_Skip
	JMP LogicDone

; M5: rebuild the world for the next course with the original init,
; keeping the score. endState stays $85 so bank 0 knows it was a course
; change or a player change (not RESET) when it sees the fresh world.
DG_NextCourse
	LDA score
	PHA
	LDA score+1
	PHA
	LDA score+2
	PHA
	LDX #$42
	JSR InitRam
	JSR CalcAltLevel
	PLA
	STA score+2
	PLA
	STA score+1
	PLA
	STA score
	JMP LogicDone

;----------------------------------------------------------------------
; M5: per-course lookups replacing the original table reads. They keep
; X and Y, and return the value in A with N/Z set like the LDA they replace.
MapAtY				; WorldMap[Y] for the current course
	STY tmp1
	TXA
	PHA
	LDA courseFlags
	AND #$18		; course x 8
	ASL
	ASL			; course x 32
	ORA tmp1
	TAX
	LDA CourseMaps,X
	STA tmp1
	PLA
	TAX
	LDA tmp1
	RTS

WindAtX				; WindTbl[X] (the cloud code uses LDA (windPtr),Y)
	STY tmp1
	TXA
	AND #$0F
	TAY
	LDA (windPtr),Y
	LDY tmp1
	ORA #$00		; N/Z from the value, like the LDA it replaces
	RTS

;----------------------------------------------------------------------
; M6: choose the picture for this frame. Cards (bank 1) are shown for the
; title, the course intro and the results; the game kernel otherwise.
; Attract/game over cycle on m6Flags b7-6: phases 0-2 card, phase 3 the
; game view (the demo flight, or the frozen last scene after a game).
KernelSelect
	LDA gameState
	BEQ KS_Play
	LDA m6Flags
	AND #$C0
	CMP #$C0
	BEQ KS_Game
	JMP Far1_Card
KS_Play
	LDA endState		; $Ax = course intro countdown
	AND #$F0
	CMP #$A0
	BNE KS_Game
	JMP Far1_Card
KS_Game
	JMP PrepKernel

; M6: runs after the kernel, before the original overscan work. Starts a
; game when bank 0 asks (fire pressed on the title/results), the same way
; the RESET switch does (StartGame), in overscan where there is time.
OverscanGate
	LDA m6Flags
	AND #$20
	BEQ OG_Go
	LDA m6Flags
	AND #$1F		; clear the request and the attract phase
	STA m6Flags
	LDX #$01
	STX switchPrev
	DEX
	STX gameState
	LDX #$42
	JSR InitRam
	JSR CalcAltLevel
OG_Go
	JMP Far0_Overscan

	include "courses.asm"

	DS $3FC0-*,$FF		; free for bank-3 additions

;---- Far-call trampolines -------------------------------------------
; Each one pairs with a landing pad at the SAME offset in bank 0 or 1:
; bank 3 hits the hotspot, the CPU carries on in the other bank, which
; JSRs its routine and switches back, and bank 3 carries on after the pad.
; Do not move these without moving the pads in newbanks.asm.
Far0_Overscan			; $3FC0
	BIT $1FF6		; -> bank 0
	DS 6,$FF		; bank 0: JSR B0_Overscan / BIT $1FF9
	JMP UpdateObjects	; $3FC9
Far0_VBlank			; $3FCC
	BIT $1FF6
	DS 6,$FF		; bank 0: JSR B0_VBlank / BIT $1FF9
	JMP KernelSelect	; $3FD5 (M6: was JMP PrepKernel)
Far1_Call			; $3FD8  A = function number (JSR to this)
	BIT $1FF7		; -> bank 1
	DS 6,$FF		; bank 1: JSR B1_Dispatch / BIT $1FF9
	RTS			; $3FE1
Far1_Card			; $3FE2  M6: draw a text card instead of the game
	BIT $1FF7		; -> bank 1, which continues at $FE5 with JMP B1_Kernel
	DS 3,$FF		; (bank 1 returns through $x000 -> $3003 like the kernel)

	DS $3FF0-*,$FF
