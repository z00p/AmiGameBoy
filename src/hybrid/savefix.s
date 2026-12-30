; AmiGameBoy hybrid: battery saves that are never lost to a failed write (HY_SAVEFIX, 24 Dec 2026).
; Copyright (C) 2026 AmiGameBoy contributors. GPL-2 (see src/engine/COPYING).
; docs/savefix-log.md. Own hunk; Juan's menu jumps here from the same bytes.
;
; Before (to 3.0): SaveBatt opened the .sav as a new file (the old one is gone from then on), did
; not look at what Write gave back, and counted the RAM as saved before it wrote anything; Eject
; threw unsaved battery RAM away without asking; an Insert that failed after the old cartridge's
; memory was freed left the menu with a cartridge that was not there.
; Now:
;  - HySaveFix (SaveBatt): the save goes to a short-named file beside the .sav, checked to the
;    Close, and only then takes the .sav's place. No room for both (a full disk): written over
;    the old file's own blocks, if that is at least as long. When it fails the old .sav is as
;    it was, the RAM still counts as unsaved (Quit, Insert and Eject ask again), a message says so;
;  - HyAskSave: "Save" in the question that then fails is a Cancel: the cartridge stays in;
;  - HyEjectGo: Eject saves or asks as Insert and Quit do, then its own "sure?";
;  - HyInsFail: a read or XPK error once the old cartridge is gone leaves no cartridge in;
;  - HyChkOrd: the unsaved test sees two values that change places (it was a plain sum).

	SECTION	hysavefix,CODE

; ---- Juan's SaveBatt, a cartridge with battery RAM is in. All registers kept; HySaveErr set: it failed
HySaveFix:
	movem.l	d0-d7/a0-a6,-(sp)
	sf	HySaveErr
	jsr	CalChecksum
	cmp.l	CheckId,d2		; nothing new
	beq.s	.x
	move.l	d2,d7
	bsr.s	SfSave
	tst.l	d0
	beq.s	.bad
	move.l	d7,CheckId
	bra.s	.x
.bad:	st	HySaveErr
	lea	tErSaveFile,a0
	jsr	ImpError
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

	IFD	HY_SAVE2
	include	"savesafe.s"		; SfSave and HyChkOrd again, 29 Dec 2026
	ELSE
; -> d0 = 1 written, 0 not (the old .sav untouched)
SfSave:	movem.l	d1-d7/a0-a6,-(sp)
	moveq	#0,d6			; the result
	move.l	_DosBase,a6
	lea	FileNomSav,a0		; its drawer, then the short name behind it
	lea	SfTmp,a1
	move.l	a1,a2			; a2: behind the last ":" or "/"
.cp:	move.b	(a0)+,d0
	move.b	d0,(a1)+
	beq.s	.cpx
	cmp.b	#":",d0
	beq.s	.sep
	cmp.b	#"/",d0
	bne.s	.cp
.sep:	move.l	a1,a2
	bra.s	.cp
.cpx:	move.l	a2,a3			; a3: the end of the drawer's own name (no last "/")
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
	move.l	d0,d1
	beq.w	.x
	jsr	-90(a6)			; UnLock
	move.b	d5,(a3)
	lea	SfName(pc),a0
.nm:	move.b	(a0)+,(a2)+
	bne.s	.nm

	sub.l	a1,a1			; from here errors come back to us: no DOS requesters
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a5
	move.l	$b8(a5),-(sp)		; pr_WindowPtr
	moveq	#-1,d0
	move.l	d0,$b8(a5)
	move.l	_DosBase,a6

	move.l	#SfTmp,d1
	move.l	#1006,d2		; MODE_NEWFILE
	bsr.w	SfWrite
	tst.l	d0
	bgt.s	.swap
	bmi.s	.over			; it could not even be opened
	move.l	d1,d5			; the error
	move.l	#SfTmp,d1
	jsr	-72(a6)			; DeleteFile
	cmp.l	#221,d5			; ERROR_DISK_FULL: over the old file, else that is all
	bne.w	.done
