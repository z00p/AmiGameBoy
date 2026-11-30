; AmiGameBoy hybrid: full-size close and depth gadgets in the big RTG menu's title bars
; (GBC_BIGGADS, 2.7; 30 Nov 2026). Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see
; src/engine/COPYING). Brought over from AmiMasterGear's AMG_BIGGADS (its src/AmgMenu.asm,
; a4d4679), itself Arnold's amiga_bigmenu.c (ad2308f).
; Intuition's own (sysiclass) close and depth gadgets are as tall as the big font's title bar but
; keep their normal width: thin slivers beside the Pixel font. On the big screen Juan's fifteen
; windows open without them (bm_tbinit clears WFLG_DEPTHGADGET and WFLG_CLOSEGADGET in his tag
; lists) and get their own instead (bm_tbadd, after each OpenWindowTagList in GadToolsBox):
; buttongclass gadgets of the system types (GA_SysGType GTYP_CLOSE / GTYP_WDEPTH, V39), so
; Intuition still sends IDCMP_CLOSEWINDOW and still sends the window back or forward, with an
; image class drawn here to the title bar's size: 1.25 x its height wide, a raised bevel, the
; close square, the depth pair; FILLPEN while the window is active, BACKGROUNDPEN when not.
; Only the windows that had them get them. The titles of the windows with a close gadget get
; leading spaces. bm_tbrem takes them out before CloseWindow and frees them; bm_tbfree (bm_exit)
; the class. The classic menu (bm_on clear) is untouched: Juan's flags, Intuition's gadgets.
; Hooks: bigmenu.s bm_init (bm_tbinit) and bm_exit (bm_tbfree); GadToolsBox/AmiGameBoy.s after
; each OpenWindowTagList (bm_tbadd) and before each CloseWindow (bm_tbrem), all under GBC_BIGGADS.
; GBC_TBTEST: a WinUAE test of the main window's two gadgets (below).
	IFND	GBC_BIGMENU
	FAIL	"GBC_BIGGADS needs GBC_BIGMENU"
	ENDC
BM_TBSLOTS	=6			; windows open at once with gadgets (main + 2 deep is the most)
BM_TBTITMAX	=100			; a title with its spaces
BM_TBWINS	=15

	SECTION	bigmtbcode,CODE
; at bm_init once the menu is big: Juan's tag lists changed (flags noted per window), titles
; spaced. Once only (the lists are changed in place).
bm_tbinit:
	movem.l	d0-d6/a0-a4,-(sp)
	tst.b	bm_tbidone
	bne	.x
	st	bm_tbidone
	move.w	RmnFontH,d0		; the window title bar: about the font's height + 3
	addq.w	#3,d0
	move.w	d0,d1
	lsr.w	#2,d1
	add.w	d1,d0			; the close gadget's width
	moveq	#0,d1
	move.w	RmnFontH,d1
	lsr.w	#1,d1			; the Pixel font's width (half its height)
	beq	.x
	and.l	#$FFFF,d0
	divu	d1,d0
	addq.w	#1,d0
	move.w	d0,d5			; d5 = spaces in front of a title
	cmp.w	#8,d5
	bls.s	.sp
	moveq	#8,d5
.sp:	lea	bm_tbwtab,a2
	lea	bm_tbflg,a3
	lea	bm_tbtit,a4
.w:	tst.l	(a2)
	beq	.x
	move.l	4(a2),a0		; the window's tag list
	addq.l	#8,a2
	clr.b	(a3)
	sub.l	a1,a1			; the title's tag data
.t:	move.l	(a0)+,d0
	beq.s	.te
	cmp.l	#2,d0			; TAG_MORE: the rest is not Juan's
	beq.s	.te
	cmp.l	#$8000006B,d0		; WA_Flags
	bne.s	.ti
	move.l	(a0),d1
	and.b	#$0C,d1			; WFLG_DEPTHGADGET, WFLG_CLOSEGADGET
	move.b	d1,(a3)
	and.l	#~$0C,(a0)
	bra.s	.tn
.ti:	cmp.l	#$8000006E,d0		; WA_Title
	bne.s	.tn
	move.l	a0,a1
.tn:	addq.l	#4,a0
	bra.s	.t
.te:	btst	#3,(a3)			; had a close gadget: the title starts after ours
	beq.s	.nx
	move.l	a1,d0
	beq.s	.nx
	move.l	(a1),d0
	beq.s	.nx
	move.l	d0,a0			; the title
	move.l	a4,(a1)			; -> our copy
	move.l	a4,a1
	move.w	d5,d1
	bra.s	.s1
.s0:	move.b	#" ",(a1)+
.s1:	dbf	d1,.s0
	move.w	#BM_TBTITMAX-2,d1
	sub.w	d5,d1
.c:	move.b	(a0)+,(a1)+
	dbeq	d1,.c
	clr.b	(a1)
