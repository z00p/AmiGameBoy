; wz120.i - the Wzonka-Lad 1.20 switches (Ville Helin's wzonka-lad, Dec 2026).
; Included by wz_engine.s and hybrid.asm after wz112.i; only the first include counts. Each fix
; is behind its own WZ120_ switch, in wz120.s (its own hunk, included last) and in the engine,
; where every change keeps the size of what it replaces (68030 I-cache layout). WZ_SYNC120
; turns on the ones listed here. docs/wz120-log.md has the list and the tests. All off: the
; build is byte-identical to the one before.
		IFND	WZ120_I
WZ120_I		equ	1
		IFD	WZ_SYNC120
		IFND	WZ120_LYCWR
WZ120_LYCWR	equ	1			;LYC writes: compared in VBlank too, no new edge on a held match
		ENDC
		IFND	WZ120_LYCVBL
WZ120_LYCVBL	equ	1			;line compare: edges only, mode-1 blocking, LY 0 in line 153
		ENDC
		IFND	WZ120_HBSTAT
WZ120_HBSTAT	equ	1			;HBlank/OAM STAT held back only while the LYC source is high
		ENDC
		IFND	WZ120_IOIRQ
WZ120_IOIRQ	equ	1			;STAT, LYC and P1 writes: a pending interrupt before the next fetch
		ENDC
		ENDC
		IFD	WZ120_LYCWR			;WZ120_CMP: wz_lycmp is needed
WZ120_CMP	equ	1
		ELSE
		IFD	WZ120_LYCVBL
WZ120_CMP	equ	1
		ENDC
		ENDC
		IFD	WZ120_LYCWR			;WZ120_LYCW: the LYC write table entry
WZ120_LYCW	equ	1
		ELSE
		IFD	WZ120_IOIRQ
WZ120_LYCW	equ	1
		ENDC
		ENDC
		IFD	WZ120_CMP			;WZ120_ANY: wz120.s is included
WZ120_ANY	equ	1
		ELSE
		IFD	WZ120_IOIRQ
WZ120_ANY	equ	1
		ELSE
		IFD	WZ120_HBSTAT
WZ120_ANY	equ	1
		ENDC
		ENDC
		ENDC
		ENDC					;WZ120_I
