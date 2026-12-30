; AmiGameBoy hybrid: menu actions from a file (HY_SVTEST, test builds only; docs/savefix-log.md).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; After the first Power On returns, HyAutoStart runs the actions in GB:AmiGB.sv, one character
; each (tools/sv_test.py writes it), and logs a line for each to GB:AmiGB.svlog:
;   M  the battery RAM changes ($A000 + 1), as a game would      S  SaveBatt (menu: Save RAM-Battery)
;   X  two different words of it change places                    A  AskSaveBatt (Quit, Insert)
;   E  Eject          I  Insert GB:sv2.gb          C  "Colours = Raw" saved to the config (rmenu.s)
;   Wn the nth write from now fails, Rn the nth read (n = 1-9; 0: none; one time only)
;   Nn the nth Rename from now fails, Un that one and all after it
;   K  the battery RAM empty but for a 5 at $A013                Y  that long word and the one 128 bytes on swap
;   Z  the way out saves what is left (else nothing is left for it)
;   Pn the next save questions are answered 0 yes, 1 no, 2 cancel   Qn "sure?": 0 yes, 1 no
; Log: action, c = cartridge in, d = its memory held, k = BattKbs, s = 1 unsaved changes,
; a = save questions asked, q = "sure?" asked, r = $A000's byte, b = the blend setting (RTG),
; then the message ImpError would have shown.

	SECTION	svtest,CODE
