; pen0bank.s (HY_PEN0BANK, 24 Dec 2026; docs/edge-log.md): Juan's display in colour bank 4, COLOR00 black.
; The A1200 shows colour 0 for a moment (~0.75 of a pixel) where the display window opens, wherever it
; opens (Rhythm Land's title: a light line down a black picture). Juan's BG is made of hardware sprites over colour 0,
; which was the Game Boy's lightest shade. Now BPLCON4 XORs the planes' pixels with $80 and gives the sprites
; bank 9, and BPLCON3 points every colour write of his copper list at colours 128-159: the
; picture has the same colours, and colour 0 itself stays black. No cost in time.
; HyPen0Out: the OS's display back (CongelaAMIGA's way out; DMA off): the two registers as his
; list used to leave them, then the two instructions this call replaces. a6 = $dff000.
	SECTION	hypen0,CODE
HyPen0Out:
	move.w	#$0020,$106(a6)
	move.w	#$0011,$10c(a6)
	clr.w	$180(a6)
	move.l	WBCopp,$80(a6)
	rts

	SECTION	hybrid,CODE
