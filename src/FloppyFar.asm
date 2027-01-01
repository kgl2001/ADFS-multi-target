;*******************************************************************************
;* FloppyFar.asm - a Master ADFS with its floppy driver in another bank        *
;*                                                                             *
;* With FLOPPY_FAR, ADFS (masSCSI_SMF, in sideways RAM) is built without the   *
;* floppy driver, and its loader ROM (masSCSI_SMF_LD, FLOPPY_BANK) carries     *
;* the driver as well as the packed ADFS image.  On a Master all of ADFS's     *
;* workspace is in HAZEL (&C000-&DFFF), which either bank can reach, so the    *
;* driver runs in the loader's bank unchanged.  ADFS calls the driver's four   *
;* entry points through far-call stubs; the driver calls nothing in ADFS but   *
;* the Tube claim and release, of which the loader has its own copy          *
;* (tubeclaim.inc).                                                            *
;*                                                                             *
;* A far call:  stub  php / pha / lda #index / jmp FlpFarCall                  *
;* FlpFarCall stacks the index, X, Y, the calling bank and a return address    *
;* to FarReturn, and jumps to FarSwitch.  FarSwitch and FarReturn are at the   *
;* same address in both images (segment "flp_far", fixed in both link         *
;* scripts) and are the same bytes, so execution carries on at the next        *
;* instruction after the bank is switched.  &F4 is written before ROMSEL, so   *
;* an interrupt in between re-selects the bank we are switching to.  All       *
;* registers and flags go to the target unchanged, and all registers and      *
;* flags it returns come back to the caller unchanged.                          *
;*                                                                             *
;* The loader writes its own bank number into FLP_BANK in the ADFS copy at    *
;* every reset.  If ADFS was loaded some other way (*SRLOAD), FLP_BANK stays   *
;* &FF and a floppy operation fails with floppy error &25 (bad drive).         *
;*******************************************************************************

		.include "config.inc"
		.include "os.inc"
		.include "workspace.inc"
		.include "hardware.inc"

.ifndef FLOPPY_FAR
		.error "FloppyFar.asm is only for FLOPPY_FAR builds"
.endif

; index (byte offset into FlpFarTable) of each floppy driver entry point
FAR_DoFloppySCSICommand		= 0
FAR_ExecFloppyPartialSectorBuf	= 2
FAR_ExecFloppyWriteBPUTSector	= 4
FAR_ExecFloppyReadBPUTSector	= 6

;===============================================================================
; Fixed part - the same bytes at the same address in both images, up to and
; including FarReturn; the table and FLP_BANK are at the same addresses
;===============================================================================
		.segment "flp_far"

; A = bank to switch to.  Stack: RtL RtH bank0 Y0 X0 idx A0 P0 (top first)
FarSwitch:	sta	ZP_MOS_CURROM
		sta	ROMSEL				; --- now in the other image ---
		tsx
		ldy	$0106,X				; idx
		lda	FlpFarTable+1,Y			; push target-1
		pha
		lda	FlpFarTable,Y
		pha
		ldy	$0104,X				; Y = Y0
		lda	$0108,X				; P0
		pha
		lda	$0107,X				; A0
		pha
		lda	$0105,X				; X = X0
		tax
		pla					; A = A0
		plp					; P = P0
		rts					; into the target

; The target returns here, in its own image.
; Stack: bank0 Y0 X0 idx A0 P0 callerRet (top first)
FarReturn:	php
		pha
		phx
		phy					; Y1 X1 A1 P1 bank0 ...
		tsx
		lda	$0105,X				; calling bank
		sta	ZP_MOS_CURROM
		sta	ROMSEL				; --- back in the calling image ---
		lda	$0104,X				; move results over the frame:
		sta	$010A,X				; P1 -> P0
		lda	$0103,X
		sta	$0109,X				; A1 -> A0
		lda	$0102,X
		sta	$0108,X				; X1 -> idx
		lda	$0101,X
		sta	$0107,X				; Y1 -> X0
		txa					; drop the other six bytes
		clc
		adc	#6
		tax
		txs
		ply
		plx
		pla
		plp
		rts					; back to the caller

; The floppy driver's entry points (address-1): only in the floppy bank
FlpFarTable:
.ifdef FLOPPY_BANK
		.word	DoFloppySCSICommand-1
		.word	ExecFloppyPartialSectorBuf-1
		.word	ExecFloppyWriteBPUTSector-1
		.word	ExecFloppyReadBPUTSector-1
