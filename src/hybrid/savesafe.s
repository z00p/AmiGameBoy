; savesafe.s (HY_SAVE2, 29 Dec 2026; docs/review2-log.md): a file is replaced without a moment when neither it nor
; the new one is there. For the .sav (savefix.s, which includes this) and AmiGameBoy.config (rmenu.s).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; 3.1 deleted the .sav, then renamed the new file to it; with a drive that went away in between there was
; no .sav, only a file nothing ever read again. Now, beside the file (its own names: a hash of the file's):
;   AmiGameBoy.xxxxxxxx.tmp  the new one, written and checked to the Close
;   AmiGameBoy.xxxxxxxx.old  the old one, renamed while the new one gets its name; then deleted
; SfBack, before a file is read or replaced: no file but an .old means that stopped half-way: the
; .tmp (whole, or there would be no .old) gets the name, else the .old gets it back.
; A write-protected file is left alone (3.1 replaced it), a delete-protected one is written in place, and the
; .tmp goes only when that is done. The protection bits and the comment go over to the new file.

; ---- the save: d0 = 1 written, 0 not. Other registers kept
SfSave:	movem.l	a0-a1,-(sp)
	bsr.w	SfLen
	lea	FileNomSav,a0
	lea	SfWrite,a1
	bsr.s	SfPut
	movem.l	(sp)+,a0-a1
	rts

; ---- ReadBatt, before its Open: d1 = the name (the .old one if that can't be renamed back)
HySavBack:
	move.l	#FileNomSav,d1
	bra.w	SfBack
; ---- padcfg.s, the same for the config
HyCfgBack:
	move.l	#HyPadCfgName,d1
	bra.w	SfBack

; ---- a0 = the name, a1 = what writes it (d1 = name, d2 = mode -> d0 as SfWrite, d1 the error), d0 = its length,
; or -1: never over the old one in place -> d0 = 1 written, 0 not. Other registers kept
SfPut:	movem.l	d1-d7/a0-a6,-(sp)
	moveq	#0,d6			; the result
	move.l	a0,a4			; a4 the name
	move.l	a1,a5			; a5 the writer
	move.l	d0,d7			; d7 the length
	sf	SfHave
	sf	SfWhole
	bsr.w	SfNames
	move.l	HyDosBase,a6
	move.l	SfEnd,a3		; the drawer's own name (no last "/")
	cmp.l	#SfTmp,a3
	beq.s	.dr
	cmp.b	#"/",-1(a3)
	bne.s	.dr
	subq.l	#1,a3
.dr:	move.b	(a3),d5
	clr.b	(a3)
	move.l	#SfTmp,d1		; the disk is asked for here if it is not in the drive
	moveq	#-2,d2
	jsr	-84(a6)			; Lock
	move.b	d5,(a3)
	move.l	d0,d1
	beq.w	.x
	jsr	-90(a6)			; UnLock
	bsr.w	SfQuiet			; from here errors come back to us: no DOS requesters
	move.l	d0,-(sp)

	move.l	a4,d1
	bsr.w	SfBack
	move.l	a4,d1			; what is there now
	moveq	#-2,d2
	jsr	-84(a6)			; Lock
	move.l	d0,d4
	bne.s	.have
	jsr	-132(a6)		; IoErr
	cmp.l	#205,d0			; ERROR_OBJECT_NOT_FOUND: a first save
	bne.w	.done
	bra.s	.tmp
.have:	st	SfHave
	move.l	d4,d1
	move.l	#SfFib+3,d2
	and.l	#$fffffffc,d2		; (a FileInfoBlock is on a long word)
	move.l	d2,a2			; a2 the file's block
	jsr	-102(a6)		; Examine
	move.l	d0,d5
	move.l	d4,d1
	jsr	-90(a6)			; UnLock
	tst.l	d5
	beq.w	.done
	btst	#2,116+3(a2)		; fib_Protection: not to be written (a set bit is a "no")
	bne.w	.done

.tmp:	move.l	#SfTmp,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	(a5)
	tst.l	d0
	bgt.s	.whole
	bmi.s	.over			; it could not even be opened
	move.l	d1,d5			; the error
	move.l	#SfTmp,d1
	jsr	-72(a6)			; DeleteFile
	cmp.l	#221,d5			; ERROR_DISK_FULL: over the old file, else that is all
	bne.w	.done
	bra.s	.over
.whole:	st	SfWhole
	tst.b	SfHave
	beq.s	.name
	btst	#0,116+3(a2)		; not to be deleted: written in place
	bne.s	.over
	move.l	#SfOld,d1
	jsr	-72(a6)			; DeleteFile (a left-over one: the file itself is there)
	move.l	a4,d1
	move.l	#SfOld,d2
	bsr.w	SfRen
	beq.s	.over			; no rename there, or in use
.name:	move.l	#SfTmp,d1
	move.l	a4,d2
	bsr.w	SfRen
	bne.s	.ok
	tst.b	SfHave
	beq.s	.over
	move.l	#SfOld,d1		; the old one back
	move.l	a4,d2
	bsr.w	SfRen
	beq.s	.done			; (SfBack does it, the next time)
.over:	move.l	#1005,d2		; MODE_OLDFILE, over the old one: nothing is cut off, so it has to be
	tst.b	SfHave			; long enough; its blocks are ours already
	beq.s	.new
	tst.l	d7
	bmi.s	.new
	cmp.l	124(a2),d7		; fib_Size
	ble.s	.put
.new:	tst.b	SfWhole			; as a new file only with a whole one beside it
	beq.s	.done
	move.l	#1006,d2
.put:	move.l	a4,d1
	jsr	(a5)
	tst.l	d0
	ble.s	.done			; (a whole .tmp stays)
	moveq	#1,d6
	tst.b	SfWhole
	beq.s	.done
	move.l	#SfTmp,d1
	jsr	-72(a6)			; DeleteFile
	bra.s	.done
.ok:	moveq	#1,d6
	tst.b	SfHave
	beq.s	.done
	move.l	116(a2),d2		; the old one's bits, but for "archived", and comment
	bclr	#4,d2
	tst.l	d2
	beq.s	.nb
	move.l	a4,d1
	jsr	-186(a6)		; SetProtection
.nb:	tst.b	144(a2)
	beq.s	.nc
	move.l	a4,d1
	move.l	a2,d2
	add.l	#144,d2
	jsr	-180(a6)		; SetComment
.nc:	move.l	#SfOld,d1
	jsr	-72(a6)			; DeleteFile
.done:	move.l	(sp)+,d0
	bsr.w	SfLoud
.x:	move.l	d6,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; ---- d1 = a file's name; it is not there but its .old is: put right -> d1 = the name to read. Others kept
SfBack:	movem.l	d0/d2-d5/a0-a6,-(sp)
	move.l	d1,a4
	move.l	d1,a0
	bsr.w	SfNames
	move.l	HyDosBase,a6
	bsr.w	SfQuiet
	move.l	d0,d5
	move.l	a4,d1
	bsr.s	.there
	bne.s	.x
	jsr	-132(a6)		; IoErr
	cmp.l	#205,d0			; (no disk: whoever opens it asks)
	bne.s	.x
	move.l	#SfOld,d1
	bsr.s	.there
	beq.s	.x
	move.l	#SfTmp,d1
	move.l	a4,d2
	bsr.s	SfRen
	beq.s	.old
	move.l	#SfOld,d1
	jsr	-72(a6)			; DeleteFile
	bra.s	.x
.old:	move.l	#SfOld,d1
	move.l	a4,d2
	bsr.s	SfRen
	bne.s	.x
	lea	SfOld,a4
.x:	move.l	d5,d0
	bsr.s	SfLoud
	move.l	a4,d1
	movem.l	(sp)+,d0/d2-d5/a0-a6
	rts
.there:	moveq	#-2,d2			; d1 = a name -> Z: it can't be locked
	jsr	-84(a6)			; Lock
	move.l	d0,d1
	beq.s	.t
	jsr	-90(a6)			; UnLock
	moveq	#1,d0
.t:	rts

; ---- d1 = from, d2 = to -> d0 and Z as Rename's result
SfRen:
	IFD	HY_SVTEST
	jsr	SvRen
	ELSE
	jsr	-78(a6)			; Rename
	ENDC
	tst.l	d0
	rts

; ---- pr_WindowPtr: -1 (-> d0 what it was), and d0 back in. Others kept
SfQuiet: moveq	#-1,d0
SfLoud:	movem.l	d1-d2/a0-a1/a6,-(sp)
	move.l	d0,d2
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a0
	move.l	$b8(a0),d0
	move.l	d2,$b8(a0)
	movem.l	(sp)+,d1-d2/a0-a1/a6
	rts

; ---- a0 = a name -> SfTmp, SfOld: its two others; SfEnd: behind the last ":" or "/" in SfTmp. All kept
; (short names, so that a file system that cuts long ones off never takes one file for the other)
SfNames:
	movem.l	d0-d2/a0-a3,-(sp)
	lea	SfTmp,a1
	move.l	a1,a2
	move.l	a0,a3
.cp:	move.b	(a0)+,d0
	move.b	d0,(a1)+
	beq.s	.cpx
	cmp.b	#":",d0
	beq.s	.sep
	cmp.b	#"/",d0
	bne.s	.cp
.sep:	move.l	a1,a2
	move.l	a0,a3
	bra.s	.cp
.cpx:	move.l	a2,SfEnd
	move.l	#$811c9dc5,d1		; FNV-1a of the short name, upper and lower case the same
.h:	moveq	#0,d0
	move.b	(a3)+,d0
	beq.s	.hx
	bset	#5,d0
	eor.l	d0,d1
	mulu.l	#$01000193,d1
	bra.s	.h
.hx:	lea	.name(pc),a0
	moveq	#11-1,d0
.n:	move.b	(a0)+,(a2)+
	dbf	d0,.n
	moveq	#8-1,d2
.d:	rol.l	#4,d1
	moveq	#15,d0
	and.w	d1,d0
	move.b	.hex(pc,d0.w),(a2)+
	dbf	d2,.d
	lea	.ext(pc),a0
	moveq	#5-1,d0
.e:	move.b	(a0)+,(a2)+
	dbf	d0,.e
	lea	SfTmp,a0
	lea	SfOld,a1
.o:	move.b	(a0)+,(a1)+
	bne.s	.o
	move.b	#"o",-4(a1)
	move.b	#"l",-3(a1)
	move.b	#"d",-2(a1)
	movem.l	(sp)+,d0-d2/a0-a3
	rts
.hex:	dc.b	"0123456789abcdef"
.name:	dc.b	"AmiGameBoy."
.ext:	dc.b	".tmp",0
	even

; ---- HyChkX (save128.s, Juan's CalChecksum) in place: d2 = a sum of the battery RAM. 3.1's turned one bit a long
; word, so 128 bytes on it was the same again: a value that moved that far was "nothing new"
HyChkOrd:
	movem.l	d0-d1/d3-d4/a0,-(sp)
	move.l	#$9e3779b1,d4		; (odd: no change of one long word is ever lost)
	lea	ERAM0,a0
	move.w	#$8180/4-1,d0
	moveq	#1,d2
.l:	rol.l	#5,d2
	move.l	(a0)+,d1
	eor.l	d1,d2
	mulu.l	d4,d2
	dbf	d0,.l
	jsr	HyXLen			; d3 = the bytes in ERAMX
	beq.s	.x
	lea	ERAMX,a0
	lsr.l	#2,d3
	subq.l	#1,d3
.m:	rol.l	#5,d2
	move.l	(a0)+,d1
	eor.l	d1,d2
	mulu.l	d4,d2
	dbf	d3,.m
.x:	movem.l	(sp)+,d0-d1/d3-d4/a0
	rts

	SECTION	hysavesafeb,BSS
SfEnd:	ds.l	1
SfOld:	ds.b	$208+32
SfHave:	ds.b	1			; the file was there
SfWhole: ds.b	1			; the .tmp is whole
	even
	SECTION	hysavefix,CODE
