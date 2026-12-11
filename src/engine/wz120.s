; wz120.s - Wzonka-Lad 1.20 accuracy fixes in the AmiGameBoy engine.
;
; The logic of Ville Helin's Wzonka-Lad 1.20 LY=LYC, STAT and I/O interrupt changes (GPL-2,
; see COPYING), written again for this engine's sweep loop. Each part has its own WZ120_
; switch (wz120.i); docs/wz120-log.md has the list and the tests. Included only when one of
; the switches is on, so the release programs without them stay as they were.

		SECTION	wz120code,CODE

		IFD	WZ120_CMP
; ---- LY against LYC (Wzonka-Lad 1.20 lcd_lyc_compare): a6 = the $FF00 image, LCD on.
; STAT bit 2 follows the match. Only a new match (bit 2 was clear) with the LYC source on
; (STAT bit 6) asks for the interrupt (IF bit 1, whatever IE says), and not in VBlank lines
; 145-153 while the mode 1 source (STAT bit 4) holds the STAT line high already. Uses d7.
wz_lycmp:	move.b	$45(a6),d7
		cmp.b	$44(a6),d7
		bne.s	.clr
		bset.b	#2,$41(a6)
		bne.s	.x				;no new edge (the match was held)
		btst.b	#6,$41(a6)
		beq.s	.x
		btst.b	#4,$41(a6)
		beq.s	.req
		cmp.l	#145,gb_scanlines
		bcc.s	.x				;mode 1 has the STAT line high
.req:		bset.b	#1,$0f(a6)
		bset.b	#2,irq_status_flags		;(lyc occurred: the line's other sources)
		rts
.clr:		bclr.b	#2,$41(a6)
.x:		rts
		ENDC

		IFD	WZ120_LYCVBL
; ---- line 153 (wz_engine.s, sweep 1 of every line; in place of the LY $99 check): from here
; LY reads 0, and LYC is compared with 0 now, inside line 153, as on the DMG (the LYC = 0
; interrupt comes a line before line 0; line 0's compare then sees the held match). Keeps d7.
wz_ly153:	clr.b	$44(a6)				;scanline zero (short last ly)
		IFD	WZ120_NO153			;(test: no compare here, LYC = 0 at line 0)
		rts
		ENDC
		btst.b	#7,$40(a6)
		beq.s	.x
		move.l	d7,-(sp)
		bsr.s	wz_lycmp
		move.l	(sp)+,d7
.x:		rts
		ENDC

		IFD	WZ120_LYCWR
; ---- LYC ($FF45) write: d6.b = the byte, d7.l = the address in the image (a write handler:
; d6, d7, a6 free). Compared at once with the LCD on, VBlank included (it was skipped in lines
; 145-153), without a new interrupt on a match already held.
wz_lycw:	move.b	d6,(a2,d7.l)
		move.l	a2,a6
		add.l	#$ff00,a6
		btst.b	#7,$40(a6)
		beq.s	.x
		bsr.s	wz_lycmp
		IFD	WZ120_IOIRQ
		bra.s	wz_irqchk
		ENDC
.x:		rts
		ENDC

		IFD	WZ120_IOIRQ
		IFND	WZ120_LYCWR
wz_lycw:	jsr	lyc_write
		bra.s	wz_irqchk
		ENDC
; ---- STAT ($FF41) write: the DMG's STAT write interrupt, then the check below.
wz_statw:	jsr	lcd_protect
;		(falls through)
; ---- after an I/O write that may have set an IF bit (STAT, LYC, P1): with IME on and an
; interrupt now pending, it is taken after this instruction, before the next fetch, as
; WZ112_IFWRITE does for IF and IE writes (Wzonka-Lad 1.20: irq_check_after_write). Only from
; the CPU (the main loop's dispatch pushes keep a pointer in a5). Uses d6.
wz_irqchk:	tst.b	i_flag
		bne.s	.x
		tst.b	z80_ei_return
		bne.s	.x
		move.l	a5,d6
		cmp.l	#4096,d6
		bgt.s	.x
		cmp.l	#-256,d6
		blt.s	.x
		move.l	a6,-(sp)
		move.l	a2,a6
		add.l	#$ff00,a6
		move.b	$0f(a6),d6
		and.b	$ff(a6),d6
		move.l	(sp)+,a6
		and.b	#%11111,d6
		beq.s	.x
		move.l	a5,d6
		addq.l	#1,d6
		move.l	d6,z80_cycles_left
		sub.l	a5,a5
		move.b	#1,z80_ei_return
.x:		rts
		ENDC

		IFD	WZ120_HBSTAT
; ---- lcd_oam (wz_engine.s): Z clear when the LYC source holds the STAT line high (STAT bit 6
; on and LY = LYC, bit 2), so the mode 2 source makes no new edge. Keeps every register.
wz_stathi:	btst.b	#6,$41(a6)
		beq.s	.x
		btst.b	#2,$41(a6)
.x:		rts
		ENDC
