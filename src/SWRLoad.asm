;*******************************************************************************
;* SWRLoad.asm - a ROM that puts a packed sideways RAM image into sideways RAM *
;*                                                                             *
;* For images that must run from sideways RAM (masSCSI_SM, masSCSI_HA): put    *
;* this ROM in any bank, and at reset it unpacks the image into a spare        *
;* sideways RAM bank, so no *SRLOAD is needed.                                 *
;*                                                                             *
;* On the first service call it gets after a reset (whatever the call is),    *
;* it:                                                                         *
;*  - does nothing more if any bank already holds the image (its header, from *
;*    the type byte to "(C)", matches) - so it never loads a second copy, and *
;*    a copy that has been *UNPLUGged stays unplugged;                         *
;*  - otherwise takes the bank directly below this one if it has no entry in  *
;*    the MOS ROM type table, no valid ROM header and can be written to, or   *
;*    else the highest other bank that qualifies, unpacks the image into it   *
;*    and enters it in the table;                                              *
;*  - clears its own entry in the table, so it isn't called again until the   *
;*    next reset;                                                              *
;*  - and passes the call on.  The MOS offers each service call to the banks  *
;*    from 15 down, so a copy in a bank below this one is offered this call   *
;*    next.  A copy above has been passed already, so the call is handed to   *
;*    it here (through SL_CALL), and its reply returned to the MOS.  Either   *
;*    way the copy sees every call of the reset, as if it had been there all  *
;*    along, and no BREAK is needed.                                           *
;*                                                                             *
;* A bank with no ROM header that holds data (a RAM disc, say) counts as      *
;* empty, so don't use this with such a bank.                                  *
;*                                                                             *
;* The config defines LD_IMAGE (the image file, also packed into this ROM     *
;* after linking: see src/Makefile) and LD_TITLE.                             *
;*                                                                             *
;* With FLOPPY_BANK this ROM also holds ADFS's floppy driver (masSCSI_SMF_LD, *
;* see FloppyFar.asm), and at every reset it writes its own bank number into  *
;* the copy (FLP_BANK), whether it has just loaded it or found it there.      *
;*******************************************************************************

		.include "config.inc"

MOS_ROMTYPES	= $02A1
OSRDRM		= $FFB9

		.segment "rom_header"
		.byte	0,0,0				; no language entry
		jmp	LD_Service
		.byte	$82				; service ROM, 6502 code
		.byte	<(LD_Copyright-1-$8000)
		.byte	0
		.byte	LD_TITLE, 0
LD_Copyright:	.byte	"(C)1983 Acorn", 0

SL_IN		= $A8				; (&A8-&AF: free during a service call)
SL_OUT		= $AA
SL_REF		= $AC
SL_BITS		= $AE
SL_LEN		= $AF
SL_RAM		= $0900				; (as ZMMFS: free at reset, and
						;  safe while the copy runs)
SL_WITH_CALL	= 1

		.segment "code"
		.include "unpack.inc"

LD_Service:	pha
		txa
		pha
		tya
		pha
		lda	$F6
		pha
		lda	$F7
		pha
		ldx	#$0F				; already loaded?
@find:		cpx	$F4
		beq	@nxt
		stx	SL_REF
		jsr	LD_Same
.ifdef FLOPPY_BANK
		bcs	LD_Found
.else
		bcs	LD_Done
.endif
		ldx	SL_REF
@nxt:		dex
		bpl	@find
		ldx	$F4				; no: the bank below, if free
		dex
		bmi	@high
		jsr	LD_Free
		beq	@load
@high:		ldx	#$0F				; or the highest free bank
@try:		cpx	$F4
		beq	@nxt2
		jsr	LD_Free
		beq	@load
		ldx	SL_REF
@nxt2:		dex
		bpl	@try
		bmi	LD_Done				; (none)
@load:		lda	SL_REF
		pha
		lda	#<SL_Blob
		sta	SL_IN
		lda	#>SL_Blob
		sta	SL_IN+1
		jsr	SL_Unpack
		pla
		sta	SL_REF
		jsr	LD_Same				; (check it)
		bcc	LD_Done
.ifdef FLOPPY_BANK
		jsr	LD_SetBank
.endif
		lda	LD_Hdr+6			; enter it in the ROM type table
		ldx	SL_REF
		sta	MOS_ROMTYPES,X
		cpx	$F4				; below this bank: the MOS
		bcc	LD_Done				; offers it this call next
		lda	#$00				; above: hand it this call
		ldx	$F4
		sta	MOS_ROMTYPES,X
		pla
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
LD_Done:	lda	#$00				; done until the next reset
		ldx	$F4
		sta	MOS_ROMTYPES,X
		pla
		sta	$F7
		pla
		sta	$F6
		pla
		tay
		pla
		tax
		pla
		rts

.ifdef FLOPPY_BANK
; A copy is already loaded (after a BREAK, say): tell it where the floppy
; driver is, which may have moved if this ROM has, then finish
LD_Found:	jsr	LD_SetBank
		jmp	LD_Done

; Write this bank's number into FLP_BANK in the copy in bank SL_REF
		.import	FLP_BANK
LD_SetBank:	ldx	SL_REF
		jsr	SL_Setup
		lda	#<FLP_BANK
		sta	SL_OUT
		lda	#>FLP_BANK
		sta	SL_OUT+1
		lda	$F4
		jmp	SL_PUT
.endif

; Z=1 if bank X is free (no table entry, no ROM header, writable); sets
; SL_REF, and SL_Setup for it
LD_Free:	stx	SL_REF
		lda	MOS_ROMTYPES,X
		bne	@no
		jsr	SL_HasRom
		bcs	@no
		ldx	SL_REF
		jsr	SL_Setup
		jmp	SL_TEST
@no:		lda	#$01
		rts

; C=1 if bank SL_REF's header matches the image's, from &8006 to "(C)"
LD_Same:	lda	#$06
		sta	$F6
		lda	#$80
		sta	$F7
@lp:		ldy	SL_REF
		jsr	OSRDRM
		ldx	$F6
		cmp	LD_Hdr,X
		bne	@no
		txa
		sec
		sbc	LD_Hdr+7			; at the ')' of "(C)"?
		cmp	#$03
		beq	@yes
		inc	$F6
		bne	@lp
@no:		clc
		rts
@yes:		sec
		rts

LD_Hdr:		.incbin	LD_IMAGE, 0, 64		; the image's header

; the packed image is put here after linking (scripts/lzpack.py embed);
; this must be the last thing in the ROM
		.export SL_Blob
SL_Blob:
