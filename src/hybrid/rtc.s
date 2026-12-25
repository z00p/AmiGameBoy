; AmiGameBoy hybrid: the MBC3 clock and 64 KB MBC3 saves (HY_RTC, 24 Dec 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; docs/savefix-log.md. Own hunk; the engine's per-frame clock code and the menu's battery copies
; jump here from the same bytes.
;
; Before (to 3.0): the clock's registers ($08-$0C written to $4000-$5FFF) could not be reached:
; the value was masked to a RAM bank, so a game read and wrote its own save there instead of the
; time; the clock ran a second each frame (60 times too fast), with 60 hours in a day, and did
; not stop for the halt bit. MBC3 carts with 64 KB ($149 = 5) had 2 KB saved and no RAM banks.
; Now (types $0F and $10, the ones with a clock):
;  - $08-$0C put that latched register over $A000-$BFFF (reads come straight from memory in this
;    engine), a RAM bank number the bank again; a write there sets the running clock;
;  - a second is 4194304 clocks, a frame 70224: the Game Boy's own time. 24 hours, a 9-bit day
;    with its carry bit, the halt bit; out-of-range values count on and wrap as the chip's do.
; The clock starts at zero each Power On: the .sav holds the RAM only, as before.
; 64 KB (types $0F-$13): save128.s, hy_ramidx and HySaveKbs.

	SECTION	hyrtc,CODE

; ---- from HyPalPatch (HyPatchWrites, each Power On, the write table just made): a0 = gb_mem_jumps
hy_rtc_inst:
	movem.l	d0-d1/a0-a1,-(sp)
	sf	hy_rtcsel
	clr.l	hy_rtcsub
	move.l	cartridge,a1
	move.b	$147(a1),d0
	cmp.b	#$0f,d0
	beq.s	.rtc
	cmp.b	#$10,d0
	bne.s	.x
.rtc:	add.l	#$4000*4,a0
	move.l	#hy_rtc_bank,d0
	bsr.s	.fill
	move.l	#hy_rtc_latch,d0	; $6000
	bsr.s	.fill
	add.l	#$2000*4,a0
	move.l	#hy_rtc_wr,d0		; $A000
	bsr.s	.fill
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts
.fill:	move.w	#$2000-1,d1
.f:	move.l	d0,(a0)+
	dbf	d1,.f
	rts

; ---- the write handlers: d6.b = value, d7.l = address, a2 = memory; a6 free, the rest kept
	cnop	0,4
hy_rtc_bank:
	movem.l	d0/a0-a1,-(sp)
	moveq	#$0f,d0
	and.b	d6,d0
	subq.b	#8,d0
	bcs.s	.ram
	cmp.b	#$0c-8,d0
	bhi.s	.ram
	addq.b	#1,d0
	tst.b	hy_rtcsel
	bne.s	.in
	bsr.w	hy_rtc_live		; the bank's bytes home first
	exg	a0,a1
	bsr.w	hy_rtc_copy
.in:	move.b	d0,hy_rtcsel
	bsr.w	hy_rtc_view
	movem.l	(sp)+,d0/a0-a1
	rts
.ram:	tst.b	hy_rtcsel
	bne.s	.back
	movem.l	(sp)+,d0/a0-a1
	jmp	mbc3_ram_switch_change_ram_bank
.back:	sf	hy_rtcsel		; the RAM again (nothing to copy home: the view is not RAM)
	moveq	#0,d0
	move.b	d6,d0
	and.l	ram_banks_mask,d0
	move.l	d0,ram_bank_no
	bsr.w	hy_rtc_live
	bsr.w	hy_rtc_copy
	movem.l	(sp)+,d0/a0-a1
	rts

	cnop	0,4
hy_rtc_latch:
	jsr	mbc3_latch_clock_counter_data
	tst.b	hy_rtcsel
	bne.w	hy_rtc_view
	rts

	cnop	0,4
hy_rtc_wr:
	tst.b	hy_rtcsel
	bne.s	.reg
	jmp	gb_mem_wr
.reg:	movem.l	d0-d1,-(sp)
	moveq	#$0f,d0			; as the chip: only with the cartridge RAM enabled
	and.b	mbc3_ram_protection_status,d0
	cmp.b	#$0a,d0
	bne.s	.x
	move.b	d6,d1
	move.b	hy_rtcsel,d0
	subq.b	#2,d0
	bcs.s	.s
	beq.s	.m
	subq.b	#2,d0
	bcs.s	.h
	beq.s	.dl
	and.b	#$c1,d1
	move.b	d1,mbc3_dayh
	bra.s	.x
.s:	and.b	#$3f,d1
	move.b	d1,mbc3_sec
	clr.l	hy_rtcsub		; a new second starts
	bra.s	.x
.m:	and.b	#$3f,d1
	move.b	d1,mbc3_min
	bra.s	.x
.h:	and.b	#$1f,d1
	move.b	d1,mbc3_hrs
	bra.s	.x
.dl:	move.b	d1,mbc3_dayl
.x:	movem.l	(sp)+,d0-d1
	rts

; a0 = the live bank's place in memory_banks, a1 = $A000
hy_rtc_live:
	move.l	d0,-(sp)
	move.l	ram_bank_no,d0
	lsl.l	#8,d0
	lsl.l	#5,d0
	move.l	memory_banks,a0
	add.l	d0,a0
	lea	GBMEM+$a000,a1
	move.l	(sp)+,d0
	rts
; 8 KB, a0 -> a1 (both change)
hy_rtc_copy:
	move.l	d0,-(sp)
	move.w	#$2000/16-1,d0
.c:	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	dbf	d0,.c
	move.l	(sp)+,d0
	rts
; the selected register's latched value over $A000-$BFFF. All registers kept
hy_rtc_view:
	movem.l	d0-d1/a0,-(sp)
	moveq	#0,d0
	move.b	hy_rtcsel,d0
	lea	mbc3_latched_sec-1,a0	; (sec, min, hrs, dayl, dayh)
	move.b	(a0,d0.w),d1
	move.b	d1,d0
	lsl.w	#8,d0
	move.b	d1,d0
	move.w	d0,d1
	swap	d0
	move.w	d1,d0
	lea	GBMEM+$a000,a0
	move.w	#$2000/16-1,d1
.f:	move.l	d0,(a0)+
	move.l	d0,(a0)+
	move.l	d0,(a0)+
	move.l	d0,(a0)+
	dbf	d1,.f
	movem.l	(sp)+,d0-d1/a0
	rts

; ---- the engine's next_frame, an MBC3 cart: a frame's time. All registers kept
	cnop	0,4
hy_rtc_tick:
	btst	#6,mbc3_dayh		; halted
	bne.w	.x
	add.l	#70224,hy_rtcsub
	cmp.l	#4194304,hy_rtcsub
	bcs.s	.x
	sub.l	#4194304,hy_rtcsub
	move.l	d0,-(sp)
	moveq	#1,d0
	add.b	mbc3_sec,d0
	cmp.b	#60,d0
	bne.s	.s
	moveq	#1,d0
	add.b	mbc3_min,d0
	cmp.b	#60,d0
	bne.s	.m
	moveq	#1,d0
	add.b	mbc3_hrs,d0
	cmp.b	#24,d0
	bne.s	.h
	addq.b	#1,mbc3_dayl
	bne.s	.d
	bchg	#0,mbc3_dayh		; day 256; from 511 to 0 with the carry bit, which stays
	beq.s	.d
	bset	#7,mbc3_dayh
.d:	moveq	#0,d0
.h:	and.b	#$1f,d0
	move.b	d0,mbc3_hrs
	moveq	#0,d0
.m:	and.b	#$3f,d0
	move.b	d0,mbc3_min
	moveq	#0,d0
.s:	and.b	#$3f,d0
	move.b	d0,mbc3_sec
	move.l	(sp)+,d0
.x:	rts

	IFD	HY_MENU
; ---- menu.s HyBattOut, in place of "move.l ram_bank_no,d0": the bank is at $A000 for the copy
hy_rtc_out:
	tst.b	hy_rtcsel
	beq.s	.x
	movem.l	a0-a1,-(sp)
	bsr.w	hy_rtc_live
	bsr.w	hy_rtc_copy
	movem.l	(sp)+,a0-a1
.x:	move.l	ram_bank_no,d0
	rts
; ---- HyBattIn's end, in place of its movem and rts: Continue finds the register it left
hy_rtc_in:
	tst.b	hy_rtcsel
	beq.s	.x
	bsr.w	hy_rtc_view
.x:	movem.l	(sp)+,d0/a0-a1
	rts
	ENDC

	SECTION	hyrtcd,DATA
	cnop	0,4
hy_rtcsub: dc.l	0			; clocks into this second
hy_rtcsel: dc.b	0			; 1-5: S M H DL DH over $A000-$BFFF, 0 the RAM bank
	even
	SECTION	hybrid,CODE
