;*******************************************************************************
;* OVL.asm - overlays for an ADFS split over two sideways banks (SWRAM_SPLIT)  *
;*                                                                             *
;* Why overlays, rather than far calls as in the split VFS (VFS_Far.asm):      *
;* almost every ADFS routine reads or writes the workspace, which is in the    *
;* lower bank, and code running in the upper bank couldn't see it.  So the     *
;* filing system core (OSFILE, OSFIND, OSARGS, OSBGET/OSBPUT, the disc         *
;* drivers, service calls) and all the workspace stay in the lower bank, and   *
;* the parts that are only used now and then are kept in the upper bank and   *
;* copied into an area at the top of the lower bank's code when they're        *
;* wanted (OvlLoad).  Each overlay is linked to run there.  The lower bank     *
;* must be write-enabled sideways RAM; the upper bank can be RAM or ROM.       *
;*                                                                             *
;* Lower bank x:   &8000 core code, then the overlay area, up to &B0FF         *
;*                 &B100-&BEFF static workspace, &BF00 private workspace       *
;* Upper bank:     &8000 header ("ADFS overlay (r5)"), overlay images, then    *
;*                 (SELF_LOAD) a packed copy of the lower bank.  Usually bank  *
;*                 x+1, but since r3 any bank: the upper bank tells the lower  *
;*                 bank where it is at each reset (SL_Service, OVL_Reset).     *
;*                                                                             *
;* The first byte of the overlay area is the number of the overlay that's in   *
;* it (0 = none, &FF = the upper bank is missing).  It's written last, so an   *
;* overlay cut short by BREAK is never taken as loaded.  OVL_Reset, called at  *
;* every reset, checks for the upper bank and empties the area.                *
;*                                                                             *
;* Rules that keep this safe:                                                  *
;*  - lower bank code only gets into an overlay through OvlEnter stubs or      *
;*    OvlLoad, never by calling or branching into the overlay area itself      *
;*  - overlays only call into the lower bank, never into another overlay       *
;*    (these two are checked by scripts/ovlcheck.py, "make check")             *
;*  - code never falls through an OVL or OVLEND marker in adfs.asm: where it   *
;*    did, there's a JMP under .ifdef SWRAM_SPLIT; a branch from an overlay    *
;*    to the lower bank goes through a JMP next to it (ld65 reports a range    *
;*    error if one is missed)                                                  *
;*  - nothing an overlay calls (in the lower bank, or through the MOS) ever    *
;*    loads an overlay, so an overlay is never replaced while it's running     *
;*                                                                             *
;* Without the upper bank (or with it *UNPLUGged: its ROM type table entry is  *
;* 0), the filing system calls in the lower bank still work (LOAD, SAVE,       *
;* OPENIN/OPENOUT, BGET/BPUT, OSARGS), BREAK still mounts the boot drive, and  *
;* other drives can be named in file names (":1.FILE").  But the current       *
;* drive and directory can't be changed: *MOUNT, *DIR and every other          *
;* *command go through the dispatcher, which is an overlay, so they (and       *
;* OSGBPB) give "No ADFS overlays".  *HELP and OSWORD calls are passed on,     *
;* and errors keep their numbers but have no message.                          *
;*******************************************************************************

		.include "config.inc"
		.include "os.inc"
		.include "workspace.inc"
		.include "hardware.inc"
		.include "ovl.inc"
		.include "revision.inc"

.ifndef SWRAM_SPLIT
		.error "OVL.asm is only for SWRAM_SPLIT builds"
.endif

		.export OVL_Reset
		.export OvlLoad
		.export OvlEnter
		.export ErrTextUpper

		.import __OVLAREA_START__
OVL_AREA	= __OVLAREA_START__
OSRDRM		= $FFB9				; read byte from ROM Y at (&F6)
MOS_ROMTYPES	= $02A1				; MOS ROM type table, 0 = no ROM
OVL_VERSION	= VERBASE			; as VERSION in adfs.asm

