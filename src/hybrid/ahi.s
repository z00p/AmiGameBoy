; ahi.s - the RTG AHI program's sound (HY_AHI): Game Boy sound through AHI instead of Paula.
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
;
; The sound module is ahi-framework's (src/ahi: sndahi.s, sndmode.s, sndthaw.s, SOURCE.txt).
; sound.s keeps its channel logic. In this program, while AHI is open, its Paula register writes
; go to four voices in RAM laid out as AUDx (VpRegs: LC, LEN, PER, VOL, 16 bytes each) and a
; virtual DMACON (VpDma), with Paula's rules:
;   - a voice plays its loop (LC, LEN words) one byte every PER colour clocks (3546895 Hz, PAL,
;     the clock sound.s works its periods out in); at the loop's end it takes LC and LEN again,
;     so a new LC/LEN written while it plays starts at the end of the loop playing now;
;   - PER and VOL take effect at once (VOL 0-64, above 64 counts as 64; PER under 124 as 124);
;   - DMA on from idle loads LC/LEN and starts; DMA off lets the byte playing end, then the voice
;     is idle and holds that byte (as Paula's output does); DMA on again before that (off/on in a
;     row) starts LC/LEN at the end of the byte playing: what Paula does after the voice goes idle.
; C_VOICE (sound.s) points at these voices; HyVpBase is the voice base for the writes that are
; not through C_VOICE. The absolute writes and busy-waits, decided by what Paula would do:
;   HySndInit     the voices' set-up at HyVpBase, audio DMA on through HyAudDma (ADKCON is still
;                 written to Paula: it has no voices of its own here, and Paula is the fallback)
;   HySndStop     VOL 0 at HyVpBase, DMA off through HyAudDma
;   HySndNoise    a width change: Paula voice 3 DMA off, the new LC/LEN, a busy-wait of one old
;                 period (or HySndPend: on again at the next VBL but one), DMA on. All of it was to
;                 find the moment the voice goes idle; here DMA off/on: the new sample starts at
;                 the end of the byte playing, which is that moment, with no wait
;   HyWaveRst     Paula: DMA off, wait for AUD2's word to end (INTREQ AUD2), wait out the idle
;                 states, DMA on. Here DMA off/on: the wave's loop starts again at the end of the
;                 byte playing (sample 0 for one period, then 1, 2, ..), with no wait
;   hy_nr52       power off: duty 0 written through C_VOICE instead of $DFF0A0/$DFF0B0
;   HyVBL         its voice 3 restart (HySndPend) only ever comes from the Paula path: skipped
;                 while the voices are virtual, and HySndPend is cleared when they become so
; The renderer: SaFrame gives the Game Boy frame's sample count N (the frame runs from one
; hybrid_frame, LY 144, to the next: 154 lines). The per-line hook (snd_high_do) renders every 8
; lines the samples due so far (N x lines / 154), the frame's end the rest, then SaPut. Each
; output sample is the box average of each voice's bytes over its span (3546895 / rate colour
; clocks: band-limited), x VOL, voices 0 and 3 left, 1 and 2 right (Paula's sides), summed and
; scaled x AHI_GAIN: Paula's full range (two voices at 128 x 64 a side) = 16 bits' full range, so
; nothing can clip, and the levels are Paula's own. A register write lands at the start of the
; 8-line slice it falls in (under 0.9 ms early).
;
; The order (ahi-framework asm/README.md "Wiring it into an emulator", as AmiPCEngine):
;   AhiRunOpen   OS alive, before each CongelaAMIGA (Power On, Continue): ahi.device, the mode,
;                SaOpen; any failure: Paula, AhiNote says why
;   HyVpPick     Power On, before HySndInit: virtual voices if AHI opened, else Paula's
;   HyVpCont     Continue, after CongelaAMIGA (for the menu's voices-on): into or out of the
;                virtual voices as this visit's AHI opened or not
;   AhiFrameNext hybrid_frame after the frame wait: the first time AhiStart (the frame measured,
;                SaStart, StThaw $C020), then each frame SaPoll (T-pre), SaFrame; AHI gave up
;                (D1 = -1): AhiFallBack (StFreeze, the voices copied into Paula, Paula from then on)
;   VpLine       every line: the slices
;   AhiFrameEnd  hybrid_frame's start (the frame's end): the rest, SaPut
;   AhiStop      HyMenuLeave, still thawed: SaStop, StFreeze
;   AhiRunClose  HyMenuLeave after DescongelaAMIGA, OS alive: SaClose, ahi.device closed
; The takeover keeps INTEN and EXTER on when AHI is open (CongelaAMIGA clears $1FFF, not $7FFF),
; and every INTREQ clear keeps EXTER and SOFTINT pending; HyVBL requests SOFTINT while AHI plays.
;
; Stack: the engine runs on HyEngStack (menu.s), not the task's stack, and with the OS let in a
; task switch can happen there. Exec's Switch (Kickstart 3.2, exec 47) saves the context on the
; user stack and keeps it in tc_SPReg with no check against tc_SPLower/tc_SPUpper, so that is
; safe; HyEngStack has room for the largest frame (68040/060 FPU state, about 300 bytes). For
; the play window the task's bounds are widened to take in HyEngStack too (AhiStkSet, OS alive,
; widening only; put back in AhiRunClose), so OS code that compares SP with them (intuition's
; stack probe does) sees SP inside the task's stack wherever the engine is.
;
; The mode: CLI word AHIMODE=AUTO | $ID | 0xID | OFF (anywhere in the arguments), or the
; ToolType AHIMODE (lupa.s); AUTO (AHI Prefs' default mode) without either; OFF: Paula.
;
; Test switches (AutoExit builds with HY_MENUPIC): GB:AmiGB.ahi, one line per play segment with
; the module's statistics (SaStats) at each AhiStop; HY_AHIDUMP=s keeps the first s seconds of
; the stream handed to SaPut and writes it to GB:AmiGB.ahidump at the end ("AHD1", rate, bytes,
; frames, then S16BE L/R pairs); HY_AHICYC=n leaves for the menu at frames n and 2n and comes
; back each time (menu.s HyAutoStart), then the program quits after AutoExit.

	IFND	HY_MENU
	FAIL	HY_AHI needs HY_MENU
	ENDC
	IFND	GBC_RTG
	IFND	AGB_SOUNDMENU		; (the Sound menu: the AGA program carries AHI too)
	FAIL	HY_AHI needs GBC_RTG
	ENDC
	ENDC
	IFND	HY_LUPA
	FAIL	HY_AHI needs HY_LUPA
	ENDC
	IFD	NO_SOUND
	FAIL	HY_AHI needs the sound (no NO_SOUND)
	ENDC
	IFD	HY_SQ8
	FAIL	HY_AHI is not made for HY_SQ8
	ENDC

; HY_AHITRACE (test): a character at each step to the serial port (115200 baud), values in hex
AHITC	MACRO
	IFD	HY_AHITRACE
	move.l	d0,-(sp)
	moveq	#\1,d0
	jsr	AhiTrC
	move.l	(sp)+,d0
	ENDC
	ENDM
AHITH	MACRO
	IFD	HY_AHITRACE
	move.l	d0,-(sp)
	move.l	\1,d0
	jsr	AhiTrH
	move.l	(sp)+,d0
	ENDC
	ENDM

	IFND	AHI_RATE
AHI_RATE	=48000
	ENDC
	IFND	AHI_GAIN
AHI_GAIN	=2		; output = (voices x VOL summed a side) x AHI_GAIN: 2 = Paula's range
	ENDC
AHI_FRAMECC	=59385		; a Game Boy frame (59.7275 Hz) in colour clocks until AhiStart measures it
AHI_PALCC	=3546895	; colour clocks a second (PAL): sound.s's periods count in these
AHI_KEEPRQ	=$2004		; INTREQ: EXTER, SOFTINT kept pending at the takeover's clears

; virtual voice state (VpSt), one block a voice
VS_PTR	=0		; l the next byte
VS_REM	=4		; l bytes left in the loop after the byte playing
VS_CNT	=8		; l colour clocks left of the byte playing, 24.8
VS_CUR	=12		; w the byte playing, sign-extended
VS_ST	=14		; b 0 idle (holds VS_CUR), 1 playing, 2 DMA off: idle at the byte's end
VS_RST	=15		; b LC/LEN at the byte's end (DMA on)
VS_SIZE	=16

	SECTION	ahicode,CODE

; ---- OS alive, before CongelaAMIGA (Power On and Continue). Keeps every register.
AhiRunOpen:
	movem.l	d0-d2/a0-a1/a6,-(sp)
	AHITC	111		; o
	sf	AhiOn
	sf	AhiPlay
	sf	AhiGone
	move.b	#AHI_N_OFF,AhiNote
	IFD	AGB_SOUNDMENU		; the Sound menu's choice (sndmenu.s: the prefs, the word, a pick)
	sf	sm_ran
	sf	sm_slow
	IFD	GBC_RTGMODE
	move.b	gbc_mdtold,sm_mdtold
	ENDC
	tst.b	sm_out
	beq.w	.x			; Paula
	move.b	#AHI_N_CPU,AhiNote
	tst.b	sm_cpuok
	beq.w	.x			; below a 68040
	ELSE
	tst.b	AhiOff
	bne.w	.x			; AHIMODE=OFF
	ENDC
	move.b	#AHI_N_NODEV,AhiNote
	jsr	SaLib
	AHITC	108		; l
	tst.l	d0
	beq.w	.x			; no ahi.device
	IFD	AGB_SOUNDMENU		; the chosen mode, else the saved one, else the default
	move.l	sm_mode,d1
	moveq	#SM_AUTO,d0
	tst.l	d1
	beq.s	.k
	moveq	#SM_ID,d0
.k:	move.l	DirPrefs+SM_PREFMODE,d2
	ELSE
	move.l	AhiWordK,d0
	move.l	AhiWordId,d1
	moveq	#0,d2			; no prefs ID (yet)
	ENDC
	jsr	SmResolve
	AHITC	114		; r
	lea	AhiCfg,a0
	move.l	d0,SA_MODE(a0)
	move.l	#AHI_RATE,SA_RATE(a0)
	move.l	#AHI_PALCC,SA_EFREQ(a0)	; colour clocks
	move.l	#AHI_FRAMECC,SA_FRAMET(a0)
	jsr	SaOpen
	AHITC	113		; q
	AHITH	d0
	AHITH	d1
	move.b	d1,AhiErr
	tst.l	d0
	beq.s	.no
	cmp.l	#8000,d0		; the voices' sums need 8 kHz or more (24.8 spans)
	bcc.s	.rok
	jsr	SaClose
	move.b	#SA_E_RATE,AhiErr
	bra.s	.no
.rok:	move.l	d0,AhiRate
	IFD	AGB_SOUNDMENU
	bsr.w	AhiPaulaDrv		; a mode on AHI's Paula driver (paula.audio) needs the AUD
	tst.l	d0			; interrupts the play holds off: no sound, only clicks (z00p,
	beq.s	.drv			; 14 Dec 2026, A1200 AGA). Paula direct instead, as AmiMasterGear
	jsr	SaClose
	jsr	SaUnlib
	move.b	#AHI_N_PDRV,AhiNote
	bra.s	.x
.drv:
	ENDC
	st	AhiOn
	move.b	#AHI_N_AHI,AhiNote
	bsr.w	AhiStkSet
	IFD	HY_AHIDUMP
	bsr.w	AhiDumpAlloc
	ENDC
	bra.s	.x
.no:	jsr	SaUnlib			; the mode won't open (or a single-client driver is busy)
	move.b	#AHI_N_FAIL,AhiNote
.x:
	AHITC	79		; O
	IFD	HY_AHITRACE
	moveq	#0,d0
	move.b	AhiNote,d0
	add.b	#"0",d0
	jsr	AhiTrC
	ENDC
	movem.l	(sp)+,d0-d2/a0-a1/a6
	rts

	IFD	AGB_SOUNDMENU
; ---- OS alive, after SaOpen: D0 = -1 when the mode got (SaModeGot) is on AHI's Paula driver
; (AHIDB_Driver "paula", any case), else 0. Keeps the other registers.
AhiPaulaDrv:
	movem.l	d1/a0-a2/a6,-(sp)
	clr.b	AhiDrv
	move.l	SaAhi,a6
	move.l	SaModeGot,d0
	lea	AhiDrvTags,a1
	sub.l	a2,a2
	jsr	-108(a6)		; AHI_GetAudioAttrsA
	lea	AhiDrv,a0
	lea	AhiPaulaStr(pc),a1
.c:	move.b	(a0)+,d1
	or.b	#$20,d1			; lower case
	cmp.b	(a1)+,d1
	bne.s	.n
	tst.b	(a1)
	bne.s	.c
	tst.b	(a0)			; "paula" and no more
	bne.s	.n
	moveq	#-1,d0
	bra.s	.r
.n:	moveq	#0,d0
.r:	movem.l	(sp)+,d1/a0-a2/a6
	rts
AhiPaulaStr:	dc.b	"paula",0
	even
	ENDC

; ---- OS alive, HyMenuLeave after DescongelaAMIGA. Keeps every register.
AhiRunClose:
	AHITC	67		; C
	movem.l	d0-d4/a0-a2/a6,-(sp)
	IFD	AGB_SOUNDMENU		; the window title: what the sound played on (sndmenu.s)
	jsr	sm_tell
	ENDC
	tst.b	AhiOn
	beq.s	.x
	sf	AhiOn
	sf	AhiPlay
	jsr	SaClose
	jsr	SaUnlib
	bsr.w	AhiStkBack
.x:	movem.l	(sp)+,d0-d4/a0-a2/a6
	rts

; ---- the task's stack bounds take in HyEngStack (OS alive; widening only, so SP is inside them
; at every step). Uses d0/a0-a1/a6.
AhiStkSet:
	tst.b	AhiStk
	bne.s	.x
	move.l	4.w,a6
	move.l	$114(a6),a0		; ThisTask
	move.l	$3a(a0),AhiSpL		; tc_SPLower
	move.l	$3e(a0),AhiSpU		; tc_SPUpper
	lea	HyEngStack,a1
	cmp.l	$3a(a0),a1
	bcc.s	.l
	move.l	a1,$3a(a0)