.nx:	addq.l	#1,a3
	lea	BM_TBTITMAX(a4),a4
	bra	.w
.x:	movem.l	(sp)+,d0-d6/a0-a4
	rts

; after Juan's OpenWindowTagList (GadToolsBox hooks): D0 = the window. Keeps every register.
bm_tbadd:
	tst.b	bm_on
	beq	.r
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,a4			; a4 = the window
	lea	bm_tbwtab,a2		; which of Juan's windows (his pointer is set already)
	lea	bm_tbflg,a3
.f:	move.l	(a2),d1
	beq	.x
	addq.l	#8,a2
	move.l	d1,a0
	cmp.l	(a0),a4
	beq.s	.got
	addq.l	#1,a3
	bra.s	.f
.got:	move.b	(a3),d7			; $08 close, $04 depth
	beq	.x
	lea	bm_tbslot,a3		; a free slot: window, close gadget, depth gadget, their images
	moveq	#BM_TBSLOTS-1,d1
.s:	tst.l	(a3)
	beq.s	.sg
	lea	20(a3),a3
	dbf	d1,.s
	bra	.x
.sg:	move.l	RmnInt,a6
	tst.l	bm_tbcls
	bne.s	.cl
	sub.l	a0,a0			; MakeClass(NULL, "imageclass", NULL, 0, 0)
	lea	bm_tbimgc(pc),a1
	sub.l	a2,a2
	moveq	#0,d0
	moveq	#0,d1
	jsr	-678(a6)		; MakeClass
	move.l	d0,bm_tbcls
	beq	.x
	move.l	d0,a0
	move.l	#bm_tbdisp,8(a0)	; cl_Dispatcher.h_Entry
.cl:	move.l	a4,(a3)
	moveq	#0,d5
	move.b	55(a4),d5		; wd_BorderTop: the title bar's height
	move.l	d5,d6
	lsr.w	#2,d6
	add.w	d5,d6			; the width: 1.25 x
	btst	#3,d7
	beq.s	.dp
	moveq	#0,d4
	bsr	bm_tbmake
.dp:	btst	#2,d7
	beq.s	.x
	moveq	#1,d4
	bsr	bm_tbmake
.x:	movem.l	(sp)+,d0-d7/a0-a6
.r:	rts

; D4 = 0 close, 1 depth; D5/D6 = height, width; A3 = the slot, A4 = the window, A6 = Intuition
bm_tbmake:
	lea	bm_tbitags,a2
	move.l	d6,4(a2)		; IA_Width
	move.l	d5,12(a2)		; IA_Height
	move.l	bm_tbcls,a0
	sub.l	a1,a1
	jsr	-636(a6)		; NewObjectA
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	d0,12(a3,d1.l)		; the image
	beq.s	.x
	lea	bm_tbgtags,a2
	move.l	#$80030001,(a2)		; GA_Left 0 (close) ...
	moveq	#0,d1
	tst.w	d4
	beq.s	.l
	move.l	#$80030002,(a2)		; ... GA_RelRight -(w - 1) (depth)
	moveq	#1,d1
	sub.l	d6,d1
.l:	move.l	d1,4(a2)
	move.l	d6,20(a2)		; GA_Width
	move.l	d5,28(a2)		; GA_Height
	move.l	d0,36(a2)		; GA_Image
	move.l	#$80,d1			; GTYP_CLOSE
	tst.w	d4
	beq.s	.t
	moveq	#$40,d1			; GTYP_WDEPTH
.t:	move.l	d1,60(a2)		; GA_SysGType
	sub.l	a0,a0
	lea	bm_tbbutc(pc),a1
	jsr	-636(a6)		; NewObjectA
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	d0,4(a3,d1.l)		; the gadget
	bne.s	.add
	move.l	12(a3,d1.l),a0		; none: its image goes too
	clr.l	12(a3,d1.l)
	jmp	-642(a6)		; DisposeObject
.add:	move.l	a4,a0
	move.l	d0,a1
	moveq	#0,d0			; in front of the drag bar
	moveq	#1,d1
	sub.l	a2,a2
	jsr	-438(a6)		; AddGList
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	4(a3,d1.l),a0
	move.l	a4,a1
	sub.l	a2,a2
	moveq	#1,d0
	jsr	-432(a6)		; RefreshGList
.x:	rts

; before Juan's CloseWindow (GadToolsBox hooks): A0 = the window. Keeps every register.
bm_tbrem:
	movem.l	d0-d3/a0-a3/a6,-(sp)
	move.l	a0,d2
	beq.s	.x
	lea	bm_tbslot,a3
	moveq	#BM_TBSLOTS-1,d1
.s:	cmp.l	(a3),d2
	beq.s	.got
	lea	20(a3),a3
	dbf	d1,.s
	bra.s	.x
.got:	move.l	RmnInt,a6
	clr.l	(a3)+
	moveq	#2-1,d3			; (D3: the calls may change D1)
