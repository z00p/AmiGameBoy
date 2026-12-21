; AmiGameBoy hybrid: DMG sprite priority in Juan's AGA renderer (HY_OBJXPRI; 20 Dec 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
;
; Juan's OBJPrint (juan_video.s) ORs each sprite's two bit rows into the planes of its group
; (behind/front x OBP0/OBP1), in OAM order: where two sprites overlap, their colours mix, and
; sprites of different groups light planes of both. The DMG decides each pixel by one sprite:
;   - the smallest X wins, the same X the earlier in OAM (Pan Docs, "Object Priority");
;   - the winner's colour 0 is clear: the next sprite shows through there;
;   - a behind-BG winner still blocks the sprites below it, even where the BG then hides it.
; HyObjPrint draws the visible sprites in that order, best first. Sprites that overlap another
; (both X and Y ranges meet) go through a coverage plane (one bit a pixel, any such sprite drawn
; there): they light only the pixels no better sprite has taken. A sprite that overlaps none is
; drawn as Juan draws it (most are: games build characters from sprites side by side, 8 px
; apart). The behind/front playfields and OBP0/OBP1 planes stay Juan's, so the copper and
; display are untouched. A picture with the sprites off all the way down draws none. The chunky renderer (RTG, colour on AGA, SGB) does the same
; (GBC_DMG, docs/wz120-log.md).
;
; Call site: OBJPrint's first instruction (LEA DirGfxOBJ,A1, 6 bytes) becomes JMP HyObjPrint
; (6 bytes): nothing behind it in the hybrid section moves (the 68030's instruction cache, see
; NO_IDLEPAD). Called from HyBuild, every register free (HyBuild keeps them).
; tests/a1t/objpri.suite (tools/objpri_rom.py) checks it against Mesen 2.

	SECTION	hyobjp,CODE

HyObjPrint:
; ---- clear last frame's sprites: their plane words (Juan's list, as his OBJPrint) and the
; coverage words of those that went through the coverage plane
	LEA	DirGfxOBJ,A1
	MOVE.W	OBJNUM,D0
	SUBQ.W	#1,D0
	BCS.W	.clrd
.clr:	MOVE.L	(A1)+,A0
	CLR.W	(32*0)(A0)
	CLR.W	(32*0+32*(144+32))(A0)
	CLR.W	(32*1)(A0)
	CLR.W	(32*1+32*(144+32))(A0)
	CLR.W	(32*2)(A0)
	CLR.W	(32*2+32*(144+32))(A0)
	CLR.W	(32*3)(A0)
	CLR.W	(32*3+32*(144+32))(A0)
	CLR.W	(32*4)(A0)
	CLR.W	(32*4+32*(144+32))(A0)
	CLR.W	(32*5)(A0)
	CLR.W	(32*5+32*(144+32))(A0)
	CLR.W	(32*6)(A0)
	CLR.W	(32*6+32*(144+32))(A0)
	CLR.W	(32*7)(A0)
	CLR.W	(32*7+32*(144+32))(A0)
	CLR.W	(32*8)(A0)
	CLR.W	(32*8+32*(144+32))(A0)
	CLR.W	(32*9)(A0)
	CLR.W	(32*9+32*(144+32))(A0)
	CLR.W	(32*10)(A0)
	CLR.W	(32*10+32*(144+32))(A0)
	CLR.W	(32*11)(A0)
	CLR.W	(32*11+32*(144+32))(A0)
	CLR.W	(32*12)(A0)
	CLR.W	(32*12+32*(144+32))(A0)
	CLR.W	(32*13)(A0)
	CLR.W	(32*13+32*(144+32))(A0)
	CLR.W	(32*14)(A0)
	CLR.W	(32*14+32*(144+32))(A0)
	CLR.W	(32*15)(A0)
	CLR.W	(32*15+32*(144+32))(A0)
	DBF	D0,.clr
.clrd:	CLR.W	OBJNUM
	LEA	HyObjCovL,A1
	MOVE.W	HyObjCovN,D0
	SUBQ.W	#1,D0
	BCS.W	.clcd
.clc:	MOVE.L	(A1)+,A0
	CLR.W	(32*0)(A0)
	CLR.W	(32*1)(A0)
	CLR.W	(32*2)(A0)
	CLR.W	(32*3)(A0)
	CLR.W	(32*4)(A0)
	CLR.W	(32*5)(A0)
	CLR.W	(32*6)(A0)
	CLR.W	(32*7)(A0)
	CLR.W	(32*8)(A0)
	CLR.W	(32*9)(A0)
	CLR.W	(32*10)(A0)
	CLR.W	(32*11)(A0)
	CLR.W	(32*12)(A0)
	CLR.W	(32*13)(A0)
	CLR.W	(32*14)(A0)
	CLR.W	(32*15)(A0)
	DBF	D0,.clc
.clcd:	CLR.W	HyObjCovN