.l:	lea	HY_ENGSTACK(a1),a1
	cmp.l	$3e(a0),a1
	bls.s	.u
	move.l	a1,$3e(a0)
.u:	st	AhiStk
.x:	rts
; ---- and back (OS alive, SP on the task's stack). Uses a0/a6.
AhiStkBack:
	tst.b	AhiStk
	beq.s	.x
	sf	AhiStk
	move.l	4.w,a6
	move.l	$114(a6),a0
	move.l	AhiSpL,$3a(a0)
	move.l	AhiSpU,$3e(a0)
.x:	rts

; ---- Power On, before HySndInit (frozen): the voices for this run. Keeps every register.
HyVpPick:
	AHITC	80		; P
	IFD	AGB_SOUNDMENU		; a game runs on this visit (sndmenu.s sm_tell)
	st	sm_ran
	ENDC
	tst.b	AhiOn
	bne.w	HyVpSel
;	fall through
; ---- Paula's voices from now (C_VOICE, HyVpBase). Keeps every register.
HyVpPaula:
	movem.l	d0/a0,-(sp)
	sf	HyVpOn
	move.l	#$dff0a0,d0
	bra.s	HyVpSet
; ---- the virtual voices from now: idle, DMA off. Keeps every register.
HyVpSel:
	movem.l	d0/a0,-(sp)
	st	HyVpOn
	clr.b	HySndPend		; (Paula's voice 3 restart: none to come)
	lea	VpSt,a0
	moveq	#4*VS_SIZE/4-1,d0
.c:	clr.l	(a0)+
	dbra	d0,.c
	clr.b	VpDma
	IFD	HY_AHINOISE
	clr.l	VpRegs+3*16+12		; voice 3: PER until HyVpNoise gives a fine period
	bsr.w	HyVpNoiseInit
	ENDC
	move.l	#VpRegs,d0
HyVpSet:
	move.l	d0,HyVpBase
	lea	HyCh1,a0
	move.l	d0,C_VOICE(a0)
	add.l	#16,d0
	move.l	d0,C_SIZE+C_VOICE(a0)
	add.l	#16,d0
	move.l	d0,2*C_SIZE+C_VOICE(a0)
	add.l	#16,d0
	move.l	d0,3*C_SIZE+C_VOICE(a0)
	movem.l	(sp)+,d0/a0
	rts

; ---- Continue, after CongelaAMIGA: the voices on again (Paula kept her registers, the virtual
; voices theirs), into or out of the virtual voices as this visit's AHI opened. Keeps every
; register.
HyVpCont:
	AHITC	75		; K
	movem.l	d0-d3/a0-a1/a6,-(sp)
	tst.b	AhiOn
	beq.s	.paula
	tst.b	HyVpOn
	bne.s	.vp
	bsr.s	HyVpSel			; Paula -> virtual: her registers can't be read, so the
	bsr.w	HyVpRebuild		; voices are worked out again from the channels
.vp:	move.w	#$800f,d0
	bsr.w	HyAudDma
	bra.s	.vol
.paula:	tst.b	HyVpOn
	beq.s	.p
	bsr.w	HyVpToPaula		; virtual -> Paula: the voices copied
.p:	move.w	#$800f,$dff096
.vol:	jsr	HySndAllVol
	IFD	AGB_SOUNDMENU		; a game runs on this visit (sndmenu.s sm_tell)
	st	sm_ran
	ENDC
	movem.l	(sp)+,d0-d3/a0-a1/a6
	rts

; ---- the virtual voices into Paula (DMA off there, frozen): LC, LEN, PER, VOL, then Paula's
; voices from now; the caller turns her DMA on. Keeps every register.
HyVpToPaula:
	movem.l	d0/a0-a1,-(sp)
	lea	VpRegs,a0
	lea	$dff0a0,a1
	moveq	#4-1,d0
.v:	move.l	(a0),(a1)
	move.w	4(a0),4(a1)
	move.w	6(a0),6(a1)
	move.w	8(a0),8(a1)
	lea	16(a0),a0
	lea	16(a1),a1
	dbra	d0,.v
	bsr.w	HyVpPaula
	IFD	HY_AHINOISE		; voice 3 played the fast-RAM LFSR at a fine period: Paula's
	movem.l	d1-d3/a6,-(sp)		; sample, period and level for NR43 again
	move.b	#$7f,HyNoiseW
	jsr	HySndNoise
	movem.l	(sp)+,d1-d3/a6
	ENDC
	movem.l	(sp)+,d0/a0-a1
	rts

; ---- the virtual voices from the channels (after Paula): HySndInit's loops, then each
; channel's loop, period and noise sample as its last writes left them. HyVpOn set. Uses
; d0-d3/a0-a1/a6.
HyVpRebuild:
	lea	VpRegs,a0
	lea	HyDuty,a1
	bsr.s	.def
	bsr.s	.def
	lea	HyWave32,a1
	bsr.s	.def
	lea	HyNoise15,a1
	bsr.s	.def
	move.w	#$ffff,HySqTier		; squares: the loop for the pitch, duty from NRx1
	lea	HyCh1,a0
	jsr	HySndPerSq
	lea	HyCh2,a0
	jsr	HySndPerSq
	lea	HyCh3,a0
	jsr	HySndPerWave
	move.b	#$7f,HyNoiseW		; noise: the sample for NR43 again
	jmp	HySndNoise
.def:	move.l	a1,(a0)
	move.w	#4,4(a0)
	move.w	#400,6(a0)
	clr.w	8(a0)
	lea	16(a0),a0
	rts

; ---- d0.w = a DMACON value for the audio voices (bit 15 set/clear, bits 0-3): Paula's, or
; the virtual voices'. Keeps every register.
HyAudDma:
	IFD	HY_A1T			; (test builds: the DMA bits in A1tPDma, a1t.s)
	jsr	A1tDmaD0
	ENDC
	tst.b	HyVpOn
	bne.s	.vp
	move.w	d0,$dff096
	rts
.vp:	movem.l	d1/a0,-(sp)
	lea	VpSt,a0
	moveq	#0,d1
.v:	btst	d1,d0
	beq.s	.n
	tst.w	d0
	bmi.s	.on
	bclr	d1,VpDma
	beq.s	.n			; was off
	cmp.b	#1,VS_ST(a0)
	bne.s	.n
	move.b	#2,VS_ST(a0)		; the byte playing ends, then idle
	bra.s	.n
.on:	bset	d1,VpDma
	bne.s	.n			; was on
	tst.b	VS_ST(a0)
	bne.s	.st			; not idle yet: LC/LEN at the byte's end
	clr.l	VS_CNT(a0)		; idle: LC/LEN now
.st:	move.b	#1,VS_ST(a0)
	st	VS_RST(a0)
.n:	lea	VS_SIZE(a0),a0
	addq.w	#1,d1
	cmp.w	#4,d1
	bne.s	.v
	movem.l	(sp)+,d1/a0
	rts

; ---- sound.s HySndNoise, the virtual voice 3 (a0 = HyCh4): the new noise sample (LC, LEN just
; written) from the end of the byte playing: DMA off and on. Uses d0.
HyVpRst3:
	move.w	#$0008,d0
	bsr.w	HyAudDma
	move.w	#$8008,d0
	bsr.w	HyAudDma
	jmp	HySndInRange
; ---- sound.s HyWaveRst, the virtual voice 2: the wave's loop from its start at the end of the
; byte playing (PER is set already): DMA off and on. Uses d0.
HyVpRst2:
	move.w	#$0004,d0
	bsr.w	HyAudDma
	move.w	#$8004,d0
	bra.w	HyAudDma

	IFD	HY_AHINOISE
; ---- sound.s HySndNoise, the virtual voice 3 (a0 = HyCh4, d0.w = NR43's s x 8 + r): the noise
; as the Game Boy clocks it, 524288 / r / 2^(s+1) Hz (r = 0: 0.5), at any rate: the whole LFSR
; sequence (15-bit: 32767 steps, 7-bit: 127) from fast RAM at that clock's fine period (24.8
; colour clocks: 3546895 x 2r x 2^s / 2048, 2r = 1 for r = 0), at full level. The renderer's
; box average over each output sample is the band limit, as the PCE noise's. Paula's top rate
; doesn't come into it, so no level-by-clock (C_GAIN) and no buzz tables. PER keeps Paula's
; period (HyVpToPaula). Uses d0-d3/a1/a6.
HyVpNoise:
	move.w	d0,d2
	lea	HyNoisePer,a6
	move.w	(a6,d0.w*2),d1
	bne.s	.c
	jmp	HySndHigh		; s = 14, 15: no clock
.c:
	move.l	C_VOICE(a0),a1
	move.w	d1,HyNoiseP
	move.w	d1,6(a1)
	moveq	#7,d1
	and.w	d2,d1			; r
	add.w	d1,d1
	bne.s	.r
	moveq	#1,d1			; 2r, 1 for r = 0
.r:	move.l	#3546895,d3
	mulu.l	d1,d3
	lsr.w	#3,d2			; s
	sub.w	#11,d2
	bcc.s	.up
	neg.w	d2			; 2^s / 2048, rounded
	moveq	#1,d1
	lsl.l	d2,d1
	lsr.l	#1,d1
	add.l	d1,d3
	lsr.l	d2,d3
	bra.s	.f
.up:	lsl.l	d2,d3
.f:	move.l	d3,12(a1)		; the fine period
	tst.b	C_GAIN(a0)
	beq.s	.g
	clr.b	C_GAIN(a0)		; full level
	jsr	HySndVol
	move.l	C_VOICE(a0),a1
.g:	moveq	#-2,d1			; HyNoiseW: $FE 15-bit, $FD 7-bit (the fast-RAM sequences)
	lea	HyNoise15F,a6
	move.w	#32767,d2
	btst	#3,RRAM+$1f22
	beq.s	.w
	moveq	#-3,d1
	lea	HyNoise7F,a6
	move.w	#127,d2
.w:	cmp.b	HyNoiseW,d1
	bne.s	.n
	jmp	HySndInRange
.n:	move.b	d1,HyNoiseW		; another sequence: from the end of the byte playing
	move.l	a6,(a1)
	move.w	d2,4(a1)
	bra.w	HyVpRst3

; ---- HySndInit's time (the virtual voices' program only): the two sequences in fast RAM, as
; sound.s builds them (+120 where bit 0 is clear, -120 where set): 15-bit, two periods of 32767
; (a whole number of words); 7-bit, two of 127. Keeps every register.
HyVpNoiseInit:
	movem.l	d0-d1/d3/a0,-(sp)
	tst.b	HyVpNzOk
	bne.s	.x
	st	HyVpNzOk
	lea	HyNoise15F,a0
	move.w	#$7fff,d1
	move.w	#2*32767-1,d3
.l15:	moveq	#120,d0
	btst	#0,d1
	beq.s	.a
	moveq	#-120,d0
.a:	move.b	d0,(a0)+
	move.w	d1,d0
	lsr.w	#1,d0
	eor.w	d1,d0
	lsr.w	#1,d1
	and.w	#1,d0
	ror.w	#2,d0			; -> bit 14
	or.w	d0,d1
	dbra	d3,.l15
	lea	HyNoise7F,a0
	move.w	#$7f,d1
	move.w	#2*127-1,d3
.l7:	moveq	#120,d0
	btst	#0,d1
	beq.s	.b
	moveq	#-120,d0
.b:	move.b	d0,(a0)+
	move.w	d1,d0
	lsr.w	#1,d0
	eor.w	d1,d0
	lsr.w	#1,d1
	and.w	#1,d0
	lsl.w	#6,d0			; -> bit 6
	or.w	d0,d1
	dbra	d3,.l7
.x:	movem.l	(sp)+,d0-d1/d3/a0
	rts
	ENDC

; ---- AhiFrameNext (frozen, the frame's first AHI frame): the frame measured, the renderer's
; constants, SaStart, the thaw. Uses d0-d2/a0-a1.
AhiStart:
	bsr.w	AhiLines		; lines a screen frame (BEAMCON0 as play has it)
	move.l	#227,d1
	cmp.w	#287,d0
	bhi.s	.pal
	mulu.w	#455,d0			; NTSC lines: 227.5 colour clocks
	lsr.l	#1,d0
	bra.s	.vb
.pal:	mulu.w	d1,d0
.vb:	move.l	d0,AhiVblCC
	moveq	#0,d1			; the Game Boy frame = the VBL x 65536 / HyVblRate
	swap	d0
	move.w	d0,d1
	clr.w	d0			; d1:d0 = VBL cc << 16
	divu.l	HyVblRate,d1:d0
	IFD	HY_DISPPACE		; test: the display paces the frames (hybrid_frame): the
	tst.b	gbc_rdbuf		; Game Boy frame is the display's (800 samples at 48 kHz
	beq.s	.ndp			; for 60 Hz)
	tst.b	gbc_rtg_on
	beq.s	.ndp
	IFD	HY_DPAUTO		; 2.8: only on a display found to run at 60 Hz (gbc_dpcal), with
	tst.b	gbc_rdp60		; Pacing = 60 Hz; otherwise the chipset paces, as in 2.7
	beq.s	.ndp
	IFD	HY_PACEOPT
	tst.b	hy_60on
	beq.s	.ndp
	ENDC
	ENDC
	move.l	#(AHI_PALCC+HY_DISPPACE/2)/HY_DISPPACE,d0
.ndp:
	ENDC
	move.l	d0,AhiFrameCC
	jsr	SaSetFrame
	move.l	#AHI_PALCC,d0		; the output sample's span, 24.8 colour clocks:
	lsl.l	#8,d0			; 3546895 x 256 / rate, rounded
	move.l	AhiRate,d1
	lsr.l	#1,d1
	add.l	d1,d0
	divu.l	AhiRate,d0
	move.l	d0,VpSpan
	move.l	d0,d2			; x AHI_GAIN / span, x 2^32 (the 64-bit product's high long)
	moveq	#AHI_GAIN,d1
	moveq	#0,d0
	divu.l	d2,d1:d0
	move.l	d0,VpMul
	IFD	HY_AHIHPF
	move.l	#12288000,d0		; the high-pass's K = 65536 x 187.5 / rate, rounded: Mesen's
	move.l	AhiRate,d1		; pole (1 - 2^-9 a sample at 96 kHz), 30 Hz (the DMG's: 28)
	lsr.l	#1,d1
	add.l	d1,d0
	divu.l	AhiRate,d0
	move.l	d0,VpHpK
	lea	VpHp,a0
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	ENDC
	AHITC	83		; S
	AHITH	AhiVblCC
	AHITH	AhiFrameCC
	AHITH	VpSpan
	IFD	HY_DPRESYNC
	clr.w	AhiRsN
	sf	AhiRsHush
	sf	gbc_rddbl
	ENDC
	jsr	SaStart
	IFD	HY_DPPRE		; test (HY_DISPPACE): one silent display frame of sound
	tst.b	gbc_rdbuf		; first, so a flip that misses its blank finds a block
	beq.s	.npre			; still waiting (SA_STEER's trough rule keeps it)
	tst.b	gbc_rtg_on
	beq.s	.npre
	move.l	AhiRate,d0
	divu.w	#HY_DISPPACE,d0
	and.l	#$fffe,d0
	lea	AhiZero,a0
	jsr	SaPut
.npre:
	ENDC
	move.w	#$0020,d0		; the play mask (VERTB)
	jsr	StThaw
	clr.w	VpLn
	clr.w	VpDone
	clr.w	VpN
	st	AhiPlay
	rts

; ---- lines in the screen's frame -> d0.w, 263 or 313 (beam: the highest line seen between two
; wraps).
; Uses d0-d2.
AhiLines:
	bsr.s	.wrap
	moveq	#0,d2
.l:	bsr.s	.line
	cmp.w	d1,d0
	bcs.s	.x			; wrapped
	move.w	d0,d1
	cmp.w	d2,d0
	bls.s	.l
	move.w	d0,d2
	bra.s	.l
.x:	move.w	#263,d0			; the highest line read says which frame BEAMCON0 gives: in
	cmp.w	#287,d2			; WinUAE (JIT) the reads are too sparse to count the lines, so
	bls.s	.r			; NTSC's 263 or PAL's 313 (as AmiPCEngine's SndMeasure)
	move.w	#313,d0
.r:	rts
.wrap:	bsr.s	.line			; wait for the beam to wrap
	move.w	d0,d1
.w:	bsr.s	.line
	cmp.w	d1,d0
	bcs.s	.wx
	move.w	d0,d1
	bra.s	.w
.wx:	move.w	d0,d1
	rts
.line:	move.l	d1,-(sp)		; V8-V0, from two reads of the same line (VPOSR's V8 and
	move.l	$dff004,d0		; VHPOSR's V7-V0 may come from lines 255 and 256)
	move.l	$dff004,d1
	eor.l	d0,d1
	and.l	#$1ff00,d1
	beq.s	.lc
	move.l	$dff004,d0
.lc:	move.l	(sp)+,d1
	lsr.l	#8,d0
	and.w	#$1ff,d0
	rts

; ---- hybrid_frame after the frame wait (frozen; the OS may be called here: T-pre). Keeps
; every register.
AhiFrameNext:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	AhiPlay
	bne.s	.play
	tst.b	AhiOn
	beq.s	.x
	tst.b	AhiGone
	bne.s	.x
	bsr.w	AhiStart
	bra.s	.fr
.play:
	IFD	HY_DPRESYNC
	bsr.w	AhiResync
	ENDC
	jsr	SaPoll			; the OS window's work (start, watchdog)
.fr:	jsr	SaFrame
	tst.l	d1
	bpl.s	.ok
	bsr.s	AhiFallBack		; AHI gave up (the start watchdog): Paula from here
	bra.s	.x
.ok:	move.w	d0,VpN
	IFD	HY_AHITRACE
	addq.l	#1,AhiTrN
	move.l	AhiTrN,d2
	and.w	#255,d2
	bne.s	.nt
	AHITC	46		; .
	moveq	#0,d2
	move.w	d0,d2
	AHITH	d2
	AHITH	d1
.nt:
	ENDC
	clr.w	VpLn
	clr.w	VpDone
	IFNE	AutoExit
	addq.l	#1,AhiFrames
	ENDC
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- AHI gave up in play (frozen): EXTER and SOFTINT off, the virtual voices into Paula and
; her DMA on as the virtual DMACON has it. Uses d0-d1/a0-a1.
AhiFallBack:
	AHITC	70		; F
	IFNE	AutoExit
	bsr.w	AhiSnap
	ENDC
	IFD	HY_RTGTHAW		; (RTG: EXTER and SOFTINT stay on)
	tst.b	gbc_rtg_on
	bne.s	.keep
	ENDC
	jsr	StFreeze
.keep:
	sf	AhiPlay
	st	AhiGone
	move.b	#AHI_N_GONE,AhiNote
	IFD	AGB_SOUNDMENU		; hooks on fewer than 1/4 of the frames: the mode is too slow
	move.l	SaHooks,d0		; (sndmenu.s sm_tell)
	lsl.l	#2,d0
	cmp.l	SaFrames,d0
	scs	sm_slow
	ENDC
	moveq	#0,d0
	move.b	VpDma,d0
	bsr.w	HyVpToPaula
	IFD	HY_AHISTEREO
	movem.l	d0-d3/a0-a1,-(sp)	; Paula's volumes: NR50 and NR51 in them again
	jsr	HySndAllVol
	movem.l	(sp)+,d0-d3/a0-a1
	ENDC
	or.w	#$8000,d0
	move.w	d0,$dff096
	rts

; ---- test (HY_DISPPACE, HY_DPRESYNC=n), AhiFrameNext in play before SaPoll (T-pre): a flip
; that missed its blank (gbc_rtg.s gbc_rddbl) while the stream plays, between its frames 20 and n
; (SaFrames), starts the AHI stream again: SaStop (the sound off), SA_HUSH frames for the hush's
; own hook to drain (as the module's watchdog restart), SaStart (the ring empty; SaPoll starts it
; once 2 blocks wait). At most 4 a play; the screen is left alone. Tells whether the stream's
; start sets the good or bad phase (docs/jitter-log.md). Uses d0-d1/a0-a1.
	IFD	HY_DPRESYNC
AhiResync:
	tst.b	AhiRsHush
	beq.s	.det
	subq.b	#1,AhiRsHush
	bne.s	.x
	jsr	SaStart
	bra.s	.x
.det:	tst.b	gbc_rddbl
	beq.s	.x
	sf	gbc_rddbl
	cmp.b	#SA_ST_PLAY,SaState
	bne.s	.x
	move.l	SaFrames,d0
	cmp.l	#20,d0
	bcs.s	.x
	cmp.l	#HY_DPRESYNC,d0
	bcc.s	.x
	cmp.w	#4,AhiRsN
	bcc.s	.x
	addq.w	#1,AhiRsN
	IFD	HY_SYNCLOG
	SYNCEV	11,AhiRsN
	ENDC
	jsr	SaStop
	move.b	#SA_HUSH,AhiRsHush
.x:	rts
	ENDC

; ---- HyMenuLeave, still thawed, on the task's stack: the sound off, then frozen. Keeps every
; register.
AhiStop:
	AHITC	84		; T
	AHITH	HyFrames
	movem.l	d0-d1/a0-a1,-(sp)
	tst.b	AhiOn
	beq.s	.x
	IFNE	AutoExit
	tst.b	AhiGone			; (AhiFallBack took the gone segment's)
	bne.s	.s
	tst.b	AhiPlay
	beq.s	.s
	bsr.w	AhiSnap
.s:
	ENDC
	sf	AhiPlay
	jsr	SaStop
	jsr	StFreeze
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ---- snd_high_do, every Game Boy line (the engine's registers live): every 8 lines the
; samples due so far. Keeps every register.
	cnop	0,4
VpLine:
	tst.b	AhiPlay
	beq.s	.x
	addq.w	#1,VpLn
	move.l	d0,-(sp)
	moveq	#7,d0
	and.w	VpLn,d0
	movem.l	(sp)+,d0		; (the flags stay)
	bne.s	.x
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	VpN,d0
	mulu.w	VpLn,d0
	divu.w	#154,d0
	cmp.w	VpN,d0
	bls.s	.r
	move.w	VpN,d0
.r:
	IFD	HY_AHICOST
	bsr.w	AhiCostRender
	ELSE
	bsr.s	VpRenderTo
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
.x:	rts

; ---- hybrid_frame's start, the Game Boy frame's end: the rest of the frame, SaPut. Keeps
; every register.
AhiFrameEnd:
	tst.b	AhiPlay
	beq.s	.x
	tst.w	VpLn
	beq.s	.x
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	VpN,d0
	IFD	HY_AHICOST
	bsr.w	AhiCostRender
	ELSE
	bsr.s	VpRenderTo
	ENDC
	lea	VpOut,a0
	move.w	VpN,d0
	IFD	HY_AHIDUMP
	bsr.w	AhiDumpAdd
	ENDC
	jsr	SaPut
	clr.w	VpLn
	movem.l	(sp)+,d0-d7/a0-a6
.x:	rts

; ---- the frame's samples VpDone .. d0.w - 1 into VpOut. Uses every register.
	cnop	0,4
VpRenderTo:
	moveq	#0,d6
	move.w	VpDone,d6
	moveq	#0,d1
	move.w	d0,d1
	sub.l	d6,d1			; samples
	ble.w	.x
	move.w	d0,VpDone
	move.l	d6,VpFrom
	move.l	d1,VpCnt
	lea	VpAccL,a1		; the sums, cleared
	lea	(a1,d6.l*4),a1
	lea	VpAccR,a2
	lea	(a2,d6.l*4),a2
	move.w	d1,d0
	subq.w	#1,d0
.c:	clr.l	(a1)+
	clr.l	(a2)+
	dbra	d0,.c
	lea	VpRegs,a2
	lea	VpSt,a3
	lea	VpSideT,a5
	moveq	#4-1,d0
.v:	move.w	d0,-(sp)
	move.l	VpFrom,d6
	IFD	HY_AHISTEREO
	lea	VpJunk,a1		; NR51: the voice (= the channel) to the left sums, the
	move.l	a1,a6			; right sums, both or neither (it plays on all the same)
	moveq	#3,d5
	sub.w	d0,d5			; the voice
	move.b	RRAM+$1f25,d4		; NR51: bit v right (SO1), bit v + 4 left (SO2)
	btst	d5,d4
	beq.s	.nr
	lea	VpAccR,a6
	lea	(a6,d6.l*4),a6
.nr:	addq.w	#4,d5
	btst	d5,d4
	beq.s	.l
	lea	VpAccL,a1
	lea	(a1,d6.l*4),a1
.l:
	ELSE
	lea	VpAccL,a1
	tst.b	(a5)+
	beq.s	.l
	lea	VpAccR,a1
.l:	lea	(a1,d6.l*4),a1
	ENDC
	move.l	VpCnt,d6
	subq.w	#1,d6
	move.l	VpSpan,d7
	bsr.w	VpVoice
	lea	16(a2),a2
	lea	VS_SIZE(a3),a3
	move.w	(sp)+,d0
	dbra	d0,.v
	move.l	VpFrom,d6		; the sums to words: x AHI_GAIN / span
	lea	VpAccL,a1
	lea	(a1,d6.l*4),a1
	lea	VpAccR,a2
	lea	(a2,d6.l*4),a2
	lea	VpOut,a0
	lea	(a0,d6.l*4),a0
	IFD	HY_AHISTEREO
	moveq	#0,d0			; NR50: each side x (its volume + 1) / 8 (VIN bits ignored)
	move.b	RRAM+$1f24,d0
	moveq	#7,d1
	and.w	d0,d1
	addq.w	#1,d1			; right (bits 2-0) + 1
	lsr.w	#4,d0
	and.w	#7,d0
	addq.w	#1,d0			; left (bits 6-4) + 1
	move.l	VpMul,d7
	move.l	d7,d5
	mulu.l	d0,d7
	lsr.l	#3,d7			; the left side's multiplier
	mulu.l	d1,d5
	lsr.l	#3,d5			; the right side's
	ELSE
	move.l	VpMul,d7
	ENDC
	IFD	HY_AHIHPF
	move.l	VpHpK,d4
	lea	VpHp,a3
	ENDC
	move.l	VpCnt,d6
	subq.w	#1,d6
.o:	move.l	(a1)+,d0
	muls.l	d7,d1:d0
	IFD	HY_AHIHPF
	bsr.s	.hp
	ENDC
	bsr.s	.clip
	move.w	d1,(a0)+
	move.l	(a2)+,d0
	IFD	HY_AHISTEREO
	muls.l	d5,d1:d0
	ELSE
	muls.l	d7,d1:d0
	ENDC
	IFD	HY_AHIHPF
	addq.l	#8,a3
	bsr.s	.hp
	subq.l	#8,a3
	ENDC
	bsr.s	.clip
	move.w	d1,(a0)+
	dbra	d6,.o
.x:	rts
	IFD	HY_AHIHPF
; the output's high-pass (the DMG's coupling capacitors; Mesen 2's blip_buf has the same first-
; order filter): y = x - x' + a y', a = 1 - VpHpK / 65536. a3 = the side's state (x', y' x 256),
; d4 = VpHpK, d1 = x -> y. Uses d0/d2.
.hp:	move.l	d1,d2
	sub.l	(a3),d2
	move.l	d1,(a3)			; x'
	asl.l	#8,d2			; (x - x') x 256
	move.l	4(a3),d0
	add.l	d0,d2
	muls.l	d4,d1:d0		; y' x 256 x K, >> 16
	move.w	d1,d0
	swap	d0
	sub.l	d0,d2
	move.l	d2,4(a3)
	asr.l	#8,d2
	move.l	d2,d1
	rts
	ENDC
.clip:	cmp.l	#32767,d1
	bgt.s	.hi
	cmp.l	#-32768,d1
	bge.s	.ok
	move.w	#-32768,d1
.ok:	rts
.hi:	move.w	#32767,d1
	rts

; ---- one voice over d6.w + 1 samples: a2 = its registers, a3 = its state, a1 = the side's
; sums (added to), d7 = the span (HY_AHISTEREO: a6 = the other side's sums, added to as well).
; Uses d0-d6/a0/a1/a4 (and a6).
	cnop	0,4
VpVoice:
	moveq	#0,d0
	move.w	8(a2),d0		; VOL, 64 at most
	cmp.w	#64,d0
	bls.s	.vl
	moveq	#64,d0
.vl:	move.l	d0,a4
	move.l	VS_PTR(a3),a0
	move.l	VS_CNT(a3),d2
	move.w	VS_CUR(a3),d3
	ext.l	d3
	move.l	VS_REM(a3),d4
.smp:	move.l	d7,d1			; the span left
	moveq	#0,d5			; its sum
.lp:	tst.b	VS_ST(a3)
	beq.w	.hold
	cmp.l	d1,d2
	bhi.w	.part			; the byte outlasts the span
	move.l	d3,d0			; the byte ends inside it
	muls.l	d2,d0
	add.l	d0,d5
	sub.l	d2,d1
	cmp.b	#2,VS_ST(a3)
	beq.s	.stop
	tst.b	VS_RST(a3)
	bne.s	.ld
	tst.l	d4
	bne.s	.fe
.ld:	sf	VS_RST(a3)		; the loop's end (or DMA on): LC, LEN taken now
	move.l	(a2),a0
	moveq	#0,d4
	move.w	4(a2),d4
	bne.s	.ln
	move.l	#$10000,d4		; LEN 0: 65536 words
.ln:	add.l	d4,d4
.fe:	move.b	(a0)+,d3
	ext.w	d3
	ext.l	d3
	subq.l	#1,d4
	IFD	HY_AHINOISE
	move.l	12(a2),d2		; a fine period (24.8, HyVpNoise), else PER
	IFD	HY_AHIFAST
	bne.s	.new
	ELSE
	bne.s	.lp
	ENDC
	ENDC
	moveq	#0,d2
	move.w	6(a2),d2		; PER, taken for each byte
	cmp.w	#124,d2
	bcc.s	.pr
	moveq	#124,d2
.pr:	lsl.l	#8,d2
	IFD	HY_AHIFAST
; a new byte, playing (VS_ST 1, VS_RST 0), d2 = its whole period: the bytes that end inside the
; span summed first, then x the period once (the same sum as byte by byte: the registers
; don't change during a render)
.new:	cmp.l	d1,d2
	bhi.w	.part			; it outlasts the span
	moveq	#0,d0
.run:	add.l	d3,d0
	sub.l	d2,d1
	tst.l	d4
	beq.s	.rx			; the loop's end
	cmp.l	d1,d2
	bhi.s	.rx			; the next byte outlasts the span
	move.b	(a0)+,d3
	ext.w	d3
	ext.l	d3
	subq.l	#1,d4
	bra.s	.run
.rx:	muls.l	d2,d0
	add.l	d0,d5
	tst.l	d4
	bne.s	.fe
	bra.s	.ld
	ELSE
	bra.s	.lp
	ENDC
.stop:	clr.b	VS_ST(a3)		; DMA was off: idle, the byte held
.hold:	move.l	d3,d0
	muls.l	d1,d0
	add.l	d0,d5
	bra.s	.sd
.part:	sub.l	d1,d2
	move.l	d3,d0
	muls.l	d1,d0
	add.l	d0,d5
.sd:	move.l	a4,d0
	muls.l	d0,d5
	add.l	d5,(a1)+
	IFD	HY_AHISTEREO
	add.l	d5,(a6)+		; the other side's sums (or VpJunk)
	ENDC
	dbra	d6,.smp
	move.l	a0,VS_PTR(a3)
	move.l	d2,VS_CNT(a3)
	move.w	d3,VS_CUR(a3)
	move.l	d4,VS_REM(a3)
	rts

; ---- ToolType / CLI value of AHIMODE= (a0): OFF, or SmParse's AUTO / $ID / 0xID. OS alive.
; Keeps every register.
AhiModeVal:
	movem.l	d0-d1/a0,-(sp)
	move.b	(a0),d0
	and.b	#$df,d0
	cmp.b	#"O",d0
	bne.s	.p
	move.b	1(a0),d0
	and.b	#$df,d0
	cmp.b	#"F",d0
	bne.s	.p
	st	AhiOff
	bra.s	.x
.p:	sf	AhiOff
	jsr	SmParse
	move.l	d0,AhiWordK
	move.l	d1,AhiWordId
.x:
	IFD	AGB_SOUNDMENU		; a ToolType: the menu follows (sndmenu.s)
	jsr	sm_word
	ENDC
	movem.l	(sp)+,d0-d1/a0
	rts

; ---- CLI (menu.s Start, before LupaArgs): AHIMODE=value anywhere in the arguments (any
; case), a0 = the line, d0 = its length. Keeps every register.
AhiModeCli:
	AHITC	33		; !
	movem.l	d0-d2/a0-a2,-(sp)
	move.l	d0,d2
.s:	subq.l	#1,d2
	bmi.s	.x
	tst.b	(a0)
	beq.s	.x
	move.l	a0,a1
	lea	AhiModeNom,a2
.c:	move.b	(a2)+,d1
	beq.s	.hit
	move.b	(a1)+,d0
	cmp.b	#97,d0
	bcs.s	.c1
	cmp.b	#122,d0
	bhi.s	.c1
	sub.b	#32,d0
.c1:	cmp.b	d1,d0
	beq.s	.c
	addq.l	#1,a0
	bra.s	.s
.hit:	cmp.b	#"=",(a1)+
	bne.s	.x
	move.l	a1,a0
	bsr.w	AhiModeVal
.x:	movem.l	(sp)+,d0-d2/a0-a2
	rts

	IFD	HY_AHICOST
; ---- (test) VpRenderTo timed from the beam (colour clocks, 227 a line; a wrap adds the screen
; frame), into AhiMixCC. Uses every register.
AhiCostRender:
	move.w	d0,-(sp)
	bsr.s	.pos
	move.l	d0,-(sp)
	move.w	4(sp),d0
	bsr.w	VpRenderTo
	bsr.s	.pos
	sub.l	(sp)+,d0
	bpl.s	.p
	add.l	AhiVblCC,d0
.p:	add.l	d0,AhiMixCC
	addq.l	#2,sp
	rts
.pos:	move.l	$dff004,d0
	move.l	$dff004,d2
	eor.l	d0,d2
	and.l	#$1ff00,d2
	beq.s	.p1
	move.l	$dff004,d0
.p1:	moveq	#0,d2
	move.b	d0,d2
	lsr.l	#8,d0
	and.l	#$1ff,d0
	mulu.w	#227,d0
	add.l	d2,d0
	rts
	ENDC

	IFNE	AutoExit
; ---- (test) this segment's statistics into the table (at AhiStop and AhiFallBack). Uses
; d0-d1/a0-a1.
AhiSnap:
	move.l	AhiSegN,d0
	cmp.l	#AHI_SEGS,d0
	bcc.s	.x
	addq.l	#1,AhiSegN
	mulu.w	#AHI_SEGSZ,d0
	lea	AhiSegs,a0
	add.l	d0,a0
	move.l	a0,-(sp)
	jsr	SaStats
	move.l	(sp)+,a0
	lea	SAS_SIZE(a0),a0
	moveq	#0,d0
	move.b	AhiNote,d0
	move.l	d0,(a0)+
	move.b	AhiErr,d0
	move.l	d0,(a0)+
	move.l	AhiFrameCC,(a0)+
	move.l	AhiVblCC,(a0)+
	move.l	VpSpan,(a0)+
	move.l	AhiFrames,(a0)+
	IFD	HY_AHICOST
	move.l	AhiMixCC,(a0)+
	ENDC
.x:	rts

; ---- (test) OS alive, the program's last leave (menu.s HyMenuLeave, HY_MENUPIC): GB:AmiGB.ahi
; (a line a segment) and the dump. Uses d0-d7/a0-a6.
AhiTestOut:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	HyDosBase,a6
	move.l	#AhiStName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d7
	beq.w	.nost
	moveq	#0,d6			; segment
.seg:	cmp.l	AhiSegN,d6
	bcc.s	.sx
	move.l	d6,d0
	mulu.w	#AHI_SEGSZ,d0
	lea	AhiSegs,a3
	add.l	d0,a3			; this segment's statistics
	lea	AhiLine,a4
	lea	AhiStT,a2
.f:	move.l	(a2)+,d0		; the field's name, 0 = the line's end
	beq.s	.le
	move.l	d0,a0
.n:	move.b	(a0)+,(a4)+
	bne.s	.n
	subq.l	#1,a4
	move.b	#"=",(a4)+
	move.b	#"$",(a4)+
	move.l	(a2)+,d0		; its offset, -1 = the segment's number
	bmi.s	.sn
	move.l	(a3,d0.l),d0
	bra.s	.h
.sn:	move.l	d6,d0
	addq.l	#1,d0
.h:	moveq	#8-1,d1
.hx:	rol.l	#4,d0
	moveq	#15,d2
	and.b	d0,d2
	move.b	.hex(pc,d2.w),(a4)+
	dbra	d1,.hx
	move.b	#" ",(a4)+
	bra.s	.f
.le:	move.b	#10,-1(a4)
	move.l	d7,d1
	move.l	#AhiLine,d2
	move.l	a4,d3
	sub.l	d2,d3
	jsr	dosWrite(a6)
	addq.l	#1,d6
	bra.s	.seg
.hex:	dc.b	"0123456789abcdef"
.sx:	tst.l	AhiSegN			; no segment: a line saying so
	bne.s	.cl
	moveq	#0,d0
	move.b	AhiNote,d0
	add.b	#"0",d0
	move.b	d0,AhiNoSeg+9
	move.l	d7,d1
	move.l	#AhiNoSeg,d2
	moveq	#AhiNoSegE-AhiNoSeg,d3
	jsr	dosWrite(a6)
.cl:
	IFD	HY_VOLPEEK		; (test) "volpeak=" the four voices' highest VOL, hex words
	lea	AhiLine,a4
	lea	AhiVpkT,a0
.vk:	move.b	(a0)+,(a4)+
	bne.s	.vk
	subq.l	#1,a4
	lea	HyVolPeak,a3
	moveq	#4-1,d6
.vw:	move.w	(a3)+,d0
	moveq	#4-1,d1
.vd:	rol.w	#4,d0
	moveq	#15,d2
	and.b	d0,d2
	move.b	.hex(pc,d2.w),(a4)+
	dbra	d1,.vd
	move.b	#" ",(a4)+
	dbra	d6,.vw
	move.b	#10,-1(a4)
	move.l	d7,d1
	move.l	#AhiLine,d2
	move.l	a4,d3
	sub.l	d2,d3
	jsr	dosWrite(a6)
	ENDC
	move.l	d7,d1
	jsr	dosClose(a6)
.nost:
	IFD	HY_AHIDUMP
	bsr.w	AhiDumpSave
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC

	IFD	HY_AHIDUMP
; ---- (test) OS alive, after SaOpen: the dump's buffer, once (HY_AHIDUMP seconds at this
; rate). Uses d0-d1/a0-a1/a6.
AhiDumpAlloc:
	tst.l	AhiDumpP
	bne.s	.x
	move.l	AhiRate,d0
	mulu.l	#HY_AHIDUMP*4,d0
	move.l	d0,AhiDumpSz
	move.l	#MEMF_PUBLIC,d1
	move.l	4.w,a6
	jsr	AllocMem(a6)
	move.l	d0,AhiDumpP
	clr.l	AhiDumpN
	clr.l	AhiDumpF
.x:	rts
; ---- (test) a0 = the block, d0.w = samples: as much as there is room for. Keeps every register.
AhiDumpAdd:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	AhiDumpP,d1
	beq.s	.x
	addq.l	#1,AhiDumpF
	move.l	d1,a1
	add.l	AhiDumpN,a1
	and.l	#$ffff,d0
	lsl.l	#2,d0
	move.l	AhiDumpSz,d1
	sub.l	AhiDumpN,d1
	cmp.l	d1,d0
	bls.s	.n
	move.l	d1,d0
.n:	add.l	d0,AhiDumpN
	lsr.l	#2,d0
	bra.s	.e
.c:	move.l	(a0)+,(a1)+
.e:	dbra	d0,.c
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts
; ---- (test) OS alive: GB:AmiGB.ahidump, then the buffer freed. Uses d0-d4/a0-a1/a6.
AhiDumpSave:
	move.l	AhiDumpP,d0
	beq.s	.x
	move.l	HyDosBase,a6
	move.l	#AhiDumpName,d1
	move.l	#MODE_NEWFILE,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.f
	move.l	AhiRate,AhiDumpH+4
	move.l	AhiDumpN,AhiDumpH+8
	move.l	AhiDumpF,AhiDumpH+12
	move.l	d4,d1
	move.l	#AhiDumpH,d2
	moveq	#16,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	move.l	AhiDumpP,d2
	move.l	AhiDumpN,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
.f:	move.l	AhiDumpP,a1
	move.l	AhiDumpSz,d0
	move.l	4.w,a6
	jsr	FreeMem(a6)
	clr.l	AhiDumpP
.x:	rts
	ENDC

	IFD	HY_AHITRACE
; ---- (test) d0.b to the serial port. Keeps every register.
AhiTrC:
	move.w	#30,$dff032		; SERPER: 115200 baud
.t:	btst	#13-8,$dff018		; SERDATR TBE
	beq.s	.t
	move.l	d0,-(sp)
	and.w	#$ff,d0
	or.w	#$100,d0
	move.w	d0,$dff030
	move.l	(sp)+,d0
	rts
; ---- (test) d0.l in hex and a blank. Keeps every register.
AhiTrH:
	movem.l	d0-d2,-(sp)
	move.l	d0,d1
	moveq	#8-1,d2
.h:	rol.l	#4,d1
	moveq	#15,d0
	and.b	d1,d0
	add.b	#"0",d0
	cmp.b	#"9",d0
	bls.s	.d
	addq.b	#7,d0
.d:	bsr.s	AhiTrC
	dbra	d2,.h
	moveq	#" ",d0
	bsr.s	AhiTrC
	movem.l	(sp)+,d0-d2
	rts
AhiTrN:	dc.l	0
	ENDC

	SECTION	ahidata,DATA
	IFD	AGB_SOUNDMENU
	cnop	0,4
AhiDrvTags:	dc.l	$80008065,AhiDrv	; AHIDB_Driver
		dc.l	$8000007a,32		; AHIDB_BufferLen
		dc.l	0			; TAG_DONE
	ENDC
	cnop	0,4
HyVpBase:	dc.l	$dff0a0		; the voices sound.s writes outside C_VOICE
AhiWordK:	dc.l	SM_BAD		; SmParse's kind: no word
AhiWordId:	dc.l	0
VpSideT:	dc.b	0,1,1,0		; voice -> 0 left, 1 right (Paula's sides)
AhiModeNom:	dc.b	"AHIMODE",0
	even
	IFNE	AutoExit
AhiStName:	dc.b	"GB:AmiGB.ahi",0
AhiNoSeg:	dc.b	"ahi note=0 (no AHI segment)",10
AhiNoSegE:
	even
; GB:AmiGB.ahi fields: the name, the offset in a segment's table entry (-1: the segment's number)
AhiStT:	dc.l	.s,-1,.nt,SAS_SIZE,.er,SAS_SIZE+4,.rt,SAS_RATE,.un,SAS_UNDER,.ov,SAS_OVER
	dc.l	.hk,SAS_HOOKS,.rs,SAS_RESTARTS,.gm,SAS_GAPMAX,.st,SAS_STATE,.fr,SAS_FRAMES
	dc.l	.f0,SAS_FILL,.f1,SAS_FILL+4,.f2,SAS_FILL+8,.f3,SAS_FILL+12,.f4,SAS_FILL+16
	dc.l	.co,SAS_CORR,.no,SAS_NOMINAL,.md,SAS_MODE,.fc,SAS_SIZE+8,.vc,SAS_SIZE+12
	dc.l	.sp,SAS_SIZE+16,.af,SAS_SIZE+20
	IFD	HY_AHICOST
	dc.l	.mc,SAS_SIZE+24
	ENDC
	dc.l	0
.s:	dc.b	"ahi seg",0
.nt:	dc.b	"note",0
.er:	dc.b	"err",0
.rt:	dc.b	"rate",0
.un:	dc.b	"under",0
.ov:	dc.b	"over",0
.hk:	dc.b	"hooks",0
.rs:	dc.b	"restarts",0
.gm:	dc.b	"gapmax",0
.st:	dc.b	"state",0
.fr:	dc.b	"frames",0
.f0:	dc.b	"fill0",0
.f1:	dc.b	"fill1",0
.f2:	dc.b	"fill2",0
.f3:	dc.b	"fill3",0
.f4:	dc.b	"fill4",0
.co:	dc.b	"corr",0
.no:	dc.b	"nom",0
.md:	dc.b	"mode",0
.fc:	dc.b	"framecc",0
.vc:	dc.b	"vblcc",0
.sp:	dc.b	"span",0
.af:	dc.b	"aframes",0
	IFD	HY_AHICOST
.mc:	dc.b	"mixcc",0
	ENDC
	even
	ENDC
	IFD	HY_VOLPEEK
AhiVpkT:	dc.b	"volpeak=",0
	even
HyVolPeak:	dc.w	0,0,0,0
	ENDC
	IFD	HY_AHIDUMP
AhiDumpName:	dc.b	"GB:AmiGB.ahidump",0
	even
AhiDumpH:	dc.b	"AHD1"
	dc.l	0,0,0			; rate, bytes, frames
	ENDC

; AhiNote: what this visit's sound is
AHI_N_OFF	=0		; AHIMODE=OFF: Paula
AHI_N_NODEV	=1		; no ahi.device: Paula
AHI_N_FAIL	=2		; the mode didn't open (AhiErr = SA_E_*): Paula
AHI_N_AHI	=3		; AHI
AHI_N_GONE	=4		; AHI gave up in play: Paula from then on
	IFD	AGB_SOUNDMENU
AHI_N_CPU	=5		; AHI asked for below a 68040: Paula (sndmenu.s)
AHI_N_PDRV	=6		; a mode on AHI's Paula driver: Paula direct (AhiPaulaDrv)
	ENDC
	IFNE	AutoExit
AHI_SEGS	=8		; segments kept for GB:AmiGB.ahi
	IFD	HY_AHICOST
AHI_SEGSZ	=SAS_SIZE+28
	ELSE
AHI_SEGSZ	=SAS_SIZE+24
	ENDC
	ENDC

	SECTION	ahibss,BSS
	cnop	0,4
AhiCfg:		ds.b	SA_SIZE
AhiRate:	ds.l	1
	IFD	HY_DPRESYNC
AhiRsN:		ds.w	1		; stream restarts this play (AhiResync)
AhiRsHush:	ds.b	1		; frames left before the restart's SaStart
	even
	ENDC
	IFD	HY_DPPRE
AhiZero:	ds.b	SA_MAXN*4	; test: a silent block
	ENDC
AhiFrameCC:	ds.l	1		; the Game Boy frame, colour clocks (AhiStart)
AhiVblCC:	ds.l	1		; the screen frame, colour clocks (AhiStart)
AhiSpL:		ds.l	1		; the task's stack bounds before AhiStkSet
AhiSpU:		ds.l	1
VpSpan:		ds.l	1		; an output sample, 24.8 colour clocks
VpMul:		ds.l	1		; AHI_GAIN x 2^32 / VpSpan
VpFrom:		ds.l	1
VpCnt:		ds.l	1
VpRegs:		ds.b	4*16		; the virtual voices' registers, as AUD0-AUD3
VpSt:		ds.b	4*VS_SIZE	; their state
VpAccL:		ds.l	SA_MAXN		; the frame's sums, left
VpAccR:		ds.l	SA_MAXN		; and right
VpOut:		ds.l	SA_MAXN		; the frame's samples, L R words
	IFD	HY_AHISTEREO
VpJunk:		ds.l	SA_MAXN		; the sums of a side a voice isn't routed to
	ENDC
	IFD	HY_AHINOISE
HyNoise15F:	ds.b	2*32767		; the noise sequences in fast RAM (HyVpNoiseInit)
HyNoise7F:	ds.b	2*127
HyVpNzOk:	ds.b	1
	even
	ENDC
	IFD	HY_AHIHPF
VpHpK:		ds.l	1		; the high-pass's K (AhiStart)
VpHp:		ds.l	4		; its state: left x', y' x 256, right x', y' x 256
	ENDC
VpN:		ds.w	1		; this frame's samples (SaFrame)
VpLn:		ds.w	1		; lines run this frame
VpDone:		ds.w	1		; samples rendered this frame
HyVpOn:		ds.b	1		; the voices are the virtual ones
VpDma:		ds.b	1		; the virtual DMACON, bits 0-3
AhiOn:		ds.b	1		; this visit opened AHI (SaOpen)
AhiPlay:	ds.b	1		; playing through AHI
AhiGone:	ds.b	1		; AHI gave up in play, Paula took over
AhiOff:		ds.b	1		; AHIMODE=OFF
AhiErr:		ds.b	1		; SaOpen's SA_E_*
AhiNote:	ds.b	1		; AHI_N_*
	IFD	AGB_SOUNDMENU
AhiDrv:		ds.b	32		; AHIDB_Driver's name (AhiPaulaDrv)
	ENDC
AhiStk:		ds.b	1		; the task's stack bounds are widened
	cnop	0,4
	IFNE	AutoExit
AhiFrames:	ds.l	1		; (test) AHI frames (SaFrame calls) since the program started
AhiSegN:	ds.l	1
AhiSegs:	ds.b	AHI_SEGS*AHI_SEGSZ
	IFD	HY_AHICOST
AhiMixCC:	ds.l	1		; (test) colour clocks in VpRenderTo since the start
	ENDC
AhiLine:	ds.b	512
	ENDC
	IFD	HY_AHIDUMP
AhiDumpP:	ds.l	1
AhiDumpSz:	ds.l	1
AhiDumpN:	ds.l	1		; bytes kept
AhiDumpF:	ds.l	1		; blocks seen (frames)
	ENDC
