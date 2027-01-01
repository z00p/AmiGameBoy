; AmiGameBoy hybrid: where an RTG game sticks (HY_RTGWATCH, test builds only, 1 Jan 2027).
; Copyright (C) 2027 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
;
; With VideoCore.card 2.0 (its refresh interrupt on) RTG play stops on its first picture on the
; A1200, and WinUAE does not show it. HyVBL calls gbc_wdog: once HyFrames has stood still for
; WD_VBLS VBLs it writes a report on the game screen, both pages, again every 50 VBLs:
;   1 PC                      2 SR, flip stage             3 INTENAR, INTREQR
;   4 HyFrames                5 HyVblN                     6 flips
;   7 exec ThisTask           8 IDNest, TDNest, SysFlags.. ($124: SysFlags, IDNest, TDNest)
;   9 our task                10 its flags, state, IDNest, TDNest    11 its SigWait
;   12 gbc_wdog's address (maps PC to our code)
; and in the second column 12 longs of our stack (the task's saved one when it is not running).
; Flip stage: 1 = before ScrollVPort, 2 = it returned, 3 = Permit returned.
; No report on a stuck screen: the level 3 interrupt does not run either.
; HY_RTGWATCH = 2: also the stage and the flips, top left, at every stage (seen even then).
; Every 16-bit format: white is $FFFF, black 0.

WD_VBLS	=150

	SECTION	gbcwdc,CODE

; ---- HyVBL (level 3): (sp) = return, 4(sp) = SR, 6(sp) = PC. Keeps every register.
gbc_wdog:
	tst.b	gbc_rtg_on
	beq.s	.rx
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	HyFrames,d0
	cmp.l	wd_last,d0
	beq.s	.same
	move.l	d0,wd_last
	clr.w	wd_cnt
.x:	movem.l	(sp)+,d0-d7/a0-a6
.rx:	rts
.same:	addq.w	#1,wd_cnt
	cmp.w	#WD_VBLS,wd_cnt
	bcs.s	.x
	sub.w	#50,wd_cnt
	lea	wd_val,a2
	move.l	64+2(sp),(a2)+		; PC
	move.w	64(sp),(a2)+		; SR
	move.w	wd_stage,(a2)+
	move.w	$dff01c,(a2)+
	move.w	$dff01e,(a2)+
	move.l	HyFrames,(a2)+
	move.l	HyVblN,(a2)+
	move.l	wd_flips,(a2)+
	move.l	4.w,a0
	move.l	$114(a0),(a2)+
	move.l	$124(a0),(a2)+
	move.l	wd_task,d0
	move.l	d0,(a2)+
	move.l	usp,a1
	beq.s	.nt
	move.l	d0,a3
	cmp.l	$114(a0),d0
	beq.s	.run
	move.l	$36(a3),a1		; tc_SPReg
.run:	move.l	$e(a3),(a2)+
	move.l	$16(a3),(a2)+
	bra.s	.st
.nt:	clr.l	(a2)+
	clr.l	(a2)+
.st:	move.l	#gbc_wdog,(a2)+
	moveq	#12-1,d1
	move.l	a1,d0
	btst	#0,d0
	bne.s	.ns
.sl:	move.l	(a1)+,(a2)+
	dbra	d1,.sl
.ns:	moveq	#0,d7			; the 24 longs, two columns of 12
	lea	wd_val,a2
.l:	move.w	d7,d1
	moveq	#16,d2			; x
	cmp.w	#12,d1
	bcs.s	.c
	sub.w	#12,d1
	move.w	#176,d2
.c:	mulu.w	#20,d1
	add.w	#40,d1			; y
	move.l	(a2)+,d0
	bsr.s	wd_hex
	addq.w	#1,d7
	cmp.w	#24,d7
	bne.s	.l
	bra.w	.x

; ---- a flip's stage (the play code): d0.w. Keeps every register.
gbc_wdst:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d0,wd_stage
	cmp.w	#1,d0
	bne.s	.n
	addq.l	#1,wd_flips
	move.l	4.w,a0
	move.l	$114(a0),wd_task
.n:
	IFEQ	HY_RTGWATCH-2
	swap	d0
	move.w	wd_flips+2,d0
	moveq	#16,d2
	moveq	#8,d1
	bsr.s	wd_hex
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- d0.l in hex at x = d2, y = d1 on both pages, pixels doubled. Uses d0-d6/a0-a1/a3-a4.
wd_hex:
	move.l	gbc_rbpr,d3
	mulu.w	d3,d1
	add.l	gbc_rmem,d1
	and.l	#$ffff,d2
	add.l	d2,d2
	add.l	d2,d1
	move.l	d1,a0
	moveq	#8-1,d6
.dg:	rol.l	#4,d0
	moveq	#15,d1
	and.w	d0,d1
	lea	wd_font(pc,d1.w*8),a1
	move.l	a0,a3
	moveq	#8-1,d5
.ro:	move.b	(a1)+,d2
	move.l	a3,a4
	moveq	#8-1,d4
.px:	add.b	d2,d2
	subx.l	d1,d1			; $FFFFFFFF or 0: two pixels
	move.l	d1,(a4)
	move.l	d1,(a4,d3.l)
	bsr.s	.pg
	addq.l	#4,a4
	dbra	d4,.px
	lea	(a3,d3.l*2),a3
	dbra	d5,.ro
	lea	32(a0),a0
	dbra	d6,.dg
	rts
.pg:	tst.b	gbc_rdbuf		; the other page too
	beq.s	.pr
	movem.l	d0/a4,-(sp)
	move.w	gbc_rh,d0
	mulu.w	d3,d0
	add.l	d0,a4
	move.l	d1,(a4)
	move.l	d1,(a4,d3.l)
	movem.l	(sp)+,d0/a4
.pr:	rts
wd_font:
	dc.b	$3C,$66,$6E,$76,$66,$66,$3C,0,$18,$38,$18,$18,$18,$18,$7E,0
	dc.b	$3C,$66,$06,$0C,$30,$60,$7E,0,$3C,$66,$06,$1C,$06,$66,$3C,0
	dc.b	$0C,$1C,$3C,$6C,$7E,$0C,$0C,0,$7E,$60,$7C,$06,$06,$66,$3C,0
	dc.b	$3C,$66,$60,$7C,$66,$66,$3C,0,$7E,$66,$0C,$18,$18,$18,$18,0
	dc.b	$3C,$66,$66,$3C,$66,$66,$3C,0,$3C,$66,$66,$3E,$06,$66,$3C,0
	dc.b	$18,$3C,$66,$7E,$66,$66,$66,0,$7C,$66,$66,$7C,$66,$66,$7C,0
	dc.b	$3C,$66,$60,$60,$60,$66,$3C,0,$78,$6C,$66,$66,$66,$6C,$78,0
	dc.b	$7E,$60,$60,$78,$60,$60,$7E,0,$7E,$60,$60,$78,$60,$60,$60,0

	SECTION	gbcwdb,BSS
wd_last:	ds.l	1
wd_flips:	ds.l	1
wd_task:	ds.l	1
wd_val:		ds.l	24
wd_cnt:		ds.w	1
wd_stage:	ds.w	1
	SECTION	hybrid,CODE
