; AmiGameBoy hybrid: the cartridge's name as the header has it (GBC_NAMEFIX, 2.7 Polish; 30 Nov 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; Juan's Insert copied the 16 bytes at $134-$143 into the Name field, zeros as blanks. On a
; Game Boy Color cartridge $143 is the CGB flag ($80 or $C0, bit 7 set) and the title only
; $134-$142, so the flag showed as a last character (Petris: "PETRIS" and a stray "À"). Here:
; 15 bytes when $143 has bit 7 set, else 16; the name ends at the first zero; anything outside
; " " to "~" is left out; blanks after it as before (16 characters, then Juan's 0).
; Own hunk, last in the program (hybrid.asm): nothing else moves.

	SECTION	hynamefix,CODE
; A0 = DirCart (Juan's cartridge copy: the header at $80+$100). Keeps every register.
hy_cartname:
	movem.l	d0-d2/a1-a2,-(sp)
	lea	$80+$134(a0),a1
	lea	tNomCart,a2
	moveq	#16,d1			; header bytes to read
	btst	#7,$80+$143(a0)
	beq.s	.n
	moveq	#15,d1
.n:	moveq	#16,d0			; characters to write
.c:	moveq	#" ",d2
	tst.w	d1
	beq.s	.w
.g:	subq.w	#1,d1
	move.b	(a1)+,d2
	bne.s	.p
	moveq	#0,d1			; a zero: the end of the name
	moveq	#" ",d2
	bra.s	.w
.p:	cmp.b	#" ",d2
	blo.s	.k
	cmp.b	#"~",d2
	bls.s	.w
.k:	moveq	#" ",d2			; not printable: left out
	tst.w	d1
	bne.s	.g
.w:	move.b	d2,(a2)+
	subq.w	#1,d0
	bne.s	.c
	movem.l	(sp)+,d0-d2/a1-a2
	rts