.g:	move.l	(a3),d0			; the gadget out of the window, then freed
	beq.s	.i
	clr.l	(a3)
	move.l	d0,-(sp)
	move.l	d2,a0
	move.l	d0,a1
	jsr	-228(a6)		; RemoveGadget
	move.l	(sp)+,a0
	jsr	-642(a6)		; DisposeObject
.i:	move.l	8(a3),d0		; its image
	beq.s	.n
	clr.l	8(a3)
	move.l	d0,a0
	jsr	-642(a6)
.n:	addq.l	#4,a3
	dbf	d3,.g
.x:	movem.l	(sp)+,d0-d3/a0-a3/a6
	rts

; at bm_exit, every window closed: the image class
bm_tbfree:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	bm_tbcls,d0
	beq.s	.x
	move.l	d0,a0
	move.l	RmnInt,a6
	jsr	-714(a6)		; FreeClass
	tst.l	d0
	beq.s	.x
	clr.l	bm_tbcls
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; the image class's dispatcher (a hook): A0 = the class, A2 = the object, A1 = the message.
; IM_DRAW / IM_DRAWFRAME drawn here, anything else to imageclass.
bm_tbdisp:
	move.l	(a1),d0
	cmp.l	#$202,d0		; IM_DRAW
	beq.s	.d
	cmp.l	#$206,d0		; IM_DRAWFRAME
	beq.s	.d
	move.l	24(a0),a0		; cl_Super
	move.l	8(a0),-(sp)		; its h_Entry, A0-A2 as they were for it
	rts
.d:	bsr.s	bm_tbdraw
	moveq	#0,d0
	rts

; IM_DRAW: A1 = impDraw (RastPort +4, offset +8/+10, state +12, DrawInfo +16), A2 = the Image
TB_X0	=-2
TB_Y0	=-4
TB_X1	=-6
TB_Y1	=-8
TB_W	=-10
TB_H	=-12
TB_LX	=-14
TB_LY	=-16
TB_BG	=-18
TB_HI	=-20			; the raised bevel's top/left pen (pressed: bottom/right)
TB_LO	=-22
TB_INK	=-24
TB_PAP	=-26			; inside the glyph's front part
TB_SEL	=-28
TB_CX	=-30
TB_CY	=-32
bm_tbdraw:
	movem.l	d0-d7/a0-a6,-(sp)
	link	a5,#-32
	move.l	16(a1),d0		; DrawInfo
	beq	.x
	move.l	d0,a0
	move.l	4(a0),a4		; dri_Pens
	move.l	4(a1),a3		; the RastPort
	move.l	12(a1),d7		; the state
	move.w	8(a1),d0
	add.w	(a2),d0
	move.w	d0,TB_X0(a5)
	move.w	10(a1),d1
	add.w	2(a2),d1
	move.w	d1,TB_Y0(a5)
	move.w	4(a2),d2
	move.w	d2,TB_W(a5)
	move.w	6(a2),d3
	move.w	d3,TB_H(a5)
	add.w	d2,d0
	subq.w	#1,d0
	move.w	d0,TB_X1(a5)
	add.w	d3,d1
	subq.w	#1,d1
	move.w	d1,TB_Y1(a5)
	move.w	d3,d0			; bevel lines: (h + 6) / 16 across, (h + 1) / 20 down, at least 1
	addq.w	#6,d0
	lsr.w	#4,d0
	bne.s	.lx
	moveq	#1,d0
.lx:	move.w	d0,TB_LX(a5)
	moveq	#0,d0
	move.w	d3,d0
	addq.w	#1,d0
	divu	#20,d0
	tst.w	d0
	bne.s	.ly
	moveq	#1,d0
.ly:	move.w	d0,TB_LY(a5)
	clr.w	TB_SEL(a5)
	cmp.l	#1,d7			; IDS_SELECTED
	beq.s	.sel
	cmp.l	#6,d7			; IDS_INACTIVESELECTED
	bne.s	.ns
.sel:	move.w	#1,TB_SEL(a5)
.ns:	move.w	10(a4),d0		; FILLPEN while active
	cmp.l	#5,d7			; IDS_INACTIVENORMAL
	beq.s	.ia
	cmp.l	#6,d7
	bne.s	.ac
.ia:	move.w	14(a4),d0		; BACKGROUNDPEN
.ac:	move.w	d0,TB_BG(a5)
	move.w	6(a4),d1		; SHINEPEN
	move.w	8(a4),d2		; SHADOWPEN
	move.w	d1,TB_HI(a5)
	move.w	d2,TB_LO(a5)
	move.w	d2,TB_INK(a5)
	move.w	d1,TB_PAP(a5)
	tst.w	TB_SEL(a5)
	beq.s	.pn
	move.w	d2,TB_HI(a5)		; pressed: sunk
	move.w	d1,TB_LO(a5)
	move.w	d1,TB_INK(a5)
	move.w	d0,TB_PAP(a5)
