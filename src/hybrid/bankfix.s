; bankfix.s (HY_BANKFIX, 29 Dec 2026; docs/review2-log.md): ROM banks from the file, wrapped as on the cartridge.
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; Before: the number of banks came from the header ($148) and the memory from the file's size, so a file
; shorter than its header ran whatever lay behind the images, and one longer had banks out of reach. A bank
; number past the last had banks_mask (one less than the number of banks) taken off until it fitted, so it
; gave the wrong bank; the cartridge just doesn't connect the upper lines.
; Now: P banks, the file's rounded up to a power of two (at least 2), the mask P - 1, and an AND in the
; engine's handlers (z80_misc.s). Banks a file does not have (P not reached) repeat from its first, as in
; Mesen 2. Images (32 KB each, bank 0 + bank n; wz_engine.s gg_patch_apply): 0 to P - 1, then image P,
; bank 0 twice: MBC1, 2 and 3 can't ask for bank 0 as such, but get it by a number that wraps to it.
; The menu (menu.s) and the engine call here from the same bytes.
	SECTION	hybankfix,CODE

; ---- HyCartLoad: d0 = bytes for the images (PagCart = the file's 16 KB pages)
HyBankLen:
	move.l	d1,-(sp)
	moveq	#0,d1
	move.w	PagCart,d1
	moveq	#2,d0
.p:	cmp.l	d1,d0
	bcc.s	.ok
	add.l	d0,d0
	bra.s	.p
.ok:	move.l	d0,HyZeroPair		; image P
	move.l	d0,HyBanks1
	subq.l	#1,HyBanks1
	moveq	#$7f,d1			; an MBC3's bank register: 7 bits, the 4 MB one's 8
	cmp.l	#128,d0
	bls.s	.m3
	add.l	#$80,d1
.m3:	move.l	d1,HyMbc3Bits
	addq.l	#1,d0
	moveq	#15,d1
	lsl.l	d1,d0
	move.l	d0,HyRomLen
	move.l	(sp)+,d1
	rts

; ---- after gg_patch_apply (images 0 to n - 1 made; image 1 not, of 2 banks without an MBC5): the rest.
; Leaves a0 as the instruction this call replaces. d0-d1/a1 free
HyBankImg:
	movem.l	d2-d4/a2,-(sp)
	move.l	HyFlatLen,d2
	moveq	#14,d0
	lsr.l	d0,d2			; n
	move.l	HyZeroPair,d3		; P
	moveq	#1,d0			; image 1: bank 1 (what is there already, but for 2 banks)
	moveq	#1,d1
	bsr.s	.img
	move.l	d2,d4
.n:	cmp.l	d3,d4			; images n to P - 1: banks 0, 1, ...
	bcc.s	.zero
	move.l	d4,d0
	move.l	d4,d1
	sub.l	d2,d1
	bsr.s	.img
	addq.l	#1,d4
	bra.s	.n
.zero:	move.l	d3,d0			; image P: bank 0
	moveq	#0,d1
	bsr.s	.img
	movem.l	(sp)+,d2-d4/a2
	move.l	cartridge,a0
	rts
.img:	lsl.l	#8,d0			; image d0 = bank 0, bank d1
	lsl.l	#7,d0
	move.l	HyRom32,a1
	add.l	d0,a1
	move.l	HyFlat,a0
	bsr.s	.cp
	lsl.l	#8,d1
	lsl.l	#6,d1
	move.l	HyFlat,a0
	add.l	d1,a0
.cp:	move.w	#$4000/16-1,d0
.c:	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	dbra	d0,.c
	rts

; ---- Juan's MiraCartSize: d0 = bytes (a header already off) -> d0 = 16 KB pages, d1 and Z: 0 = no
; cartridge. A 512-byte file passed as a header and no pages, and the copy loop then ran through memory
HySizeChk:
	lsr.l	#8,d0
	lsr.l	#6,d0
	beq.s	.no
	IFD	HY_ROM8M
	cmp.l	#$200,d0
	ELSE
	cmp.l	#$80,d0
	ENDC
	bhi.s	.no
	moveq	#-1,d1
	rts
.no:	moveq	#0,d1
	rts

	SECTION	hybankdata,DATA
	cnop	0,4
HyZeroPair:	dc.l	0		; P (also the number of banks)
HyBanks1:	dc.l	0		; P - 1
HyMbc3Bits:	dc.l	$7f
HyRomLen:	dc.l	0		; bytes at HyRom32

	SECTION	hybrid,CODE
