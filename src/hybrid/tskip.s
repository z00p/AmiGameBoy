; tskip.s (HY_TSKIP, 24 Dec 2026; docs/tskip-log.md): Juan's dirty-tile scan only when a tile changed.
; ActualizaGFX (juan_video.s) looks up every byte of the two maps in TabRedef, twice (the $8000 and the
; $8800 tile numbering): 4 x 1,024 bytes a picture, even with no mark set, when its passes change nothing.
; Here the 96 longs of TabRedef are read first, as three zones of 128 tiles:
;   $00-$7F  ($8000-$87FF): the Plus passes only
;   $80-$FF  ($8800-$8FFF): both
;   $100-$17F ($9000-$97FF): the Minus passes only
; and only the passes that can meet a mark run. ActualizaGFX jumps here (6 bytes for its first 6, so the
; code behind it keeps its place in the 68030's instruction cache). Leaves the registers as he does:
; d0-d7/a0-a5 zero, a6 = TabRedef.
	SECTION	hytskip,CODE
	CNOP	0,8
HyTileScan:
	IFD	HY_TSCHK		; test: the same picture's full scan on a copy, the two compared (below)
	bsr.w	HyTsRef
	bsr.s	HyTileScan1
	bra.w	HyTsCmp
HyTileScan1:
	ENDC
	lea	Regs+TabRedef,a2
	bsr.s	.zone
	move.l	d0,d5			; $00-$7F
	bsr.s	.zone
	move.l	d0,d6			; $80-$FF
	bsr.s	.zone			; $100-$17F
	IFD	HY_TSBAD		; test of HY_TSCHK: a fault on purpose, $9000-$97FF never looked at
	move.l	d6,d0
	ELSE
	or.l	d6,d0
	ENDC
	move.l	d0,d7			; any mark for the Minus passes
	or.l	d6,d5			; any mark for the Plus passes
	or.l	d5,d0
	beq.s	.none
	tst.l	d7
	beq.s	.nominus
	lea	VRAM+$1800,a0
	lea	PantAnt0,a1
	jsr	ActGfxRutMinus
	lea	VRAM+$1C00,a0
	lea	PantAnt8,a1
	jsr	ActGfxRutMinus
.nominus:
	tst.l	d5
	beq.s	.noplus
	lea	VRAM+$1800,a0
	lea	PantAnt4,a1
	jsr	ActGfxRutPlus
	lea	VRAM+$1C00,a0
	lea	PantAntC,a1
	jsr	ActGfxRutPlus
.noplus:
	jmp	ActGfxClear		; his clear of TabRedef, and back
.none:					; no mark: nothing to redraw, nothing to clear
	IFD	HY_TSCHK
	addq.l	#1,HyTsNone
	ENDC
	movem.l	Ceros,d0-d7/a0-a5
	lea	Regs+TabRedef,a6
	rts

.zone:	moveq	#0,d0			; 128 marks -> d0 (0: none set)
	moveq	#4-1,d1
.z:	REPT	8
	or.l	(a2)+,d0
	ENDR
	dbra	d1,.z
	rts

	IFD	HY_TSCHK
; test (HY_TSCHK): HyTsRef copies the four maps as last drawn (PantAnt0-C, 4 KB) and runs all four of
; Juan's passes on the copy; HyTsCmp compares it with what the scan above left, and counts. The
; result file's tsk= : pictures, pictures with no mark, pictures that differ, map bytes that differ.
HyTsRef:
	lea	PantAnt0,a0
	lea	HyTsBuf,a1
	move.w	#4096/4-1,d0
.c:	move.l	(a0)+,(a1)+
	dbra	d0,.c
	lea	VRAM+$1800,a0
	lea	HyTsBuf,a1
	jsr	ActGfxRutMinus
	lea	VRAM+$1800,a0
	lea	HyTsBuf+$400,a1
	jsr	ActGfxRutPlus
	lea	VRAM+$1C00,a0
	lea	HyTsBuf+$800,a1
	jsr	ActGfxRutMinus
	lea	VRAM+$1C00,a0
	lea	HyTsBuf+$C00,a1
	jmp	ActGfxRutPlus
HyTsCmp:
	addq.l	#1,HyTsPics
	lea	PantAnt0,a0
	lea	HyTsBuf,a1
	moveq	#0,d1
	move.w	#4096-1,d0
.b:	cmpm.b	(a0)+,(a1)+
	beq.s	.same
	addq.l	#1,d1
.same:	dbra	d0,.b
	lea	Regs+TabRedef,a0	; and every mark must be cleared
	move.w	#$180-1,d0
.m:	tst.b	(a0)+
	beq.s	.clr
	addq.l	#1,d1
.clr:	dbra	d0,.m
	add.l	d1,HyTsBytes
	tst.l	d1
	beq.s	.ok
	addq.l	#1,HyTsDiff
.ok:	movem.l	Ceros,d0-d7/a0-a5
	lea	Regs+TabRedef,a6
	rts
HyTsOut:				; the four counts into HyResTs (hybrid.asm HyResult)
	lea	HyResTs,a0
	lea	HyTsPics,a1
	moveq	#4-1,d2
.n:	move.l	(a1)+,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d3
	and.w	#15,d3
	move.b	.dig(pc,d3.w),(a0)+
	dbra	d1,.h
	addq.l	#1,a0
	dbra	d2,.n
	rts
.dig:	dc.b	"0123456789ABCDEF"
	SECTION	hytsbss,BSS
HyTsPics:	ds.l	1
HyTsNone:	ds.l	1
HyTsDiff:	ds.l	1
HyTsBytes:	ds.l	1
HyTsBuf:	ds.b	4096
	ENDC

	SECTION	hybrid,CODE
