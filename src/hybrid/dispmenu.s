; AmiGameBoy hybrid: a Display pull-down menu after Options (GBC_DISPMENU, 2.7; 30 Nov 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; As AmiMasterGear 2.1 and Arnold: the picture's items leave the long Options menu for a menu of
; their own, added at the end of the strip so Juan's Project and Cartridges keep their numbers.
;
;   Options: No illogical moves | Auto-Load, Auto-Save, Ask for save Battery | CPU Emulation,
;            Sound Emulation | xpk for save | Disable Cheats, Ask for Reset
;   Display: Black Border, Screen mode on Exit, Video Emulation | LCD Colours, Super Game Boy |
;            Bezel, Scanlines, Scanline style | RTG mode
;
; The items themselves (labels, flags, command keys) are Juan's and the 2.1-2.7 ones, only in
; another order (GadToolsBox/AmiGameBoy.s). Everything else keeps using the old Options numbers:
;   - dm_code: a menu number in the old Options (menu 2) -> where that item is now, for every
;     ItemAddress (Juan's CogeCheck, rmenu.s gbc_rmitem, scanlines.s gbc_rsmsync), so the ticks
;     are read and set as before (ActuPrefs / Save Prefs, the big menu's lists, the config).
;   - dm_pick: a pick in Options or Display -> Juan's Options numbers before his dispatch
;     (AmiGameBoy_Menu.asm ControlMenuPick), so his tables and handlers are unchanged.
;   - dm_widen / dm_trim around CreateMenus/LayoutMenus: "RTG mode: <mode>" laid out four
;     blanks wider, so the big menu's RmnMenuAlign has room to put it in the text column.
;   - GBC_SUBPOS (2.7 Polish): dm_subpos (from dm_trim, after LayoutMenus), the submenus at their
;     item's right edge.

	IFND	GBC_RMENU
	FAIL	"GBC_DISPMENU needs GBC_RMENU, GBC_RSTYLE, GBC_CCMENU, SGB_MENU and GBC_RTGMODE"
	ENDC
	IFND	GBC_RSTYLE
	FAIL	"GBC_DISPMENU needs GBC_RMENU, GBC_RSTYLE, GBC_CCMENU, SGB_MENU and GBC_RTGMODE"
	ENDC
	IFND	GBC_CCMENU
	FAIL	"GBC_DISPMENU needs GBC_RMENU, GBC_RSTYLE, GBC_CCMENU, SGB_MENU and GBC_RTGMODE"
	ENDC
	IFND	SGB_MENU
	FAIL	"GBC_DISPMENU needs GBC_RMENU, GBC_RSTYLE, GBC_CCMENU, SGB_MENU and GBC_RTGMODE"
	ENDC
	IFND	GBC_RTGMODE
	FAIL	"GBC_DISPMENU needs GBC_RMENU, GBC_RSTYLE, GBC_CCMENU, SGB_MENU and GBC_RTGMODE"
	ENDC

DM_OPTIONS	=2			; Juan's Options menu
	IFD	AGB_SOUNDMENU		; the Sound menu before it (sndmenu.s)
DM_DISPLAY	=4
	ELSE
DM_DISPLAY	=3			; the new one
	ENDC
DM_WIDE		=4			; blanks added to "RTG mode: ..." for the layout

	SECTION	dispmenucode,CODE
; D0.w = a menu number (item << 5 | menu, sub-item << 11) in the old Options -> the same item in
; its new place. Other menus as they are. Keeps every other register.
dm_code:
	movem.l	d1-d2/a0,-(sp)
	move.w	d0,d1
	and.w	#$1f,d1
	cmp.w	#DM_OPTIONS,d1
	bne.s	.x
	move.w	d0,d1
	lsr.w	#5,d1
	and.w	#$3f,d1
	cmp.w	#DM_OLDN,d1
	bhs.s	.x
	lea	dm_fwd(pc),a0
	move.w	(a0,d1.w*2),d2		; new menu << 8 | new item
	and.w	#$f800,d0		; the sub-item stays
	move.w	d2,d1
	and.w	#$ff,d1
	lsl.w	#5,d1
	or.w	d1,d0
	lsr.w	#8,d2
	or.w	d2,d0
.x:	movem.l	(sp)+,d1-d2/a0
	rts

; Juan's ControlMenuPick: D2 = menu, D3 = item -> a pick in Options or Display as Juan's Options
; menu numbers it (D2 = 2, D3 = the old item). An item out of range -> a line (does nothing).
; Keeps every other register.
dm_pick:
	move.l	a0,-(sp)
	cmp.w	#DM_OPTIONS,d2
	bne.s	.d
	lea	dm_opt(pc),a0
	cmp.w	#DM_OPTN,d3
	blo.s	.m
	bra.s	.line
.d:	cmp.w	#DM_DISPLAY,d2
	bne.s	.x
	lea	dm_dis(pc),a0
	cmp.w	#DM_DISN,d3
	blo.s	.m
.line:	moveq	#16,d3			; the line before Bezel: ControlRET
	bra.s	.o
.m:	move.b	(a0,d3.w),d3
	ext.w	d3
.o:	moveq	#DM_OPTIONS,d2
.x:	move.l	(sp)+,a0
	rts

; before CreateMenus: "RTG mode: <13>" + DM_WIDE blanks; after LayoutMenus: back to its 23
; characters (gbc_mdlabel keeps it at 23). Keep every register.
dm_widen:
	movem.l	d0/a0,-(sp)
	lea	gbc_mditem+23,a0
	moveq	#DM_WIDE-1,d0
.b:	move.b	#" ",(a0)+
	dbf	d0,.b
	clr.b	(a0)
	movem.l	(sp)+,d0/a0
	rts
dm_trim:
	clr.b	gbc_mditem+23
	IFD	GBC_SUBPOS		; 2.7 Polish: the submenus at their item's right edge
	bsr.s	dm_subpos
	ENDC
	IFD	AGB_SOUNDMENU		; and the Sound menu's (sndmenu.s)
	jsr	sm_layout
	ENDC
	rts

	IFD	GBC_SUBPOS
; ---- 2.7 Polish (after LayoutMenus, as AmiMasterGear's AmgModeSubPos): each submenu of the
; Display menu starts at its item's right edge (GadTools put RTG mode's over the end of
; "RTG mode: RTG 960x540"), pulled left only as far as the screen needs, never further left than
; GadTools put it. Sub-items are placed from their item's left edge. Keeps every register.
dm_subpos:
	movem.l	d0-d3/a0-a3,-(sp)
	move.l	MainMenuMenus,d0
	beq.s	.x
	move.l	d0,a0
	moveq	#DM_DISPLAY-1,d1
.m:	move.l	(a0),d0			; mu_NextMenu
	beq.s	.x
	move.l	d0,a0
	dbf	d1,.m
	move.l	Scr,d0
	beq.s	.x
	move.l	d0,a3
	move.l	18(a0),a1		; mu_FirstItem
.i:	move.l	a1,d0
	beq.s	.x
	move.l	28(a1),d0		; mi_SubItem
	beq.s	.n
	move.l	d0,a2
	move.w	12(a3),d3		; the room: screen width - menu left - item left - submenu width
	sub.w	4(a0),d3
	sub.w	4(a1),d3
	sub.w	8(a2),d3
	move.w	8(a1),d2		; the item's width
	cmp.w	d3,d2
	ble.s	.f
	move.w	d3,d2
.f:	cmp.w	4(a2),d2		; not left of GadTools' place
	ble.s	.n
.s:	move.w	d2,4(a2)		; every sub-item's left edge
	move.l	(a2),d0
	move.l	d0,a2
	bne.s	.s
.n:	move.l	(a1),a1			; mi_NextItem
	bra.s	.i
.x:	movem.l	(sp)+,d0-d3/a0-a3
	rts
	ENDC

; the old Options items (Juan's 0-15, then 16 line, 17 Bezel, 18 Scanlines, 19 Scanline style,
; 20 LCD Colours, 21 Super Game Boy, 22 RTG mode) -> new menu << 8 | new item
	IFD	AGB_SOUNDMENU		; Sound Emulation (9) first in the Sound menu (3), the
dm_fwd:					; Options items after it one up, Display menu 4
	dc.w	$0400,$0200,$0201,$0202,$0203,$0204,$0205,$0206	; 0-7
	dc.w	$0402,$0300,$0207,$0208,$0401,$0209,$020a,$020b	; 8-15
	dc.w	$0403,$0407,$0408,$0409,$0404,$0405,$040b	; 16-22
	ELSE
dm_fwd:
	dc.w	$0300,$0200,$0201,$0202,$0203,$0204,$0205,$0206	; 0-7
	dc.w	$0302,$0207,$0208,$0209,$0301,$020a,$020b,$020c	; 8-15
	dc.w	$0303,$0307,$0308,$0309,$0304,$0305,$030b	; 16-22
	ENDC
DM_OLDN		=(*-dm_fwd)/2
; the new Options items -> the old ones
	IFD	AGB_SOUNDMENU
dm_opt:	dc.b	1,2,3,4,5,6,7,10,11,13,14,15
	ELSE
dm_opt:	dc.b	1,2,3,4,5,6,7,9,10,11,13,14,15
	ENDC
DM_OPTN		=*-dm_opt
; the Display items -> the old ones (lines: 16)
dm_dis:	dc.b	0,12,8,16,20,21,16,17,18,19,16,22
DM_DISN		=*-dm_dis
	even

	SECTION	dispmenudata,DATA
dm_name:	dc.b	"Display  ",0		; as Juan's 'Options  '
	even