.macro OVLINFO seg
		.import .ident(.concat("__", seg, "_LOAD__"))
		.import .ident(.concat("__", seg, "_SIZE__"))
.endmacro
		OVLINFO "OVL_DISP"
		OVLINFO "OVL_GBPB"
		OVLINFO "OVL_GBPB58"
		OVLINFO "OVL_CAT"
		OVLINFO "OVL_RUN"
		OVLINFO "OVL_COMPACT"
		OVLINFO "OVL_COPY"
		OVLINFO "OVL_RENAME"
		OVLINFO "OVL_MISC1"
		OVLINFO "OVL_MISC2"

;===============================================================================
; First byte of each overlay: its number
;===============================================================================
.macro OVLID seg, num
		.segment seg
		.byte	num
.endmacro
		OVLID	"OVL_DISP", OVL_DISP
; *HELP's syntax strings must be in one page; the overlay area starts on a
; page boundary, so put them first.
		.export L9FB1, L9FBD, L9FC7, L9FD3, L9FDD, L9FE7, L9FF4, L9FFB
.ifdef SCSI_MAP
		.export L9FSM1, L9FSM2
.endif
L9FB1:		.byte	"<List Spec>"
		.byte	$00
L9FBD:		.byte	"<Ob Spec>"
		.byte	$00
L9FC7:		.byte	"<*Ob Spec*>"
		.byte	$00
.ifdef SCSI_MAP
L9FD3:		.byte	"(<Drv>)"			; to match *SCSIMAP's (<Drv> ...)
.else
L9FD3:		.byte	"(<Drive>)"
.endif
		.byte	$00
L9FDD:		.byte	"<SP> <LP>"
		.byte	$00
L9FE7:		.byte	"(L)(W)(R)(E)"
		.byte	$00
L9FF4:		.byte	"<Title>"
.ifdef SCSI_MAP					; each half exactly 12 wide, so they join up
		.byte	$00
L9FSM1:		.byte	"(<Drv> <Adr>"
		.byte	$00
L9FSM2:		.byte	" <ID> <LUN>)"
.endif
L9FFB:		.byte	$00
		OVLID	"OVL_GBPB", OVL_GBPB
		OVLID	"OVL_GBPB58", OVL_GBPB58
		OVLID	"OVL_CAT", OVL_CAT
; *CAT's boot option names must be in one page; the overlay area starts on a
; page boundary, so put them first.
		.export L942A, L942E, L9432, L9436
L942A:		.byte	"Off "
L942E:		.byte	"Load"
L9432:		.byte	"Run "
L9436:		.byte	"Exec"
		OVLID	"OVL_RUN", OVL_RUN
		OVLID	"OVL_COMPACT", OVL_COMPACT
		OVLID	"OVL_COPY", OVL_COPY
		OVLID	"OVL_RENAME", OVL_RENAME
		OVLID	"OVL_MISC1", OVL_MISC1
		OVLID	"OVL_MISC2", OVL_MISC2

;===============================================================================
; Upper bank header
;===============================================================================
		.segment "upper_header"
		.byte	0,0,0				; no language entry
