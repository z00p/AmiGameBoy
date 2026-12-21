; AmiGameBoy hybrid: automated test runs (HY_A1T, test builds only; 18 Dec 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; ---- HY_A1T (test builds only): automated test runs (docs/a1200-test-automation.md).
; Own hunk, included last by hybrid.asm. Needs AutoExit (the hard cap) and HY_MENUPIC, and
; HY_PRESS=4 (the presses come from the case file instead of HyPressTab).
;
; At the start (OS alive, menu.s) A1tLoad reads GB:AmiGB.t, written by tools/a1t.py:
;   +0  "A1T1"
;   +4  exit frame (long; 0 = AutoExit only)
;   +8  snapshot count (long, at most A1T_MAXSNAP)
;   +12 snapshot frames (A1T_MAXSNAP longs, rising)
;   +76 reserved (long)
;   +80 presses in HyPressTab's format: first frame (word), last frame (word), buttons (byte:
;       A 1, B 2, Select 4, Start 8), directions (byte: Right 1, Left 2, Up 4, Down 8);
;       a first frame of 0 ends the table
; No file (or a bad one): no snapshots, no presses, AutoExit as built.
;
; A frame's number is HyFrames at its end (hybrid_frame), as HY_PCLOG logs it. A snapshot
; frame and the last frame before the exit are always drawn (GbcLineOff asks A1tDraw).
; At each snapshot frame A1tSnap copies, all registers kept:
;   frame (long), flags (long: bit 0 = the picture is the shown one), gbc_pixfmt (long, 0
;   without GBC_RENDER), the CPU as HY_PCLOG's 32-byte entry (frame, PC, SP, AF, BC, DE, HL,
;   LCDC, STAT, LY, IF, IE, then zeros), the Game Boy's 64 KB as the engine sees it;
;   with HY_GBC: BG + OBJ palette RAM (128), gbc_vram (16 KB), gbc_wram (32 KB), gbc_mode,
;   gbc_vbk, gbc_svbk, gbc_double (4);
;   with GBC_RENDER: gbc_fb (160 x 144 words); in the AGA program the colour picture is
;   gbc_ck instead (160 x 144 pens, a byte each, then zeros): gbc_pixfmt's long has bit 7 set,
;   and pens follow the drawn frames' history, so it compares up to its palette.
; At the exit (OS back, menu.s) A1tSave writes GB:AmiGB.snap: "A1T1", snapshots taken (long),
; the build bits (long: bit 0 GBC_RENDER, bit 1 HY_GBC), the slot size (long), the slots.
;
; The sound log (20 Dec 2026): the case file's +76 long = frames to log (0 = none). Every
; frame's end (A1tSndLog, from frame 0 on) adds an A1T_SREC record:
;   +0   frame (long)
;   +4   Paula's four voices as last written (A1tPSh: 16 bytes each, AUDxLC.l, LEN.w, PER.w,
;        VOL.w, 6 unused), kept by the PAULAW/PAULAA/PAULAD macros (hybrid.asm) beside each
;        write; the voices are Paula's or AHI's virtual ones, whichever sound.s writes
;   +68  the audio DMA bits (word, A1tPDma)
;   +70  NR50, NR51, NR52, 0
;   +74  HyCh1-HyCh4 (sound.s channel blocks, C_SIZE each)
;   +154 wave RAM ($FF30-$FF3F)
;   +170 HyNoiseW, HySqTier (2; zeros with HY_SQ8), NR43, 0, 0
; A1tSave writes them to GB:AmiGB.snd: "A1S2", records (long), A1T_SREC (long), the sample
; tables' addresses (13 longs: HyDuty, HyDuty4, HyDuty2, HyDutyDC, HyWave32, HyWave16, HyWave8,
; HyWave4, HyWave2, HyNoise7, HyNoise15, HyNoise7T, C_SIZE; 0 = not in this build), HyVolTab
; (128 bytes, as built: HY_VOLPCT scales it), the records.

