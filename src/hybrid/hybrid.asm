; AmiGameBoy hybrid (stage 1): Wzonka-Lad's engine driving Juan's AGA renderer.
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING). The engine
; files come from Wzonka-Lad 1.03 by Ville Helin (later fixes: Ventzislav Tzvetkov); the renderer
; (juan_video.s) from AmiGameBoy 1.0 by Juan Antonio Gomez Galvez.
;
; Test build with the cartridge inside, no menu yet (docs/design-hybrid.md 3.3, 11):
;   sh build.sh hybrid ROM [out]      VASMDEFS="-DAutoExit=600" to leave after 600 frames
;
; The engine is the main loop. At LY 144 (hybrid_frame) we wait for the Amiga VBL, build
; the display from VRAM, OAM and the per-line register log (Juan's frame tick), read the
; pads and go back to the engine, which runs lines 144-153 and 0-143. At the start of
; LY 0 (hybrid_line0) the register state for the top of the next picture is taken.
; Register writes that Juan's renderer logs per line ($FF40/42/43/47/4A/4B) and tile data
; writes ($8000-$97FF, dirty marks) go through our handlers in Wzonka's write table.

GAMEBOY_DEBUG	=0
GAMEBOY_SERIAL	=0
Z80_MODE	=0
HYBRID		=1
ColorDebug	=1		; Juan: 0 colours the copper-compiled lines
	IFND	HY_WITH_BEZEL		; 1.0 ships without the bezel and the tint (left for
	IFND	NO_BEZEL		; 1.1, screen surround only); -DHY_WITH_BEZEL builds them
NO_BEZEL	SET	1
	ENDC
	IFND	NO_TINT
NO_TINT		SET	1
	ENDC
	ENDC
	IFND	NO_BEZEL		; the optional bezel and the LCD tint (bezel.s): the
HY_BEZHOOK	SET	1		; call in the palette set-up is there for either
	ENDC
	IFND	NO_TINT
HY_BEZHOOK	SET	1
	ENDC
INPUT_OK	=0
INPUT_GBS_LOAD	=1
INPUT_GBS_SAVE	=2
INPUT_HALT	=3

	IFND	AutoExit
AutoExit	=0
	ENDC
	IFND	HY_VBLFRAMES
HY_VBLFRAMES	=78411		; Game Boy frames per PAL VBL, 16.16 (59.7275 / 49.92)
	ENDC
	IFD	HY_SYNCLOG
SYNCEV	MACRO				; test (pacing.s): \1 = type, \2 = info (a word, not d0/a0)
	move.l	d0,-(sp)
	move.l	a0,-(sp)
	move.w	\2,-(sp)
	moveq	#\1,d0
	jsr	hy_slev
	addq.l	#2,sp
	move.l	(sp)+,a0
	move.l	(sp)+,d0
	ENDM
	ENDC

; ---- Paula's voice registers (sound.s, ahi.s, menu.s, HyVBL): HY_A1T (test builds) keeps a
; copy of each voice's AUDxLC/LEN/PER/VOL in A1tPSh and of the audio DMA bits in A1tPDma
; (a1t.s), for its per-frame sound log; otherwise each macro is just the write
PAULAW	MACRO		; \1 = the voice's base (An, from C_VOICE or HyVpBase), \2 = the write
	\2
	IFD	HY_A1T
	pea	(\1)		; (pea, suba, adda, movea: the flags stay the write's)
	IFD	HY_AHI
	suba.l	HyVpBase,\1
	ELSE
	suba.l	#$dff0a0,\1
	ENDC
	adda.l	#A1tPSh,\1
	\2
	movea.l	(sp)+,\1
	ENDC
	ENDM
PAULAA	MACRO		; \1 = size, \2 = source, \3 = Paula's address ($DFF0A0-$DFF0DF)
	move.\1	\2,\3
	IFD	HY_A1T
	move.\1	\2,A1tPSh+\3-$dff0a0
	ENDC
	ENDM
PAULAD	MACRO		; \1 = the DMACON value (audio bits 0-3, set/clear bit 15)
	move.w	#\1,$dff096
	IFD	HY_A1T
	move.w	ccr,-(sp)
	IFNE	(\1)&$8000
	or.w	#(\1)&15,A1tPDma
	ELSE
	and.w	#~((\1)&15),A1tPDma
	ENDC
	move.w	(sp)+,ccr
	ENDC
	ENDM
	IFND	HY_MAXSKIP
HY_MAXSKIP	=3		; pictures skipped in a row at most
	ENDC
	IFND	HY_PACELINE
HY_PACELINE	=190		; NO_SNDPACE off: earliest beam line for a skipped frame
	ENDC

	IFD	HY_MENU
NO_WBSTART	=1		; Juan's menu takes the Workbench message
	IFD	GBC_RENDER		; the colour menu build: mono carts through the chunky
	IFND	GBC_AGA			; renderer too (gbc_line.s); not on AGA, where mono
GBC_DMG		SET	1		; carts keep Juan's display (gbc_aga.s)
	ENDC
	ENDC
	ENDC
	IFD	GBC_AGA			; colour on the AGA display: the chunky renderer + c2p
	IFND	GBC_RENDER
	FAIL	"GBC_AGA needs HY_GBC and GBC_RENDER"
	ENDC
	IFD	GBC_RTG
	FAIL	"GBC_AGA or GBC_RTG, not both"
	ENDC
	ENDC
	IFD	SGB			; Super Game Boy (2.3 candidate, RTG program only; sgb.s): all of it
	IFND	SGB_PKT
SGB_PKT		SET	1		; packets, MLT_REQ, palette and attribute commands
	ENDC
	IFND	SGB_COL
SGB_COL		SET	1		; mono carts in the block colours, MASK_EN
	ENDC
	IFND	SGB_BORD
SGB_BORD	SET	1		; the border (CHR_TRN, PCT_TRN)
	ENDC
	IFND	SGB_BFIT
SGB_BFIT	SET	1		; the whole border on the screen (a smaller scale when needed)
	ENDC
	IFND	SGB_OPT
SGB_OPT		SET	1		; "Super Game Boy = Auto|Off" in AmiGameBoy.config
	ENDC
	IFND	SGB_MENU
SGB_MENU	SET	1		; its Options menu tick
	ENDC
	IFND	SGB_DUAL
SGB_DUAL	SET	1		; dual .gbc carts ($80) with Super Game Boy extras run as on an SGB
	ENDC
	ENDC
	IFD	SGB_AGA			; Super Game Boy on the AGA program's colour display (27 Nov 2026,
	IFND	GBC_AGA			; sgbaga.s): packets, block palettes, border, option and tick;
	FAIL	"SGB_AGA needs GBC_AGA (the AGA colour program)"
	ENDC				; SGB mono carts through the line renderer's DMG path
	IFND	GBC_DMG
GBC_DMG		SET	1
	ENDC
	IFND	SGB_PKT
SGB_PKT		SET	1
	ENDC
	IFND	SGB_COL
SGB_COL		SET	1
	ENDC
	IFND	SGB_BORD
SGB_BORD	SET	1
	ENDC
	IFND	SGB_OPT
SGB_OPT		SET	1
	ENDC
	IFD	GBC_CCMENU
	IFND	SGB_MENU
SGB_MENU	SET	1
	ENDC
	ENDC
	IFND	SGB_DUAL
SGB_DUAL	SET	1
	ENDC
	IFD	SGB_BFIT
	FAIL	"SGB_BFIT is RTG only"
	ENDC
	ENDC
	IFD	SGB_P2			; two-player Super Game Boy games: port 1 is player 2 (sgb.s sgb_pads).
	IFD	SGB_PKT			; Only with SGB_PKT (the RTG program); ignored in the others, which
SGB_2P		SET	1		; build.sh rel gives the same switches
	IFND	HY_CD32KIT
	FAIL	"SGB_P2 needs HY_CD32KIT (cd32read)"
	ENDC
	ENDC
	ENDC
	IFD	SGB_PKT
	IFND	GBC_RTG
	IFND	SGB_AGA
	FAIL	"SGB_PKT needs GBC_RTG or SGB_AGA"
	ENDC
	ENDC
	IFND	GBC_DMG
	FAIL	"SGB_PKT needs GBC_DMG (the hymenu build, or -DGBC_DMG)"
	ENDC
	ENDC
	IFD	SGB_DUAL
	IFND	SGB_PKT
	FAIL	"SGB_DUAL needs SGB_PKT"
	ENDC
	ENDC
	IFD	SGB_COL
	IFND	SGB_PKT
	FAIL	"SGB_COL needs SGB_PKT"
	ENDC
	ENDC
	IFD	SGB_BORD
	IFND	SGB_PKT
	FAIL	"SGB_BORD needs SGB_PKT"
	ENDC
	ENDC
	IFD	SGB_BFIT
	IFND	SGB_BORD
	FAIL	"SGB_BFIT needs SGB_BORD"
	ENDC
	ENDC
	IFD	SGB_OPT
	IFND	SGB_PKT
	FAIL	"SGB_OPT needs SGB_PKT"
	ENDC
	IFND	GBC_RBEZ
	IFND	SGB_AGA			; (SGB_AGA: its own, sgb_acfg)
	FAIL	"SGB_OPT needs GBC_RBEZ (its config reader)"
	ENDC
	ENDC
	ENDC
	IFD	SGB_MENU
	IFND	SGB_OPT
	FAIL	"SGB_MENU needs SGB_OPT"
	ENDC
	IFND	GBC_CCMENU
	FAIL	"SGB_MENU needs GBC_RMENU and GBC_CCMENU (the item after them)"
	ENDC
	IFND	GBC_RMENU
	IFND	SGB_AGA			; (AGA: after LCD Colours alone)
	FAIL	"SGB_MENU needs GBC_RMENU and GBC_CCMENU (the item after them)"
	ENDC
	ENDC
	ENDC
; exec / dos offsets
AllocMem	=-198
FreeMem		=-210
OpenLibrary	=-552
CloseLibrary	=-414
CacheClearU	=-636
	IFND	NO_WBSTART
Forbid		=-132
FindTask	=-294
GetMsg		=-372
ReplyMsg	=-378
WaitPort	=-384
	ENDC
dosOpen		=-30
dosClose	=-36
dosWrite	=-48
MEMF_PUBLIC	=1
MEMF_CLEAR	=$10000
MODE_NEWFILE	=1006

	SECTION	hybrid,CODE

	IFD	HY_MENU			; one program: Juan's menu, the engine behind Power On
	include	"menu.s"
	ELSE
Start:	movem.l	d2-d7/a2-a6,-(sp)
	move.l	sp,HySP
	move.l	4.w,a6
	move.l	a6,exec_base
	IFND	NO_WBSTART		; started from an icon: take Workbench's message
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,a2
	tst.l	$ac(a2)			; pr_CLI
	bne.s	.cli
	lea	$5c(a2),a0		; pr_MsgPort
	jsr	WaitPort(a6)
	lea	$5c(a2),a0
	jsr	GetMsg(a6)
	move.l	d0,HyWBMsg
.cli:
	ENDC
	lea	HyDosName,a1
	moveq	#36,d0
	jsr	OpenLibrary(a6)
	move.l	d0,HyDosBase
	beq.w	.fail

; memory: Game Boy space is our static block (Juan's renderer addresses VRAM and the
; registers absolutely); write table, battery banks and ROM images are allocated
	move.l	#GBMEM,gb_memory
	move.l	#$40000,d0
	bsr.w	HyAlloc
	move.l	d0,gb_mem_jumps
	beq.w	.fail
	move.l	#131072+$2000,d0
	bsr.w	HyAlloc
	move.l	d0,memory_banks
	beq.w	.fail
	move.l	#EmbedCartEnd-EmbedCart,d0
	move.l	d0,file_length
	add.l	d0,d0
	bsr.w	HyAlloc
	move.l	d0,rom_32k
	beq.w	.fail
	move.l	#EmbedCart,cartridge_data

; header: bank masks and MBC3 flag (from Wzonka's do_info)
	lea	EmbedCart,a0
	moveq	#0,d0
	move.b	$148(a0),d0
	cmp.w	#9,d0
	bcs.s	.romok
	moveq	#8,d0
.romok:	lea	rom_banks_list,a1
	move.l	(a1,d0.w*4),rom_banks_mask
	moveq	#0,d0
	move.b	$149(a0),d0
	cmp.w	#5,d0
	bcs.s	.ramok
	moveq	#4,d0
.ramok:	moveq	#0,d1
	lea	ram_banks_list,a1
	move.b	(a1,d0.w),d1
	move.l	d1,ram_banks
	lea	ram_banks_mask_list,a1
	move.b	(a1,d0.w),d1
	move.l	d1,ram_banks_mask
	clr.b	mbc3_existence
	move.b	$147(a0),d0
	cmp.b	#$f,d0
	bcs.s	.nomb3
	cmp.b	#$13,d0
	bhi.s	.nomb3
	move.b	#1,mbc3_existence
.nomb3:
	bsr.w	gg_patch_apply		; ROM images (Wzonka)
	tst.l	d0
	bne.w	.fail
	move.l	cartridge,a0
	bsr.w	compute_jmp_lst		; write table (Wzonka)
	bsr.w	HyPatchWrites		; our handlers for the renderer
	IFD	SGB_GAME		; this cart named in "Super Game Boy Off =" (sgbgame.s)
	jsr	sgb_gamechk
	ENDC
	IFD	HY_GBC			; Game Boy Color: CGB registers (gbc.s), the line renderer
	move.l	gb_mem_jumps,a0
	jsr	gbc_install
	IFD	GBC_RENDER
	jsr	gbc_line_init
	ENDC
	IFD	GBC_AGA
	jsr	gbc_aga_init
	ENDC
	ENDC
	IFD	SGB_PKT			; Super Game Boy carts (sgb.s)
	move.l	gb_mem_jumps,a0
	jsr	sgb_install
	ENDC

	IFND	NO_SOUND
	clr.b	snd_quality		; per-line hook on: Paula sound (sound.s)
	ELSE
	move.b	#1,snd_quality		; no AHI envelope sweeps
	ENDC
	move.b	#1,old_refresh		; Wzonka draws nothing
	move.b	#$ff,refresh_scanline
	clr.b	input_status

; Juan's set-up, as GameBoyEmul and Z80 do with the default prefs (joystick, grey)
	jsr	InitSistema
	move.l	#LeeJoyStick,JoyControlRut
	IFD	HY_BEZHOOK		; (the same 20 bytes) grey, then tint and bezel (bezel.s)
	lea	PaletaGrey,a0
	jsr	HyBezPrefs
	move.l	(a0),GBPaleta+4
	nop
	ELSE
	move.l	PaletaGrey,GBPaleta
	move.l	PaletaGrey+4,GBPaleta+4
	ENDC
	IFD	HY_TESTPAL		; test: shades 0-3 red, green, blue, black (hue survives display gain)
	move.l	#$0f0000f0,GBPaleta
	move.l	#$000f0000,GBPaleta+4
	ENDC
	lea	Regs,a3
	move.l	#-1,EstadoJoy(a3)
	move.l	#-1,EstadoKeys(a3)
	lea	Sprit0,a0
	move.w	#(OTRSPR*4/4)-1,d0
	jsr	BorraMem
	lea	SprGfx0Fast,a0
	move.w	#(OTRSPR*4/4)-1,d0
	jsr	BorraMem
	move.w	#$20,$dff1dc		; PAL, as the menu's screen mode 0

	move.l	4.w,a6
	jsr	CacheClearU(a6)
	IFD	GBC_RTG			; test: the 16-bit Picasso96 screen, OS alive (gbc_rtg.s)
	jsr	gbc_rtg_open
	ENDC
	jsr	CongelaAMIGA		; take the machine (VBL vector -> HyVBL)
	IFD	GBC_RTG
	tst.b	gbc_rtg_on		; RTG: nothing of the display from chip RAM
	beq.s	.nortg
	move.w	#$01a0,$dff096		; BPLEN, COPEN, SPREN off
	move.w	#$0000,$dff180
	move.w	#$0200,$dff100
.nortg:
	ENDC
	IFD	GBC_AGA			; a colour cart: the AGA colour display (gbc_aga.s)
	jsr	gbc_aga_on
	ENDC
	IFND	NO_SOUND
	bsr.w	HySndInit		; Paula voices on, silent
	ENDC
	move.w	#$7fff,$dff09c
	move.w	#$c020,$dff09a		; VBL only
	bra.w	run_cartridge		; never returns; leaves through HyExit

.fail:	moveq	#20,d0
	bra.w	HyFinish
	ENDC

	IFD	HY_HOLD
HyHoldMsg:	dc.b	"HOLD",13,10,0
	even
	IFD	HY_DBGPAL
HyDbgBuf:	ds.b	64
	ENDC
	IFD	HY_DBGVRAM
; d1 bytes from a1 (a1 advances) to the serial port in hex, then CR LF. Uses d0-d3.
HyHexLine:
	subq.w	#1,d1
.b:	move.b	(a1)+,d0
	moveq	#2-1,d2
.n:	rol.b	#4,d0
	move.b	d0,d3
	and.w	#$f,d3
	add.b	#'0',d3
	cmp.b	#'9',d3
	bls.s	.d
	addq.b	#7,d3
.d:	bsr.s	HySerOut
	dbra	d2,.n
	dbra	d1,.b
	moveq	#13,d3
	bsr.s	HySerOut
	moveq	#10,d3
HySerOut:				; d3.b to the serial port
.t:	btst	#13-8,$dff018		; SERDATR TBE
	beq.s	.t
	and.w	#$ff,d3
	or.w	#$100,d3		; stop bit
	move.w	d3,$dff030
	rts
	ENDC
	ENDC

	IFD	HY_PRESS
	IFEQ	HY_PRESS-4
HyPressDir:	dc.b	$ff		; this frame's directions, low active
	even
; HyFrames first, last, buttons (A 1, B 2, Select 4, Start 8), directions (Right 1, Left 2,
; Up 4, Down 8), in frame order. Dangan GB2: title, menu, select (left), profile, stage 1
; (the same presses as the Mesen reference run, 17 Nov 2026).
HyPressTab:
	IFD	HY_PRESSINC		; test: another table, build/presstab.i (not in git)
	include	"../../build/presstab.i"
	ELSE
	dc.w	700,706
	dc.b	8,0
	dc.w	1000,1006
	dc.b	1,0
	dc.w	1300,1306
	dc.b	0,2
	dc.w	1500,1506
	dc.b	1,0
	dc.w	1800,1806
	dc.b	1,0
	dc.w	2100,2106
	dc.b	1,0
	dc.w	2400,2406
	dc.b	1,0
	dc.w	0
	ENDC
	ENDC
	ENDC

; ---- level 3: count Amiga frames
	cnop	0,4
HyVBL:	btst	#5,$dff01f
	beq.s	.x
	addq.l	#1,HyVblN
	IFD	HY_RTGWATCH		; test: where RTG play sticks (rtgwatch.s)
	jsr	gbc_wdog
	ENDC
	IFD	HY_RTGTHAW		; RTG: the OS's pending software interrupts run each VBL
	tst.b	gbc_rtg_on
	beq.s	.nth
	move.w	#$8004,$dff09c
.nth:
	ENDC
	IFD	HY_AHI			; AHI plays (ahi.s): the OS's software interrupts run each VBL
	tst.b	AhiPlay
	beq.s	.nsw
	move.w	#$8004,$dff09c
.nsw:
	ENDC
	IFD	GBC_AGA			; the colour display's flip: the copper on the new list
	tst.b	gbc_apend
	beq.s	.nf
	move.l	gbc_apcop,$dff080
	move.w	#0,$dff088
	sf	gbc_apend
.nf:
	ENDC
	IFND	NO_SOUND
	IFD	HY_AHI			; (Paula's voices only: ahi.s)
	tst.b	HyVpOn
	bne.s	.x
	ENDC
	tst.b	HySndPend		; noise sample switch: voice 3 DMA back on
	beq.s	.x
	subq.b	#1,HySndPend
	bne.s	.x
	PAULAD	$8008
	ENDC
.x:	move.w	#$0070,$dff09c
	move.w	#$0070,$dff09c
	nop
	rte

	IFD	GBC_RENDER
	IFND	NO_FRAMESKIP
; ---- GBC_RENDER: the next frame's picture is sure to be skipped when the credit is two frames
; or more ahead now (it only grows until that frame's end takes one) and the skip cap allows
; it; then its lines are not drawn (gbc_lineoff, gbc_hblank). With AutoExit the last frame is
; always drawn (its picture is the one saved). Keeps every register.
GbcLineOff:
	sf	gbc_lineoff
	cmp.l	#$20000,HyCreditF
	blt.s	.x
	cmp.b	#HY_MAXSKIP,HySkipRun
	bcc.s	.x
	IFNE	AutoExit
	move.l	d0,-(sp)
	move.l	HyFrames,d0
	addq.l	#1,d0
	cmp.l	#AutoExit,d0
	movem.l	(sp)+,d0		; (movem: the flags stay)
	bcc.s	.x
	ENDC
	IFD	HY_A1T			; test: snapshot frames and the case's last frame (a1t.s)
	jsr	A1tDraw
	tst.b	A1tDrawF
	bne.s	.x
	ENDC
	st	gbc_lineoff
.x:	rts
	ENDC
	ENDC

; ---- engine hook at the start of LY 144 (all registers preserved)
; Pacing (docs/design-hybrid.md 3.3, frame skipping): the game clock runs off the Amiga
; VBL count, each VBL earning HY_VBLFRAMES/65536 Game Boy frames of time (credit). At
; each frame end one frame is spent. A frame is drawn right after a VBL (Juan's copper
; list is single-buffered); when the credit says we are a frame or more behind, the
; picture is skipped instead, at most HY_MAXSKIP in a row (then the game slows down).
; NO_FRAMESKIP: draw every frame after a VBL (the game runs at the screen rate).
hybrid_frame:
	movem.l	d0-d7/a0-a6,-(sp)
	IFD	HY_SYNCLOG		; test: LY 144 reached (the sound and frame-end work next)
	IFD	HY_SLAHI		; test: the AHI counters (sndahi.s) as the info
	SYNCEV	10,SaHooks+2
	ELSE
	SYNCEV	10,HyFrames+2
	ENDC
	ENDC
	IFD	HY_AHI			; the Game Boy frame's sound to AHI (ahi.s)
	jsr	AhiFrameEnd
	ENDC
	IFD	GBC_APROF		; test rows: the engine's lap (gbc_aga.s)
	jsr	gbc_qeng
	ENDC
	IFD	GBC_RENDER
	jsr	gbc_frame_end		; LCD off all frame: white
	ENDC
	IFD	SGB_PKT			; Super Game Boy: VRAM transfers, the border (sgb.s)
	jsr	sgb_frame
	ENDC
	IFD	HY_PCLOG		; test: the CPU at each frame end, GB:AmiGB.pcl at AutoExit
	jsr	HyPcLog
	ENDC
	IFD	HY_A1T			; test: a snapshot at the case's frames (a1t.s)
	jsr	A1tSnap
	jsr	A1tSndLog
	ENDC
	IFD	HY_FRAMELOG
	bsr.w	HyFLogAdd
	ENDC
	IFD	HY_SYNCLOG		; test: the frame's end (pacing.s)
	SYNCEV	1,HyFrames+2
	ENDC
	IFND	NO_SOUND
	tst.l	HyFrames		; first frame: NR52 channel bits from our channels
	bpl.s	.snd1			; (the post-boot values say channel 1 is on; HY_BOOTCH1: it is)
	bsr.w	HySndStatus
.snd1:
	ENDC
	IFD	HY_HOLD			; test grabs: no pacing, draw every frame at once
	bra.w	.now
	ENDC
	IFD	HY_DISPPACE		; test (RTG, double buffer): the display paces the pictures:
	tst.b	gbc_rdbuf		; no chipset VBL wait, every picture drawn, ScrollVPort
	beq.s	.nodp			; waits for the display's vertical blank (one Game Boy
	tst.b	gbc_rtg_on		; frame a display frame; docs/jitter-log.md)
	beq.s	.nodp
	IFD	HY_DPAUTO		; 2.8: only on a display found to run at 60 Hz (gbc_dpcal), with
	tst.b	gbc_rdp60		; Pacing = 60 Hz; otherwise the chipset paces, as in 2.7
	beq.w	.nodp
	IFD	HY_PACEOPT
	tst.b	hy_60on
	beq.w	.nodp
	ENDC
	ENDC
	IFD	HY_DPNOCATCH
	bra.w	.now
	ELSE
	tst.b	gbc_rdpbh		; a flip took two display frames or more: the game is
	beq.w	.now			; behind, so this picture is skipped (its sound made)
	subq.b	#1,gbc_rdpbh
	addq.l	#1,HySkipped
	IFD	HY_SYNCLOG
	SYNCEV	4,HyCreditF
	ENDC
	lea	TabRasCMDS,a0		; drop this frame's register log
	moveq	#144/4-1,d0
.dpc:	clr.l	(a0)+
	dbra	d0,.dpc
	bra.w	.drawn
	ENDC
.nodp:
	ENDC
	IFD	NO_FRAMESKIP
.wait:	move.l	HyVblN,d0
	cmp.l	HyVblSeen,d0
	beq.s	.wait
	move.l	d0,HyVblSeen
	ELSE
	bsr.w	HyCredit
	sub.l	#$10000,HyCreditF	; this frame's time
	cmp.l	#$10000,HyCreditF	; still a frame or more behind?
	blt.s	.draw
	cmp.b	#HY_MAXSKIP,HySkipRun
	bcc.s	.draw
	addq.b	#1,HySkipRun		; skip the picture
	addq.l	#1,HySkipped
	IFD	HY_SYNCLOG
	SYNCEV	4,HyCreditF
	ENDC
	lea	TabRasCMDS,a0		; drop this frame's register log
	moveq	#144/4-1,d0
.clr:	clr.l	(a0)+
	dbra	d0,.clr
	IFND	NO_SOUND
	IFND	NO_SNDPACE		; sound: a skipped frame in the same Amiga frame as the
	cmp.l	#$20000,HyCreditF	; last drawn one would run right behind it, two Game
	bge.s	.nopace			; Boy frames of sound writes in a millisecond on a
.pace:	move.l	HyVblN,d0		; fast machine. Unless behind, start it from line
	cmp.l	HyVblDrawn,d0		; HY_PACELINE (between this and the next drawn
	bne.s	.nopace			; frame) or the next VBL, whichever comes first.
	move.l	$dff004,d0
	lsr.l	#8,d0
	and.w	#$1ff,d0
	cmp.w	#HY_PACELINE,d0
	bcs.s	.pace
.nopace:
	ENDC
	ENDC
	bra.w	.drawn
.draw:	sf	HySkipRun
	IFD	GBC_APROF		; test rows: the wait starts
	jsr	gbc_qwt0
	ENDC
	IFD	HY_IDLE			; test: beam lines spent waiting to draw (spare time)
	move.l	$dff004,d0
	lsr.l	#8,d0
	and.l	#$1ff,d0
	move.l	d0,HyIdle0
	ENDC
	IFND	NO_BEAMDRAW		; behind (skip cap reached): no VBL wait, draw as soon
	cmp.l	#$10000,HyCreditF	; as the beam is out of the Game Boy picture
	blt.s	.vbl			; (lines $48-$D7) with time to finish before it
.beam:	move.l	$dff004,d0		; (a build is ~35 lines; a full redraw tears once)
	lsr.l	#8,d0
	and.w	#$1ff,d0
	cmp.w	#FINSPR,d0
	bcc.s	.go
	cmp.w	#$10,d0
	bcs.s	.go
	bra.s	.beam
.vbl:
	ENDC
	move.l	HyVblN,d0		; draw just after a VBL
.wait:	cmp.l	HyVblN,d0
	beq.s	.wait
.go:
	IFD	GBC_APROF		; test rows: ... and ends
	jsr	gbc_qwt1
	ENDC
	IFD	HY_IDLE
	move.l	$dff004,d0
	lsr.l	#8,d0
	and.l	#$1ff,d0
	sub.l	HyIdle0,d0
	bpl.s	.ipos
	add.l	#313,d0
.ipos:	add.l	d0,HyIdleSum
	ENDC
	bsr.w	HyCredit
	cmp.l	#$30000,HyCreditF	; slower than the game: do not run
	ble.s	.ok			; ahead later to catch up
	move.l	#$30000,HyCreditF
.ok:
	IFND	NO_SOUND
	IFND	NO_SNDPACE
	move.l	HyVblN,HyVblDrawn	; Amiga frame of this picture
	ENDC
	ENDC
	ENDC
.now:
	IFD	HY_SYNCLOG
	SYNCEV	2,HyCreditF
	ENDC
	IFD	HY_PROF			; test: beam lines spent in the build (max, total)
	bsr.w	HyBeam
	move.l	d0,-(sp)
	ENDC
	IFD	GBC_RTG
	jsr	gbc_rtg_show		; test: the GBC frame to the RTG screen
	ELSE
	IFD	GBC_AGA			; a colour cart: c2p to the AGA colour display
	tst.b	gbc_aga_onf
	beq.s	.juan
	jsr	gbc_aga_show
	bra.s	.shown
.juan:
	ENDC
	IFD	HY_WYSTAT		; test: does HY_WYLINE change this picture (wyline.s)
	jsr	HyWyStat
	ENDC
	jsr	HyBuild			; Juan's frame tick: copper, tiles, OBJs, palette
	IFD	GBC_AGA
.shown:
	ENDC
	ENDC
	IFD	HY_SYNCLOG
	SYNCEV	3,HyFrames+2
	ENDC
	IFD	HY_PROF
	bsr.w	HyBeam
	sub.l	(sp)+,d0
	bpl.s	.pos
	add.l	#313,d0
.pos:	add.l	d0,HyBuildSum
	cmp.l	HyBuildMax,d0
	bls.s	.nomax
	move.l	d0,HyBuildMax
.nomax:
	ENDC
.drawn:
	IFD	HY_AHI			; the next frame's sound: SaPoll, SaFrame (ahi.s)
	jsr	AhiFrameNext
	ENDC
	IFD	SGB_2P			; two players asked for: port 1 too, the CD32 reads first (sgb.s)
	jsr	sgb_pads
	ELSE
	jsr	HyPads
	ENDC
	lea	Regs,a3
	IFND	NO_CD32			; CD32 pad in port 2 (a plain joystick reads as no pad)
	moveq	#2,d0
	bsr.w	ReadCD32Pads		; d0: 1 = pressed: blue red yellow green R L play
	IFD	HY_PADFAKE		; test: these pad buttons for 6 frames in every 100
	move.l	HyFrames,d1
	divu.w	#100,d1
	swap	d1
	cmp.w	#6,d1
	bcc.s	.nofake
	moveq	#HY_PADFAKE,d0
.nofake:
	ENDC
	move.b	d0,d1
	and.b	#$30,d1			; a shoulder held with Play: quit
	beq.s	.cdnoq
	btst	#6,d0
	beq.s	.cdnoq
	st	SalirMenu(a3)
.cdnoq:
	IFND	NO_PADMAP		; buttons through the table (padcfg.s). Filled to the
	jsr	HyPadApply		; old code's 50 bytes: the engine behind keeps its
	bra.s	.cd4			; place (68030 instruction cache, as NO_IDLEPAD)
	ds.b	50-8
.cd4:
	ELSE
	moveq	#0,d1
	btst	#1,d0			; red = A
	beq.s	.cd1
	bset	#0,d1
.cd1:	btst	#0,d0			; blue = B
	beq.s	.cd2
	bset	#1,d1
.cd2:	move.b	d0,d2			; green or yellow = Select
	and.b	#$0c,d2
	beq.s	.cd3
	bset	#2,d1
.cd3:	btst	#6,d0			; play = Start
	beq.s	.cd4
	bset	#3,d1
.cd4:	not.b	d1
	and.b	d1,EstadoJoy+1(a3)	; low active, on top of the joystick and keys
	ENDC
	ENDC
	move.b	EstadoJoy+1(a3),d0	; buttons, low active: A B Select Start
	or.b	#$f0,d0
	move.b	d0,buttons_byte
	IFD	HY_PRESS
	IFEQ	HY_PRESS-4		; test: the presses in HyPressTab (a menu path to a stage)
	move.l	a0,-(sp)
	st	HyPressDir		; nothing pressed (low active)
	move.l	HyFrames,d0
	IFD	HY_A1T			; test: the case file's presses (a1t.s)
	lea	A1tFile+80,a0
	ELSE
	lea	HyPressTab,a0
	ENDC
.ptab:	move.w	(a0)+,d2		; first frame, 0 = end of the table
	beq.s	.ptx
	cmp.w	d2,d0
	bcs.s	.ptx			; the table is in frame order
	cmp.w	(a0)+,d0		; last frame
	bhi.s	.pnext
	move.b	(a0),d2			; buttons to press (bits low active: A B Select Start)
	not.b	d2
	and.b	d2,buttons_byte
	move.b	1(a0),d2		; directions (Right Left Up Down)
	not.b	d2
	and.b	d2,HyPressDir
.pnext:	addq.l	#2,a0
	bra.s	.ptab
.ptx:	move.l	(sp)+,a0
	ELSE
	IFD	HY_PRESS		; test: Start for 6 frames in every 200 up to frame 1200
	move.l	HyFrames,d0		; (gets past title screens for grabs); HY_PRESS=2:
	IFEQ	HY_PRESS-3		; Start and A for 6 in every 100 up to 2400;
	sub.l	#2400,d0		; HY_PRESS=3: Start and A for 6 in every 150
	bcs.s	.nopr			; from 2400 to 6000 (Chantey's house room)
	cmp.l	#3600,d0
	bcc.s	.nopr
	divu.w	#150,d0
	ELSE
	IFEQ	HY_PRESS-2
	cmp.l	#2400,d0
	bcc.s	.nopr
	divu.w	#100,d0
	ELSE
	cmp.l	#1200,d0
	bcc.s	.nopr
	divu.w	#200,d0
	ENDC
	ENDC
	swap	d0
	cmp.w	#6,d0
	bcc.s	.nopr
	bclr	#3,buttons_byte
	IFGE	HY_PRESS-2
	bclr	#0,buttons_byte
	ENDC
.nopr:
	ENDC
	ENDC
	ENDC
	move.b	EstadoJoy+2(a3),d0	; directions: Right Left Up Down
	or.b	#$f0,d0
	IFD	HY_PRESS
	IFEQ	HY_PRESS-4
	and.b	HyPressDir,d0
	ENDC
	ENDC
	move.b	d0,directions_byte
	addq.l	#1,HyFrames
	IFD	GBC_RENDER
	IFND	NO_FRAMESKIP
	IFND	HY_HOLD
	IFND	GBC_ALLLINES		; test: draw every frame's lines (renderer timing)
	bsr.w	GbcLineOff
	ENDC
	ENDC
	ENDC
	ENDC
	IFD	HY_HOLD			; test: show frame HY_HOLD and stop there (grabs)
	cmp.l	#HY_HOLD+1,HyFrames	; +1: the spike's frame 0 ends at the second LY 144 (as Mesen)
	IFD	HY_DBGPAL
HY_HOLDW	SET	1
	ENDC
	IFD	HY_DBGRGB
HY_HOLDW	SET	1
	ENDC
	IFD	HY_HOLDW
	bcs.w	.run
	ELSE
	bcs.s	.run
	ENDC
.hold:	lea	HyHoldMsg(pc),a0	; tell uaerun --serial-until HOLD
	IFD	HY_DBGPAL		; test: GBPaleta (8 bytes), BGP, HyPal0 in hex, then HOLD
	lea	HyDbgBuf+40,a2
	move.l	GBPaleta,(a2)
	move.l	GBPaleta+4,4(a2)
	move.b	RRAM+$1f47,8(a2)
	move.b	HyPal0,9(a2)
	lea	HyDbgBuf,a1
	moveq	#10-1,d1
.db:	move.b	(a2)+,d0
	moveq	#2-1,d2
.dn:	rol.b	#4,d0
	move.b	d0,d3
	and.b	#$f,d3
	add.b	#'0',d3
	cmp.b	#'9',d3
	bls.s	.dd
	addq.b	#7,d3
.dd:	move.b	d3,(a1)+
	dbra	d2,.dn
	dbra	d1,.db
	move.b	#' ',(a1)+
.dh:	move.b	(a0)+,(a1)+		; then HOLD
	bne.s	.dh
	lea	HyDbgBuf,a0
	ENDC
	move.w	#372,$dff032		; SERPER: 9600 baud (PAL)
	IFD	HY_DBGVRAM		; test: "IO" + $FF40-$FF4F + VBK, then gbc_vram (both banks),
	move.w	#30,$dff032		; 32 bytes a line in hex, then HOLD (115200 baud)
	lea	RRAM+$1f40,a1
	moveq	#16,d1
	bsr.w	HyHexLine
	lea	gbc_vbk,a1
	moveq	#1,d1
	bsr.w	HyHexLine
	lea	gbc_vram,a1
	move.w	#16384/32-1,d4
.vl:	moveq	#32,d1
	bsr.w	HyHexLine
	dbra	d4,.vl
	IFD	HY_DBGRGB		; then palette RAM (BG, OBJ: 4 lines) and gbc_rgb (4 lines)
	lea	gbc_bgpal,a1
	moveq	#4-1,d4
.pl:	moveq	#32,d1
	bsr.w	HyHexLine
	dbra	d4,.pl
	lea	gbc_rgb,a1
	moveq	#4-1,d4
.rl:	moveq	#32,d1
	bsr.w	HyHexLine
	dbra	d4,.rl
	ENDC
	ENDC
.ser:	move.b	(a0)+,d0
	beq.s	.idle
.tbe:	btst	#13-8,$dff018		; SERDATR TBE
	beq.s	.tbe
	and.w	#$ff,d0
	or.w	#$100,d0		; stop bit
	move.w	d0,$dff030
	bra.s	.ser
.idle:	bra.s	.idle
.run:
	ENDC
	IFNE	AutoExit
	cmp.l	#AutoExit,HyFrames
	bcc.s	HyExit
	ENDC
	IFD	HY_A1T			; test: the case's exit frame (a1t.s)
	move.l	A1tExit,d0
	beq.s	.noa1t
	cmp.l	HyFrames,d0
	bls.w	HyExit
.noa1t:
	ENDC
	IFD	HY_AHICYC		; test: to the menu at frames HY_AHICYC and 2 x HY_AHICYC, as Esc
	cmp.l	#HY_AHICYC,HyFrames
	beq.s	.cyc
	cmp.l	#2*HY_AHICYC,HyFrames
	bne.s	.nocyc
.cyc:	st	SalirMenu(a3)
.nocyc:
	ENDC
	IFD	HY_PAUSEAT		; test: pause at frame HY_PAUSEAT, as Esc
	cmp.l	#HY_PAUSEAT,HyFrames
	bne.s	.nopause
	st	SalirMenu(a3)
.nopause:
	ENDC
	IFD	HY_CCTEST		; test: LCD Colours turned over at frame HY_CCTEST, as the menu tick does
	cmp.l	#HY_CCTEST,HyFrames
	bne.s	.nocc
	move.b	gbc_ccon,d7
	eor.b	#1,d7
	jsr	gbc_ccset
.nocc:
	ENDC
	tst.b	SalirMenu(a3)		; Esc
	IFD	HY_MENU
	bne.w	HyMenuPause		; back to the menu, Continue comes back here
	ELSE
	bne.s	HyExit
	ENDC
	IFD	GBC_APROF		; test rows: the frame end's lap, the window
	jsr	gbc_qend
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

	IFD	HY_PROF
; beam line (0-312) -> d0
HyBeam:	move.l	$dff004,d0
	lsr.l	#8,d0
	and.l	#$1ff,d0
	rts
	ENDC

	IFND	NO_FRAMESKIP
; add the time of the VBLs since the last call to the credit
HyCredit:
	move.l	HyVblN,d0
	move.l	d0,d1
	sub.l	HyVblSeen,d0
	move.l	d1,HyVblSeen
	IFD	HY_MENU
	mulu.l	HyVblRate,d0		; PAL or NTSC, from the menu
	ELSE
	mulu.l	#HY_VBLFRAMES,d0
	ENDC
	add.l	d0,HyCreditF
	rts
	ENDC

; ---- engine hook at the start of LY 0
hybrid_line0:
	movem.l	d0-d7/a0-a6,-(sp)
	IFD	HY_WYLINE
	jsr	HyLine0Wy		; the window's start line, then as below (wyline.s)
	ELSE
	IFND	NO_LINEPAL
	jsr	HyLine0Pal		; the palettes at the top of the picture, then
	ELSE				; ActCopperLine0 (linepal.s)
	jsr	ActCopperLine0
	ENDC
	ENDC
	IFND	NO_OBJMASK
	move.b	RRAM+$1f40,HyObj0	; sprites on/off at the top of the picture
	clr.w	HyObjN
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

z80_halted:
HyExit:
	IFD	HY_MENU
	bra.w	HyMenuExit
	ENDC
	move.l	HySP,sp
	IFND	NO_SOUND
	bsr.w	HySndStop
	ENDC
	jsr	DescongelaAMIGA
	IFD	GBC_RTG
	jsr	gbc_rtg_close
	ENDC
	IFNE	AutoExit
	bsr.w	HyResult
	IFD	GBC_RENDER
	bsr.w	GbcFbSave
	ENDC
	IFD	SGB_DUMP		; test: the Super Game Boy state (sgb.s)
	jsr	sgb_dump
	ENDC
	IFD	HY_PCLOG
	jsr	HyPcSave
	ENDC
	ENDC
	IFD	HY_FRAMELOG
	bsr.w	HyFLogSave
	ENDC
	moveq	#0,d0
HyFinish:
	move.l	d0,-(sp)
	move.l	gb_mem_jumps,d0
	move.l	#$40000,d1
	bsr.w	HyFree
	move.l	memory_banks,d0
	move.l	#131072+$2000,d1
	bsr.w	HyFree
	move.l	rom_32k,d0
	move.l	file_length,d1
	add.l	d1,d1
	bsr.w	HyFree
	move.l	4.w,a6
	move.l	HyDosBase,d0
	beq.s	.nodos
	move.l	d0,a1
	jsr	CloseLibrary(a6)
.nodos:
	IFND	NO_WBSTART
	move.l	HyWBMsg,d0		; reply under Forbid: Workbench unloads us after
	beq.s	.nowb
	jsr	Forbid(a6)
	move.l	d0,a1
	jsr	ReplyMsg(a6)
.nowb:
	ENDC
	move.l	(sp)+,d0
	move.l	HySP,sp
	movem.l	(sp)+,d2-d7/a2-a6
	rts

; d0 = size -> d0 = cleared public memory or 0
HyAlloc:
	move.l	#MEMF_PUBLIC!MEMF_CLEAR,d1
	move.l	4.w,a6
	jmp	AllocMem(a6)

; d0 = pointer (or 0), d1 = size
HyFree:	tst.l	d0
	beq.s	.x
	move.l	d0,a1
	move.l	d1,d0
	move.l	4.w,a6
	jsr	FreeMem(a6)
.x:	rts

	IFD	HY_FRAMELOG
; test: when each Game Boy frame ends (LY 144), in beam lines (VBLs x 313 + line), first
; HY_FRAMELOG frames; saved to RAM:AmiGB.prof at the exit
HyFLogAdd:
	move.l	HyFLogN,d1
	cmp.l	#HY_FRAMELOG,d1
	bcc.s	.x
	move.l	HyVblN,d0
	mulu.l	#313,d0
	move.l	$dff004,d2
	lsr.l	#8,d2
	and.l	#$1ff,d2
	add.l	d2,d0
	lea	HyFLog,a0
	move.l	d0,(a0,d1.l*4)
	addq.l	#1,HyFLogN
.x:	rts
HyFLogSave:
	move.l	HyDosBase,a6
	move.l	#HyFLogName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#HyFLog,d2
	move.l	HyFLogN,d3
	lsl.l	#2,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
.x:	rts
	ENDC

	IFD	HY_PCLOG
; ---- test: HY_PCLOG = entries (a power of two), one per frame end in a ring: HyFrames, PC, SP,
; AF (A high), BC, DE, HL, LCDC, STAT, LY, IF, IE, 0, 8 bytes at SP, 2 bytes 0 (32 bytes).
; GB:AmiGB.pcl at AutoExit: "PCL2", entries written, ring size, the ring, the 64 KB address
; space, then (GBC_RENDER) the renderer's tables and picture (tools/hy_pcl.py).
; Engine registers: a0 = PC (host), d0 = DE, d1 = BC, d2 = HL, d3 = F/A, d5 = SP.
	SECTION	hypclcode,CODE
HyPcLog:
	movem.l	d6-d7/a5-a6,-(sp)
	move.l	HyPclN,d7
	addq.l	#1,HyPclN
	and.l	#HY_PCLOG-1,d7
	lsl.l	#5,d7
	lea	HyPclBuf,a6
	add.l	d7,a6
	move.l	HyFrames,(a6)+
	move.l	a0,d6
	sub.l	z80_pc_base,d6
	move.w	d6,(a6)+
	move.w	d5,(a6)+
	move.w	d3,d6
	ror.w	#8,d6			; A, F
	move.w	d6,(a6)+
	move.w	d1,(a6)+
	move.w	d0,(a6)+
	move.w	d2,(a6)+
	lea	GBMEM,a5
	move.b	$ff40(a5),(a6)+
	move.b	$ff41(a5),(a6)+
	move.b	$ff44(a5),(a6)+
	move.b	$ff0f(a5),(a6)+
	move.b	$ffff(a5),(a6)+
	clr.b	(a6)+
	moveq	#0,d6
	move.w	d5,d6
	cmp.l	#$fff8,d6
	bhi.s	.ns
	add.l	d6,a5
	moveq	#8-1,d7
.s:	move.b	(a5)+,(a6)+
	dbra	d7,.s
.ns:	movem.l	(sp)+,d6-d7/a5-a6
	rts
HyPcSave:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	HyPclN,HyPclHead+4
	move.l	HyDosBase,a6
	move.l	#HyPclName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#HyPclHead,d2
	moveq	#12,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#HyPclBuf,d2
	move.l	#HY_PCLOG*32,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#GBMEM,d2
	move.l	#$10000,d3
	jsr	dosWrite(a6)
	IFD	GBC_RENDER		; then gbc_vram, gbc_rgb, gbc_dmgreg, gbc_pixfmt, the picture
	lea	.blk(pc),a2
.b:	move.l	(a2)+,d2
	beq.s	.c
	move.l	(a2)+,d3
	move.l	d4,d1
	jsr	dosWrite(a6)
	bra.s	.b
	ENDC
.c:
	IFD	WZ112_ELOG		; test: the sound event ring (wz112snd.s)
	move.l	d4,d1
	move.l	#hy_elogn,d2
	move.l	#4+4096*8,d3
	jsr	dosWrite(a6)
	ENDC
	move.l	d4,d1
	jsr	dosClose(a6)
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
	IFD	GBC_RENDER
.blk:	dc.l	gbc_vram,$4000,gbc_rgb,256
	IFD	GBC_DMG			; (mono carts through the chunky renderer)
	dc.l	gbc_dmgreg,4
	ENDC
	dc.l	gbc_pixfmt,4,gbc_fb,160*144*2
	IFD	SGB_COL			; and the Super Game Boy's line tables
	dc.l	sgb_lut,512,sgb_attr,360
	ENDC
	dc.l	0
	ENDC
	SECTION	hypcldata,DATA
HyPclName:	dc.b	"GB:AmiGB.pcl",0
	even
HyPclHead:	dc.b	"PCL2"
	dc.l	0,HY_PCLOG
	SECTION	hypclbss,BSS
HyPclN:		ds.l	1
HyPclBuf:	ds.b	HY_PCLOG*32
	SECTION	hybrid,CODE
	ENDC

	IFD	GBC_RENDER
	IFNE	AutoExit
; test: GB:AmiGB.prof = "RTG2", the frame number, gbc_pixfmt (long), the last frame (gbc_fb,
; 160 x 144 words in that format),
; palette RAM (BG 64 + OBJ 64 bytes) for tools/gbc_pic.py
GbcFbSave:
	IFD	GBC_RSTYLE
	IFD	GBC_RSDUMP		; test: the scanline pictures (scanlines.s)
	jsr	gbc_rsdsave
	ENDC
	ENDC
	IFD	GBC_AGA			; AGA: the planes and copper colours ("AGA1", gbc_aga.s)
	jmp	gbc_asave
	ENDC
	move.l	HyDosBase,a6
	move.l	#GbcFbName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	HyFrames,GbcFbHead+4
	move.b	gbc_pixfmt,GbcFbHead+11
	move.l	d4,d1
	move.l	#GbcFbHead,d2
	moveq	#12,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#gbc_fb,d2
	move.l	#160*144*2,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#gbc_bgpal,d2
	moveq	#64,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#gbc_obpal,d2
	moveq	#64,d3
	jsr	dosWrite(a6)
	IFD	GBC_PACELOG		; test: then the count and the picture log (gbc_rtg.s)
	move.l	d4,d1
	move.l	#gbc_rpn,d2
	moveq	#4,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	#gbc_rplog,d2
	move.l	gbc_rpn,d3
	mulu.w	#12,d3
	jsr	dosWrite(a6)
	ENDC
	move.l	d4,d1
	jsr	dosClose(a6)
.x:	rts
GbcFbHead:	dc.b	"RTG2"
	dc.l	0,0
GbcFbName:	dc.b	"GB:AmiGB.prof",0
	even
	ENDC
	ENDC

	IFNE	AutoExit
; RAM:AmiGB.result "frames=xxxxxxxx" (the test Workbench copies it to GB:)
HyResult:
	IFD	IDL_STAT
	bsr.w	HyStatOut
	ENDC
	lea	HyResNum,a0
	move.l	HyFrames,d0
	bsr.s	.hex8
	lea	HyResSkip,a0
	move.l	HySkipped,d0
	bsr.s	.hex8
	lea	HyResVbl,a0
	move.l	HyVblN,d0
	bsr.s	.hex8
	IFD	HY_PROF
	lea	HyResBMax,a0
	move.l	HyBuildMax,d0
	bsr.s	.hex8
	lea	HyResBSum,a0
	move.l	HyBuildSum,d0
	bsr.s	.hex8
	ENDC
	IFD	HY_IDLE
	lea	HyResIdle,a0
	move.l	HyIdleSum,d0
	bsr.s	.hex8
	ENDC
	IFD	HY_TSCHK
	jsr	HyTsOut
	ENDC
	IFD	HY_WYSTAT
	lea	HyResWy,a0
	move.l	HyWyDiff,d0
	bsr.s	.hex8
	addq.l	#1,a0
	move.l	HyWyF1,d0
	bsr.s	.hex8
	addq.l	#1,a0
	move.l	HyWyV1,d0
	bsr.s	.hex8
	ENDC
	IFD	HY_WRSTAT		; test: wave restarts (sound.s HyWaveRst)
	lea	HyResWr,a0
	lea	HyWrN,a1
	moveq	#4-1,d3
.wr:	move.l	(a1)+,d0
	bsr.s	.hex8
	addq.l	#1,a0
	dbra	d3,.wr
	ENDC
	IFD	HY_CD32STAT		; test: the CD32 kit read (cd32read.s)
	lea	HyResCd,a0
	lea	HyCD32St,a1
	moveq	#4-1,d3
.cd:	move.l	(a1)+,d0
	bsr.s	.hex8
	addq.l	#1,a0
	dbra	d3,.cd
	ENDC
	IFD	SGB_P2STAT		; test: port 1's CD32 read in two-player games (sgb.s)
	lea	HyResP2,a0
	lea	sgb_p2st,a1
	moveq	#4-1,d3
.p2:	move.l	(a1)+,d0
	bsr.s	.hex8
	addq.l	#1,a0
	dbra	d3,.p2
	ENDC
	IFD	GBC_APROF		; the test rows' run totals (whole windows), TOD lines
	lea	gbc_qtot,a1
	lea	HyResQ,a0
	moveq	#9-1,d3			; (gbc_qnegt follows gbc_qtot)
.q:	move.l	(a1)+,d0
	bsr.s	.hex8
	addq.l	#6,a0			; past " xxxx="
	dbra	d3,.q
	ENDC
	move.l	HyDosBase,a6
	move.l	#HyResName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#HyResText,d2
	IFD	IDL_STAT
	move.l	#HyResEnd-HyResText,d3
	ELSE
	IFD	GBC_APROF
	move.l	#HyResEnd-HyResText,d3
	ELSE
	moveq	#HyResEnd-HyResText,d3
	ENDC
	ENDC
	jsr	dosWrite(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
.x:	rts
.hex8:	moveq	#7,d1
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	move.b	.hex(pc,d2.w),(a0)+
	dbra	d1,.h
	rts
.hex:	dc.b	"0123456789abcdef"
	ENDC

	IFD	IDL_STAT		; test: the poll-loop skip's counters (idl_cnt) for the result file
HyStatOut:
	lea	HyResStat,a0
	lea	idl_cnt,a1
	moveq	#7,d3
.st:	move.l	(a1)+,d0
	moveq	#7,d1
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	cmp.b	#10,d2
	bcs.s	.d
	addq.b	#7,d2
.d:	add.b	#"0",d2
	move.b	d2,(a0)+
	dbra	d1,.h
	addq.l	#1,a0
	dbra	d3,.st
	rts
	ENDC

; ---- point Wzonka's write table at our handlers
HyPatchWrites:
	move.l	gb_mem_jumps,a0
	lea	$8000*4(a0),a1		; tile data $8000-$97FF: dirty marks
	move.l	#hy_wvram,d0
	move.w	#$1800-1,d1
.v:	move.l	d0,(a1)+
	dbra	d1,.v
	lea	$ff40*4(a0),a1
	move.l	#hy_w40,(a1)
	move.l	#hy_w42,$2*4(a1)
	move.l	#hy_w43,$3*4(a1)
	IFND	NO_LINEPAL
	jsr	HyPalPatch		; hy_w47 and the sprite palettes (linepal.s); the
	nop				; same 8 bytes
	ELSE
	move.l	#hy_w47,$7*4(a1)
	ENDC
	IFD	HY_WYLINE
	move.l	#hy_w4a_wy,$a*4(a1)	; WY: the window's start line first (wyline.s)
	ELSE
	move.l	#hy_w4a,$a*4(a1)
	ENDC
	move.l	#hy_w4b,$b*4(a1)
	IFND	NO_SOUND		; sound registers $FF10-$FF26, wave RAM $FF30-$FF3F
	lea	$ff10*4(a0),a1
	lea	HySndTab,a2
	moveq	#$27-$10-1,d1
.s:	move.l	(a2)+,d0
	beq.s	.k
	move.l	d0,(a1)
.k:	addq.l	#4,a1
	dbra	d1,.s
	lea	$ff30*4(a0),a1
	move.l	#hy_wave,d0
	moveq	#16-1,d1
.w:	move.l	d0,(a1)+
	dbra	d1,.w
	ENDC
	IFD	NO_SOUND
	IFND	NO_SNDREGS
	bsr.w	snd_regs_install	; no sound: registers stored all the same (gb_extra.s)
	ENDC
	ENDC
	rts

	include	"glue.s"
	IFND	NO_CD32
	IFD	HY_CD32KIT		; the CD32 kit 2 read + "Pad = KTRL CD32+" (cd32read.s)
	include	"cd32read.s"
	ELSE
	include	"cd32pad.s"
	ENDC
	IFND	NO_PADMAP
	include	"padcfg.s"
	ENDC
	ENDC
	IFD	HY_SAVE128		; 64/128 KB MBC5 battery saves (save128.s)
	include	"save128.s"
	ENDC
	IFD	HY_MENU
	IFD	HY_SAVEFIX		; battery saves that survive a failed write (savefix.s)
	include	"savefix.s"
	ENDC
	ENDC
	IFD	HY_RTC			; the MBC3 clock (rtc.s)
	include	"rtc.s"
	ENDC
	IFD	HY_BANKFIX		; ROM banks from the file, wrapped as on the cartridge (bankfix.s)
	include	"bankfix.s"
	ENDC
	IFND	NO_LINEPAL
	include	"linepal.s"
	ENDC
	IFD	HY_WYLINE		; the window's start line (wyline.s)
	include	"wyline.s"
	ENDC
	IFD	HY_BEZHOOK
	include	"bezel.s"
	ENDC
	IFD	HY_OBJXPRI		; DMG sprite priority in Juan's renderer (objpri.s)
	include	"objpri.s"
	ENDC
	IFD	HY_PEN0BANK		; colour 0 black, Juan's colours in bank 4 (pen0bank.s)
	include	"pen0bank.s"
	ENDC
	IFD	HY_TSKIP		; the dirty-tile scan only when a tile changed (tskip.s)
	include	"tskip.s"
	ENDC
	include	"wz112.i"		; the Wzonka-Lad 1.12 switches (sound.s has some)
	IFND	NO_SOUND
	include	"sound.s"
	IFD	HY_MENU
	SECTION	hysnddata,DATA
	cnop	0,4
HySndEnd:				; end of the sound state (menu.s keeps a copy)
	ENDC
	SECTION	hybrid,CODE
	ENDC

; ---- stubs for Wzonka parts the hybrid leaves out (front end, drawing, sound)
inputs_read:
runtime_gbs_save:
runtime_gbs_load:
screen_draw:
scanline_draw:
	rts
	IFND	NO_SOUND
snd_high_do:				; per line: frame sequencer step every 8192 T-cycles
	IFD	HY_AHI			; the AHI voices' slices (ahi.s)
	jsr	VpLine
	ENDC
	IFD	WZ112_APUSEQ		; (WZ112_APUSEQ: from the divider, wz112snd.s; the same
	bra.w	snd_high_back		; 28 bytes)
	dcb.w	12,$4e71
	ELSE
	sub.w	#456,HySndSeq
	bpl.w	snd_high_back
	add.w	#8192,HySndSeq
	bsr.w	HySndStep
	bra.w	snd_high_back
	ENDC
	ELSE
snd_high_do:	bra.w	snd_high_back
	ENDC
sfx_update_all:	bra.w	sfx_back
load_error_unknown_size:
	moveq	#2,d0
	rts

	include	"wz_engine.s"
	IFD	HY_MENU
	SECTION	wzdata,DATA
	cnop	0,4
HyWzEnd:				; end of the engine state (menu.s keeps a copy)
	ENDC
	SECTION	hybrid,CODE		; wz_engine.s ends in its data section
	include	"gb_extra.s"
	include	"z80_misc.s"
	include	"z80_full_III.s"
	IFD	HY_GBC
	include	"gbc.s"
	ENDC
	IFD	GBC_RENDER
	include	"gbc_line.s"
	ENDC
	IFD	GBC_RTG
	include	"gbc_rtg.s"
	IFD	HY_RTGWATCH
	include	"rtgwatch.s"
	ENDC
	ENDC
	IFD	SGB_PKT			; Super Game Boy (RTG; 2.3 candidate)
	include	"sgb.s"
	ENDC
	IFD	SGB_GAME		; the Super Game Boy off for named games (22 Dec 2026)
	IFND	SGB_PKT
	FAIL	"SGB_GAME needs the Super Game Boy (SGB or SGB_AGA)"
	ENDC
	include	"sgbgame.s"
	ENDC
	IFD	GBC_RMENU		; 2.1: Bezel and Scanlines in the Options menu (RTG)
	IFND	GBC_RBEZ
	FAIL	"GBC_RMENU needs GBC_RBEZ and GBC_RSCAN"
	ENDC
	IFND	GBC_RSCAN
	FAIL	"GBC_RMENU needs GBC_RBEZ and GBC_RSCAN"
	ENDC
	include	"rmenu.s"
	ENDC
	IFD	GBC_CCMENU		; 2.1: LCD Colours in the Options menu (AGA, RTG)
	IFND	GBC_CCOPT
	FAIL	"GBC_CCMENU needs GBC_CCOPT"
	ENDC
	IFND	GBC_RMENU
	include	"rmenu.s"
	ENDC
	ENDC
	IFD	HY_PACEOPT		; 2.6: the Pacing line is written by rmenu.s (gbc_rmsave)
	IFND	GBC_RMENU
	IFND	GBC_CCMENU
	include	"rmenu.s"
	ENDC
	ENDC
	ENDC
	IFD	GBC_DISPMENU		; 2.7: a Display menu after Options (RTG)
	include	"dispmenu.s"
	ENDC
	IFD	GBC_AGA
	include	"gbc_aga.s"
	ENDC
	IFD	SGB_AGA			; the Super Game Boy on the AGA display (27 Nov 2026)
	include	"sgbaga.s"
	ENDC
	IFD	HY_PACEOPT		; "Pacing = 60 Hz | 50 Hz | Smooth" = the menu's Screen (2.6)
HY_PACEINC	SET	1
	ENDC
	IFD	HY_SYNCLOG		; test: the pacing event log
HY_PACEINC	SET	1
	ENDC
	IFD	HY_PACEINC
	include	"pacing.s"
	ENDC

	SECTION	hybrid,CODE
; Juan's data block: offsets from Regs (A3), some negative (UltCopLin, IntGB1Ant)
	cnop	0,8
	ds.b	$100
Regs:	ds.b	$1000+$200
	include	"juan_video.s"

	SECTION	hybriddata,DATA
exec_base:	dc.l	0
HyDosBase:	dc.l	0
HySP:		dc.l	0
	IFND	NO_WBSTART
HyWBMsg:	dc.l	0			; Workbench start-up message (0 from the Shell)
	ENDC
HyFrames:	dc.l	-1			; Game Boy frames shown (the first build is at the hand-over)
file_length:	dc.l	0
HyVblN:		dc.l	0			; Amiga VBLs
HyVblSeen:	dc.l	0
HyCreditF:	dc.l	0			; Game Boy frames of time in hand, 16.16
HySkipped:	dc.l	0			; pictures skipped
HySkipRun:	dc.b	0
	even
	IFND	NO_SOUND
	IFND	NO_SNDPACE
HyVblDrawn:	dc.l	0			; HyVblN when the last picture was drawn
	ENDC
	ENDC
HyBuildMax:	dc.l	0
HyBuildSum:	dc.l	0
	IFD	HY_IDLE
HyIdle0:	dc.l	0
HyIdleSum:	dc.l	0			; beam lines waited before drawing
	ENDC
	even
	IFND	NO_OBJMASK
HyObjN:		dc.w	0			; bytes used in HyObjEv
HyObjEv:	ds.b	HY_OBJEVS*2		; line, LCDC for each sprite on/off switch
HyObj0:		dc.b	0			; LCDC at line 0
	even
	ENDC
HyDosName:	dc.b	"dos.library",0
	IFD	HY_FRAMELOG
HyFLogName:	dc.b	"RAM:AmiGB.prof",0
	even
HyFLogN:	dc.l	0
	SECTION	hybridbss,BSS
HyFLog:		ds.l	HY_FRAMELOG
	SECTION	hybriddata,DATA
	ENDC
	IFD	HY_MENUPIC		; test (menu build): GB:, the menu keeps running
HyResName:	dc.b	"GB:AmiGB.result",0
	ELSE
HyResName:	dc.b	"RAM:AmiGB.result",0
	ENDC
HyResText:	dc.b	"frames="
HyResNum:	dc.b	"00000000 skipped="
HyResSkip:	dc.b	"00000000 vbls="
HyResVbl:	dc.b	"00000000"
	IFD	HY_PROF
	dc.b	" buildmax="
HyResBMax:	dc.b	"00000000 buildsum="
HyResBSum:	dc.b	"00000000"
	ENDC
	IFD	HY_IDLE
	dc.b	" idle="
HyResIdle:	dc.b	"00000000"
	ENDC
	IFD	HY_TSCHK		; tskip.s: pictures, with no mark, that differ; bytes that differ
	dc.b	" tsk="
HyResTs:	dc.b	"00000000 00000000 00000000 00000000"
	ENDC
	IFD	HY_WYSTAT
	dc.b	" wyd="
HyResWy:	dc.b	"00000000 00000000 00000000"	; frames; the first one; WY, start line there
	ENDC
	IFD	HY_WRSTAT		; restarts, colour clocks waited (sum, max), no IR seen
	dc.b	" wrst="
HyResWr:	dc.b	"00000000 00000000 00000000 00000000"
	ENDC
	IFD	HY_CD32STAT		; raw nine bits ORed, reads, reads with red, reads with the ID
	dc.b	" cd32="
HyResCd:	dc.b	"00000000 00000000 00000000 00000000"
	ENDC
	IFD	SGB_P2STAT		; port 1: nine bits ORed, reads, reads with the ID, HyCD32Low
	dc.b	" p2="
HyResP2:	dc.b	"00000000 00000000 00000000 00000000"
	ENDC
	IFD	GBC_APROF		; (each name 4 letters: HyResult steps 6 after a number)
	dc.b	" emu_="
HyResQ:	dc.b	"00000000 rend=00000000 c2p_=00000000 wait=00000000 flpw=00000000"
	dc.b	" othr=00000000 drwn=00000000 grps=00000000 negl=00000000"
	ENDC
	IFD	IDL_STAT
	dc.b	" idl="
HyResStat:	dc.b	"00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000"
	ENDC
	dc.b	10
HyResEnd:
; Wzonka variables that lived in its front end
snd_quality:	dc.b	1
snd_chnlI:	dc.b	0
old_refresh:	dc.b	1
refresh_scanline: dc.b	$ff
output_bit:	dc.b	0
frame_update:	dc.b	0
input_status:	dc.b	0
old_render:	dc.b	0
rom_type:	dc.b	0
sound_I_onf_master:	dc.b	0
sound_II_onf_master:	dc.b	0
sound_III_onf_master:	dc.b	0
sound_IV_onf_master:	dc.b	0
	even

	SECTION	hybridbss,BSS
	cnop	0,8
GBMEM:	ds.b	$10000			; Game Boy address space (Wzonka's gb_memory)
VRAM	=GBMEM+$8000			; Juan's names for parts of it
RRAM	=GBMEM+$E000

	IFD	HY_MENU
	SECTION	hybridbss,BSS
	cnop	0,4
HySnapWz:	ds.b	HyWzEnd-z80_cycles	; state as at start (menu.s)
	IFND	NO_SOUND
HySnapSnd:	ds.b	HySndEnd-HyCh1
	ENDC
HySnapRegs:	ds.b	$1300
	IFD	HY_GBC
HySnapGbc:	ds.b	(gbc_dend-gbc_dstart+3)&-4
	ENDC
	ELSE
	SECTION	EmbedRom,DATA
	cnop	0,4
EmbedCart:	INCBIN	"../../build/hybrid_rom.bin"
EmbedCartEnd:
	ENDC
	IFD	WZ112_ANY		; Wzonka-Lad 1.12 fixes (wz_engine.s WZ_SYNC112): own hunks, last
	include	"wz112.s"
	ENDC
	IFD	WZ112_SND		; and the sound ones (wz112snd.s)
	IFND	NO_SOUND
	include	"wz112snd.s"
	ENDC
	ENDC
	IFD	WZ120_ANY		; Wzonka-Lad 1.20 fixes (wz_engine.s WZ_SYNC120): own hunk
	include	"wz120.s"
	ENDC
	IFD	HY_AHI			; the RTG AHI program: the sound through AHI (own hunks)
	include	"ahi.s"
	include	"../ahi/sndahi.s"
	include	"../ahi/sndmode.s"
	include	"../ahi/sndthaw.s"
	ENDC
	IFD	AGB_SOUNDMENU		; the Sound menu (sndmenu.s, own hunks)
	include	"sndmenu.s"
	IFND	HY_AHI			; (AGA 030: no AHI; the module for the mode's name only)
	include	"../ahi/sndahi.s"
	include	"../ahi/sndmode.s"
	ENDC
	ENDC
	IFD	GBC_NAMEFIX		; 2.7 Polish: the Name field as the header has it (own hunk, last)
	include	"namefix.s"
	ENDC
	IFD	HY_SVTEST		; test: menu actions from a script (svtest.s, own hunks)
	include	"svtest.s"
	ENDC
	IFD	HY_A1T			; test: automated test runs (a1t.s, own hunks)
	include	"a1t.s"
	ENDC
