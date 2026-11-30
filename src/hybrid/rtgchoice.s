; AmiGameBoy hybrid: the RTG screen mode for play (GBC_RTGMODE, 2.7; 30 Nov 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; As AmiPCEngine 2.1, Arnold (573c820) and AmiMasterGear 2.1 (AMG_RTGMODE, c1dccab, the asm model
; ported here), with rtg-framework's asm kit rtgmode.s / rtgmode_data.s (MIT, copied unchanged).
; A mode the emulator picks may be one the monitor can't show, so the user can choose it.
;
; The choice is the GAME screen's mode; the menu (big or classic) keeps its own automatic size.
;   - RTGMODE=AUTO | <w>x<h> | $<ModeID> (also 0x...) on the Shell line or as a ToolType of the
;     icon (lupa.s, the launch contract): the word; wins at start.
;   - "RtgMode = Auto | $<ModeID> | <w>x<h>" in PROGDIR:AmiGameBoy.config: the saved choice,
;     written by the menu (Auto = 0 = automatic).
;   - Order at start (RmResolve): the word, then the saved mode if it is still usable here
;     (another monitor file or board can remove it: passed over quietly, the config keeps it),
;     then automatic (gbc_rtg_open's own search: 960x540, 640x480, then by size).
;   - Usable (RmOK): a Picasso96 mode in one of the 16-bit formats gbc_rtg draws (gbc_mdfmts, the
;     formats of gbc_rfmts) and at least 160x144 (the Game Boy picture at 1x). The picture goes
;     at the largest whole-number scale that fits (at most 4; with a Super Game Boy border the
;     scale at which the border fits), in the middle.
;   - The big menu: a "Mode" selector in Screen Options showing "Automatic" or "RTG 800x600"; a
;     click goes to "Pick mode..." (the ASL screen mode requester, only usable modes), a
;     Shift-click (backwards) to "Automatic"; then it shows the mode again. The pull-down menu
;     (big and classic): Options > "RTG mode: <mode>" > Pick mode... / Automatic. Either one
;     writes the config line at once (rmenu.s gbc_rmsave); the next Power On uses it.
;   - A chosen mode whose screen does not open at Power On: the automatic one is used for the rest
;     of the run (the config keeps the choice), and the menu's screen title says so when the game
;     is left.
; Hooks, all behind GBC_RTGMODE: lupa.s (the Shell word, the ToolType, gbc_mdinit in LupaPrep),
; padcfg.s (gbc_mdcfg on the config text), gbc_rtg.s gbc_rtg_open (gbc_mdplay, gbc_mdfail),
; menu.s HyMenuLeave (gbc_mdtell), rmenu.s (the config line), GadToolsBox (the selector, the
; menu items), AmiGameBoy_Menu.asm (their handlers), bigmenu.s (the row in bm_layout).
; GBC_MDTEST (test): GB:AmiGB.mdtest after each game screen open; GBC_MDFAILTEST: the chosen
; mode's screen "does not open" once (the fallback path).

	IFND	GBC_RTG
	FAIL	"GBC_RTGMODE needs GBC_RTG"
	ENDC
	IFND	HY_LUPA
	FAIL	"GBC_RTGMODE needs HY_LUPA (the RTGMODE= word)"
	ENDC
	IFND	GBC_RMENU
	FAIL	"GBC_RTGMODE needs GBC_RMENU (the config writer, the Options menu)"
	ENDC

GBCM_WORDMAX	= 32

	SECTION	gbcmdcode,CODE
	INCLUDE	"rtgmode.s"

; ---- A0 = the word's value (lupa.s: Shell or ToolType) -> gbc_mdword (up to a blank or the end,
; at most GBCM_WORDMAX-1). Keeps every register.
gbc_mdcopy:
	movem.l	d0-d1/a0-a1,-(sp)
	lea	gbc_mdword,a1
	moveq	#GBCM_WORDMAX-2,d1
.v:	move.b	(a0)+,d0
	cmp.b	#" ",d0
	bls.s	.e
	cmp.b	#'"',d0
	beq.s	.e
	move.b	d0,(a1)+
	dbf	d1,.v
.e:	clr.b	(a1)
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ---- padcfg.s, the config text: A0 = its start, A1 = its end. The last "RtgMode = ..." line ->
; gbc_mdsvt/sv1/sv2 (RmParse's answer; resolved in gbc_mdinit). Keeps every register.
gbc_mdcfg:
	movem.l	d0-d3/a0-a3,-(sp)
.line:	cmp.l	a1,a0
	bcc.w	.x
	move.b	(a0),d0			; over blanks
	cmp.b	#" ",d0
	beq.s	.b
	cmp.b	#9,d0
	bne.s	.k
.b:	addq.l	#1,a0
	bra.s	.line
.k:	lea	gbc_mdkeyw(pc),a2	; the key, any case
.k1:	move.b	(a2)+,d1
	beq.s	.e
	cmp.l	a1,a0
	bcc.w	.x
	move.b	(a0)+,d0
	eor.b	d1,d0
	and.b	#$df,d0
	bne.s	.skip
	bra.s	.k1
.e:	cmp.l	a1,a0			; then blanks and "="
	bcc.s	.x
	move.b	(a0)+,d0
	cmp.b	#" ",d0
	beq.s	.e
	cmp.b	#9,d0
	beq.s	.e
	cmp.b	#"=",d0
	bne.s	.skip
.v0:	cmp.l	a1,a0			; blanks, then the value into gbc_mdtmp
	bcc.s	.x
	move.b	(a0),d0
	cmp.b	#" ",d0
	beq.s	.v1
	cmp.b	#9,d0
	bne.s	.v2
.v1:	addq.l	#1,a0
	bra.s	.v0
.v2:	lea	gbc_mdtmp,a3
	moveq	#GBCM_WORDMAX-2,d3
.v3:	cmp.l	a1,a0
	bcc.s	.v4
	move.b	(a0),d0
	cmp.b	#" ",d0
	bls.s	.v4
	move.b	d0,(a3)+
	addq.l	#1,a0
	dbf	d3,.v3
.v4:	clr.b	(a3)
	move.l	a0,-(sp)
	lea	gbc_mdtmp,a0
	moveq	#0,d1
	moveq	#0,d2
	bsr	RmParse
	move.l	d0,gbc_mdsvt
	move.l	d1,gbc_mdsv1
	move.l	d2,gbc_mdsv2
	move.l	(sp)+,a0
.skip:	cmp.l	a1,a0			; to the next line
	bcc.s	.x
	cmp.b	#10,(a0)+
	bne.s	.skip
	bra.w	.line
.x:	movem.l	(sp)+,d0-d3/a0-a3
	rts

; ---- LupaPrep (after the ToolTypes; the main window is open), once: the saved mode and the word
; -> gbc_mdcur (RmResolve), the labels, the selector. OS alive. Keeps every register.
gbc_mdinit:
	tst.b	gbc_mdidone
	bne.w	.r
	st	gbc_mdidone
	movem.l	d0-d7/a0-a6,-(sp)
	clr.l	gbc_mdcur
	bsr	gbc_mdlibs
	beq.s	.lab
	moveq	#0,d3			; the saved mode
	move.l	gbc_mdsvt,d0
	cmp.l	#RM_ID,d0
	bne.s	.s1
	move.l	gbc_mdsv1,d3
.s1:	cmp.l	#RM_SIZE,d0
	bne.s	.s2
	move.l	gbc_mdsv1,d1
	move.l	gbc_mdsv2,d2
	bsr	RmFindWH
	move.l	d0,d3
.s2:	move.l	d3,gbc_mdsaved
	moveq	#RM_BAD,d0		; the word
	lea	gbc_mdword,a0
	tst.b	(a0)
	beq.s	.res
	bsr	RmParse
.res:	bsr	RmResolve		; D3 = the saved mode
	move.l	d0,gbc_mdcur
	move.b	d1,gbc_mdfrom
	bsr	gbc_mdlabel
	bsr	gbc_mdlibsoff
	bra.s	.sh
.lab:	bsr	gbc_mdlabel		; no Picasso96: Automatic
.sh:	bsr	gbc_mdshow
	movem.l	(sp)+,d0-d7/a0-a6
.r:	rts

; ---- gbc_rtg_open, its own search done (its libraries open): D5 = the automatic ModeID (-1:
; none) -> D5 = the play ModeID: the chosen one when there is one, it is usable and it has not
; failed this run (gbc_mdused set); gbc_rtg_open then reads its size and depth itself. Keeps the
; other registers.
gbc_mdplay:
	movem.l	d0-d1/a0-a1,-(sp)
	sf	gbc_mdused
	move.l	gbc_mdcur,d0
	beq.s	.x
	tst.b	gbc_mdfailf
	bne.s	.x
	move.l	gbc_rgfx,RmGfx
	move.l	gbc_rp96,RmP96
	bsr	gbc_mdkit
	bsr	RmOK
	clr.l	RmGfx			; (not ours to close)
	clr.l	RmP96
	tst.l	d1
	bne.s	.x
	move.l	d0,d5
	st	gbc_mdused
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ---- gbc_rtg_open: the screen did not open -> EQ: it was the automatic mode (give up as
; before); NE: the chosen one, so try the automatic one (gbc_mdfailf set, the message made).
; Keeps every register.
gbc_mdfail:
	tst.b	gbc_mdused
	beq.s	.r
	movem.l	d0-d1/a0-a1,-(sp)
	sf	gbc_mdused
	st	gbc_mdfailf
	sf	gbc_mdtold
	move.l	gbc_rp96,RmP96		; (RmLabel reads the mode's size)
	lea	gbc_mdmsg,a0		; "RTG 800x600 did not open: Automatic used."
	move.l	gbc_mdcur,d0
	bsr	RmLabel
	clr.l	RmP96
.e:	tst.b	(a0)+
	bne.s	.e
	subq.l	#1,a0
	lea	gbc_mdfailtx(pc),a1
.c:	move.b	(a1)+,(a0)+
	bne.s	.c
	movem.l	(sp)+,d0-d1/a0-a1
	tst.b	gbc_mdfailf		; NE
.r:	rts

; ---- HyMenuLeave (OS alive, the game screen closed, back in the menu): the main window's screen
; title says once that the chosen mode did not open. Keeps every register.
gbc_mdtell:
	tst.b	gbc_mdfailf
	beq.s	.r
	tst.b	gbc_mdtold
	bne.s	.r
	movem.l	d0-d1/a0-a2/a6,-(sp)
	move.l	MainMenuWnd,d0
	beq.s	.x
	st	gbc_mdtold
	move.l	d0,a0
	move.l	#-1,a1			; the window title as it is
	lea	gbc_mdmsg,a2
	move.l	_IntuitionBase,a6
	jsr	-276(a6)		; SetWindowTitles
.x:	movem.l	(sp)+,d0-d1/a0-a2/a6
.r:	rts

; ---- the big menu's Mode selector (Juan's Control, GADGETUP): D2.w = the entry now shown:
; 1 "Pick mode..." (a click), 2 "Automatic" (a Shift-click), 0 the mode. Then it shows the mode
; (entry 0, its new name) again. Keeps every register.
gbc_mdgad:
	movem.l	d0-d2/a0-a3/a6,-(sp)
	cmp.w	#1,d2
	bne.s	.a
	bsr.s	gbc_mdpick
	bra.s	.x
.a:	cmp.w	#2,d2
	bne.s	.s
	bsr	gbc_mdauto
	bra.s	.x
.s:	bsr	gbc_mdshow
.x:	movem.l	(sp)+,d0-d2/a0-a3/a6
	rts

; ---- Options > RTG mode > Pick mode... (and the selector): the ASL screen mode requester over
; the menu window, only the modes AmiGameBoy can use; a pick is the new choice, written to the
; config at once. Keeps every register.
gbc_mdpick:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	gbc_mdlibs
	beq.s	.x
	move.l	4.w,a6
	lea	gbc_mdasln(pc),a1
	moveq	#38,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,RmAsl
	beq.s	.off
	move.l	MainMenuWnd,a0
	lea	gbc_mdreqt(pc),a1
	move.l	gbc_mdcur,d0
	bsr	RmPick
	tst.l	d0
	beq.s	.cl			; cancelled
	move.l	d0,gbc_mdcur
	sf	gbc_mdfailf
	bsr	gbc_mdlabel
	bsr	gbc_mdsave
.cl:	move.l	RmAsl,a1
	clr.l	RmAsl
	move.l	4.w,a6
	jsr	-414(a6)		; CloseLibrary
.off:	bsr	gbc_mdlibsoff
.x:	bsr	gbc_mdshow
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- Options > RTG mode > Automatic (and the selector's Shift-click). Keeps every register.
gbc_mdauto:
	movem.l	d0-d7/a0-a6,-(sp)
	clr.l	gbc_mdcur
	sf	gbc_mdfailf
	bsr	gbc_mdlabel
	bsr	gbc_mdsave
	bsr	gbc_mdshow
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; the Mode selector at its first entry with the mode's name (big menu only): set with no window
; (GadTools draws nothing), then drawn, as bigmenu.s bm_lsync (GT_SetGadgetAttrs with the open
; window hung Intuition in WinUAE, 25 Nov). Keeps every register.
gbc_mdshow:
	movem.l	d0-d1/a0-a3/a6,-(sp)
	IFD	GBC_BIGLAYOUT
	move.l	MainMenuGadgets+GD_RtgMode*4,d0
	beq.s	.x
	tst.l	MainMenuWnd
	beq.s	.x
	move.l	d0,a0
	sub.l	a1,a1
	sub.l	a2,a2
	lea	gbc_mdcytags,a3
	move.l	_GadToolsBase,a6
	jsr	-42(a6)			; GT_SetGadgetAttrsA
	move.l	MainMenuGadgets+GD_RtgMode*4,a0
	move.l	MainMenuWnd,a1
	sub.l	a2,a2
	moveq	#1,d0
	move.l	_IntuitionBase,a6
	jsr	-432(a6)		; RefreshGList
	ENDC
.x:	movem.l	(sp)+,d0-d1/a0-a3/a6
	rts

; "RtgMode = Auto" or "RtgMode = $<ModeID>" into the config (rmenu.s gbc_rmsave, code 24). Keeps
; every register.
gbc_mdsave:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	gbc_mdval,a0
	move.b	#" ",(a0)+		; (the writer wants a blank first)
	move.l	gbc_mdcur,d0
	bne.s	.id
	lea	gbc_mdautow(pc),a1
.cw:	move.b	(a1)+,(a0)+
	bne.s	.cw
	bra.s	.w
.id:	move.b	#"$",(a0)+
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	move.b	gbc_mdhex(pc,d2.w),(a0)+
	dbf	d1,.h
	clr.b	(a0)
.w:	lea	gbc_mdkeyw(pc),a3
	moveq	#24,d7
	jsr	gbc_rmsave
	movem.l	(sp)+,d0-d7/a0-a6
	rts
gbc_mdhex:	dc.b	"0123456789ABCDEF"

; gbc_mdcur -> the selector's first entry ("RTG 800x600" / "Automatic") and the pull-down item
; ("RTG mode: RTG 800x600", padded to its widest so the menu is laid out wide enough). RmLabel
; needs the libraries for a mode (not for Automatic). Keeps every register.
gbc_mdlabel:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	gbc_mdcur,d0
	lea	gbc_mdlab,a0
	bsr	RmLabel
	lea	gbc_mditem+10,a1	; after "RTG mode: "
	moveq	#13-1,d1
.c:	move.b	(a0)+,d0
	beq.s	.p
	move.b	d0,(a1)+
	dbf	d1,.c
	bra.s	.x
.p:	move.b	#" ",(a1)+
	dbf	d1,.p
.x:	clr.b	(a1)
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; the kit's limits and formats. Keeps every register.
gbc_mdkit:
	move.l	#gbc_mdfmts,RmFmts
	move.w	#1,RmFmtSz
	move.w	#160,RmMinW		; the Game Boy picture at 1x
	move.w	#144,RmMinH
	rts

; graphics.library 39 and Picasso96API.library 2 into RmGfx / RmP96 (the kit's), the kit's limits
; -> NE: both open. Keeps every register (not CCR).
gbc_mdlibs:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	clr.l	RmGfx
	clr.l	RmP96
	bsr.s	gbc_mdkit
	move.l	4.w,a6
	lea	gbc_mdgfxn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,RmGfx
	beq.s	.no
	lea	gbc_mdp96n(pc),a1
	moveq	#2,d0
	jsr	-552(a6)
	move.l	d0,RmP96
	beq.s	.no
	movem.l	(sp)+,d0-d1/a0-a1/a6
	moveq	#1,d0			; (D0 not kept: NE)
	rts
.no:	bsr.s	gbc_mdlibsoff
	movem.l	(sp)+,d0-d1/a0-a1/a6
	cmp.b	d0,d0			; EQ
	rts
gbc_mdlibsoff:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	move.l	RmP96,d0
	beq.s	.g
	clr.l	RmP96
	move.l	d0,a1
	jsr	-414(a6)		; CloseLibrary
.g:	move.l	RmGfx,d0
	beq.s	.x
	clr.l	RmGfx
	move.l	d0,a1
	jsr	-414(a6)
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFD	GBC_MDTEST
; test: gbc_rtg_open with the screen open: GB:AmiGB.mdtest = "@M <ModeID> <width> <height>
; U<chosen used> F<failed> C<choice> S<saved> W<word> from<0 auto|1 word|2 saved>". Keeps every
; register.
gbc_mdrep:
	movem.l	d0-d4/a0-a1/a6,-(sp)
	lea	gbc_mdrbuf,a0
	move.b	#"@",(a0)+
	move.b	#"M",(a0)+
	move.l	gbc_rmode,d0
	bsr	.hex
	moveq	#0,d0
	move.b	#" ",(a0)+
	move.w	gbc_rw,d0
	bsr	RmDec
	move.b	#" ",(a0)+
	move.w	gbc_rh,d0
	bsr	RmDec
	move.b	#" ",(a0)+
	move.b	#"U",(a0)+
	move.b	gbc_mdused,d0
	and.b	#1,d0
	add.b	#"0",d0
	move.b	d0,(a0)+
	move.b	#" ",(a0)+
	move.b	#"F",(a0)+
	move.b	gbc_mdfailf,d0
	and.b	#1,d0
	add.b	#"0",d0
	move.b	d0,(a0)+
	move.b	#" ",(a0)+
	move.b	#"C",(a0)+
	move.l	gbc_mdcur,d0
	bsr	.hex
	move.b	#" ",(a0)+
	move.b	#"S",(a0)+
	move.l	gbc_mdsaved,d0
	bsr	.hex
	move.b	#" ",(a0)+
	move.b	#"W",(a0)+
	lea	gbc_mdword,a1
.w:	move.b	(a1)+,(a0)+
	bne.s	.w
	move.b	#" ",-1(a0)
	move.b	gbc_mdfrom,d0
	add.b	#"0",d0
	move.b	d0,(a0)+
	move.b	#10,(a0)+
	move.l	a0,d4
	sub.l	#gbc_mdrbuf,d4
	move.l	HyDosBase,a6
	move.l	#gbc_mdrname,d1
	move.l	#1006,d2
	jsr	-30(a6)			; Open
	move.l	d0,d3
	beq.s	.x
	move.l	d3,d1
	move.l	#gbc_mdrbuf,d2
	move.l	d4,d3
	move.l	d1,-(sp)
	jsr	-48(a6)			; Write
	move.l	(sp)+,d1
	jsr	-36(a6)			; Close
.x:	movem.l	(sp)+,d0-d4/a0-a1/a6
	rts
.hex:	lea	gbc_mdhex(pc),a1
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	move.b	(a1,d2.w),(a0)+
	dbf	d1,.h
	rts
gbc_mdrname:	dc.b	"GB:AmiGB.mdtest",0
	even
	ENDC

gbc_mdkeyw:	dc.b	"RtgMode",0	; the config's word (any case when read)
gbc_mdttn:	dc.b	"RTGMODE",0	; the ToolType
gbc_mdautow:	dc.b	"Auto",0
gbc_mdasln:	dc.b	"asl.library",0
gbc_mdgfxn:	dc.b	"graphics.library",0
gbc_mdp96n:	dc.b	"Picasso96API.library",0
gbc_mdreqt:	dc.b	"RTG screen mode for play",0
gbc_mdfailtx:	dc.b	" did not open: Automatic used.",0
	even

	SECTION	gbcmddata,DATA
	INCLUDE	"rtgmode_data.s"
gbc_mdcur:	dc.l	0		; the choice: 0 = automatic
gbc_mdsaved:	dc.l	0		; the config's (for the record)
gbc_mdauto0:	dc.l	-1		; gbc_rtg_open's own (automatic) mode, -1: none
gbc_mdsvt:	dc.l	0		; the config's line: RmParse's answer (RM_BAD: none)
gbc_mdsv1:	dc.l	0
gbc_mdsv2:	dc.l	0
gbc_mdlabs:	dc.l	gbc_mdlab,gbc_mdpicktx,gbc_mdautotx,0
gbc_mdcytags:	dc.l	$8008000E,gbc_mdlabs	; GTCY_Labels (the first entry's name may have changed)
		dc.l	$8008000F,0		; GTCY_Active
		dc.l	0
gbc_mdfmts:	dc.b	10,4,11,5,12,13,0	; gbc_rfmts' formats (RmOK: one byte each, 0 ends)
gbc_mdidone:	dc.b	0		; gbc_mdinit has run
gbc_mdused:	dc.b	0		; this Power On opens the chosen mode
gbc_mdfailf:	dc.b	0		; the chosen mode did not open: automatic for the rest of the run
gbc_mdtold:	dc.b	0
gbc_mdfrom:	dc.b	0		; RmResolve: 0 automatic, 1 the word, 2 the config
	IFD	GBC_MDFAILTEST
gbc_mdfaked:	dc.b	0		; (test) the one "failed" open done
	ENDC
gbc_mdgtext:	dc.b	"Mode:",0	; the selector's label
gbc_mdpicktx:	dc.b	"Pick mode...",0
gbc_mdautotx:	dc.b	"Automatic",0
gbc_mditem:	dc.b	"RTG mode: RTG 1920x1080",0	; the pull-down item (gbc_mdlabel)
	IFD	GBC_DISPMENU
		dc.b	0,0,0,0		; DM_WIDE blanks while the menu is laid out (dispmenu.s)
	ENDC
gbc_mdlab:	dc.b	"Automatic",0,0,0,0,0,0,0	; 16 bytes
gbc_mdcmt:	dc.b	"; RtgMode: the RTG screen mode for play: Auto (AmiGameBoy picks), or the mode",10
	IFD	GBC_DISPMENU		; 2.7 Menu Trim: no Mode line, the pull-down item in Display
		dc.b	"; picked in Display > RTG mode ($ModeID; 800x600 works too). RTGMODE= as a",10
	ELSE
		dc.b	"; the menu's Mode line picked ($ModeID; 800x600 works too). RTGMODE= as a",10
	ENDC
		dc.b	"; ToolType or Shell word wins over it.",10,0
	even

	SECTION	gbcmdbss,BSS
gbc_mdword:	ds.b	GBCM_WORDMAX	; RTGMODE= (Shell or ToolType)
gbc_mdtmp:	ds.b	GBCM_WORDMAX	; the config's value
gbc_mdval:	ds.b	16		; " $50041100"
gbc_mdmsg:	ds.b	64
	IFD	GBC_MDTEST
gbc_mdrbuf:	ds.b	128
	ENDC