.over:	move.l	#FileNomSav,d1		; the old file long enough? Its blocks are ours already
	moveq	#-2,d2
	jsr	-84(a6)			; Lock
	move.l	d0,d4
	beq.w	.done
	move.l	d4,d1
	move.l	#SfFib+3,d2
	and.l	#$fffffffc,d2		; (a FileInfoBlock is on a long word)
	move.l	d2,a2
	jsr	-102(a6)		; Examine
	move.l	d0,d5
	move.l	d4,d1
	jsr	-90(a6)			; UnLock
	tst.l	d5
	IFD	HY_SVTEST
	beq.w	.done			; (further away)
	ELSE
	beq.s	.done
	ENDC
	bsr.w	SfLen
	cmp.l	124(a2),d0		; fib_Size
	bgt.s	.done
	move.l	#FileNomSav,d1
	move.l	#1005,d2		; MODE_OLDFILE: nothing is cut off
	bsr.w	SfWrite
	tst.l	d0
	ble.s	.done
	moveq	#1,d6
	bra.s	.done

.swap:	move.l	#FileNomSav,d1		; the whole save is on the disk: it takes the old one's place
	jsr	-72(a6)			; DeleteFile
	tst.l	d0
	bne.s	.ren
	jsr	-132(a6)		; IoErr
	cmp.l	#205,d0			; ERROR_OBJECT_NOT_FOUND: a first save
	beq.s	.ren
	move.l	#SfTmp,d1		; protected, or in use: the new file goes, the old one may
	jsr	-72(a6)			; still take a write
	bra.s	.over
.ren:	move.l	#SfTmp,d1
	move.l	#FileNomSav,d2
	IFD	HY_SVTEST
	jsr	SvRen
	ELSE
	jsr	-78(a6)			; Rename
	ENDC
	moveq	#1,d6
	tst.l	d0
	bne.s	.done
	move.l	#FileNomSav,d1		; no rename there: written once more under its own name
	move.l	#1006,d2
	bsr.s	SfWrite
	moveq	#0,d6
	tst.l	d0
	ble.s	.done			; (the short-named file holds the save)
	moveq	#1,d6
	move.l	#SfTmp,d1
	jsr	-72(a6)			; DeleteFile
.done:	move.l	(sp)+,$b8(a5)
.x:	move.l	d6,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

SfName:	dc.b	"AmiGameBoy.savtmp",0
	even
	ENDC

; ---- d1 = name, d2 = mode, a6 = DOS -> d0 = 1 all written and closed, -1 not opened,
; 0 failed (d1 = the DOS error). The banks in cart RAM order, as Juan's file
SfWrite:
	movem.l	d2-d5/a0-a2,-(sp)
	jsr	OpenFile		; (DisBase)
	move.l	d0,d4
	beq.s	.no
	lea	SfBanks(pc),a2
	bsr.s	SfLen
	move.l	d0,d5
.l:	move.l	(a2)+,d2
	move.l	d5,d3			; the bank, or what is left of it (2 KB)
	cmp.l	#8192,d3
	bls.s	.w
	move.l	#8192,d3
	cmp.l	#ERAMX,d2		; (the banks after the first four are in one piece)
	bne.s	.w
	move.l	d5,d3
.w:	sub.l	d3,d5
	jsr	WriteFile
	bne.s	.bad
	tst.l	d5
	bne.s	.l
	move.l	d4,d1
	clr.l	DisBase
	jsr	-36(a6)			; Close: the last blocks may only go out now
	tst.l	d0
	beq.s	.err
	moveq	#1,d0
	bra.s	.x
.bad:	jsr	-132(a6)		; IoErr
	move.l	d0,-(sp)
	jsr	CloseFile
	move.l	(sp)+,d1
	moveq	#0,d0
	bra.s	.x
