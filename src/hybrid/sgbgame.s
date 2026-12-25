; AmiGameBoy: the Super Game Boy off for named games (SGB_GAME, 22 Dec 2026; RTG and AGA).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
;
; A few Super Game Boy games play their music on the SNES side (Animaniacs: SOU_TRN, SOUND,
; DATA_SND), which we don't have, so with the Super Game Boy on they have no music. As a plain
; Game Boy they play it on the Game Boy's channels. A config line names such a game:
;   Super Game Boy Off = Animaniacs
; one game a line (up to SGB_GMAX), any case, the name as the cartridge's header has it
; ($134-$143, the name the menu shows). At Power On sgb_gamechk sets sgb_goff when the cart's
; name matches one of them, and that cart starts as a plain Game Boy (no border, no colours),
; whatever "Super Game Boy = Auto|Off" says for the rest. A name matches when it equals the
; start of the header's name and the header's name ends there (or the name is 16 long).
; The global line's parsers (gbc_rcfg, sgb_acfg) and gbc_rmsave pass these lines by: after
; "Super Game Boy" they find "Off", not "=".

SGB_GMAX	=16			; names kept
SGB_GLEN	=16			; a header name's length

	SECTION	sgbgcode,CODE

; ---- the config text (padcfg.s, as it read it): a0 = text, a1 = its end. Keeps every register.
sgb_gamecfg:
	movem.l	d0-d2/a0/a2-a4,-(sp)
.line:	bsr.w	.blank
	move.l	a0,a3			; the line, after its blanks
	lea	sgb_kname,a2		; "SUPER GAME BOY"
	bsr.w	.word
	beq.w	.skip
	bsr.w	.blank
	lea	sgb_gkoff,a2		; "OFF"
	bsr.w	.word
	beq.w	.skip
	bsr.w	.blank
	cmp.l	a1,a0
	bcc.s	.skip
	cmp.b	#"=",(a0)+
	bne.s	.skip
	bsr.w	.blank
	move.w	sgb_gcount,d1		; room for one more?
	cmp.w	#SGB_GMAX,d1
	bcc.s	.skip
	mulu	#SGB_GLEN+1,d1
	lea	sgb_glist,a4
	add.l	d1,a4			; this name's slot: up to 16 characters, then 0
	moveq	#0,d2			; its length
.ch:	cmp.l	a1,a0
	bcc.s	.chx
	move.b	(a0)+,d0
	cmp.b	#10,d0
	beq.s	.chx
	cmp.b	#13,d0
	beq.s	.chx
	cmp.b	#";",d0			; a comment after it
	beq.s	.chx
	cmp.b	#9,d0			; a tab counts as a blank
	bne.s	.ch1
	moveq	#" ",d0
.ch1:	cmp.w	#SGB_GLEN,d2
	bcc.s	.ch			; (longer than a header name: the rest left out)
	cmp.b	#"a",d0
	bcs.s	.ch2
	cmp.b	#"z",d0
	bhi.s	.ch2
	sub.b	#32,d0
.ch2:	move.b	d0,(a4,d2.w)
	addq.w	#1,d2
	bra.s	.ch
.chx:	tst.w	d2			; blanks at the end are not part of it
	beq.s	.skip
	cmp.b	#" ",-1(a4,d2.w)
	bne.s	.keep
	subq.w	#1,d2
	bra.s	.chx
.keep:	clr.b	(a4,d2.w)
	addq.w	#1,sgb_gcount
.skip:	move.l	a3,a0			; to the next line
.sk:	cmp.l	a1,a0
	bcc.s	.x
	cmp.b	#10,(a0)+
	bne.s	.sk
	bra.w	.line
.x:	movem.l	(sp)+,d0-d2/a0/a2-a4
	rts
; a0 over spaces, tabs and CRs
.blank:	cmp.l	a1,a0
	bcc.s	.bx
	move.b	(a0),d0
	cmp.b	#" ",d0
	beq.s	.b1
	cmp.b	#9,d0
	beq.s	.b1
	cmp.b	#13,d0
	bne.s	.bx
.b1:	addq.l	#1,a0
	bra.s	.blank
.bx:	rts
; the upper-case word at a2 (ends with 0) at a0, any case, a whole word: NE and a0 behind it, or EQ
.word:	move.b	(a2)+,d1
	beq.s	.wend
	cmp.l	a1,a0
	bcc.s	.wf
	move.b	(a0)+,d0
	cmp.b	#"a",d0
	bcs.s	.wu
	cmp.b	#"z",d0
	bhi.s	.wu
	sub.b	#32,d0
.wu:	cmp.b	d0,d1
	beq.s	.word
.wf:	moveq	#0,d0			; EQ
	rts
.wend:	cmp.l	a1,a0
	bcc.s	.wok
	move.b	(a0),d0
	and.b	#$df,d0
	cmp.b	#"A",d0
	bcs.s	.wok
	cmp.b	#"Z",d0
	bhi.s	.wok
	moveq	#0,d0			; a longer word: EQ
	rts
.wok:	moveq	#1,d0			; NE
	rts

; ---- Power On, before gbc_install and sgb_install: sgb_goff for this cart. Keeps every register.
sgb_gamechk:
	movem.l	d0-d3/a0-a2,-(sp)
	sf	sgb_goff
	move.l	cartridge,a1
	lea	$134(a1),a1		; the header's name
	lea	sgb_glist,a0
	move.w	sgb_gcount,d3
	bra.s	.next
.name:	move.l	a0,a2
	moveq	#0,d2			; position
.c:	move.b	(a2)+,d1
	beq.s	.end			; the listed name ends here
	move.b	(a1,d2.w),d0
	cmp.b	#"a",d0
	bcs.s	.cu
	cmp.b	#"z",d0
	bhi.s	.cu
	sub.b	#32,d0
.cu:	cmp.b	d0,d1
	bne.s	.no
	addq.w	#1,d2
	bra.s	.c
.end:	cmp.w	#SGB_GLEN,d2		; the whole header name
	beq.s	.yes
	move.b	(a1,d2.w),d0		; or it ends there too: a header byte past the name
	bmi.s	.yes			; ($80/$C0), 0 or a control code
	cmp.b	#" ",d0
	bcc.s	.no
.yes:	st	sgb_goff
	bra.s	.x
.no:	lea	SGB_GLEN+1(a0),a0
.next:	dbra	d3,.name
.x:	movem.l	(sp)+,d0-d3/a0-a2
	rts

	SECTION	sgbgdata,DATA
sgb_gkoff:	dc.b	"OFF",0
	even

	SECTION	sgbgbss,BSS
sgb_gcount:	ds.w	1		; names listed
sgb_goff:	ds.b	1		; this cart: the Super Game Boy off
	even
sgb_glist:	ds.b	SGB_GMAX*(SGB_GLEN+1)
	even