; ---- sprites off for the whole picture (LCDC bit 1 at line 0, no switch during it): none
; drawn, as the DMG shows none (Juan's OBJPrint drew them and HyObjMask wiped them again).
; HyObj0's bit 1 is then set: HyObjMask (glue.s, next) has nothing to wipe in planes already clear.
	IFND	NO_OBJMASK
	TST.W	HyObjN
	BNE.S	.some
	BSET	#1,HyObj0
	BEQ.W	.done
.some:
	ENDC

; ---- the visible sprites, sorted: key = X << 8 | OAM offset (insertion sort, at most 40);
; the offset is a multiple of 4, so bit 0 is free: set below for a sprite that overlaps another
	LEA	RRAM+$1E00,A0		; OAM
	LEA	HyObjKeys,A1		; end of the sorted list
	LEA	HyObjKeys,A3		; its start
	MOVEQ	#0,D1			; OAM offset
	MOVEQ	#40-1,D4
.scan:	MOVE.B	(A0),D0			; Y
	BEQ.S	.next
	CMP.B	#144+16,D0
	BCC.S	.next
	MOVE.B	1(A0),D0		; X
	BEQ.S	.next
	CMP.B	#160+8,D0
	BCC.S	.next
	LSL.W	#8,D0
	MOVE.B	D1,D0
	MOVE.L	A1,A2
.ins:	CMP.L	A3,A2
	BEQ.S	.put
	CMP.W	-2(A2),D0
	BCC.S	.put			; (keys are unique: the OAM offset)
	MOVE.W	-2(A2),(A2)
	SUBQ.L	#2,A2
	BRA.S	.ins
.put:	MOVE.W	D0,(A2)
	ADDQ.L	#2,A1
.next:	ADDQ.L	#4,A0
	ADDQ.B	#4,D1
	DBF	D4,.scan
	MOVE.W	#$FFFF,(A1)		; end (X is below $A8)
	MOVE.L	A3,HyObjP

; ---- which overlap: in X order, each sprite against the next ones less than 8 px to its right
	MOVEQ	#16,D6			; sprite height
	BTST	#2,RRAM+$1F40
	BNE.S	.h16
	MOVEQ	#8,D6
.h16:	LEA	RRAM+$1E00,A0
	MOVE.L	A3,A1
.ov:	MOVE.W	(A1)+,D0
	CMP.W	#$FFFF,D0
	BEQ.S	.ovd
	MOVEQ	#0,D3
	MOVE.B	D0,D3
	AND.B	#$FC,D3
	MOVEQ	#0,D2
	MOVE.B	(A0,D3.W),D2		; Y of this one
	LSR.W	#8,D0			; its X
	MOVE.L	A1,A2
.ovj:	MOVE.W	(A2)+,D4
	CMP.W	#$FFFF,D4
	BEQ.S	.ov
	MOVE.W	D4,D5
	LSR.W	#8,D5
	SUB.W	D0,D5
	CMP.W	#8,D5
	BCC.S	.ov			; 8 px or more on: no later one overlaps it either
	AND.W	#$FC,D4
	MOVEQ	#0,D5
	MOVE.B	(A0,D4.W),D5
	SUB.W	D2,D5
	BPL.S	.ovp
	NEG.W	D5
.ovp:	CMP.W	D6,D5
	BCC.S	.ovj			; the Y ranges don't meet
	BSET	#0,-1(A1)		; both overlap (the keys' low bytes)
	BSET	#0,-1(A2)
	BRA.S	.ovj
.ovd:

; ---- draw them, best first (Juan's set-up: D2 the tile table's half, rows a sprite)
	MOVE.W	#$200,D2
	MOVEQ	#(16)-1,D5
	BTST	#2,RRAM+$1F40
	BNE.S	.tall
	MOVEQ	#0,D2
	MOVEQ	#(8)-1,D5
.tall:	MOVE.W	D5,HyObjRows
	MOVEQ	#0,D7
	LEA	DirGfxOBJ,A4
.obj:	MOVE.L	HyObjP,A6
	MOVE.W	(A6)+,D0
	CMP.W	#$FFFF,D0
	BEQ.W	.done
	MOVE.L	A6,HyObjP
	LEA	RRAM+$1E00,A0
	MOVEQ	#0,D1
	MOVE.B	D0,D1
	AND.B	#$FC,D1
	ADD.W	D1,A0			; this sprite's OAM entry
	MOVE.B	D0,D4			; bit 0: it overlaps another

	MOVEQ	#0,D0			; as Juan's PoneOBJBuc: row, column, shift, group
	MOVE.B	(A0)+,D0		; Y
	LSL.W	#5,D0
	MOVEQ	#0,D1
	MOVE.B	(A0)+,D1		; X
	MOVE.B	D1,D3
	NOT.B	D3
	AND.W	#$7,D3
	ADDQ.B	#1,D3
	LSR.B	#3,D1
	ADD.L	D1,D0
	LEA	GBSpr0+15,A1
	ADD.L	D0,A1
	TST.B	1(A0)			; behind the BG?
	BMI.S	.behind
	ADD.L	#(GBSprBuc),A1
.behind:
	BTST.B	#4,1(A0)		; OBP1?
	BEQ.S	.obp0
	ADD.L	#(GBSprNex),A1
.obp0:	LEA	(32*(144+32))(A1),A2
	MOVE.L	A1,(A4)+
	ADDQ.W	#1,OBJNUM

	MOVE.B	(A0)+,D2		; tile
	LEA	DirBaseGFX,A3
	MOVE.L	(A3,D2.W*4),A3
	LEA	TablaOBJFlip0,A6
	BTST	#5,(A0)
	BEQ.S	.nfx
	LEA	TablaOBJFlip1,A6
.nfx:	MOVE.W	HyObjRows,D6
	BTST	#0,D4
	BNE.W	.cov

; overlaps none: Juan's loops (PoneOBJBuc0, EsFlipY)
	BTST	#6,(A0)
	BNE.S	.pfy
.prow:	MOVE.B	(A3)+,D7
	BEQ.S	.pa
	MOVE.W	(A6,D7.W*2),D0
	LSL.W	D3,D0
	OR.W	D0,(A1)
.pa:	MOVE.B	(A3)+,D7
	BEQ.S	.pb
	MOVE.W	(A6,D7.W*2),D0
	LSL.W	D3,D0
	OR.W	D0,(A2)
.pb:	ADD.W	#32,A1
	ADD.W	#32,A2
	DBF	D6,.prow
	BRA.W	.obj
.pfy:	ADDQ.L	#2,A3
	ADD.W	D6,A3
	ADD.W	D6,A3
.prowy:	MOVE.B	-(A3),D7
	BEQ.S	.pay
	MOVE.W	(A6,D7.W*2),D0
	LSL.W	D3,D0
	OR.W	D0,(A2)
.pay:	MOVE.B	-(A3),D7
	BEQ.S	.pby
	MOVE.W	(A6,D7.W*2),D0
	LSL.W	D3,D0
	OR.W	D0,(A1)
.pby:	ADD.W	#32,A1
	ADD.W	#32,A2
	DBF	D6,.prowy
	BRA.W	.obj

; overlaps another: through the coverage plane
.cov:	MOVE.B	(A0),D4			; attributes (A0 is needed for the list)
	LEA	HyObjCov+15,A5
	ADD.L	D0,A5			; its coverage words (D0: Juan's row + column offset)
	MOVE.W	HyObjCovN,D1
	LSL.W	#2,D1
	LEA	HyObjCovL,A0
	MOVE.L	A5,(A0,D1.W)
	ADDQ.W	#1,HyObjCovN
	BTST	#6,D4
	BNE.S	.fy

; a row: D0/D1 its low/high plane bits in place, D4 the pixels it has, D5 those taken already
.row:	MOVE.B	(A3)+,D7
	MOVE.W	(A6,D7.W*2),D0
	MOVE.B	(A3)+,D7
	MOVE.W	(A6,D7.W*2),D1
	LSL.W	D3,D0
	LSL.W	D3,D1
	MOVE.W	D0,D4
	OR.W	D1,D4
	BEQ.S	.rown
	MOVE.W	(A5),D5
	OR.W	D4,(A5)
	NOT.W	D5
	AND.W	D5,D0
	AND.W	D5,D1
	OR.W	D0,(A1)
	OR.W	D1,(A2)
.rown:	LEA	32(A1),A1
	LEA	32(A2),A2
	LEA	32(A5),A5
	DBF	D6,.row
	BRA.W	.obj

; Y flipped: the tile's rows from the last (Juan's EsFlipY)
.fy:	ADDQ.L	#2,A3
	ADD.W	D6,A3
	ADD.W	D6,A3
.rowy:	MOVE.B	-(A3),D7
	MOVE.W	(A6,D7.W*2),D1
	MOVE.B	-(A3),D7
	MOVE.W	(A6,D7.W*2),D0
	LSL.W	D3,D0
	LSL.W	D3,D1
	MOVE.W	D0,D4
	OR.W	D1,D4
	BEQ.S	.rowyn
	MOVE.W	(A5),D5
	OR.W	D4,(A5)
	NOT.W	D5
	AND.W	D5,D0
	AND.W	D5,D1
	OR.W	D0,(A1)
	OR.W	D1,(A2)
.rowyn:	LEA	32(A1),A1
	LEA	32(A2),A2
	LEA	32(A5),A5
	DBF	D6,.rowy
	BRA.W	.obj

.done:	RTS

	SECTION	hyobjpbss,BSS
	CNOP	0,4
HyObjP:		DS.L	1		; the next sorted key
HyObjCovL:	DS.L	40		; the coverage words of the sprites that used them
HyObjCovN:	DS.W	1		; how many
HyObjKeys:	DS.W	41		; the sorted keys, $FFFF at the end
HyObjRows:	DS.W	1		; rows a sprite - 1
	CNOP	0,4
HyObjCov:	DS.B	32*(144+32)+32	; the coverage plane, as one of Juan's sprite planes (+ the
				; row a sprite at the bottom right reaches into, as his planes)

	SECTION	hybrid,CODE