.err:	jsr	-132(a6)
	move.l	d0,d1
	moveq	#0,d0
	bra.s	.x
.no:	moveq	#-1,d0
.x:	movem.l	(sp)+,d2-d5/a0-a2
	rts
SfBanks: dc.l	ERAM0,ERAM1,ERAM2,ERAM3,ERAMX

; d0.l = the .sav's length (BattKbs 1-5)
SfLen:	moveq	#0,d0
	move.b	BattKbs,d0
	move.l	.t(pc,d0.w*4),d0
	rts
.t:	dc.l	0,2048,8192,32768,131072,65536

; ---- Juan's AskSaveBatt, "Save" picked -> d0 = 0 saved, -1 (as Cancel) it failed; N as d0
HyAskSave:
	sf	HySaveErr
	jsr	SaveBatt
	moveq	#0,d0
	tst.b	HySaveErr
	beq.s	.x
	moveq	#-1,d0
.x:	rts

; ---- LupaLeave (ONEGAME's way out), in place of its "jsr SaveBatt": a failed save stays in the menu
	IFD	HY_LUPA
HySaveLeave:
	sf	HySaveErr
	jsr	SaveBatt
	tst.b	HySaveErr
	bne.s	.no
	rts
.no:	addq.l	#4,sp			; as LupaLeave's own .no: Z set
	moveq	#0,d0
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC

; ---- Juan's Eject, a cartridge is in: the save or the question first (as Insert), then "sure?"
HyEjectGo:
	jsr	ActuPrefs
	tst.b	DirPrefs+$0C		; Auto-save (a failed one has said so: "sure?" can keep it in)
	beq.s	.ask
	jsr	SaveBatt
	bra.s	.sure
.ask:	jsr	AskSaveBatt
	tst.l	d0
	bmi.s	.x
.sure:	jsr	AskSureEject
	bne.s	.x
	jmp	EjectSi
.x:	rts

; ---- Juan's Insert, xpkUnPack in place: d0 = its error
HyXpkUn:
	jsr	-48(a6)			; xpkUnPack
	addq.l	#4,sp
	tst.l	d0
	bne.s	HyInsFail
	jmp	NoCompri0
; ---- a read error behind the old cartridge's FreeMem: what came in goes, no cartridge is in
HyInsFail:
	jsr	CloseFile
	jsr	EjectSi			; the memory, the panel, Continue
	clr.b	BattKbs
	lea	tErReadFile,a0
	jmp	ImpError
; ---- Juan's OutOfMem: the old cartridge is gone, the new one has no memory (DirCart = 0)
HyInsMem:
	clr.l	BucCart
	jsr	CloseFile
	jsr	HyEjPanel		; (Eject behind its FreeMem)
	clr.b	BattKbs
	lea	tErOutOfMem,a0
	jmp	ImpError

	IFND	HY_SAVE2
; ---- HyChkX (save128.s, Juan's CalChecksum) in place: d2 = a sum that knows the order
HyChkOrd:
	movem.l	d0-d1/d3/a0,-(sp)
	lea	ERAM0,a0
	move.w	#$8180/4-1,d0
	moveq	#0,d2
.l:	rol.l	#1,d2
	add.l	(a0)+,d2
	dbf	d0,.l
	jsr	HyXLen			; d3 = the bytes in ERAMX
	beq.s	.x
	lea	ERAMX,a0
	lsr.l	#2,d3
	subq.l	#1,d3
.m:	rol.l	#1,d2
	add.l	(a0)+,d2
	dbf	d3,.m
.x:	movem.l	(sp)+,d0-d1/d3/a0
	rts
	ENDC

	SECTION	hysavefixd,DATA
tErSaveFile:
	dc.b	0,"The save was not written",0,"Disk full or protected?",0
HySaveErr: dc.b	0
	SECTION	hysavefixb,BSS
SfTmp:	ds.b	$208+32
	cnop	0,4
SfFib:	ds.b	260+4
	SECTION	hybrid,CODE