A1T_MAXSNAP	=16
A1T_SREC	=176		; sound log record
A1T_SNDMAX	=36000		; frames (10 minutes)
A1T_PRESSMAX	=512
A1T_FILESIZE	=80+A1T_PRESSMAX*6+2
A1T_SLOTG	SET	0
A1T_SLOTF	SET	0
	IFD	HY_GBC
A1T_SLOTG	SET	128+$4000+$8000+4
	ENDC
	IFD	GBC_RENDER
A1T_SLOTF	SET	160*144*2
	ENDC
	IFND	GBC_RTG			; Juan's renderer: its eight sprite planes (A1tPlanes)
A1T_SLOTF	SET	160*144*2
	ENDC
A1T_SLOT	=12+32+$10000+A1T_SLOTG+A1T_SLOTF
A1T_BITS	SET	0
	IFD	GBC_RENDER
A1T_BITS	SET	A1T_BITS!1
	ENDC
	IFND	GBC_RTG
A1T_BITS	SET	A1T_BITS!1
	ENDC
	IFD	HY_GBC
A1T_BITS	SET	A1T_BITS!2
	ENDC
a1t_Read	=-42

	SECTION	a1t,CODE

A1tLoad:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	HyDosBase,a6
	move.l	#A1tName,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.w	.none
	move.l	d4,d1
	move.l	#A1tFile,d2
	move.l	#A1T_FILESIZE,d3
	jsr	a1t_Read(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
	cmp.l	#"A1T1",A1tFile
	bne.w	.bad
	clr.w	A1tFile+A1T_FILESIZE-2	; the press table always ends
	move.l	A1tFile+4,A1tExit
	move.l	A1tFile+76,d0		; the sound log
	beq.s	.ns
	cmp.l	#A1T_SNDMAX,d0
	bls.s	.s1
	move.l	#A1T_SNDMAX,d0
.s1:	move.l	d0,d5
	mulu.l	#A1T_SREC,d0
	jsr	HyAlloc
	move.l	d0,A1tSBuf
	move.l	d0,A1tSWrP
	beq.s	.ns			; no memory: no log
	move.l	d5,A1tSLeft
	move.l	d5,A1tSAll
.ns:	move.l	A1tFile+8,d0
	cmp.l	#A1T_MAXSNAP,d0
	bls.s	.n
	moveq	#A1T_MAXSNAP,d0
.n:	move.l	#A1tFile+12,A1tNextP
	tst.l	d0
	beq.s	.x
	move.l	d0,d5
	mulu.l	#A1T_SLOT,d0
	jsr	HyAlloc			; (MEMF_CLEAR)
	move.l	d0,A1tBuf
	move.l	d0,A1tWrP
	beq.s	.x			; no memory: no snapshots
	move.l	d5,A1tLeft
	bra.s	.x
.bad:	lea	A1tFile,a0		; not ours: as no file
	move.w	#A1T_FILESIZE/2-1,d0
.clr:	clr.w	(a0)+
	dbra	d0,.clr
.none:
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; GbcLineOff: is the frame about to run (HyFrames) one to draw whatever the timing says?
; A1tDrawF = $FF if so. Every register kept.
A1tDraw:
	sf	A1tDrawF
	move.l	d0,-(sp)
	move.l	a0,-(sp)
	tst.l	A1tLeft
	beq.s	.ex
	move.l	A1tNextP,a0
	move.l	(a0),d0
	cmp.l	HyFrames,d0
	bne.s	.ex
	st	A1tDrawF
.ex:	move.l	A1tExit,d0
	beq.s	.x
	subq.l	#1,d0			; the last frame before the exit
	cmp.l	HyFrames,d0
	bhi.s	.x
	st	A1tDrawF
.x:	move.l	(sp)+,a0
	move.l	(sp)+,d0
	rts

; hybrid_frame, at the frame's end: the snapshot when this is the next snapshot frame.
; The engine's registers as HY_PCLOG reads them (a0 PC, d5 SP, d3 AF, d1 BC, d0 DE, d2 HL);
; every register kept.
A1tSnap:
	tst.l	A1tLeft
	beq.w	.x0
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	A1tNextP,a4
	move.l	(a4),d6
	cmp.l	HyFrames,d6
	bne.w	.x
	addq.l	#4,A1tNextP
	subq.l	#1,A1tLeft
	move.l	A1tWrP,a6
	move.l	d6,(a6)+		; frame
	moveq	#0,d6			; flags: the picture is the shown one
	IFD	GBC_RENDER
	IFD	GBC_RTG
	moveq	#1,d6
	ELSE
	IFD	GBC_AGA
	moveq	#2,d6		; bit 1: Juan's sprite planes (mono on AGA)
	tst.b	gbc_aga_onf		; AGA: only a colour cart's picture is gbc_fb
	beq.s	.nf
	moveq	#1,d6
.nf:
	ENDC
	ENDC
	ELSE
	moveq	#2,d6			; AGA 030: Juan's sprite planes
	ENDC
	move.l	d6,(a6)+
	moveq	#0,d6
	IFD	GBC_RENDER
	move.b	gbc_pixfmt,d6
	IFND	GBC_RTG
	IFD	GBC_AGA
	bset	#7,d6			; AGA: gbc_ck's pens
	ENDC
	ENDC
	ENDC
	move.l	d6,(a6)+
	move.l	HyFrames,(a6)+		; the CPU, as HyPcLog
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
	moveq	#11-1,d7
.z:	clr.b	(a6)+
	dbra	d7,.z
	lea	GBMEM,a5		; the 64 KB
	move.l	#$10000/16,d7
	bsr.w	.copy
	IFD	HY_GBC
	lea	gbc_bgpal,a5
	moveq	#64/16,d7
	bsr.w	.copy
	lea	gbc_obpal,a5
	moveq	#64/16,d7
	bsr.w	.copy
	lea	gbc_vram,a5
	move.l	#$4000/16,d7
	bsr.w	.copy
	lea	gbc_wram,a5
	move.l	#$8000/16,d7
	bsr.w	.copy
	move.b	gbc_mode,(a6)+
	move.b	gbc_vbk,(a6)+
	move.b	gbc_svbk,(a6)+
	move.b	gbc_double,(a6)+
	ENDC
	IFD	GBC_RENDER
	IFND	GBC_RTG
	IFD	GBC_AGA
	tst.b	gbc_aga_onf
	bne.s	.ck
	bsr.w	A1tPlanes		; mono: Juan's sprite planes
	bra.s	.fbd
.ck:	lea	gbc_ck,a5		; AGA: the pens, then zeros to the slot's end
	move.l	#160*144/16,d7
	bsr.w	.copy
	add.l	#160*144,a6
	bra.s	.fbd
	ENDC
	ENDC
	lea	gbc_fb,a5
	move.l	#160*144*2/16,d7
	bsr.w	.copy
.fbd:
	ELSE
	bsr.w	A1tPlanes		; AGA 030
	ENDC
	move.l	a6,A1tWrP
.x:	movem.l	(sp)+,d0-d7/a0-a6
.x0:	rts
; a5 -> a6, d7 blocks of 16 bytes (d7 > 0)
.copy:	subq.l	#1,d7
.c:	move.l	(a5)+,(a6)+
	move.l	(a5)+,(a6)+
	move.l	(a5)+,(a6)+
	move.l	(a5)+,(a6)+
	subq.l	#1,d7
	bpl.s	.c
	rts

	IFND	GBC_RTG
; Juan's renderer (mono on AGA, AGA 030): flags bit 1, and the picture slot holds his eight
; sprite planes as the display fetches them: behind-BG (GBSpr0) then in-front (GBSpr1), each
; OBP0 low, OBP0 high, OBP1 low, OBP1 high; 144 lines of 20 bytes (screen line L at byte 16 of
; row L+16, as glue.s HyObjMask); then zeros to the slot's end. tools/a1t.py adds the BG.
A1tPlanes:
	lea	GBSpr0+32*16+16,a5
	bsr.s	.grp
	lea	GBSpr1+32*16+16,a5
	bsr.s	.grp
	move.w	#(160*144*2-8*144*20)/4-1,d4
.z:	clr.l	(a6)+
	dbra	d4,.z
	rts
.grp:	moveq	#4-1,d5
.pl:	move.l	a5,a4
	move.w	#144-1,d4
.row:	move.l	(a4)+,(a6)+
	move.l	(a4)+,(a6)+
	move.l	(a4)+,(a6)+
	move.l	(a4)+,(a6)+
	move.l	(a4)+,(a6)+
	lea	12(a4),a4
	dbra	d4,.row
	lea	32*(144+32)(a5),a5
	dbra	d5,.pl
	rts
	ENDC

; menu.s, at the AutoExit (OS back): GB:AmiGB.snap, then the buffer freed.
A1tSave:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	A1tBuf,d0
	beq.w	.x
	move.l	A1tWrP,d5
	sub.l	d0,d5			; bytes taken
	move.l	d5,d0
	divu.l	#A1T_SLOT,d0
	move.l	d0,A1tHead+4
	move.l	HyDosBase,a6
	move.l	#A1tOutName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.free
	move.l	d4,d1
	move.l	#A1tHead,d2
	moveq	#16,d3
	jsr	dosWrite(a6)
	tst.l	d5
	beq.s	.cl
	move.l	d4,d1
	move.l	A1tBuf,d2
	move.l	d5,d3
	jsr	dosWrite(a6)
.cl:	move.l	d4,d1
	jsr	dosClose(a6)
.free:	move.l	A1tBuf,d0
	move.l	A1tLeft,d1		; slots allocated = taken + left
	add.l	A1tHead+4,d1
	mulu.l	#A1T_SLOT,d1
	jsr	HyFree
	clr.l	A1tBuf
	clr.l	A1tLeft
.x:	bsr.s	A1tSndSave
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; the sound log to GB:AmiGB.snd, then its buffer freed
A1tSndSave:
	move.l	A1tSBuf,d0
	beq.w	.x
	move.l	A1tSWrP,d5
	sub.l	d0,d5			; bytes taken
	move.l	d5,d0
	divu.l	#A1T_SREC,d0
	move.l	d0,A1tSHead+4
	lea	A1tSTabs,a0		; the tables' addresses, as linked
	lea	A1tSHead+12,a1
	moveq	#13-1,d0
.t:	move.l	(a0)+,(a1)+
	dbra	d0,.t
	move.l	HyDosBase,a6
	move.l	#A1tSndName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.free
	move.l	d4,d1
	move.l	#A1tSHead,d2
	moveq	#64,d3
	jsr	dosWrite(a6)
	move.l	d4,d1			; the volume table as built (HY_VOLPCT scales it)
	move.l	#HyVolTab,d2
	move.l	#128,d3
	jsr	dosWrite(a6)
	tst.l	d5
	beq.s	.cl
	move.l	d4,d1
	move.l	A1tSBuf,d2
	move.l	d5,d3
	jsr	dosWrite(a6)
.cl:	move.l	d4,d1
	jsr	dosClose(a6)
.free:	move.l	A1tSBuf,d0
	move.l	A1tSAll,d1
	mulu.l	#A1T_SREC,d1
	jsr	HyFree
	clr.l	A1tSBuf
	clr.l	A1tSLeft
.x:	rts

; hybrid_frame, at the frame's end (after A1tSnap): this frame's sound record. Every
; register kept.
A1tSndLog:
	tst.l	A1tSLeft
	beq.w	.x0
	movem.l	d0/a0-a1,-(sp)
	subq.l	#1,A1tSLeft
	move.l	A1tSWrP,a1
	move.l	HyFrames,(a1)+
	lea	A1tPSh,a0
	moveq	#16-1,d0
.p:	move.l	(a0)+,(a1)+
	dbra	d0,.p
	move.w	A1tPDma,(a1)+
	move.b	RRAM+$1f24,(a1)+	; NR50
	move.b	RRAM+$1f25,(a1)+	; NR51
	move.b	RRAM+$1f26,(a1)+	; NR52
	clr.b	(a1)+
	lea	HyCh1,a0
	moveq	#4*C_SIZE-1,d0
.c:	move.b	(a0)+,(a1)+
	dbra	d0,.c
	lea	RRAM+$1f30,a0		; wave RAM
	moveq	#16-1,d0
.w:	move.b	(a0)+,(a1)+
	dbra	d0,.w
	move.b	HyNoiseW,(a1)+
	IFND	HY_SQ8
	move.b	HySqTier,(a1)+
	move.b	HySqTier+1,(a1)+
	ELSE
	clr.b	(a1)+
	clr.b	(a1)+
	ENDC
	move.b	RRAM+$1f22,(a1)+	; NR43 (the noise clock and width)
	clr.w	(a1)+
	move.l	a1,A1tSWrP
	movem.l	(sp)+,d0/a0-a1
.x0:	rts

; ahi.s HyAudDma: d0.w = a DMACON audio write (bit 15 set/clear, bits 0-3); every register
; and the flags kept
A1tDmaD0:
	move.w	ccr,-(sp)
	move.l	d1,-(sp)
	move.w	d0,d1
	and.w	#15,d1
	tst.w	d0
	bmi.s	.on
	not.w	d1
	and.w	d1,A1tPDma
	bra.s	.x
.on:	or.w	d1,A1tPDma
.x:	move.l	(sp)+,d1
	move.w	(sp)+,ccr
	rts

	SECTION	a1tdata,DATA
A1tHead:	dc.b	"A1T1"
	dc.l	0,A1T_BITS,A1T_SLOT
A1tName:	dc.b	"GB:AmiGB.t",0
A1tOutName:	dc.b	"GB:AmiGB.snap",0
A1tDrawF:	dc.b	0
	even
A1tExit:	dc.l	0		; exit frame (0 = AutoExit only)
A1tLeft:	dc.l	0		; snapshots still to take
A1tNextP:	dc.l	A1tFile+12	; the next snapshot frame
A1tBuf:		dc.l	0
A1tWrP:		dc.l	0
A1tSBuf:	dc.l	0		; the sound log
A1tSWrP:	dc.l	0
A1tSLeft:	dc.l	0
A1tSAll:	dc.l	0
A1tSndName:	dc.b	"GB:AmiGB.snd",0
	even
A1tSTabs:	dc.l	HyDuty
	IFND	HY_SQ8
	dc.l	HyDuty4,HyDuty2
	ELSE
	dc.l	0,0
	ENDC
	IFND	NO_SQDC
	IFND	HY_SQ8
	dc.l	HyDutyDC
	ELSE
	dc.l	0
	ENDC
	ELSE
	dc.l	0
	ENDC
	dc.l	HyWave32,HyWave16,HyWave8
	IFND	NO_SQHIGH
	dc.l	HyWave4,HyWave2
	ELSE
	dc.l	0,0
	ENDC
	dc.l	HyNoise7,HyNoise15
	IFND	NO_NOISERATE
	dc.l	HyNoise7T
	ELSE
	dc.l	0
	ENDC
	dc.l	C_SIZE
A1tSHead:	dc.b	"A1S2"
	dc.l	0,A1T_SREC
	ds.l	13

	SECTION	a1tbss,BSS
A1tFile:	ds.b	A1T_FILESIZE
	even
A1tPSh:		ds.b	64		; Paula's voices as last written (PAULAW etc., hybrid.asm)
A1tPDma:	ds.w	1		; the audio DMA bits as last written
	even

