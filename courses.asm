;======================================================================
; M5 course data (bank 3). Course number = courseFlags bits 3-4.
;
; Maps: 27 screens per course (padded to 32). Screen 1 must stay $00, the
; launch base the world starts on; the ground crew ($90) is the target.
; Courses get longer: crew on screen 11, 15, 19, 25 (the original world is
; too slow to cross in a sensible time - see the M5 notes).
;   $10 tree   $60 ack-ack gun   $A0 factory   $B0 tank   $D0 hangar
;
; Winds: per course, 4 rows of 16 (one per wind shift); levels 0-10 are
; real, 11-15 copy the bytes that followed the original WindTbl (the cloud
; code can index slightly past level 10). Bit 7 = blowing left (back
; toward the base), low bits = speed (keep 1-7). The shift row is picked
; by (timer AND $30), which steps every 16 ticks as the clock runs down:
; courses 1-2 repeat one row, course 3 swaps every 32 ticks, course 4
; changes every 16 ticks.
;======================================================================

CourseMaps
; Course 1 - the start of Imagic's world, ground crew on screen 11
	.byte $10,$00,$10,$B0,$10,$60,$B0,$10,$60,$D0,$10,$90,$10,$10,$60,$10
	.byte $B0,$10,$60,$10,$B0,$10,$60,$10,$B0,$10,$10,$10,$10,$10,$10,$10
; Course 2 - gun alleys, hangar on screen 10, ground crew on 15
	.byte $10,$00,$60,$10,$B0,$60,$10,$A0,$60,$B0,$D0,$60,$B0,$10,$60,$90
	.byte $10,$60,$B0,$10,$60,$B0,$10,$60,$B0,$10,$10,$10,$10,$10,$10,$10
; Course 3 - tank country, hangars on 8 and 14, ground crew on 19
	.byte $10,$00,$10,$B0,$B0,$10,$60,$A0,$D0,$10,$60,$60,$B0,$A0,$D0,$B0
	.byte $60,$60,$B0,$90,$10,$B0,$60,$10,$B0,$10,$10,$10,$10,$10,$10,$10
; Course 4 - the gauntlet: the whole world, hangar on 13, ground crew on 25
	.byte $10,$00,$B0,$60,$B0,$A0,$60,$B0,$60,$10,$B0,$60,$60,$D0,$B0,$60
	.byte $A0,$B0,$60,$60,$B0,$A0,$60,$B0,$60,$90,$B0,$10,$10,$10,$10,$10

CourseWinds
; Only levels 0-8 can really be reached (9 just barely at the very top),
; so 9 and 10 repeat level 8. M7: every pattern shares course 1's landing
; layers - level 0 (at the ground) drifts left 2, level 1 drifts right 3 -
; so the final approach is always fair; the courses differ higher up.
; Course 1 - Imagic's original winds, steady, with the left-blowing middle
; layers softened (M7: was 83 84 86 83) so the descent is forgiving
	.byte $82,$03,$83,$83,$84,$82,$03,$05,$07,$07,$07,$05,$02,$07,$04,$01
	.byte $82,$03,$83,$83,$84,$82,$03,$05,$07,$07,$07,$05,$02,$07,$04,$01
	.byte $82,$03,$83,$83,$84,$82,$03,$05,$07,$07,$07,$05,$02,$07,$04,$01
	.byte $82,$03,$83,$83,$84,$82,$03,$05,$07,$07,$07,$05,$02,$07,$04,$01
; Course 2 - steady; the quick right-hand band is low (over the guns),
; the top is only a gentle breeze
	.byte $82,$03,$05,$83,$84,$86,$83,$03,$04,$04,$04,$05,$02,$07,$04,$01
	.byte $82,$03,$05,$83,$84,$86,$83,$03,$04,$04,$04,$05,$02,$07,$04,$01
	.byte $82,$03,$05,$83,$84,$86,$83,$03,$04,$04,$04,$05,$02,$07,$04,$01
	.byte $82,$03,$05,$83,$84,$86,$83,$03,$04,$04,$04,$05,$02,$07,$04,$01
; Course 3 - two weather patterns, swapping every 32 ticks
	.byte $82,$03,$03,$05,$83,$86,$85,$03,$05,$05,$05,$05,$02,$07,$04,$01
	.byte $82,$03,$03,$05,$83,$86,$85,$03,$05,$05,$05,$05,$02,$07,$04,$01
	.byte $82,$03,$83,$85,$03,$86,$05,$84,$06,$06,$06,$05,$02,$07,$04,$01
	.byte $82,$03,$83,$85,$03,$86,$05,$84,$06,$06,$06,$05,$02,$07,$04,$01
; Course 4 - four patterns, changing every 16 ticks
	.byte $82,$03,$03,$87,$85,$84,$06,$83,$05,$05,$05,$05,$02,$07,$04,$01
	.byte $82,$03,$05,$03,$86,$85,$87,$04,$07,$07,$07,$05,$02,$07,$04,$01
	.byte $82,$03,$04,$86,$84,$05,$03,$87,$06,$06,$06,$05,$02,$07,$04,$01
	.byte $82,$03,$86,$84,$03,$87,$85,$06,$84,$84,$84,$05,$02,$07,$04,$01

; (Per-course time limits are CourseTime in bank 0.)