.ifdef SELF_LOAD
		jmp	SL_Service			; service entry (in upper_loader,
.else						;  so the overlays don't move)
		jmp	UpperService			; service entry
.endif
		.byte	$82				; service ROM, 6502 code
		.byte	<(UpperCopyright-1-$8000)	; offset of the 0 before "(C)"
		.byte	<OVL_VERSION
; OVL_Reset (in the lower bank) checks this title: all of it in 1.30sr,
; 1.30srid and 1.30srha; in 1.30srsm (for room) the version string after it,
; and the revision digit.  Up to r5 each revision moved the version string
; (r3 "ADFS overlays r3", r4 "ADFS overlay r4", a byte shorter, r5 two bytes
; longer), as the r3 and r4 1.30srsm lower halves compare only that; from r5
; the title can stay this length.
UpperTitle:	.byte	"ADFS overlay (r"
UpperRevDigit:	.byte	'0'+REVISION_NUM
		.byte	")",0
UpperTitleLen	= * - UpperTitle
UpperVersion:	.byte	(OVL_VERSION >> 8)+'0', '.', ((OVL_VERSION & $F0) >> 4)+'0', (OVL_VERSION & $0F)+'0'
		.byte	"sr"
.ifdef SCSI_MAP
		.byte	"sm"
.elseif .def(SCSI_MULTI_HA)
		.byte	"ha"
.elseif .def(SCSI_IDS)
		.byte	"id"
.endif
		.byte	0
UpperVersionLen	= * - UpperVersion
UpperCopyright:	.byte	"(C)1983 Acorn",0
UpperService:	rts					; the lower bank does everything

;===============================================================================
; Lower bank code
;===============================================================================
		.segment "ovl_core"

;-------------------------------------------------------------------------------
; OvlEnter - the way into an overlay from the lower bank.  A stub
;	jsr OvlEnter / .byte overlay / .word routine-1
; loads the overlay if it isn't in, then jumps to the routine with A, X, Y and
; the flags as they were at the stub.
;-------------------------------------------------------------------------------
OvlEnter:	php
		pha
		txa
		pha
		tya
		pha					; Y X A P retlo rethi
		tsx
		lda	$0105,X				; return address = stub+2
		sta	@rd+1
		lda	$0106,X
		sta	@rd+2
		ldy	#$03
		jsr	@rd
		sta	$0106,X				; routine-1, high
		dey
		jsr	@rd
		sta	$0105,X				; routine-1, low
		dey
		jsr	@rd				; overlay number
		jsr	OvlLoad
		pla
		tay
		pla
		tax
		pla
		plp
		rts					; into the routine
@rd:		lda	$FFFF,Y
		rts

;-------------------------------------------------------------------------------
; OvlLoad - make sure overlay A is in the overlay area.  Preserves X and Y.
; The *command dispatcher (itself an overlay) pushes routine-1 and jumps here,
; so the RTS goes to the command.
;-------------------------------------------------------------------------------
OvlLoad:	cmp	OVL_AREA
		beq	ol_rts				; already in
		stx	ol_x+1
		sty	ol_y+1
		tax
		beq	ol_done				; 0: in the lower bank
		lda	OVL_AREA
		cmp	#$FF
		beq	OvlMissing
		lda	#$00
		sta	OVL_AREA			; nothing valid while copying
		lda	$F6
		pha
		lda	$F7
		pha
		txa
		pha					; overlay number
		lda	OvlLoadLo-1,X			; copy from its second byte...
		sta	$F6
		lda	OvlLoadHi-1,X
		sta	$F7
		lda	OvlLenLo-1,X			; ...the rest of it
		sta	ol_cnt
		lda	OvlLenHi-1,X
		sta	ol_cnt+1
		lda	#<(OVL_AREA+1)
		sta	ol_st+1
		lda	#>(OVL_AREA+1)
		sta	ol_st+2
ol_lp:		ldy	#$00				; upper bank, set by the upper bank
		jsr	OSRDRM				; (corrupts X and Y)
ol_st:		sta	$FFFF
		inc	ol_st+1
		bne	ol_s1
		inc	ol_st+2
ol_s1:		inc	$F6
		bne	ol_s2
		inc	$F7
ol_s2:		lda	ol_cnt
		bne	ol_s3
		dec	ol_cnt+1
ol_s3:		dec	ol_cnt
		lda	ol_cnt
		ora	ol_cnt+1
		bne	ol_lp
		pla
		sta	OVL_AREA			; now it's in
		pla
		sta	$F7
		pla
		sta	$F6
ol_done:
ol_x:		ldx	#$00
ol_y:		ldy	#$00
ol_rts:		rts
ol_cnt:		.word	0
OvlUpperBank	= ol_lp + 1

OvlMissing:	jsr	GenerateErrorNoSuff
		.byte	$FE
		.byte	"No ADFS overlays"
		.byte	0

; Where each overlay is in the upper bank: its second byte, and its length-1.
OvlLoadLo:	.byte	<(__OVL_DISP_LOAD__+1), <(__OVL_GBPB_LOAD__+1), <(__OVL_GBPB58_LOAD__+1), <(__OVL_CAT_LOAD__+1), <(__OVL_RUN_LOAD__+1)
		.byte	<(__OVL_COMPACT_LOAD__+1), <(__OVL_COPY_LOAD__+1), <(__OVL_RENAME_LOAD__+1), <(__OVL_MISC1_LOAD__+1), <(__OVL_MISC2_LOAD__+1)
OvlLoadHi:	.byte	>(__OVL_DISP_LOAD__+1), >(__OVL_GBPB_LOAD__+1), >(__OVL_GBPB58_LOAD__+1), >(__OVL_CAT_LOAD__+1), >(__OVL_RUN_LOAD__+1)
		.byte	>(__OVL_COMPACT_LOAD__+1), >(__OVL_COPY_LOAD__+1), >(__OVL_RENAME_LOAD__+1), >(__OVL_MISC1_LOAD__+1), >(__OVL_MISC2_LOAD__+1)
OvlLenLo:	.byte	<(__OVL_DISP_SIZE__-1), <(__OVL_GBPB_SIZE__-1), <(__OVL_GBPB58_SIZE__-1), <(__OVL_CAT_SIZE__-1), <(__OVL_RUN_SIZE__-1)
		.byte	<(__OVL_COMPACT_SIZE__-1), <(__OVL_COPY_SIZE__-1), <(__OVL_RENAME_SIZE__-1), <(__OVL_MISC1_SIZE__-1), <(__OVL_MISC2_SIZE__-1)
OvlLenHi:	.byte	>(__OVL_DISP_SIZE__-1), >(__OVL_GBPB_SIZE__-1), >(__OVL_GBPB58_SIZE__-1), >(__OVL_CAT_SIZE__-1), >(__OVL_RUN_SIZE__-1)
		.byte	>(__OVL_COMPACT_SIZE__-1), >(__OVL_COPY_SIZE__-1), >(__OVL_RENAME_SIZE__-1), >(__OVL_MISC1_SIZE__-1), >(__OVL_MISC2_SIZE__-1)

;-------------------------------------------------------------------------------
; OVL_Reset - called at the end of service 2 on every reset.  Looks for the
; overlay bank, which can be any bank: at service 1, which comes first, the
; upper bank finds this one and writes its own number into OvlUpperBank
; (SL_Service).  It then empties the overlay area (so a new upper
; image is always picked up).  The bank counts as missing if its entry in the
; MOS ROM type table is 0, so *UNPLUG (IBOS, or anything else that clears the
; entry) works on it: as for other ROMs, from the next BREAK.  (IBOS clears
; unplugged banks' entries before service 2 reaches us.)  Preserves X and Y.
;-------------------------------------------------------------------------------
OVL_Reset:	txa
		pha
		tya
		pha
		lda	$F6
		pha
		lda	$F7
		pha
		ldy	OvlUpperBank			; set by the upper bank at
						; service 1 (SL_Service)
		lda	#$FF				; assume it isn't there
		cpy	#$10
		bcs	@set
		ldx	MOS_ROMTYPES,Y			; unplugged (*UNPLUG, or type
		beq	@set				; cleared): treat as missing
.ifdef SCSI_MAP					; (room: compare the version strings,
		lda	#>UpperVersion			; this bank's own and the upper one's)
		sta	$F7
		ldx	#UpperVersionLen-1
@lp:		txa
		clc
		adc	#<UpperVersion
.else
		lda	#>UpperTitle
		sta	$F7
		ldx	#UpperTitleLen-1
@lp:		txa
		clc
		adc	#<UpperTitle
.endif
		sta	$F6
		txa
		pha
		ldy	OvlUpperBank
		jsr	OSRDRM
		sta	@ch+1
		pla
		tax
.ifdef SCSI_MAP
		lda	HdrVersion,X
.else
		lda	UpperTitleCopy,X
.endif
@ch:		cmp	#$00
		bne	@no
		dex
		bpl	@lp
.ifdef SCSI_MAP					; and the upper title's revision
		lda	#<UpperRevDigit		; digit (in the same page)
		sta	$F6
		ldy	OvlUpperBank
		jsr	OSRDRM
		cmp	#'0'+REVISION_NUM
		bne	@no
		.assert	>UpperRevDigit = >UpperVersion, error, "title and version in different pages"
		.assert	REVISION_NUM < 10, error, "one revision digit"
.endif
		lda	#OVL_NONE			; found: area empty
		.byte	$2C				; (skip the next 2 bytes)
@no:		lda	#$FF
@set:		sta	OVL_AREA
		pla
		sta	$F7
		pla
		sta	$F6
.ifdef TRIM_SHARED
		jmp	LB5C2				; pull Y, X and return (adfs.asm)
.else
		pla
		tay
		pla
		tax
		rts
.endif

.ifdef SCSI_MAP
		.export LA2EA				; *MOUNT's null string: the 0 that
LA2EA		= HdrVersion + UpperVersionLen - 1	; ends this bank's version string
		.assert	LA2EA = L8017, error, "version strings differ in length"
.else
UpperTitleCopy:	.byte	.sprintf("ADFS overlay (r%d)", REVISION_NUM)
		.export LA2EA
LA2EA:		.byte	0				; (also *MOUNT's null string, which was in *COMPACT)
.endif

;-------------------------------------------------------------------------------
; ErrTextUpper - most error messages are kept in the upper bank (ERRUP in
; ovl.inc): the error number is followed by an empty message and the address
; of the text.  GenerateError (($B2) = return address) calls this with the
; number at &101 and the 0 at &102; it copies the text to &102 on, and returns
; Y = offset of its terminating 0 from &100.  Corrupts A, &F6, &F7.  If the
; upper bank is missing the message is left empty.
;-------------------------------------------------------------------------------
ErrTextUpper:	txa					; X says whether to add a suffix
		pha
		ldy	#$03
		lda	($B2),Y
		sta	$F6
		iny
		lda	($B2),Y
		sta	$F7
		ldx	#$02
		lda	OVL_AREA
		cmp	#$FF
		beq	et_done
et_lp:		txa
		pha
		ldy	OvlUpperBank
		jsr	OSRDRM				; (corrupts X and Y)
		tay
		pla
		tax
		tya
		sta	$0100,X
		beq	et_done
		inx
		inc	$F6
		bne	et_lp
		inc	$F7
		bne	et_lp
et_done:	txa
.ifdef TRIM_SHARED
		jmp	LB5C2+1				; tay, pull X and return (adfs.asm)
.else
		tay
		pla
		tax
		rts
.endif

;-------------------------------------------------------------------------------
; Stubs: the lower bank's ways into the overlays
;-------------------------------------------------------------------------------
.macro OVLSTUB name, target, num
		.export name
name:		jsr	OvlEnter
		.byte	num
		.word	target-1
.endmacro
		OVLSTUB	starOPT_S, LA001, OVL_MISC2		; FSC 0
		OVLSTUB	starCMD_S, starCMD, OVL_DISP		; FSC 3
		OVLSTUB	Serv9_S, Serv9, OVL_DISP		; *HELP
		OVLSTUB	starRUN_S, starRUN, OVL_RUN		; FSC 2, 4
		OVLSTUB	starCAT_S, L93D5, OVL_CAT		; FSC 5
		OVLSTUB	GBPB14_S, LB5F0, OVL_GBPB		; OSGBPB 1-4
		OVLSTUB	GBPB58_S, LB8DA, OVL_GBPB58		; OSGBPB 5-8
		OVLSTUB	Serv8_S, Serv8, OVL_MISC2		; OSWORD &70-&73

;-------------------------------------------------------------------------------
; Service 8 (unrecognised OSWORD): only &70-&73 are ADFS's, so only load the
; overlay for those.
;-------------------------------------------------------------------------------
;  (OVL_AREA is &FF if the upper bank is missing: then pass the call on, as
;  an error would stop the other ROMs seeing it.)
		.export Serv8_C
Serv8_C:	pha
		lda	$EF				; OSWORD number
		cmp	#$70
		bcc	@no
		cmp	#$74
		bcs	@no
		pla
		bit	OVL_AREA
		bmi	svc_rts
		jmp	Serv8_S
@no:		pla					; not ours: A=8, X and Y as they were
svc_rts:	rts

;-------------------------------------------------------------------------------
; Service 9 (*HELP)
;-------------------------------------------------------------------------------
		.export Serv9_C
Serv9_C:	bit	OVL_AREA
		bmi	svc_rts
		jmp	Serv9_S

;-------------------------------------------------------------------------------
; The SCSI interrupt handler's way out (the same as L9DB4, which is now in the
; OSWORD overlay): restore Y, claim the call.
;-------------------------------------------------------------------------------
.ifndef TRIM_SHARED				; (TRIM_SHARED: restoreROMandY_A0rts)
		.export Svc5_Claim
Svc5_Claim:	ldx	ZP_MOS_CURROM
		pla
		tay
		lda	#$00
		rts
.endif

.ifdef SELF_LOAD
;===============================================================================
; Self-loading (SELF_LOAD): this bank carries a packed copy of the lower bank
; and, at every reset, tells the lower bank where it is - so the two can be in
; any banks - and puts the lower bank back if it isn't anywhere.  So with this
; bank in EPROM, plain sideways RAM needs no *SRLOAD.
;
; Service call 1 (absolute workspace) is the first call of a reset that this
; bank acts on (the lower bank looks for its overlays at service 2, after it).
; It looks through all the other banks for its lower bank: a valid ROM header,
; the same version string at HdrVersion, and the same first bytes of OVL_Reset
; (SL_Sig, copied from the lower image after linking).  If it's there, even
; *UNPLUGged, it writes this bank's number into its OvlUpperBank, and that's
; all.  If a lower bank with the same version string but other code is there
; (another revision, such as r2), nothing is done: an old lower bank must be
; reloaded or cleared by hand.  Otherwise, it unpacks the image into the bank
; below this one if that bank has no entry in the MOS ROM type table, no valid
; ROM header and can be written to, or else into the highest other bank that
; qualifies, enters it in the table and tells it where this bank is.  The MOS
; offers each service call to the banks from 15 down: a copy below this bank
; is offered call 1 next, and a copy above (already passed) is handed it here
; (SL_CALL), its reply going back to the MOS.  Either way it starts as if it
; had always been there.
;
; A bank of sideways RAM with no ROM header that holds data (a RAM disc, say)
; counts as empty, so could be overwritten if the bank below isn't free.
;===============================================================================
		.segment "upper_loader"
SL_IN		= $A8				; (&A8-&AF: free during a service call)
SL_OUT		= $AA
SL_REF		= $AC
SL_BITS		= $AE
SL_LEN		= $AF
SL_RAM		= $0900				; (as ZMMFS: free at reset, and
						;  safe while the lower bank runs)
SL_WITH_CALL	= 1
SL_SIGLEN	= 16
		.include "unpack.inc"

SL_Service:	cmp	#$01				; only service 1
		beq	SL_Service1
		rts
SL_Service1:	pha
		txa
		pha
		tya
		pha
		lda	$F6
		pha
		lda	$F7
		pha
		lda	#$00				; (no other revision seen)
		sta	SL_IN
		ldx	#$0F				; is our lower bank anywhere?
@find:		cpx	$F4
		beq	@fnxt
		stx	SL_REF
		jsr	SL_IsLower
		cmp	#$02
		beq	@tell				; yes
		ora	SL_IN				; another revision?
		sta	SL_IN
		ldx	SL_REF
@fnxt:		dex
		bpl	@find
		lda	SL_IN				; another revision: leave it
		beq	:+
		jmp	SL_Out
:		ldx	$F4				; the bank below, if it's free
		dex
		bmi	@high
		jsr	SL_Free
		beq	@load
@high:		ldx	#$0F				; or the highest free bank
@try:		cpx	$F4
		beq	@tnxt
		jsr	SL_Free
		beq	@load
		ldx	SL_REF
@tnxt:		dex
		bpl	@try
		bmi	SL_Out				; (none)
@tell:		jsr	SL_TellIt
		jmp	SL_Out
@load:		lda	SL_REF
		pha
		lda	#<SL_Blob
		sta	SL_IN
		lda	#>SL_Blob
		sta	SL_IN+1
		jsr	SL_Unpack
		pla
		sta	SL_REF
		jsr	SL_IsLower			; (check it)
		cmp	#$02
		bne	SL_Out
		lda	#$06				; enter it in the ROM type table
		sta	$F6
		lda	#$80
		sta	$F7
		ldy	SL_REF
		jsr	OSRDRM
		ldx	SL_REF
		sta	MOS_ROMTYPES,X
		jsr	SL_TellIt
		lda	SL_REF				; below this bank: the MOS
		cmp	$F4				; offers it this call next
		bcc	SL_Out
		pla					; above: hand it this call
		sta	$F7
		pla
		sta	$F6
		pla
		tay
		pla
		pla
		jsr	SL_CALL				; A and Y as given; its reply
		ldx	$F4				; goes back to the MOS
		rts
SL_Out:		pla
		sta	$F7
		pla
		sta	$F6
		pla
		tay
		pla
		tax
		pla
		rts

; write this bank's number into the OvlUpperBank of the lower bank SL_REF
SL_TellIt:	ldx	SL_REF
		jsr	SL_Setup
		lda	#<OvlUpperBank
		sta	SL_OUT
		lda	#>OvlUpperBank
		sta	SL_OUT+1
		lda	$F4
		jmp	SL_PUT

; Z=1 if bank X is free (no table entry, no ROM header, writable); sets
; SL_REF, and SL_Setup for it
SL_Free:	stx	SL_REF
		lda	MOS_ROMTYPES,X
		bne	@no
		jsr	SL_HasRom
		bcs	@no
		ldx	SL_REF
		jsr	SL_Setup
		jmp	SL_TEST
@no:		lda	#$01
		rts

; is bank SL_REF our lower bank?  A = 2: yes; 1: same version string, other
; code (another revision); 0: no
SL_IsLower:	jsr	SL_HasRom
		bcc	@none
		lda	#<HdrVersion
		sta	$F6
		lda	#>HdrVersion
		sta	$F7
		ldx	#$00
@ver:		txa
		pha
		ldy	SL_REF
		jsr	OSRDRM
		sta	SL_BITS
		pla
		tax
		lda	SL_BITS
		cmp	UpperVersion,X
		bne	@none
		inc	$F6				; (HdrVersion is in the header,
		inx					;  so no page crossing)
		cpx	#UpperVersionLen
		bne	@ver
		lda	#<OVL_Reset
		sta	$F6
		lda	#>OVL_Reset
		sta	$F7
		ldx	#$00
@sig:		txa
		pha
		ldy	SL_REF
		jsr	OSRDRM
		sta	SL_BITS
		pla
		tax
		lda	SL_BITS
		cmp	SL_Sig,X
		bne	@other
		inc	$F6
		bne	:+
		inc	$F7
:		inx
		cpx	#SL_SIGLEN
		bne	@sig
		lda	#$02
		rts
@other:		lda	#$01
		rts
@none:		lda	#$00
		rts

; the first SL_SIGLEN bytes of OVL_Reset in the lower bank, put here after
; linking (scripts/lzpack.py copy)
		.export	SL_Sig
SL_Sig:		.res	SL_SIGLEN, 0
		.export	OVL_Reset_Sig
OVL_Reset_Sig	= OVL_Reset

; the packed lower bank is put here after linking (scripts/lzpack.py embed);
; this must be the last thing in the bank
		.export SL_Blob
SL_Blob:
.endif
