; AmiGameBoy hybrid: the Sound menu (AGB_SOUNDMENU; 13 Dec 2026, the shared sound menu spec).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
;
; A menu title "Sound" after Options (and before Display on RTG, as AmiMSX 6.1 puts it between
; Emulation and Input), in the classic menu and the big RTG menu alike (the same GadTools strip).
; The emulator's own sound items first, then the output (AmiMSX 6.1's order):
;
;   Sound Emulation > 3 Channels | 4 Channels   (Juan's item, moved out of Options as it is)
;   -----
;   Sound Output  > Paula | AHI          (radio; AHI greyed below a 68040, and in AGA 030)
;   AHI Mode      > AHI: <mode name>     (info line, greyed: the mode, or "AHI default")
;                   Pick AHI Mode...     (AHI's mode requester; a pick also sets Output to AHI)
;                   Automatic            (AHI Prefs' default mode)
;                 (the whole submenu greyed while Output is Paula)
;
; The choice: sm_out (Paula 0 / AHI) and sm_mode (the AHI mode ID, 0 = AHI Prefs' default). At
; start they come from S:AmiGameBoy.prefs (Juan's file: DirPrefs+$16, a byte, 0 Paula, which every
; older file has there; DirPrefs+$1C, a long, the mode), then the word AHIMODE=OFF | AUTO | <ID>
; (Shell or ToolType, ahi.s AhiModeVal) wins. A menu pick replaces both until the program quits,
; and is written into DirPrefs, so Save Prefs keeps it (only a pick does: a word alone is never
; saved). It applies at the next Power On or Continue (ahi.s AhiRunOpen; a mode that is gone: the
; saved one, then the default, sndmode.s SmResolve). After each game the window title says what
; the sound played on, when AHI was asked for (sm_tell, from ahi.s AhiRunClose).
;
; Juan's numbers stay: the strip is built afresh before each CreateMenus (sm_build, in place of
; GadToolsBox's LEA of his array: his entries without Options > Sound Emulation, then the Sound
; menu before the fourth title, Display, or at the end), so his array, PonPrefs' ticks in it and
; the Options handler table are unchanged. Old Options numbers are moved where the items are now by
; sm_code (AGA: Juan's CogeCheck, rmenu.s gbc_rmitem) or dispmenu.s's tables (RTG, where Display
; is menu 4 now). Picks: PunterosMenu's spare entry 3 points at sm_table (and, AGA, entry 2 at
; sm_opts: his Options table without Sound Emulation), so his dispatch is unchanged.
;
; Test switches: SM_TEST appends a line to GB:AmiGB.snd at each step (the choice, the live items'
; flags, the title); HY_MENUTEST=6 (menu.s) turns Sound Output over at the pause as the menu does,
; then Save Prefs and Continue.

	IFND	HY_MENU
	FAIL	"AGB_SOUNDMENU needs HY_MENU"
	ENDC
	IFND	HY_LUPA
	FAIL	"AGB_SOUNDMENU needs HY_LUPA"
	ENDC

SM_MENU		=3			; Project, Cartridges, Options, Sound (, Display)
SM_OPTIONS	=2			; Juan's Options menu
SM_OLDITEM	=9			; Sound Emulation there (Juan's number)
SM_EMUITEM	=0			; and in the Sound menu
SM_INFOW	=64			; the AHI Mode info line, characters: the whole "AHI: <mode name>" (SM_LABEL;
				; 44 cut "...48 kHz (low latency)", A1200 14 Dec)
SM_PREFOUT	=$16			; DirPrefs: 0 Paula, else AHI
SM_PREFMODE	=$1c			; DirPrefs: the AHI mode ID, 0 = AHI Prefs' default
SM_NMSZ		=20			; a NewMenu
SM_C_PAULA	=SM_MENU|(2<<5)|(0<<11)	; ItemAddress numbers
SM_C_AHI	=SM_MENU|(2<<5)|(1<<11)
SM_C_MODE	=SM_MENU|(3<<5)|($1f<<11)
SM_ITEMEN	=$10			; mi_Flags ITEMENABLED (NewMenu: NM_ITEMDISABLED)
SM_CHECKED	=$100			; mi_Flags CHECKED
	IFND	SM_TEST
SM_TEST		=0
	ENDC
	IFND	HY_AHI
AHI_RATE	=48000			; (AGA 030: no ahi.s; the AHI items are greyed there)
	ENDC
SM_PAD030	=244			; AGA 030: Juan's CogeCheck pads the hybrid hunk (see there)

	SECTION	sndmenucode,CODE

; ---- GadToolsBox OpenMainMenuWindow, in place of LEA MainMenuNewMenu0,A0 (OS alive, before
; CreateMenus) -> A0 = the strip as it is now. Keeps every other register.
sm_build:
	movem.l	d0-d1/a1,-(sp)
	bsr.w	sm_init
	bsr.w	sm_flags
	lea	MainMenuNewMenu0,a1
	lea	sm_nmbuf,a0
	moveq	#-1,d1			; titles seen - 1
.e:	cmp.l	#MainMenuNewMenu48,a1
	bne.s	.c
	lea	3*SM_NMSZ(a1),a1	; Options > Sound Emulation (and its two): in the Sound menu
.c:	tst.b	(a1)			; NM_END
	beq.s	.end
	cmp.b	#1,(a1)			; NM_TITLE
	bne.s	.cp
	addq.w	#1,d1
	cmp.w	#SM_MENU,d1
	bne.s	.cp
	bsr.s	.snd			; the Sound menu before the fourth title (Display)
.cp:	moveq	#SM_NMSZ/4-1,d0
.l:	move.l	(a1)+,(a0)+
	dbf	d0,.l
	bra.s	.e
.end:	cmp.w	#SM_MENU,d1
	bcc.s	.z
	bsr.s	.snd			; (no fourth title: at the end)
.z:	moveq	#SM_NMSZ/4-1,d0		; NM_END
.zl:	clr.l	(a0)+
	dbf	d0,.zl
	lea	sm_nmbuf,a0
	movem.l	(sp)+,d0-d1/a1
	rts
.snd:	move.l	a1,-(sp)
	lea	sm_nm,a1		; the title
	moveq	#SM_NMSZ/4-1,d0
.t:	move.l	(a1)+,(a0)+
	dbf	d0,.t
	lea	MainMenuNewMenu48,a1	; Juan's Sound Emulation, 3 Channels, 4 Channels
	moveq	#3*SM_NMSZ/4-1,d0
.j:	move.l	(a1)+,(a0)+
	dbf	d0,.j
	lea	sm_nm+SM_NMSZ,a1	; a bar, Sound Output, AHI Mode
	moveq	#(sm_nmend-sm_nm-SM_NMSZ)/4-1,d0
.s:	move.l	(a1)+,(a0)+
	dbf	d0,.s
	move.l	(sp)+,a1
	rts

; ---- once, at the first sm_build (OS alive, Juan's LoadPrefs done): the choice from the prefs,
; then a Shell word; the CPU; Juan's Options table without Sound Emulation (AGA). Keeps every
; register.
sm_init:
	tas	sm_inited
	bne.w	.r
	movem.l	d0-d1/a0-a1/a6,-(sp)
	IFD	HY_AHI
	move.l	4.w,a6
	move.w	$128(a6),d0		; AttnFlags: AFF_68040 (bit 3) or AFF_68060 (bit 7)
	and.w	#$88,d0
	sne	sm_cpuok
	ENDC				; (AGA 030: no AHI, sm_cpuok stays clear)
	lea	DirPrefs,a0
	tst.b	SM_PREFOUT(a0)
	sne	sm_out
	move.l	SM_PREFMODE(a0),sm_mode
	IFD	HY_AHI
	bsr.w	sm_wordin
	ENDC
	IFND	GBC_DISPMENU		; AGA: Options picks through a copy of Juan's table without
	lea	MenuOptions,a0		; Sound Emulation (PunterosMenu)
	lea	sm_opts,a1
	moveq	#0,d0
.o:	cmp.w	#SM_OLDITEM,d0
	beq.s	.n
	move.l	(a0),(a1)+
.n:	addq.l	#4,a0
	addq.w	#1,d0
	cmp.l	#SubMenuCPU,a0
	bcs.s	.o
	ENDC
	bsr.w	sm_label
	IFNE	SM_TEST
	lea	sm_lginit(pc),a0
	bsr.w	sm_log
	ENDC
	movem.l	(sp)+,d0-d1/a0-a1/a6
.r:	rts

	IFD	HY_AHI
; ---- the word AHIMODE= (ahi.s: AhiOff, AhiWordK, AhiWordId) into the choice. Uses d0.
sm_wordin:
	tst.b	AhiOff
	beq.s	.k
	sf	sm_out			; OFF: Paula
	rts
.k:	move.l	AhiWordK,d0
	cmp.l	#SM_AUTO,d0
	bne.s	.i
	st	sm_out			; AUTO: AHI, AHI Prefs' default mode
	clr.l	sm_mode
	rts
.i:	cmp.l	#SM_ID,d0
	bne.s	.x
	st	sm_out			; an ID: AHI, that mode
	move.l	AhiWordId,sm_mode
.x:	rts

; ---- ahi.s AhiModeVal, after a word (OS alive): a ToolType read once the menu is up (lupa.s)
; wins over the prefs too; the menu follows. A Shell word comes before sm_init, which takes it.
; Keeps every register.
sm_word:
	tst.b	sm_inited
	beq.s	.x
	move.l	d0,-(sp)
	bsr.s	sm_wordin
	move.l	(sp)+,d0
	bsr.w	sm_label
	bsr.w	sm_sync
	IFNE	SM_TEST
	move.l	a0,-(sp)
	lea	sm_lgword(pc),a0
	bsr.w	sm_log
	move.l	(sp)+,a0
	ENDC
.x:	rts
	ENDC

; ---- d0.b = AHI is what plays: asked for, and the CPU can (68040, 68060). Keeps the rest.
sm_eff:
	move.b	sm_out,d0
	and.b	sm_cpuok,d0
	rts

; ---- the Sound menu's NewMenus as the choice is (before CreateMenus). Keeps every register.
sm_flags:
	movem.l	d0-d1/a0,-(sp)
	bsr.s	sm_eff
	moveq	#1,d1			; CHECKIT
	tst.b	d0
	bne.s	.p
	or.w	#SM_CHECKED,d1
.p:	move.w	d1,sm_nmpaula+10
	moveq	#1,d1
	tst.b	d0
	beq.s	.a
	or.w	#SM_CHECKED,d1
.a:	tst.b	sm_cpuok
	bne.s	.a1
	or.w	#SM_ITEMEN,d1		; NM_ITEMDISABLED
.a1:	move.w	d1,sm_nmahi+10
	moveq	#0,d1
	tst.b	d0
	bne.s	.m
	moveq	#SM_ITEMEN,d1
.m:	move.w	d1,sm_nmmode+10
	movem.l	(sp)+,d0-d1/a0
	rts

; ---- the live menu as the choice is (OS alive, Juan's menu): the radio, AHI greyed or not, AHI
; Mode greyed or not. Keeps every register.
sm_sync:
	movem.l	d0-d3/a0-a1/a6,-(sp)
	move.l	MainMenuWnd,d2
	beq.w	.x
	tst.l	MainMenuMenus
	beq.w	.x
	move.l	_IntuitionBase,a6
	move.l	d2,a0
	jsr	-54(a6)			; ClearMenuStrip
	bsr.s	sm_eff
	move.b	d0,d3
	move.w	#SM_C_PAULA,d0
	bsr.s	.item
	beq.s	.a
	bclr	#0,12(a0)		; CHECKED
	tst.b	d3
	bne.s	.a
	bset	#0,12(a0)
.a:	move.w	#SM_C_AHI,d0
	bsr.s	.item
	beq.s	.m
	bclr	#0,12(a0)
	tst.b	d3
	beq.s	.a1
	bset	#0,12(a0)
.a1:	bclr	#4,13(a0)		; ITEMENABLED
	tst.b	sm_cpuok
	beq.s	.m
	bset	#4,13(a0)
.m:	move.w	#SM_C_MODE,d0
	bsr.s	.item
	beq.s	.r
	bclr	#4,13(a0)
	tst.b	d3
	beq.s	.r
	bset	#4,13(a0)
.r:	jsr	sm_fit			; the AHI Mode submenu as wide as its text now
	bsr.w	sm_place
	move.l	d2,a0
	move.l	MainMenuMenus,a1
	jsr	-264(a6)		; SetMenuStrip (sizes changed)
	IFD	HY_AHI
	IFND	GBC_RTG
	bsr.w	sm_agatitle
	ENDC
	ENDC
.x:	movem.l	(sp)+,d0-d3/a0-a1/a6
	rts
.item:	move.l	MainMenuMenus,a0
	jsr	-$90(a6)		; ItemAddress
	move.l	d0,a0
	tst.l	d0
	rts

; ---- the info line: "AHI: <mode name>" or "AHI default", SM_INFOW characters with blanks (the
; submenu is laid out that wide). OS alive. Keeps every register.
sm_label:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	IFND	GBC_RTG			; AGA: and is the mode the Emu68 HDMI driver's (sm_hdmi)?
	sf	sm_hdmi
	jsr	SaLib
	tst.l	d0
	beq.s	.d
	bsr.w	sm_hdmichk
	move.l	sm_mode,d0
	beq.s	.d0
	ELSE
	move.l	sm_mode,d0
	beq.s	.d
	jsr	SaLib			; (ahi.device for the name)
	tst.l	d0
	beq.s	.d
	move.l	sm_mode,d0
	ENDC
	lea	sm_tmp,a0
	jsr	SmLabel
	jsr	SaUnlib
	bra.s	.p
	IFND	GBC_RTG
.d0:	jsr	SaUnlib
	ENDC
.d:	moveq	#0,d0			; "AHI default" (or no ahi.device to ask)
	lea	sm_tmp,a0
	jsr	SmLabel
.p:	lea	sm_tmp,a0
	lea	sm_info,a1
	moveq	#SM_INFOW-1,d1
.c:	move.b	(a0)+,d0
	beq.s	.e
	move.b	d0,(a1)+
	dbf	d1,.c
.e:	clr.b	(a1)			; (no blanks after it: sm_fit sizes the submenu)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFND	GBC_RTG
; ---- AGA (z00p, 13 Dec ~22:00): ahi.device open (SaLib) -> sm_hdmi set when the chosen mode
; (for AHI Prefs' default: the Music unit's mode in ENV:Sys/ahi.prefs, as AHI_DEFAULT_ID is for
; AllocAudio only; none read: no warning) is the Emu68 HDMI driver's ("emu68hdmi", any case):
; only that one needs the AGA picture on the PiStorm's HDMI to be heard. Uses d0-d1/a0-a1/a6.
sm_hdmichk:
	move.l	sm_mode,d0
	bne.s	.id
	bsr.s	sm_defmode
	tst.l	d0
	beq.s	.x
.id:	sub.l	a0,a0			; no AHIAudioCtrl
	lea	sm_drvtags,a1
	clr.b	sm_drv
	move.l	SaAhi,a6
	jsr	-108(a6)		; AHI_GetAudioAttrsA
	tst.l	d0
	beq.s	.x
	lea	sm_drv,a0
	lea	sm_emu68(pc),a1
.c:	move.b	(a1)+,d1
	beq.s	.yes			; the whole of "emu68hdmi" matched
	move.b	(a0)+,d0
	cmp.b	#"A",d0
	blo.s	.lc
	cmp.b	#"Z",d0
	bhi.s	.lc
	add.b	#32,d0
.lc:	cmp.b	d1,d0
	beq.s	.c
.x:	rts
.yes:	st	sm_hdmi
	rts
; -> d0 = the Music unit's (255) audio mode in ENV:Sys/ahi.prefs, 0 = none. Uses d0-d1/a0-a1/a6.
sm_defmode:
	movem.l	d2-d4,-(sp)
	moveq	#0,d4
	move.l	HyDosBase,a6
	move.l	#sm_ahipn,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	-30(a6)			; Open
	move.l	d0,d3
	beq.s	.x
	move.l	d3,d1
	move.l	#sm_pbuf,d2
	move.l	d3,-(sp)
	move.l	#SM_PBUF,d3
	jsr	-42(a6)			; Read
	move.l	(sp)+,d1
	move.l	d0,-(sp)
	jsr	-36(a6)			; Close
	move.l	(sp)+,d0
	cmp.l	#12,d0
	blt.s	.x
	lea	sm_pbuf,a0
	lea	(a0,d0.l),a1		; the end of what was read
	cmp.l	#"FORM",(a0)
	bne.s	.x
	lea	12(a0),a0		; the first chunk
.c:	lea	8(a0),a6
	cmp.l	a1,a6
	bhi.s	.x
	move.l	4(a0),d1		; its length
	cmp.l	#"AHIU",(a0)
	bne.s	.n
	cmp.l	#8,d1
	blt.s	.n
	lea	16(a0),a6
	cmp.l	a1,a6
	bhi.s	.x
	cmp.b	#255,8(a0)		; ahiup_Unit: the Music unit
	bne.s	.n
	move.l	12(a0),d4		; ahiup_AudioMode
	bra.s	.x
.n:	addq.l	#1,d1			; (chunks are padded to even)
	and.b	#$fe,d1
	lea	8(a0,d1.l),a0
	bra.s	.c
.x:	move.l	d4,d0
	movem.l	(sp)+,d2-d4
	rts
sm_ahipn:	dc.b	"ENV:Sys/ahi.prefs",0
	even
	IFD	SM_DRVTEST		; test (WinUAE): uae.audio's "uae" taken for Emu68 HDMI
sm_emu68:	dc.b	"uae",0
	ELSE
sm_emu68:	dc.b	"emu68hdmi",0
	ENDC
	even
	ENDC

; ---- the picks (Juan's ControlMenuPick through sm_table; OS alive). Keep every register.
sm_paula:
	sf	sm_out
	clr.b	DirPrefs+SM_PREFOUT
	bra.w	sm_picked
sm_ahi:
	IFND	GBC_RTG			; AGA: Paula -> AHI, a word first (sm_agawarn)
	tst.b	sm_out
	bne.s	.on
	bsr.w	sm_agawarn
.on:
	ENDC
	st	sm_out
	move.b	#1,DirPrefs+SM_PREFOUT
sm_picked:
	bsr.w	sm_sync
	IFNE	SM_TEST
	move.l	a0,-(sp)
	lea	sm_lgpick(pc),a0
	bsr.w	sm_log
	move.l	(sp)+,a0
	ENDC
	rts
; AHI Mode > Pick AHI Mode...: AHI's requester (sndmode.s API 2) centred on the menu window (the
; classic one, or the big menu's main window on RTG), in the menu's font (Juan's topaz8 TextAttr,
; which the big RTG menu points at its own font: z00p, 14 Dec 2026, plain topaz 8 was too small
; there), the mode now and the mix rate preselected; a pick is the mode and sets Output to AHI, Cancel changes nothing
sm_mpick:
	movem.l	d0-d2/a0-a2/a6,-(sp)
	jsr	SaLib
	tst.l	d0
	beq.w	.x
	move.l	4.w,a6
	lea	sm_gfxn(pc),a1
	moveq	#0,d0
	jsr	-552(a6)		; OpenLibrary
	sub.l	a2,a2			; the font: the menu's, else the screen's (A2 = 0)
	move.l	d0,d2			; d2 = graphics.library, 0 = none
	beq.s	.nf
	move.l	d0,a6
	lea	topaz8,a0		; the menu's TextAttr (the big font on the big menu)
	jsr	-72(a6)			; OpenFont
	move.l	d0,sm_font
	beq.s	.nf
	lea	topaz8,a2
.nf:
	IFNE	SM_TEST
	move.l	a0,-(sp)
	lea	sm_lgreq(pc),a0
	bsr.w	sm_log
	move.l	(sp)+,a0
	ENDC
	move.l	MainMenuWnd,a0
	lea	sm_ptitle(pc),a1
	move.l	sm_mode,d0
	move.l	#AHI_RATE,d1		; the rate the mix asks for
	jsr	SmPick
	move.l	d0,-(sp)
	tst.l	d2
	beq.s	.ng
	move.l	d2,a6
	move.l	sm_font,d0
	beq.s	.nc
	move.l	d0,a1
	jsr	-78(a6)			; CloseFont
	clr.l	sm_font
.nc:	move.l	a6,a1
	move.l	4.w,a6
	jsr	-414(a6)		; CloseLibrary
.ng:	jsr	SaUnlib
	IFD	GBC_BIGMENU		; the big menu's side borders, drawn into the screen (rtgmenu.s)
	move.l	Scr,d0
	beq.s	.nb
	move.l	d0,a0
	jsr	RmnBorders
.nb:
	ENDC
	move.l	(sp)+,d0
	cmp.l	#-1,d0
	beq.s	.x			; cancelled: nothing changes
	move.l	d0,sm_mode
	move.l	d0,DirPrefs+SM_PREFMODE
	bsr.w	sm_label
	IFND	GBC_RTG			; AGA, a mode picked with AHI on already: the word here
	tst.b	sm_out			; (from Paula, sm_ahi says it)
	beq.s	.w
	bsr.w	sm_agawarn
.w:
	ENDC
	movem.l	(sp)+,d0-d2/a0-a2/a6
	bra.w	sm_ahi
.x:	movem.l	(sp)+,d0-d2/a0-a2/a6
	bra.w	sm_picked
sm_gfxn:	dc.b	"graphics.library",0
sm_ptitle:	dc.b	"AmiGameBoy: AHI mode",0
	even
	IFD	HY_AHI
	IFND	GBC_RTG
; ---- AGA, OS alive (menu.s HyAutoStart, sm_sync): while AHI is the output the window title
; says where it is heard (as AmiPCEngine); Paula: the title as it was. Keeps every register.
sm_agatitle:
	movem.l	d0-d1/a0-a2/a6,-(sp)
	move.l	MainMenuWnd,d0
	beq.s	.x
	move.l	d0,a0
	bsr.w	sm_eff
	and.b	sm_hdmi,d0		; (the Emu68 HDMI driver's modes only)
	bne.s	.ahi
	tst.b	sm_told
	beq.s	.x
	sf	sm_told
	move.l	sm_wtold,a1
	bra.s	.set
.ahi:	tas	sm_told
	bne.s	.t
	move.l	32(a0),sm_wtold		; wd_Title
.t:	lea	sm_tagaahi,a1
.set:	move.l	#-1,a2
	move.l	_IntuitionBase,a6
	jsr	-276(a6)		; SetWindowTitles
.x:	movem.l	(sp)+,d0-d1/a0-a2/a6
	rts
	ENDC
	ENDC

	IFND	GBC_RTG
; ---- AGA (z00p, 13 Dec ~21:40: AHI an option there, untested, with a warning): an info
; requester on the menu window when Sound Output goes to AHI or a mode is picked. OS alive.
; Keeps every register.
sm_agawarn:
	tst.b	sm_hdmi			; only the Emu68 HDMI driver's modes (sm_hdmichk)
	beq.s	.r
	movem.l	d0-d1/a0-a3/a6,-(sp)
	IFNE	SM_TEST
	lea	sm_lgwarn(pc),a0
	bsr.w	sm_log
	ENDC
	move.l	MainMenuWnd,a0
	lea	sm_agaes(pc),a1
	sub.l	a2,a2
	sub.l	a3,a3
	move.l	_IntuitionBase,a6
	jsr	-588(a6)		; EasyRequestArgs
	movem.l	(sp)+,d0-d1/a0-a3/a6
.r:	rts
	cnop	0,4
sm_agaes:	dc.l	20,0,sm_agat,sm_agab,sm_agag	; EasyStruct
sm_agat:	dc.b	"AHI on the AGA screen",0
sm_agab:	dc.b	"AHI's sound comes out of the PiStorm's HDMI.",10
		dc.b	"On the AGA screen you only hear it if the AGA",10
		dc.b	"picture also goes out through that HDMI",10
		dc.b	"(e.g. a Flamethrower). Not tested yet.",0
sm_agag:	dc.b	"OK",0
sm_tagaahi:	dc.b	"Sound: AHI (AGA: heard only with the AGA picture on the PiStorm HDMI)",0
	even
	ENDC

; AHI Mode > Automatic: AHI Prefs' default mode
sm_mauto:
	clr.l	sm_mode
	clr.l	DirPrefs+SM_PREFMODE
	bsr.w	sm_label
	bra.w	sm_picked

; ---- after LayoutMenus (GadToolsBox; dispmenu.s dm_trim on RTG): each submenu of the Sound
; menu at its item's right edge, pulled left as far as the screen needs (the menu is the last
; one, near the screen's right edge on the classic menu's 640 pixels). Keeps every register.
sm_layout:
	jsr	sm_fitk			; the AHI Mode submenu's margin, as laid out
sm_place:
	movem.l	d0-d3/a0-a3,-(sp)
	move.l	MainMenuMenus,d0
	beq.s	.x
	move.l	d0,a0
	moveq	#SM_MENU-1,d1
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
	move.w	8(a1),d2		; the item's right edge
	cmp.w	d3,d2
	ble.s	.s
	move.w	d3,d2
.s:	move.w	d2,4(a2)		; every sub-item's left edge
	move.l	(a2),d0
	move.l	d0,a2
	bne.s	.s
.n:	move.l	(a1),a1			; mi_NextItem
	bra.s	.i
.x:	movem.l	(sp)+,d0-d3/a0-a3
	IFNE	SM_TEST
	bsr.w	sm_dump
	ENDC
	rts

	IFND	GBC_DISPMENU
; ---- AGA (Juan's CogeCheck, rmenu.s gbc_rmitem): D0.w = a menu number with Juan's Options
; numbers -> where the item is now (Sound Emulation in the Sound menu, the later items one up).
; Keeps every other register.
sm_code:
	move.l	d1,-(sp)
	moveq	#$1f,d1
	and.w	d0,d1
	cmp.w	#SM_OPTIONS,d1
	bne.s	.x
	move.w	d0,d1
	lsr.w	#5,d1
	and.w	#$3f,d1			; the item
	cmp.w	#SM_OLDITEM,d1
	blo.s	.x
	bhi.s	.up
	and.w	#$f800,d0		; the sub-item stays
	or.w	#SM_MENU|(SM_EMUITEM<<5),d0
	bra.s	.x
.up:	cmp.w	#$3f,d1			; (NOITEM)
	beq.s	.x
	sub.w	#1<<5,d0
.x:	move.l	(sp)+,d1
	rts
	ENDC

	IFD	HY_AHI
; ---- ahi.s AhiRunClose (OS alive, before SaClose), after a visit that played: the window title
; says what the sound played on, when AHI was asked for ("Sound: ..."); Paula as chosen puts the
; plain title back. Not over the RTG mode's own message of the same visit. Keeps every register.
sm_tell:
	tst.b	sm_ran
	beq.w	.r
	movem.l	d0-d1/a0-a2/a6,-(sp)
	sf	sm_ran
	IFNE	SM_TEST
	lea	sm_lgvisit(pc),a0
	bsr.w	sm_log
	ENDC
	IFD	GBC_RTGMODE
	move.b	gbc_mdtold,d0		; gbc_mdtell showed its message on this visit: leave it
	cmp.b	sm_mdtold,d0
	bne.w	.x
	ENDC
	moveq	#0,d0
	move.b	AhiNote,d0
	cmp.b	#AHI_N_OFF,d0
	bne.s	.msg
	tst.b	sm_told			; Paula, as chosen
	beq.w	.x
	sf	sm_told
	move.l	sm_wtold,a1		; the title it had
	move.l	MainMenuWnd,d0
	beq.w	.x
	move.l	d0,a0
	bra.w	.st
.msg:	lea	sm_title,a1
	IFND	GBC_RTG			; AGA, AHI played on Emu68 HDMI: where it is heard
	cmp.b	#AHI_N_AHI,d0
	bne.s	.ms
	tst.b	sm_hdmi
	beq.s	.ms
	lea	sm_tagaahi,a0
	bsr.w	.cp
	bra.w	.e
.ms:
	ENDC
	lea	sm_tsnd(pc),a0
	bsr.w	.cp
	cmp.b	#AHI_N_AHI,d0
	bne.s	.pa
	lea	sm_tahi(pc),a0
	bsr.w	.cp
	lea	SaName,a0		; the mode AHI opened (sndahi.s)
	bsr.w	.cp
	bra.s	.e
.pa:	lea	sm_tnodev(pc),a0
	cmp.b	#AHI_N_NODEV,d0
	beq.s	.t
	lea	sm_tfail(pc),a0
	cmp.b	#AHI_N_FAIL,d0
	beq.s	.t
	lea	sm_tcpu(pc),a0
	cmp.b	#AHI_N_CPU,d0
	beq.s	.t
	lea	sm_tpdrv(pc),a0
	cmp.b	#AHI_N_PDRV,d0
	beq.s	.t
	lea	sm_tgone(pc),a0
	tst.b	sm_slow
	beq.s	.t
	lea	sm_tslow(pc),a0
.t:	bsr.w	.cp
.e:	clr.b	(a1)
	lea	sm_title,a1
.set:	move.l	MainMenuWnd,d0
	beq.s	.x
	move.l	d0,a0
	tas	sm_told
	bne.s	.st
	move.l	32(a0),sm_wtold		; wd_Title: to put back with Paula as chosen
.st:
	move.l	#-1,a2			; the screen title as it is
	move.l	_IntuitionBase,a6
	jsr	-276(a6)		; SetWindowTitles
	IFNE	SM_TEST
	lea	sm_lgtell(pc),a0
	bsr.w	sm_log
	ENDC
.x:	movem.l	(sp)+,d0-d1/a0-a2/a6
.r:	rts
.cp:	move.l	a1,d1			; a0 -> a1, at most to sm_title's end
	sub.l	#sm_title+SM_TITLEMAX-1,d1
	bcc.s	.cx
	move.b	(a0)+,(a1)+
	bne.s	.cp
	subq.l	#1,a1
.cx:	rts
	ENDC

	IFEQ	HY_MENUTEST-6
; ---- test (menu.s HyAutoStart, at the pause): Sound Output turned over as the menu does, then
; Save Prefs (Juan's). Keeps every register.
sm_tseq:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	sm_out
	beq.s	.a
	bsr.w	sm_paula
	bra.s	.s
.a:	bsr.w	sm_ahi
.s:	jsr	SavePrefs
	IFNE	SM_TEST
	lea	sm_lgsave(pc),a0
	bsr.w	sm_log
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC

	IFNE	SM_TEST
; ---- test: a0 = the step's name -> a line appended to GB:AmiGB.snd: the choice, the live items'
; flags (Paula, AHI, AHI Mode; ---- with no menu), DirPrefs' two, the window title. OS alive.
; SM_DRVTEST: the AGA warning for uae.audio's modes, as for Emu68 HDMI's.
; Keeps every register.
sm_log:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	sm_lgbuf,a1
	bsr.w	sm_str
	lea	sm_lgo(pc),a0
	bsr.w	sm_str
	moveq	#0,d0
	move.b	sm_out,d0
	bsr.w	sm_hex2
	lea	sm_lgm(pc),a0
	bsr.w	sm_str
	move.l	sm_mode,d0
	bsr.w	sm_hex8
	lea	sm_lgc(pc),a0
	bsr.w	sm_str
	moveq	#0,d0
	move.b	sm_cpuok,d0
	bsr.w	sm_hex2
	lea	sm_lgp(pc),a0
	bsr.w	sm_str
	moveq	#0,d0
	move.b	DirPrefs+SM_PREFOUT,d0
	bsr.w	sm_hex2
	move.b	#",",(a1)+
	move.l	DirPrefs+SM_PREFMODE,d0
	bsr.w	sm_hex8
	lea	sm_lgf(pc),a0
	bsr.w	sm_str
	move.l	_IntuitionBase,a6
	move.w	#SM_C_PAULA,d0
	bsr.w	sm_iflags
	move.w	#SM_C_AHI,d0
	bsr.w	sm_iflags
	move.w	#SM_C_MODE,d0
	bsr.w	sm_iflags
	IFND	GBC_RTG
	lea	sm_lgh(pc),a0
	bsr.w	sm_str
	moveq	#0,d0
	move.b	sm_hdmi,d0
	bsr.w	sm_hex2
	ENDC
	IFD	HY_AHI
	lea	sm_lgn(pc),a0
	bsr.w	sm_str
	moveq	#0,d0
	move.b	AhiNote,d0
	bsr.w	sm_hex2
	ENDC
	lea	sm_lgi(pc),a0
	bsr.w	sm_str
	lea	sm_info,a0
	bsr.w	sm_str
	lea	sm_lgt(pc),a0
	bsr.w	sm_str
	move.l	MainMenuWnd,d0
	beq.s	.nt
	move.l	d0,a0
	move.l	32(a0),d0		; wd_Title
	beq.s	.nt
	move.l	d0,a0
	bsr.w	sm_str
.nt:	move.b	#"'",(a1)+
	move.b	#10,(a1)+
	bsr.s	sm_write
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
; sm_lgbuf to a1 appended to GB:AmiGB.snd
sm_write:
	move.l	a1,d5			; (the DOS calls lose a1)
	move.l	HyDosBase,a6
	move.l	#sm_lgname,d1
	move.l	#1004,d2		; MODE_READWRITE (made if it is not there)
	jsr	-30(a6)			; Open
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	moveq	#0,d2
	moveq	#1,d3			; OFFSET_END
	jsr	-66(a6)			; Seek
	move.l	d4,d1
	move.l	#sm_lgbuf,d2
	move.l	d5,d3
	sub.l	d2,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	jsr	-36(a6)			; Close
.x:	rts
; ---- test, after LayoutMenus: the strip's titles, then the Sound menu's items and sub-items as
; laid out (text, left, top, width, flags), to GB:AmiGB.snd
sm_dump:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	sm_lgbuf,a1
	lea	sm_lgmenus(pc),a0
	bsr.w	sm_str
	move.l	MainMenuMenus,d7
	beq.w	.x
	move.l	d7,a2
	moveq	#0,d6
.t:	move.l	14(a2),a0		; mu_MenuName
	bsr.w	sm_str
	move.b	#"|",(a1)+
	cmp.w	#SM_MENU,d6
	bne.s	.tn
	move.l	a2,a5			; the Sound menu
.tn:	addq.w	#1,d6
	move.l	(a2),d0
	move.l	d0,a2
	bne.s	.t
	move.b	#10,(a1)+
	move.l	18(a5),a2		; its items
.i:	move.l	a2,d0
	beq.s	.e
	lea	sm_lgitem(pc),a0
	bsr.w	sm_str
	bsr.s	.one
	move.l	28(a2),a3		; sub-items
.s:	move.l	a3,d0
	beq.s	.n
	lea	sm_lgsub(pc),a0
	bsr.w	sm_str
	move.l	a2,-(sp)
	move.l	a3,a2
	bsr.s	.one
	move.l	(sp)+,a2
	move.l	(a3),a3
	bra.s	.s
.n:	move.l	(a2),a2
	bra.s	.i
.e:	bsr.w	sm_write
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
.one:	btst	#1,13(a2)		; ITEMTEXT
	beq.s	.bar
	move.l	18(a2),a0		; ItemFill: IntuiText
	move.l	12(a0),a0		; it_IText
	move.b	#"'",(a1)+
	bsr.w	sm_str
	move.b	#"'",(a1)+
	bra.s	.nm
.bar:	move.b	#"-",(a1)+
.nm:	move.b	#" ",(a1)+
	move.w	4(a2),d0
	bsr.w	sm_hex4
	move.b	#",",(a1)+
	move.w	6(a2),d0
	bsr.w	sm_hex4
	move.b	#",",(a1)+
	move.w	8(a2),d0
	bsr.w	sm_hex4
	move.b	#" ",(a1)+
	move.w	12(a2),d0
	bsr.w	sm_hex4
	move.b	#10,(a1)+
	rts
sm_lgmenus:	dc.b	"menus: ",0
sm_lgitem:	dc.b	" item ",0
sm_lgsub:	dc.b	"   sub ",0
	even
sm_str:	move.b	(a0)+,(a1)+
	bne.s	sm_str
	subq.l	#1,a1
	rts
sm_iflags:	move.b	#" ",(a1)+
	move.l	MainMenuWnd,d1
	beq.s	sm_nf
	move.l	MainMenuMenus,a0
	move.l	a0,d1
	beq.s	sm_nf
	jsr	-$90(a6)		; ItemAddress
	tst.l	d0
	beq.s	sm_nf
	move.l	d0,a0
	move.w	12(a0),d0		; mi_Flags
	bra.s	sm_hex4
sm_nf:	move.l	#"----",(a1)+
	rts
sm_hex8:	swap	d0
	bsr.s	sm_hex4
	swap	d0
sm_hex4:	move.w	d0,-(sp)
	lsr.w	#8,d0
	bsr.s	sm_hex2
	move.w	(sp)+,d0
sm_hex2:	move.b	d0,-(sp)
	lsr.b	#4,d0
	bsr.s	sm_dig
	move.b	(sp)+,d0
sm_dig:	and.w	#15,d0
	move.b	sm_hx(pc,d0.w),(a1)+
	rts
sm_hx:	dc.b	"0123456789abcdef"
sm_lginit:	dc.b	"init",0
sm_lgword:	dc.b	"word",0
sm_lgpick:	dc.b	"pick",0
sm_lgtell:	dc.b	"tell",0
sm_lgsave:	dc.b	"save",0
sm_lgvisit:	dc.b	"visit",0
sm_lgreq:	dc.b	"req",0
sm_lgwarn:	dc.b	"warn",0
sm_lgo:		dc.b	" out=",0
sm_lgm:		dc.b	" mode=",0
sm_lgc:		dc.b	" cpuok=",0
sm_lgp:		dc.b	" prefs=",0
sm_lgf:		dc.b	" flags",0
sm_lgn:		dc.b	" note=",0
sm_lgh:		dc.b	" hdmi=",0
sm_lgi:		dc.b	" info='",0
sm_lgt:		dc.b	"' title='",0
sm_lgname:	dc.b	"GB:AmiGB.snd",0
	even
	ENDC

	IFD	HY_AHI
sm_tsnd:	dc.b	"Sound: ",0
sm_tahi:	dc.b	"AHI: ",0
sm_tnodev:	dc.b	"Paula (no ahi.device)",0
sm_tfail:	dc.b	"Paula (the AHI mode didn't open)",0
sm_tgone:	dc.b	"Paula (AHI stopped, Paula took over)",0
sm_tslow:	dc.b	"Paula (AHI mode too slow: pick a low latency mode)",0
sm_tcpu:	dc.b	"Paula (AHI needs a 68040 or 68060)",0
sm_tpdrv:	dc.b	"Paula (an AHI Paula mode: Paula plays direct)",0
	even
	ENDC

	SECTION	sndmenudata,DATA
	cnop	0,4
	IFND	GBC_RTG
sm_drvtags:	dc.l	$80008065,sm_drv	; AHIDB_Driver
		dc.l	$8000007a,31		; AHIDB_BufferLen
		dc.l	0			; TAG_DONE
	ENDC
; the Sound menu's NewMenus (flags set by sm_flags); Juan's Sound Emulation goes after the title
; (sm_build)
sm_nm:		dc.b	1,0			; NM_TITLE
		dc.l	sm_tsound,0
		dc.w	0
		dc.l	0,0
		dc.b	2,0			; -----
		dc.l	$ffffffff,0
		dc.w	0
		dc.l	0,0
		dc.b	2,0			; Sound Output >
		dc.l	sm_tout,0
		dc.w	0
		dc.l	0,0
sm_nmpaula:	dc.b	3,0			; Paula (radio)
		dc.l	sm_tpaula,0
		dc.w	1
		dc.l	%10,0
sm_nmahi:	dc.b	3,0			; AHI (radio)
		dc.l	sm_tahiv,0
		dc.w	1
		dc.l	%01,0
sm_nmmode:	dc.b	2,0			; AHI Mode >
		dc.l	sm_tmode,0
		dc.w	0
		dc.l	0,0
		dc.b	3,0			; the info line
		dc.l	sm_info,0
		dc.w	SM_ITEMEN		; NM_ITEMDISABLED
		dc.l	0,0
		dc.b	3,0			; Pick AHI Mode...
		dc.l	sm_tpick,0
		dc.w	0
		dc.l	0,0
		dc.b	3,0			; Automatic
		dc.l	sm_tauto,0
		dc.w	0
		dc.l	0,0
sm_nmend:
; the picks (Juan's ControlMenuPick: PunterosMenu), by item, then sub-item
sm_table:	dc.l	SubMenuSound,ControlRET,sm_tbout,sm_tbmode
sm_tbout:	dc.l	sm_paula,sm_ahi
sm_tbmode:	dc.l	ControlRET,sm_mpick,sm_mauto
sm_tsound:	dc.b	"Sound  ",0		; as Juan's 'Options  '
sm_tout:	dc.b	"Sound Output",0
sm_tpaula:	dc.b	"Paula",0
sm_tahiv:	dc.b	"AHI",0
sm_tmode:	dc.b	"AHI Mode",0
sm_tpick:	dc.b	"Pick AHI Mode...",0
sm_tauto:	dc.b	"Automatic",0
	even

	SECTION	sndmenubss,BSS
	cnop	0,4
sm_mode:	ds.l	1		; the AHI mode ID, 0 = AHI Prefs' default
sm_wtold:	ds.l	1		; the window's title before "Sound: ..."
sm_font:	ds.l	1		; the menu's font while SmPick runs
sm_nmbuf:	ds.b	MainMenuMName0-MainMenuNewMenu0+(sm_nmend-sm_nm)+4*SM_NMSZ
	cnop	0,4
	IFND	GBC_DISPMENU
sm_opts:	ds.l	64		; Juan's Options handlers without Sound Emulation (AGA)
	ENDC
sm_tmp:		ds.b	64		; SmLabel's (SM_LABEL)
sm_info:	ds.b	SM_INFOW+2	; the info line
SM_TITLEMAX	=96
sm_title:	ds.b	SM_TITLEMAX
	IFNE	SM_TEST
sm_lgbuf:	ds.b	2048
	ENDC
sm_inited:	ds.b	1
sm_out:		ds.b	1		; Sound Output: 0 Paula, else AHI
	IFND	GBC_RTG
sm_hdmi:	ds.b	1		; AGA: the mode is the Emu68 HDMI driver's (sm_hdmichk)
sm_drv:		ds.b	32		; AHIDB_Driver's name (sm_hdmichk)
SM_PBUF		=1024
sm_pbuf:	ds.b	SM_PBUF		; ENV:Sys/ahi.prefs (sm_defmode)
	ENDC
sm_cpuok:	ds.b	1		; a 68040 or 68060 (and AHI in the program)
sm_ran:		ds.b	1		; a game ran on this visit (ahi.s HyVpPick, HyVpCont)
sm_slow:	ds.b	1		; AHI gave up with hooks on fewer than 1/4 of frames
sm_told:	ds.b	1		; the title says "Sound: ..."
sm_mdtold:	ds.b	1		; gbc_mdtold at the visit's start
	even

; ---- the AHI Mode submenu fits its text (z00p, 14 Dec 2026): the info line has no blanks after
; it; after LayoutMenus sm_fitk keeps GadTools' margin (the sub-items' width less the widest
; text); on every change sm_sync sets the sub-items' width to the widest text plus that margin
; (sm_fit), sm_place puts it at its item's right edge as far as the screen allows, then
; SetMenuStrip. Keep every register.
	SECTION	smfitcode,CODE
sm_fitk:
	movem.l	d0-d2/a0-a2/a6,-(sp)
	bsr.s	sm_modesub
	beq.s	.x
	bsr.s	sm_maxw
	move.w	8(a2),d0		; mi_Width
	sub.w	d2,d0
	move.w	d0,sm_fitkv
.x:	movem.l	(sp)+,d0-d2/a0-a2/a6
	rts
sm_fit:
	movem.l	d0-d2/a0-a2/a6,-(sp)
	tst.w	sm_fitkv
	bmi.s	.x			; not laid out yet
	bsr.s	sm_modesub
	beq.s	.x
	bsr.s	sm_maxw
	add.w	sm_fitkv,d2
.s:	move.w	d2,8(a2)		; every sub-item's width
	move.l	(a2),d0
	move.l	d0,a2
	bne.s	.s
.x:	movem.l	(sp)+,d0-d2/a0-a2/a6
	rts
; -> a2 = AHI Mode's first sub-item (Z: none), a6 = intuition
sm_modesub:
	move.l	_IntuitionBase,a6
	move.l	MainMenuMenus,d0
	beq.s	.z
	move.l	d0,a0
	move.w	#SM_C_MODE,d0
	jsr	-$90(a6)		; ItemAddress
	tst.l	d0
	beq.s	.z
	move.l	d0,a0
	move.l	28(a0),d0		; mi_SubItem
	move.l	d0,a2
	rts
.z:	moveq	#0,d0
	rts
; a2 = the first sub-item, a6 = intuition -> d2.w = the widest text. Keeps a2.
sm_maxw:
	moveq	#0,d2
	move.l	a2,-(sp)
.i:	move.l	18(a2),d0		; mi_ItemFill
	beq.s	.n
	move.l	d0,a0
	move.l	a2,-(sp)
	jsr	-330(a6)		; IntuiTextLength
	move.l	(sp)+,a2
	cmp.w	d2,d0
	ble.s	.n
	move.w	d0,d2
.n:	move.l	(a2),d0			; mi_NextItem
	move.l	d0,a2
	bne.s	.i
	move.l	(sp)+,a2
	rts
	SECTION	smfitdata,DATA
sm_fitkv:	dc.w	-1		; GadTools' margin, -1 = not laid out yet