.else
		.word	0, 0, 0, 0
.endif

; ADFS's copy: the floppy bank, set by the loader (&FF: none)
		.export	FLP_BANK
FLP_BANK:	.byte	$FF

;===============================================================================
; ADFS's part: the stubs the rest of ADFS calls
;===============================================================================
.ifndef FLOPPY_BANK
		.segment "flp_far_code"

		.export	DoFloppySCSICommandIND
		.export	ExecFloppyPartialSectorBufIND
		.export	ExecFloppyWriteBPUTSectorIND
		.export	ExecFloppyReadBPUTSectorIND

; ($B0) = a control block, which the driver reads (bytes 0-9, never writes).
; Some of ADFS's are in this image, at &8000-&BFFF, where the driver can't
; see them from its own bank: those are copied to the stack for the call.
CB_LEN		= 10

DoFloppySCSICommandIND:
		php
		pha
		lda	$B1
		eor	#$80				; &80-&BF -> &00-&3F
		cmp	#$40
		bcc	@rom
		lda	#FAR_DoFloppySCSICommand
		bra	FlpFarCall

@rom:		lda	$B0				; Stack: A0 P0 ret (top first)
		pha
		lda	$B1
		pha
		phx
		phy					; Y0 X0 B1 B0 A0 P0 ret
		ldy	#CB_LEN-1
:		lda	($B0),Y				; the block, byte 0 on top
		pha
		dey
		bpl	:-
		tsx					; point $B0 at it
		inx
		stx	$B0
		lda	#$01
		sta	$B1
		jsr	@call
		php					; results: A1 X1 Y1 P1
		pha
		phx					; X1 A1 P1 block Y0 X0 B1 B0 A0 P0 ret
		tsx
		lda	$0104+CB_LEN+2,X		; restore $B0/$B1
		sta	$B1
		lda	$0104+CB_LEN+3,X
		sta	$B0
		lda	$0103,X				; P1 -> P0
		sta	$0104+CB_LEN+5,X
		lda	$0102,X				; A1 -> A0
		sta	$0104+CB_LEN+4,X
		lda	$0101,X				; X1 -> B0
		sta	$0104+CB_LEN+3,X
		txa					; drop the rest
		clc
		adc	#CB_LEN+6
		tax
		txs
		plx
		pla
		plp
		rts					; Y1 untouched

; Stack: retInner block Y0 X0 B1 B0 A0 P0 ret: call the driver with A0 X0 Y0 P0
@call:		tsx
		txa
		tay
		lda	$0103+CB_LEN+5,Y		; P0
		pha
		lda	$0103+CB_LEN+4,Y		; A0
		pha
		ldx	$0103+CB_LEN+1,Y		; X0
		lda	$0103+CB_LEN,Y			; Y0
		tay
		lda	#FAR_DoFloppySCSICommand
		bra	FlpFarCall
ExecFloppyPartialSectorBufIND:
		php
		pha
		lda	#FAR_ExecFloppyPartialSectorBuf
		bra	FlpFarCall
ExecFloppyWriteBPUTSectorIND:
		php
		pha
		lda	#FAR_ExecFloppyWriteBPUTSector
		bra	FlpFarCall
ExecFloppyReadBPUTSectorIND:
		php
		pha
		lda	#FAR_ExecFloppyReadBPUTSector

; Stack on entry: A0 P0 (top first), A = index of the routine
FlpFarCall:	bit	FLP_BANK
		bmi	@none				; no floppy bank
		pha					; idx
		phx					; X0
		phy					; Y0
		lda	ZP_MOS_CURROM
		pha					; bank0
		lda	#>(FarReturn-1)
		pha
		lda	#<(FarReturn-1)
		pha
		lda	FLP_BANK
		jmp	FarSwitch

@none:		pla					; A0
		plp					; P0
		lda	#$65				; floppy error &25 (bad drive)
		rts
.endif

;===============================================================================
; The floppy bank's part: its own copy of the Tube claim and release
;===============================================================================
.ifdef FLOPPY_BANK
		.segment "flp_tube"

		.export	TUBE_CLAIM_IF_PRESENT
		.export	TubeRelease

TUBE_ID		= 4				; ADFS's Tube ID (as in adfs.asm)
		.include "tubeclaim.inc"
.endif
