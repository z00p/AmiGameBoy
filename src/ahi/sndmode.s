; sndmode.s: the user's choice of AHI mode, as rtgmode.s is for RTG modes. MIT, see ../LICENSE.
;
; The emulator keeps one AHI audio mode ID in its prefs, 0 meaning AHI Prefs' default mode. The
; user sets it with the word AHIMODE=AUTO | <mode ID in hex, $ or 0x> (ToolType or Shell; the word
; wins over the prefs) or from the menu with AHI's own mode requester (SmPick). The menu shows
; SmLabel's "AHI: <mode name>". Order at start: the word, then the prefs ID if that mode still
; exists, then the default. When the chosen mode does not open (SaOpen fails), use Paula and say so.
;
; Needs ahi.device: SaLib (or SaOpen) first; the calls use SaAhi. INCLUDE after sndahi.s.
; Calls. Every register is kept except the results named.
;   SmParse   A0 = the word's value (after "AHIMODE="), ended by 0, a blank or a quote
;             -> D0 = SM_AUTO / SM_ID / SM_BAD, D1 = the ID (SM_ID; kept otherwise)
;   SmResolve D0-D1 from SmParse (SM_BAD = no word), D2 = the prefs ID
;             -> D0 = the mode ID to ask for (0 = the default), D1 = SM_FROM_*
;   SmOK      D0 = mode ID -> D1 = 0 the mode exists (0 always does), -1 not
;   SmPick    A0 = the menu window (0 = the default public screen), A1 = the title (0 = AHI's),
;             D0 = the mode to preselect, D1 = the mix rate to preselect (0 = none)
;             -> D0 = the picked mode ID (0 = the default mode), -1 = cancelled or no requester;
;                D1 = the picked mix rate
;   SmLabel   D0 = mode ID, A0 = SM_LABEL bytes -> "AHI: <mode name>" or "AHI default"
; Labels: Sm*, SM_*. Assemble with -devpac -nocase -m68020.

SM_API		= 1
SM_BAD		= 0		; SmParse
SM_AUTO		= 1
SM_ID		= 2
SM_FROM_AUTO	= 0		; SmResolve: where the mode came from
SM_FROM_WORD	= 1
SM_FROM_PREFS	= 2
SM_LABEL	= 64		; SmLabel's buffer

SmLVOGetAudioAttrsA = -108
SmLVOAllocAudioRequestA = -120
SmLVOAudioRequestA = -126
SmLVOFreeAudioRequest = -132
SM_AHIDB_AudioID = $80000064
SM_AHIDB_Name	= $8000806D
SM_AHIDB_BufferLen = $8000007A
SM_AHIR_Window	= $800000C8
SM_AHIR_TitleText = $800000DE
SM_AHIR_InitialAudioID = $800000F4
SM_AHIR_InitialMixFreq = $800000F5
SM_AHIR_DoMixFreq = $80000104
SM_AHIR_DoDefaultMode = $80000105

	SECTION	SmCode,CODE

SmParse:
	MOVEM.L	D1-D2/A0,-(SP)
.sk:	CMP.B	#'"',(A0)
	BEQ.S	.sk1
	CMP.B	#" ",(A0)
	BNE.S	.sk2
.sk1:	ADDQ.L	#1,A0
	BRA.S	.sk
.sk2:	MOVE.B	(A0),D0			; AUTO
	OR.B	#32,D0
	CMP.B	#"a",D0
	BNE.S	.h
	MOVE.L	(A0),D0
	OR.L	#$20202020,D0
	CMP.L	#"auto",D0
	BNE.S	.bad
	ADDQ.L	#4,A0
	BSR.S	SmEnd
	BNE.S	.bad
	MOVEQ	#SM_AUTO,D0
	BRA.S	.x
.h:	CMP.B	#"$",(A0)
	BNE.S	.h0
	ADDQ.L	#1,A0
	BRA.S	.hex
.h0:	CMP.B	#"0",(A0)
	BNE.S	.hex
	MOVE.B	1(A0),D0
	OR.B	#32,D0
	CMP.B	#"x",D0
	BNE.S	.hex
	ADDQ.L	#2,A0
.hex:	MOVEQ	#0,D2
	MOVEQ	#0,D1			; digits read
.hl:	MOVE.B	(A0),D0
	SUB.B	#"0",D0
	CMP.B	#9,D0
	BLS.S	.dg
	MOVE.B	(A0),D0
	OR.B	#32,D0
	SUB.B	#"a",D0
	CMP.B	#5,D0
	BHI.S	.he
	ADD.B	#10,D0
.dg:	LSL.L	#4,D2
	AND.L	#15,D0
	OR.L	D0,D2
	ADDQ.L	#1,A0
	ADDQ.W	#1,D1
	CMP.W	#8,D1
	BLS.S	.hl
	BRA.S	.bad			; more than 8 digits
.he:	TST.W	D1
	BEQ.S	.bad
	BSR.S	SmEnd
	BNE.S	.bad
	MOVE.L	D2,(SP)			; the ID comes back in D1
	MOVEQ	#SM_ID,D0
	BRA.S	.x
.bad:	MOVEQ	#SM_BAD,D0
.x:	MOVEM.L	(SP)+,D1-D2/A0		; D1 kept when there is no ID
	RTS
; SmEnd: A0 at the end of the value? Z set when (A0) is 0, a blank or a quote.
SmEnd:	TST.B	(A0)
	BEQ.S	.y
	CMP.B	#" ",(A0)
	BEQ.S	.y
	CMP.B	#'"',(A0)
	BEQ.S	.y
	CMP.B	#10,(A0)
.y:	RTS

SmResolve:
	CMP.L	#SM_AUTO,D0
	BNE.S	.w
	MOVEQ	#0,D0
	MOVEQ	#SM_FROM_WORD,D1
	RTS
.w:	CMP.L	#SM_ID,D0
	BNE.S	.p
	MOVE.L	D1,D0
	BSR.S	SmOK
	TST.L	D1
	BNE.S	.p
	MOVEQ	#SM_FROM_WORD,D1
	RTS
.p:	MOVE.L	D2,D0			; the prefs, if the mode is still there
	BEQ.S	.a
	BSR.S	SmOK
	TST.L	D1
	BNE.S	.a
	MOVEQ	#SM_FROM_PREFS,D1
	RTS
.a:	MOVEQ	#0,D0
	MOVEQ	#SM_FROM_AUTO,D1
	RTS

SmOK:
	MOVEQ	#0,D1
	TST.L	D0
	BEQ.S	.x
	MOVEM.L	D0/A0-A2/A6,-(SP)
	CLR.L	SmGot
	LEA	SmOKTags,A1
	MOVE.L	#SmGot,4(A1)
	SUB.L	A2,A2
	MOVE.L	SaAhi,D1
	BEQ.S	.n
	MOVE.L	D1,A6
	JSR	SmLVOGetAudioAttrsA(A6)
	MOVEQ	#0,D1
	TST.L	D0
	BEQ.S	.n
	MOVE.L	SmGot,D0
	CMP.L	(SP),D0
	BEQ.S	.y
.n:	MOVEQ	#-1,D1
.y:	MOVEM.L	(SP)+,D0/A0-A2/A6
.x:	RTS

SmPick:
	MOVEM.L	D2-D3/A0-A3/A6,-(SP)
	MOVE.L	D0,D2
	MOVE.L	D1,D3
	MOVEQ	#-1,D0
	MOVE.L	SaAhi,D1
	BEQ	.x
	MOVE.L	D1,A6
	LEA	SmReqTags,A3		; written here: window, title, mode, rate (1 = TAG_IGNORE)
	MOVEQ	#1,D1
	MOVE.L	A0,D0
	BEQ.S	.t0
	MOVE.L	#SM_AHIR_Window,D1
.t0:	MOVE.L	D1,(A3)
	MOVE.L	A0,4(A3)
	MOVEQ	#1,D1
	MOVE.L	A1,D0
	BEQ.S	.t1
	MOVE.L	#SM_AHIR_TitleText,D1
.t1:	MOVE.L	D1,8(A3)
	MOVE.L	A1,12(A3)
	MOVEQ	#1,D1
	TST.L	D2
	BEQ.S	.t2
	MOVE.L	#SM_AHIR_InitialAudioID,D1
.t2:	MOVE.L	D1,16(A3)
	MOVE.L	D2,20(A3)
	MOVEQ	#1,D1
	TST.L	D3
	BEQ.S	.t3
	MOVE.L	#SM_AHIR_InitialMixFreq,D1
.t3:	MOVE.L	D1,24(A3)
	MOVE.L	D3,28(A3)
	MOVE.L	A3,A0
	JSR	SmLVOAllocAudioRequestA(A6)
	MOVE.L	D0,A2
	MOVEQ	#-1,D0
	MOVE.L	A2,D1
	BEQ.S	.x
	MOVE.L	A2,A0
	SUB.L	A1,A1
	JSR	SmLVOAudioRequestA(A6)
	MOVE.L	D0,D1
	MOVEQ	#-1,D2			; cancelled
	TST.L	D1
	BEQ.S	.f
	MOVE.L	(A2),D2			; ahiam_AudioID
	MOVE.L	4(A2),D3		; ahiam_MixFreq
.f:	MOVE.L	A2,A0
	JSR	SmLVOFreeAudioRequest(A6)
	MOVE.L	D2,D0
	MOVE.L	D3,D1
	MOVEM.L	(SP)+,D2-D3/A0-A3/A6
	RTS
.x:	MOVE.L	D3,D1
	MOVEM.L	(SP)+,D2-D3/A0-A3/A6
	RTS

SmLabel:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	A0,A2
	TST.L	D0
	BEQ.S	.d
	MOVE.L	SaAhi,D1
	BEQ.S	.d
	MOVE.L	D1,A6
	MOVE.L	#"AHI:",(A0)+
	MOVE.B	#" ",(A0)+
	CLR.B	(A0)
	LEA	SmNameTags,A1
	MOVE.L	A0,4(A1)
	SUB.L	A2,A2
	JSR	SmLVOGetAudioAttrsA(A6)
	TST.L	D0
	BNE.S	.x
	MOVE.L	8(SP),A2
.d:	LEA	SmDefault(PC),A0
.c:	MOVE.B	(A0)+,(A2)+
	BNE.S	.c
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

SmDefault:	DC.B	"AHI default",0
		EVEN

	SECTION	SmData,DATA	; written at run time
	CNOP	0,4
SmOKTags:	DC.L	SM_AHIDB_AudioID,0,0
SmNameTags:	DC.L	SM_AHIDB_Name,0
		DC.L	SM_AHIDB_BufferLen,SM_LABEL-5
		DC.L	0
SmReqTags:	DC.L	1,0		; AHIR_Window
		DC.L	1,0		; AHIR_TitleText
		DC.L	1,0		; AHIR_InitialAudioID
		DC.L	1,0		; AHIR_InitialMixFreq
		DC.L	SM_AHIR_DoMixFreq,1
		DC.L	SM_AHIR_DoDefaultMode,1
		DC.L	0

	SECTION	SmBss,BSS
	CNOP	0,4
SmGot:		DS.L	1