SvRun:	movem.l	d0-d7/a0-a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a0
	move.l	#-1,$b8(a0)		; no DOS requesters: nobody is there to click
	move.l	HyDosBase,a6
	move.l	#SvName,d1
	move.l	#1005,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.w	.x
	move.l	d4,d1
	move.l	#SvActs,d2
	moveq	#62,d3
	jsr	-42(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
	st	LupaCatch		; messages kept, no window
	lea	SvLog,a4
	lea	SvActs,a5
.next:	clr.l	LupaErrText
	move.b	(a5)+,d7
	cmp.b	#" ",d7
	bls.w	.end
	cmp.b	#"M",d7
	bne.s	.1
	addq.b	#1,ERAM0
	bra.w	.log
.1:	cmp.b	#"S",d7
	bne.s	.2
	jsr	SaveBatt
	bra.w	.log
.2:	cmp.b	#"X",d7
	bne.s	.3
	move.w	ERAM0+$10,d0
	move.w	ERAM0+$22,ERAM0+$10
	move.w	d0,ERAM0+$22
	bra.w	.log
.3:	cmp.b	#"A",d7
	bne.s	.4
	jsr	AskSaveBatt
	bra.w	.log
.4:	cmp.b	#"E",d7
	bne.s	.5
	movem.l	a4-a5/d7,-(sp)
	jsr	Eject
	movem.l	(sp)+,a4-a5/d7
	bra.w	.log
.5:	cmp.b	#"I",d7
	bne.s	.6
	lea	SvCart2,a0
	lea	HyArgPath,a1
.cp:	move.b	(a0)+,(a1)+
	bne.s	.cp
	movem.l	a4-a5/d7,-(sp)
	jsr	HyAutoInsert
	movem.l	(sp)+,a4-a5/d7
	bra.w	.log
.6:	cmp.b	#"C",d7
	bne.s	.7
	IFD	GBC_CCMENU
	movem.l	a4-a5/d7,-(sp)
	lea	gbc_rmname2,a3
	moveq	#2,d7			; "Raw" (rmenu.s .value)
	jsr	gbc_rmsave
	movem.l	(sp)+,a4-a5/d7
	ENDC
	bra.w	.log
.7:	cmp.b	#"K",d7
	bne.s	.7a
	lea	ERAM0,a0
	move.w	#8192/4-1,d0
.k:	clr.l	(a0)+
	dbf	d0,.k
	move.b	#5,ERAM0+$13
	bra.w	.log
.7a:	cmp.b	#"Y",d7
	bne.s	.7b
	move.l	ERAM0+$10,d0
	move.l	ERAM0+$90,ERAM0+$10
	move.l	d0,ERAM0+$90
	bra.w	.log
.7b:	cmp.b	#"N",d7
	beq.s	.7c
	cmp.b	#"U",d7
	bne.s	.7d
.7c:	move.b	(a5)+,d0
	sub.b	#"0",d0
	move.b	d0,SvFailN
	cmp.b	#"U",d7
	seq	SvFailU
	bra.w	.next
.7d:	cmp.b	#"Z",d7
	bne.s	.8
	st	SvKeep
	bra.w	.next
.8:	moveq	#0,d0			; the ones with a digit: no log line
	move.b	(a5)+,d0
	sub.b	#"0",d0
	lea	SvFailW,a0
	cmp.b	#"W",d7
	beq.s	.d
	addq.l	#1,a0
	cmp.b	#"R",d7
	beq.s	.d
	addq.l	#1,a0
	cmp.b	#"P",d7
	beq.s	.d
	addq.l	#1,a0
.d:	move.b	d0,(a0)
	bra.w	.next

.log:	move.b	-1(a5),(a4)+		; (the actions change registers)
	move.b	#"c",d1
	tst.l	BucCart
	sne	d0
	bsr.w	.flag
	move.b	#"d",d1
	tst.l	DirCart
	sne	d0
	bsr.w	.flag
	move.b	#"k",d1
	move.b	BattKbs,d0
	bsr.w	.num
	movem.l	d1/a0,-(sp)
	jsr	CalChecksum
	movem.l	(sp)+,d1/a0
	move.b	#"s",d1
	cmp.l	CheckId,d2
	sne	d0
	bsr.w	.flag
	move.b	#"a",d1
	move.b	SvAsked,d0
	bsr.w	.num
	move.b	#"q",d1
	move.b	SvSured,d0
	bsr.w	.num
	move.b	#"r",d1
	move.b	ERAM0,d0
	bsr.w	.num
	IFD	GBC_BLEND
	move.b	#"b",d1
	move.b	gbc_blendon,d0
	bsr.w	.num
	ENDC
	move.b	#" ",(a4)+
	move.l	LupaErrText,d0
	beq.s	.nl
	move.l	d0,a0
	addq.l	#1,a0
.m:	move.b	(a0)+,(a4)+
	bne.s	.m
	subq.l	#1,a4
.nl:	move.b	#10,(a4)+
	bra.w	.next
.end:	move.l	HyDosBase,a6
	move.l	#SvLogN,d1
	move.l	#1006,d2
	jsr	dosOpen(a6)
	move.l	d0,d4
	beq.s	.nw
	move.l	d4,d1
	move.l	#SvLog,d2
	move.l	a4,d3
	sub.l	d2,d3
	jsr	dosWrite(a6)
	move.l	d4,d1
	jsr	dosClose(a6)
.nw:	tst.b	SvKeep
	bne.s	.kp
	jsr	CalChecksum		; LupaLeave saves on the way out: nothing left for it
	move.l	d2,CheckId
.kp:	clr.l	LupaErrText
	sf	LupaErr
	sf	LupaCatch
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
.flag:	and.b	#1,d0
.num:	move.b	#" ",(a4)+		; d1 the letter, d0.b in hex
	move.b	d1,(a4)+
	move.b	d0,d2
	lsr.b	#4,d2
	beq.s	.lo
	bsr.s	.dig
.lo:	move.b	d0,d2
	and.b	#15,d2
.dig:	add.b	#"0",d2
	cmp.b	#"9",d2
	bls.s	.dg
	addq.b	#7,d2
.dg:	move.b	d2,(a4)+
	rts

; ---- Juan's AskSaveBatt, where the window would open -> d0 = 0 yes, 1 no, -1 cancel
SvAsk:	addq.b	#1,SvAsked
	moveq	#0,d0
	move.b	SvAnsw,d0
	cmp.b	#2,d0
	bne.s	.x
	moveq	#-1,d0
.x:	tst.l	d0
	rts
; ---- Juan's AskSure -> Z set: yes
SvSure:	addq.b	#1,SvSured
	tst.b	SvAnss
	rts
; ---- Juan's WriteFile / ReadFile, before the call: nothing written or read (d3 = 0) when it is
; this one's turn, so the count DOS gives back falls short
SvWr:	tst.b	SvFailW
	beq.s	.x
	subq.b	#1,SvFailW
	bne.s	.x
	moveq	#0,d3
.x:	rts
SvRd:	tst.b	SvFailR
	beq.s	.x
	subq.b	#1,SvFailR
	bne.s	.x
	moveq	#0,d3
.x:	rts

; Rename, or not (d0 = 0): the Nth, and with U those after it
SvRen:	tst.b	SvFailN
	beq.s	.y
	subq.b	#1,SvFailN
	bne.s	.y
	tst.b	SvFailU
	beq.s	.n
	addq.b	#1,SvFailN
.n:	moveq	#0,d0
	rts
.y:	jmp	-78(a6)			; Rename

	SECTION	svtestd,DATA
SvFailN: dc.b	0
SvFailU: dc.b	0
SvName:	dc.b	"GB:AmiGB.sv",0
SvLogN:	dc.b	"GB:AmiGB.svlog",0
SvCart2: dc.b	"GB:sv2.gb",0
SvFailW: dc.b	0			; (in this order)
SvFailR: dc.b	0
SvAnsw:	dc.b	0
SvAnss:	dc.b	0
SvAsked: dc.b	0
SvSured: dc.b	0
SvKeep:	dc.b	0
	even
	SECTION	svtestb,BSS
SvActs:	ds.b	64
SvLog:	ds.b	8192
	SECTION	hybrid,CODE
