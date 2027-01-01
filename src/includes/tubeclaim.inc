;*******************************************************************************
;* tubeclaim.inc - claim the Tube for a transfer, and release it              *
;*                                                                             *
;* Part of adfs.asm.  It is also assembled into the floppy bank of a split    *
;* Master build (FLOPPY_FAR, see FloppyFar.asm), whose floppy driver calls    *
;* these two routines in its own bank.                                        *
;*******************************************************************************

; Claim Tube if present
; ---------------------
TUBE_CLAIM_IF_PRESENT:
		ldy	#$04
		bit	ZP_ADFS_FLAGS
		bpl	L8039				; Exit with no Tube present
_ctlp:
		lda	($B0),Y				; Copy address to &C227-2A
		sta	WKSP_ADFS_227_TUBE_XFER - 1,Y
		dey
		bne	_ctlp
.ifdef USE65C12
		lda	#ADFS_FLAGS_TUBE_INUSE
		tsb	ZP_ADFS_FLAGS			; Flag Tube being used
.else
		lda	ZP_ADFS_FLAGS
		ora	#ADFS_FLAGS_TUBE_INUSE
		sta	ZP_ADFS_FLAGS
.endif
L8032:
		lda	#TUBE_CLAIM | TUBE_ID		; ADFS Tube ID=&04, &C0=Claim
		jsr	$0406				; Claim Tube
		bcc	L8032				; Loop until claim successful
L8039:		rts



; Release Tube if used, and restore Screen settings
; -------------------------------------------------
TubeRelease:						; L803A
		bit	ZP_ADFS_FLAGS
		bvc	L8047				; Tube not being used
		lda	#TUBE_RELEASE | TUBE_ID		; ADFS Tube ID=&04, &80=Release
		jsr	$0406				; Release Tube
.ifdef USE65C12
		lda	#ADFS_FLAGS_TUBE_INUSE
		trb	ZP_ADFS_FLAGS			; Reset Tube being used flag
.else
		php
		sei
		lda	ZP_ADFS_FLAGS
		and	#ADFS_FLAGS_TUBE_INUSE ^ $FF
		sta	ZP_ADFS_FLAGS
		plp
.endif
L8047:
.if TARGETOS > 1
		lda	WKSP_ADFS_2D7_SHADOW_SAVE	; Screen memory used?
		beq	L804F				; Exit if screen unchanged
.ifdef VFS_MODELB
		lda	ZP_MOS_CURROM			; IntegraB: clear MEMSEL again
		and	#$7F
		sta	ZP_MOS_CURROM
		sta	ROMSEL
.else
		sta	$FE34				; Restore screen setting
.endif
.ifdef USE65C12
L804F:		stz	WKSP_ADFS_2D7_SHADOW_SAVE	; Clear screen flag
.else				; NMOS: keep A (TubeRelease callers)
L804F:
		pha
		lda	#$00
		sta	WKSP_ADFS_2D7_SHADOW_SAVE
		pla
.endif
.endif
		rts