.pn:	move.w	TB_BG(a5),d0		; the face
	move.w	TB_X0(a5),d1
	move.w	TB_Y0(a5),d2
	move.w	TB_X1(a5),d3
	move.w	TB_Y1(a5),d4
	bsr	bm_tbrect
	move.w	TB_HI(a5),d0		; top
	move.w	TB_Y0(a5),d4
	add.w	TB_LY(a5),d4
	subq.w	#1,d4
	bsr	bm_tbrect
	move.w	TB_X0(a5),d3		; left
	add.w	TB_LX(a5),d3
	subq.w	#1,d3
	move.w	TB_Y1(a5),d4
	bsr	bm_tbrect
	move.w	TB_LO(a5),d0		; bottom
	move.w	TB_Y1(a5),d2
	sub.w	TB_LY(a5),d2
	addq.w	#1,d2
	move.w	TB_X1(a5),d3
	bsr	bm_tbrect
	move.w	TB_X1(a5),d1		; right
	sub.w	TB_LX(a5),d1
	addq.w	#1,d1
	move.w	TB_Y0(a5),d2
	bsr	bm_tbrect
	move.w	TB_W(a5),d0
	lsr.w	#1,d0
	add.w	TB_X0(a5),d0
	move.w	d0,TB_CX(a5)
	move.w	TB_H(a5),d0
	lsr.w	#1,d0
	add.w	TB_Y0(a5),d0
	move.w	d0,TB_CY(a5)
	moveq	#0,d6			; close or depth: the close gadget's image is a slot's first
	lea	bm_tbslot,a0
	moveq	#BM_TBSLOTS-1,d1
.wh:	cmp.l	12(a0),a2
	beq.s	.close
	lea	20(a0),a0
	dbf	d1,.wh
; depth: a window behind (outline) and one in front (filled), each w*2/5 x h*2/5, offset w/8, h/8
	move.w	TB_W(a5),d6
	add.w	d6,d6
	ext.l	d6
	divu	#5,d6			; d6 = bw
	move.w	TB_H(a5),d7
	add.w	d7,d7
	ext.l	d7
	divu	#5,d7			; d7 = bh
	move.w	TB_CX(a5),d1		; ax = cx - bw/2 - ox/2 - lx
	move.w	d6,d0
	lsr.w	#1,d0
	sub.w	d0,d1
	move.w	TB_W(a5),d0
	lsr.w	#4,d0			; ox / 2 = w / 16
	sub.w	d0,d1
	sub.w	TB_LX(a5),d1
	move.w	TB_CY(a5),d2		; ay = cy - bh/2 - oy/2 - ly
	move.w	d7,d0
	lsr.w	#1,d0
	sub.w	d0,d2
	move.w	TB_H(a5),d0
	lsr.w	#4,d0
	sub.w	d0,d2
	sub.w	TB_LY(a5),d2
	move.w	TB_BG(a5),d5		; the back one: inside the face colour
	bsr.s	bm_tbbox
	move.w	TB_W(a5),d0		; ax += ox + lx, ay += oy + ly
	lsr.w	#3,d0
	add.w	TB_LX(a5),d0
	add.w	d0,d1
	move.w	TB_H(a5),d0
	lsr.w	#3,d0
	add.w	TB_LY(a5),d0
	add.w	d0,d2
	move.w	TB_PAP(a5),d5
	bsr.s	bm_tbbox
	bra.s	.x
; close: a square 2s across (s = h * 3/10), dark frame, light inside
.close:	move.w	TB_H(a5),d6
	mulu	#3,d6
	divu	#10,d6
	move.w	TB_CX(a5),d1
	sub.w	d6,d1
	move.w	TB_CY(a5),d2
	sub.w	d6,d2
	add.w	d6,d6			; bw = bh = 2s
	move.w	d6,d7
	move.w	TB_PAP(a5),d5
	bsr.s	bm_tbbox
.x:	unlk	a5
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; a framed box: D1/D2 = left, top, D6/D7 = width, height, D5 = the inside's pen (frame TB_INK,
; lines TB_LX / TB_LY), A5 = bm_tbdraw's frame. Keeps D1/D2/D5-D7.
bm_tbbox:
	movem.l	d1-d2,-(sp)
	move.w	TB_INK(a5),d0
	move.w	d1,d3
	add.w	d6,d3
	subq.w	#1,d3
	move.w	d2,d4
	add.w	d7,d4
	subq.w	#1,d4
	bsr.s	bm_tbrect
	move.w	d5,d0
	add.w	TB_LX(a5),d1
	add.w	TB_LY(a5),d2
	sub.w	TB_LX(a5),d3
	sub.w	TB_LY(a5),d4
	bsr.s	bm_tbrect
	movem.l	(sp)+,d1-d2
	rts

