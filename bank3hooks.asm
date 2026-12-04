;----------------------------------------------------------------------
; M2 hooks in F6 bank 3 (the original logic bank), $38C0-$3FEF.
; This space was random EPROM filler in the prototype.
;----------------------------------------------------------------------
; Called once per frame after the kernel, before the original object update.
OverscanHook
	JSR Far0_Overscan
	JMP UpdateObjects
; Called once per frame after the original logic, before kernel setup.
VBlankHook
	JSR Far0_VBlank
	JMP PrepKernel

; M3: replaces "LDA frame / AND #$03" at FrameDispatch.
; Freezes all flight logic once the course is over, and stops the wind
; from dragging the balloon along the ground while it is landed.
DispatchGate
	LDA endState
	BMI DG_Skip		; course over: no wind, burner or lift
	LDA frame
	AND #$03
	BNE DG_Go		; frames 1-3: clouds / burner as normal
	BIT courseFlags		; N = running, V = landed
	BPL DG_Wind
	BVS DG_Skip		; landed: skip WindScroll this frame
DG_Wind
	LDA #$00		; Z=1 -> WindScroll
DG_Go
	JMP FD_Branch
DG_Skip
	JMP LogicDone

	DS $3FC0-*,$FF		; free for bank-3 additions

;---- Far-call trampolines -------------------------------------------
; Each one pairs with a landing pad at the SAME offset in bank 0 or 1:
; bank 3 hits the hotspot, the CPU carries on in the other bank, which
; JSRs its routine and switches back, and bank 3 finishes with RTS.
; Do not move these without moving the pads in newbanks.asm.
Far0_Overscan			; $3FC0
	BIT $1FF6		; -> bank 0
	DS 6,$FF		; bank 0: JSR B0_Overscan / BIT $1FF9
	RTS			; $3FC9
Far0_VBlank			; $3FCA
	BIT $1FF6
	DS 6,$FF		; bank 0: JSR B0_VBlank / BIT $1FF9
	RTS			; $3FD3
Far1_Call			; $3FD4  A = function number
	BIT $1FF7		; -> bank 1
	DS 6,$FF		; bank 1: JSR B1_Dispatch / BIT $1FF9
	RTS			; $3FDD

	DS $3FF0-*,$FF