; RectFill in pen D0.w from (D1.w, D2.w) to (D3.w, D4.w), A3 = the RastPort; nothing when empty.
; Keeps every register.
bm_tbrect:
	cmp.w	d1,d3
	blt.s	.r
	cmp.w	d2,d4
	blt.s	.r
	movem.l	d0-d4/a0-a1/a6,-(sp)
	move.l	RmnGfx,a6
	move.l	a3,a1
	and.l	#$FFFF,d0
	jsr	-342(a6)		; SetAPen
	move.w	1*4+2(sp),d0		; x0 (the low words of the saved D1-D4)
	move.w	2*4+2(sp),d1		; y0
	move.w	3*4+2(sp),d2		; x1
	move.w	4*4+2(sp),d3		; y1
	ext.l	d0
	ext.l	d1
	ext.l	d2
	ext.l	d3
	move.l	a3,a1
	jsr	-306(a6)		; RectFill
	movem.l	(sp)+,d0-d4/a0-a1/a6
.r:	rts

bm_tbimgc:	dc.b	"imageclass",0
bm_tbbutc:	dc.b	"buttongclass",0
	even


	IFD	GBC_TBTEST
; test (WinUAE, RTG program): the main window's title bar gadgets used with real mouse events
; (input.device), from rmenu.s gbc_rmsync once (window open, before Juan's Control loop): a click
; in the middle of the depth gadget, then of the close gadget. After each, the messages waiting at
; the main window are listed (looked at, not taken: Juan's loop takes them afterwards, so the close
; does what it does in play). GB:AmiGB.tbtest = "@T W <x> <y> <w> <h> <bar> <gadget w>" then
; "@T D <n> <class>..." and "@T C <n> <class>..." (expected: D none; C one 00000200).
	SECTION	bigmtbtest,CODE
bm_tbtest:
	IFD	GBC_PDTEST		; test 2.7: the pull-down menus instead (pd_test, below)
	jmp	pd_test
	ENDC
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	tb_done
	bne	.x
	st	tb_done
	tst.b	bm_on
	beq	.x
	move.l	MainMenuWnd,d0
	beq	.x
	move.l	d0,a4
	bsr	tb_inopen
	beq	.x
	moveq	#50,d1
	bsr	tb_delay
	IFD	GBC_MDCLICK		; test 2.7: the Mode selector clicked (1) or Shift-clicked (2), then
	move.l	MainMenuGadgets+GD_RtgMode*4,d0	; Juan's loop takes it (rtgchoice.s gbc_mdgad)
	beq	.mc
	move.l	d0,a0
	move.w	4(a4),d0
	add.w	4(a0),d0
	move.w	8(a0),d2
	lsr.w	#1,d2
	add.w	d2,d0
	move.w	6(a4),d1
	add.w	6(a0),d1
	move.w	10(a0),d2
	lsr.w	#1,d2
	add.w	d2,d1
	bsr	tb_inmove
	IFEQ	GBC_MDCLICK-2
	move.w	#1,tb_qual		; IEQUALIFIER_LSHIFT
	ENDC
	bsr	tb_indown
	bsr	tb_inup
	clr.w	tb_qual
.mc:	bsr	tb_inclose
	bra	.x
	ENDC
	lea	tb_txt,a5		; the text so far
	lea	tb_w(pc),a0
	bsr	tb_puts
	movem.w	4(a4),d0-d3		; LeftEdge, TopEdge, Width, Height
	bsr	tb_dec
	move.w	d1,d0
	bsr	tb_dec
	move.w	d2,d0
	bsr	tb_dec
	move.w	d3,d0
	bsr	tb_dec
	moveq	#0,d0
	move.b	55(a4),d0		; BorderTop
	bsr	tb_dec
	move.w	d0,d1
	lsr.w	#2,d1
	add.w	d1,d0
	bsr	tb_dec
	move.b	#10,(a5)+
	moveq	#1,d2			; the depth gadget
	bsr	tb_click
	lea	tb_d(pc),a0
	bsr	tb_puts
	bsr	tb_peek
	moveq	#0,d2			; the close gadget
	bsr	tb_click
	lea	tb_c(pc),a0
	bsr	tb_puts
	bsr	tb_peek
	clr.b	(a5)
	bsr	tb_inclose
	move.l	HyDosBase,a6
	move.l	#tb_name,d1
	move.l	#1006,d2
	jsr	-30(a6)			; Open
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#tb_txt,d2
	move.l	a5,d3
	sub.l	d2,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	jsr	-36(a6)			; Close
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
; A4 = the window, D2 = 0 its close gadget, 1 its depth gadget: a click in its middle
tb_click:
	movem.l	d0-d4,-(sp)
	moveq	#0,d3
	move.b	55(a4),d3		; BorderTop
	move.w	d3,d4
	lsr.w	#2,d4
	add.w	d3,d4			; the gadget's width
	lsr.w	#1,d4
	move.w	4(a4),d0
	add.w	d4,d0			; close: x + w/2
	tst.w	d2
	beq.s	.c
	move.w	4(a4),d0		; depth: x + width - w/2
	add.w	8(a4),d0
	sub.w	d4,d0
.c:	move.w	6(a4),d1
	lsr.w	#1,d3
	add.w	d3,d1
	bsr	tb_inmove
	bsr	tb_indown
	bsr	tb_inup
	moveq	#25,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d4
	rts
; the messages waiting at A4's UserPort, looked at under Forbid: " <n> <class>...", newline
tb_peek:
	movem.l	d0-d3/a0-a2/a6,-(sp)
	move.l	4.w,a6
	jsr	-132(a6)		; Forbid
	move.l	$56(a4),a2		; UserPort
	lea	20(a2),a2		; mp_MsgList
	move.l	(a2),a1			; lh_Head
	moveq	#0,d3
	lea	tb_cls,a0
.c:	tst.l	(a1)			; ln_Succ: the tail node ends it
	beq.s	.e
	cmp.w	#8,d3
	bcc.s	.n
	move.l	$14(a1),(a0)+		; im_Class
.n:	addq.w	#1,d3
	move.l	(a1),a1
	bra.s	.c
.e:	jsr	-138(a6)		; Permit
	move.w	d3,d0
	bsr	tb_dec
	cmp.w	#8,d3
	bls.s	.m
	moveq	#8,d3
.m:	lea	tb_cls,a2
	bra.s	.l1
.l0:	move.b	#" ",(a5)+
	move.l	(a2)+,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	move.b	tb_dg(pc,d2.w),(a5)+
	dbf	d1,.h
.l1:	dbf	d3,.l0
	move.b	#10,(a5)+
	movem.l	(sp)+,d0-d3/a0-a2/a6
	rts
tb_dg:	dc.b	"0123456789ABCDEF"
; " <D0.w decimal>" at A5. Keeps every register but A5.
tb_dec:
	movem.l	d0-d2/a0,-(sp)
	move.b	#" ",(a5)+
	and.l	#$FFFF,d0
	lea	tb_num+6,a0
	clr.b	(a0)
.d:	divu	#10,d0
	swap	d0
	add.b	#"0",d0
	move.b	d0,-(a0)
	clr.w	d0
	swap	d0
	tst.w	d0
	bne.s	.d
.p:	move.b	(a0)+,(a5)+
	bne.s	.p
	subq.l	#1,a5
	movem.l	(sp)+,d0-d2/a0
	rts
; the string at A0 at A5
tb_puts:
	move.b	(a0)+,(a5)+
	bne.s	tb_puts
	subq.l	#1,a5
	rts
; input.device for the test's mouse events -> NE: open (as scanlines.s BM_STYTEST)
tb_inopen:
	movem.l	d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	jsr	-666(a6)		; CreateMsgPort
	move.l	d0,tb_inport
	beq.s	.x
	move.l	d0,a0
	moveq	#48,d0
	jsr	-654(a6)		; CreateIORequest
	move.l	d0,tb_inreq
	beq.s	.x
	lea	tb_inname(pc),a0
	moveq	#0,d0
	move.l	tb_inreq,a1
	moveq	#0,d1
	jsr	-444(a6)		; OpenDevice
	tst.l	d0
	seq	d0
	ext.w	d0
	ext.l	d0
.x:	movem.l	(sp)+,d1/a0-a1/a6
	tst.l	d0
	rts
tb_inclose:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	move.l	tb_inreq,a1
	jsr	-450(a6)		; CloseDevice
	move.l	tb_inreq,a0
	jsr	-660(a6)		; DeleteIORequest
	move.l	tb_inport,a0
	jsr	-672(a6)		; DeleteMsgPort
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
; the pointer to D0/D1 on the menu's screen (IECLASS_NEWPOINTERPOS, IESUBCLASS_PIXEL)
tb_inmove:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	Scr,tb_inpix
	move.w	d0,tb_inpix+4
	move.w	d1,tb_inpix+6
	move.l	#$13010000,d0		; class, subclass, code 0
	moveq	#0,d1			; qualifier
	move.l	#tb_inpix,d2
	bsr.s	tb_inev
	moveq	#2,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d2/a0-a1
	rts
tb_indown:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$02000068,d0		; IECLASS_RAWMOUSE, IECODE_LBUTTON
	move.l	#$C000,d1		; IEQUALIFIER_RELATIVEMOUSE | LEFTBUTTON
	bra.s	tb_inbut
tb_inup:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$020000E8,d0		; the button up
	move.l	#$8000,d1
tb_inbut:
	or.w	tb_qual,d1		; (Shift for a test)
	moveq	#0,d2
	bsr.s	tb_inev
	moveq	#5,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d2/a0-a1
	rts
; D0 = class.b subclass.b code.w, D1.w = qualifier, D2 = ie_EventAddress -> written
tb_inev:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	lea	tb_inevt,a0
	clr.l	(a0)			; ie_NextEvent
	move.l	d0,4(a0)
	move.w	d1,8(a0)
	move.l	d2,10(a0)
	clr.l	14(a0)
	clr.l	18(a0)
	move.l	tb_inreq,a1
	move.w	#11,28(a1)		; IND_WRITEEVENT
	move.l	#22,36(a1)
	move.l	a0,40(a1)
	move.l	4.w,a6
	jsr	-456(a6)		; DoIO
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
	IFD	GBC_PDTEST
; test 2.7 (GBC_TBTEST with GBC_PDTEST=n, RTG): the pull-down menus with input.device events, so
; host grabs show them. 1: Options held open; 2: Display held open; 3: Display with the pointer
; on RTG mode (its sub-menu); 4: Amiga-B (Black Border), Amiga-R (Ask for Reset), Amiga-P (Save
; Prefs), then Display > Scanlines picked with the mouse; 5: a click on the big menu's Scanlines
; selector. 4 and 5: at the next gbc_rmsync with no messages waiting (after Juan's loop has run
; the picks), Display is held open to show the ticks.
pd_test:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	bm_on
	beq	.x
	move.l	MainMenuWnd,d0
	beq	.x
	move.l	d0,a4
	move.b	pd_ph,d7
	bne	.ph1
	addq.b	#1,pd_ph
	bsr	tb_inopen
	beq	.x
	moveq	#50,d1
	bsr	tb_delay
	IFEQ	GBC_PDTEST-1
	moveq	#2,d0
	bsr	pd_open
	ENDC
	IFEQ	GBC_PDTEST-2
	moveq	#3,d0
	bsr	pd_open
	ENDC
	IFEQ	GBC_PDTEST-3
	moveq	#3,d0
	bsr	pd_open
	moveq	#11,d0
	bsr	pd_toitem
	ENDC
	IFEQ	GBC_PDTEST-4
	moveq	#$35,d0			; B
	bsr	pd_key
	moveq	#$13,d0			; R
	bsr	pd_key
	moveq	#$19,d0			; P
	bsr	pd_key
	moveq	#3,d0
	bsr	pd_open
	moveq	#8,d0			; Scanlines
	bsr	pd_toitem
	bsr	pd_rup
	ENDC
	IFEQ	GBC_PDTEST-5
	move.l	MainMenuGadgets+GD_Scan*4,d0
	beq.s	.c5
	move.l	d0,a0
	move.w	4(a4),d0
	add.w	4(a0),d0
	move.w	8(a0),d2
	lsr.w	#1,d2
	add.w	d2,d0
	move.w	6(a4),d1
	add.w	6(a0),d1
	move.w	10(a0),d2
	lsr.w	#1,d2
	add.w	d2,d1
	bsr	tb_inmove
	bsr	tb_indown
	bsr	tb_inup
.c5:
	ENDC
	bsr	tb_inclose
	bra.s	.x
.ph1:	cmp.b	#1,d7			; 4, 5: once, when Juan's loop has taken every message
	bne	.x
	IFGE	GBC_PDTEST-4
	move.l	86(a4),a0		; wd_UserPort
	lea	20(a0),a1		; mp_MsgList
	cmp.l	8(a1),a1		; lh_TailPred: empty?
	bne.s	.x
	addq.b	#1,pd_ph
	bsr	tb_inopen
	beq.s	.x
	moveq	#25,d1
	bsr	tb_delay
	moveq	#3,d0
	bsr	pd_open
	bsr	tb_inclose
	ENDC
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
; D0 = a menu's number: the pointer to its title, the right button down (held) -> A3 = the Menu
pd_open:
	movem.l	d0-d2,-(sp)
	move.l	MainMenuMenus,a3
.n:	subq.w	#1,d0
	bmi.s	.f
	move.l	(a3),a3
	bra.s	.n
.f:	move.w	4(a3),d0		; mu_LeftEdge + mu_Width / 2
	move.w	8(a3),d1
	lsr.w	#1,d1
	add.w	d1,d0
	move.l	Scr,a0
	moveq	#0,d1
	move.b	30(a0),d1		; sc_BarHeight / 2
	lsr.w	#1,d1
	bsr	tb_inmove
	move.l	#$02000069,d0		; IECODE_RBUTTON
	move.l	#$A000,d1		; RELATIVEMOUSE | RBUTTON
	moveq	#0,d2
	bsr	tb_inev
	moveq	#25,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d2
	rts
; A3 = the open menu, D0 = an item: the pointer to its middle (the button still down)
pd_toitem:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	18(a3),a1		; mu_FirstItem
.n:	subq.w	#1,d0
	bmi.s	.f
	move.l	(a1),a1
	bra.s	.n
.f:	move.w	4(a3),d0
	add.w	4(a1),d0		; mi_LeftEdge + mi_Width / 2
	move.w	8(a1),d1
	lsr.w	#1,d1
	add.w	d1,d0
	move.l	Scr,a0
	moveq	#0,d1
	move.b	30(a0),d1		; below the bar: mi_TopEdge + mi_Height / 2
	addq.w	#1,d1
	add.w	6(a1),d1
	move.w	10(a1),d2
	lsr.w	#1,d2
	add.w	d2,d1
	move.l	Scr,tb_inpix
	move.w	d0,tb_inpix+4
	move.w	d1,tb_inpix+6
	move.l	#$13010000,d0		; IECLASS_NEWPOINTERPOS, IESUBCLASS_PIXEL
	move.l	#$2000,d1		; RBUTTON
	move.l	#tb_inpix,d2
	bsr	tb_inev
	moveq	#25,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d2/a0-a1
	rts
; the right button up where the pointer is (a pick)
pd_rup:
	movem.l	d0-d2,-(sp)
	move.l	#$020000E9,d0
	move.l	#$8000,d1
	moveq	#0,d2
	bsr	tb_inev
	moveq	#25,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d2
	rts
; D0 = a raw key: Right Amiga + it, down and up
pd_key:
	movem.l	d0-d3,-(sp)
	move.l	d0,d3
	and.l	#$7f,d0
	or.l	#$01000000,d0		; IECLASS_RAWKEY
	move.l	#$0080,d1		; IEQUALIFIER_RCOMMAND
	moveq	#0,d2
	bsr	tb_inev
	moveq	#5,d1
	bsr	tb_delay
	move.l	d3,d0
	or.l	#$01000080,d0		; up
	move.l	#$0080,d1
	moveq	#0,d2
	bsr	tb_inev
	moveq	#25,d1
	bsr	tb_delay
	movem.l	(sp)+,d0-d3
	rts
	ENDC
; D1 = ticks
tb_delay:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	HyDosBase,a6
	jsr	-198(a6)		; Delay
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
tb_inname:	dc.b	"input.device",0
tb_w:		dc.b	"@T W",0
tb_d:		dc.b	"@T D",0
tb_c:		dc.b	"@T C",0
	even
	SECTION	bigmtbtestd,DATA
tb_name:	dc.b	"GB:AmiGB.tbtest",0
tb_done:	dc.b	0
	IFD	GBC_PDTEST
pd_ph:		dc.b	0		; pd_test's step
	ENDC
	even
tb_qual:	dc.w	0		; more qualifier bits for the button events
tb_inport:	dc.l	0
tb_inreq:	dc.l	0
tb_inpix:	dc.l	0,0		; IEPointerPixel: screen, x, y
tb_cls:		ds.l	8
tb_inevt:	ds.b	22		; an InputEvent
tb_num:		ds.b	8
tb_txt:		ds.b	256
	even
	ENDC

	SECTION	bigmtbdata,DATA
	cnop	0,4
bm_tbwtab:	dc.l	MainMenuWnd,MainMenuWindowTags	; Juan's windows: his pointer, his tag list
	dc.l	ImpErrorWnd,ImpErrorWindowTags
	dc.l	HelpPageWnd,HelpPageWindowTags
	dc.l	AboutWnd,AboutWindowTags
	dc.l	MC68020Wnd,MC68020WindowTags
	dc.l	OverwriteWnd,OverwriteWindowTags
	dc.l	QuitWnd,QuitWindowTags
	dc.l	DebugWnd,DebugWindowTags
	dc.l	CheatWnd,CheatWindowTags
	dc.l	EditJoyWnd,EditJoyWindowTags
	dc.l	EditSoundWnd,EditSoundWindowTags
	dc.l	RequestWnd,RequestWindowTags
	dc.l	ClearWnd,ClearWindowTags
	dc.l	AskSaveBattWnd,AskSaveBattWindowTags
	dc.l	PrefsWnd,PrefsWindowTags
	dc.l	0
bm_tbitags:	dc.l	$80020003,0		; IA_Width
	dc.l	$80020004,0		; IA_Height
	dc.l	0
bm_tbgtags:	dc.l	$80030001,0		; GA_Left (close) or GA_RelRight (depth)
	dc.l	$80030003,0		; GA_Top
	dc.l	$80030005,0		; GA_Width
	dc.l	$80030007,0		; GA_Height
	dc.l	$8003000A,0		; GA_Image
	dc.l	$8003001A,1		; GA_TopBorder
	dc.l	$80030016,1		; GA_RelVerify
	dc.l	$8003001E,0		; GA_SysGType
	dc.l	0
bm_tbcls:	dc.l	0		; the image class (MakeClass, private)
bm_tbslot:	dcb.l	BM_TBSLOTS*5,0	; window, close gadget, depth gadget, close image, depth image
bm_tbflg:	dcb.b	BM_TBWINS,0	; per window: the WA_Flags close/depth bits it had
bm_tbidone:	dc.b	0		; bm_tbinit has run
	even

	SECTION	bigmtbbss,BSS
bm_tbtit:	ds.b	BM_TBWINS*BM_TBTITMAX	; the titles with their spaces
