;*******************************************************************************
;* unpack.inc - unpack a 16K sideways ROM image into another sideways RAM bank *
;*                                                                             *
;* The image is packed by scripts/lzpack.py (the format is described there).  *
;* The packed data is read from where this code runs (a paged ROM); bytes are *
;* written to the other bank through three short routines copied into main    *
;* memory at SL_RAM, which page the other bank in and back (keeping &F4 in    *
;* step, so an interrupt that pages ROMs puts back the right one).            *
;*                                                                             *
;* The includer defines:                                                       *
;*   SL_IN, SL_OUT, SL_REF (2 bytes each), SL_BITS, SL_LEN   zero page         *
;*   SL_RAM   where the routines go in main memory (SL_TMPL_LEN bytes)         *
;* and calls:                                                                  *
;*   SL_Setup   X = the bank to write to: copies the routines to SL_RAM        *
;*   SL_TEST    Z=1 if that bank is writable RAM (it writes to &8000)          *
;*   SL_Unpack  SL_IN = the packed data: unpacks it to &8000-&BFFF there       *
;*   SL_HasRom  C=1 if bank SL_REF has a valid ROM header (uses &F6/&F7)       *
;*   SL_CALL    (if the includer defines SL_WITH_CALL) call the service entry  *
;*              of the bank given to SL_Setup with A and Y, return A and Y     *
;* All of them change A, X and Y.                                              *
;*******************************************************************************

SL_TEST		= SL_RAM + (SL_tTest - SL_Tmpl)
SL_PUT		= SL_RAM + (SL_tPut - SL_Tmpl)
SL_COPY		= SL_RAM + (SL_tCopy - SL_Tmpl)
.ifdef SL_WITH_CALL
SL_CALL		= SL_RAM + (SL_tCall - SL_Tmpl)
.endif

;-------------------------------------------------------------------------------
; Copy the routines to SL_RAM, with the bank numbers filled in
;-------------------------------------------------------------------------------
SL_Setup:	ldy	#SL_TMPL_LEN
:		lda	SL_Tmpl-1,Y
		sta	SL_RAM-1,Y
		dey
		bne	:-
		stx	SL_RAM + (SL_b1 - SL_Tmpl) + 1	; the bank to write
		stx	SL_RAM + (SL_b2 - SL_Tmpl) + 1
		stx	SL_RAM + (SL_b3 - SL_Tmpl) + 1
.ifdef SL_WITH_CALL
		stx	SL_RAM + (SL_b4 - SL_Tmpl) + 1
.endif
		lda	$F4				; and this one
		sta	SL_RAM + (SL_o1 - SL_Tmpl) + 1
		sta	SL_RAM + (SL_o2 - SL_Tmpl) + 1
		sta	SL_RAM + (SL_o3 - SL_Tmpl) + 1
.ifdef SL_WITH_CALL
		sta	SL_RAM + (SL_o4 - SL_Tmpl) + 1
.endif
		rts

;-------------------------------------------------------------------------------
; Unpack: see scripts/lzpack.py
;-------------------------------------------------------------------------------
SL_Unpack:	lda	#$00
		sta	SL_OUT
		lda	#$80
		sta	SL_OUT+1
		sta	SL_BITS				; no bits yet
SL_uLoop:	jsr	SL_GetBit
		bcs	SL_uCopy
		jsr	SL_GetByte			; a literal
		jsr	SL_PUT
		jmp	SL_uNext
SL_uCopy:	jsr	SL_Gamma			; length - 1
		tax
		inx
		stx	SL_LEN
		jsr	SL_Gamma			; offset high byte + 1
		sec
		sbc	#$01
		pha
		jsr	SL_GetByte			; offset low byte
		eor	#$FF				; from = to - (offset + 1)
		clc					;      = to + NOT offset
		adc	SL_OUT
		sta	SL_REF
		pla
		eor	#$FF
		adc	SL_OUT+1
		sta	SL_REF+1
		jsr	SL_COPY
SL_uNext:	lda	SL_OUT+1
		cmp	#$C0
		bne	SL_uLoop
		rts

; Elias gamma code to A (1-255)
SL_Gamma:	ldx	#$00
:		jsr	SL_GetBit			; count the 0s
		bcs	:+
		inx
		bne	:-
:		lda	#$01				; then the 1, and that many bits
SL_gBit:	dex
		bmi	SL_gDone
		pha
		jsr	SL_GetBit
		pla
		rol	A
		jmp	SL_gBit
SL_gDone:	rts

; next control bit to C (changes A and Y)
SL_GetBit:	asl	SL_BITS
		bne	:+
		jsr	SL_GetByte			; none left: the next 8
		sec					; (the 1 marks the end)
		rol	A
		sta	SL_BITS
:		rts

; next byte of packed data to A (changes Y)
SL_GetByte:	ldy	#$00
		lda	(SL_IN),Y
		inc	SL_IN
		bne	:+
		inc	SL_IN+1
:		rts

;-------------------------------------------------------------------------------
; C=1 if bank SL_REF has a valid ROM header (as the MOS checks it)
SL_HasRom:	lda	#$07
		sta	$F6
		lda	#$80
		sta	$F7
		ldy	SL_REF
		jsr	OSRDRM				; offset of the 0 before "(C)"
		sta	$F6
		ldx	#$00
@lp:		txa
		pha
		ldy	SL_REF
		jsr	OSRDRM
		sta	SL_LEN
		pla
		tax
		lda	SL_LEN
		cmp	SL_CopyStr,X
		bne	@no
		inc	$F6
		inx
		cpx	#$04
		bne	@lp
		sec
		rts
@no:		clc
		rts
SL_CopyStr:	.byte	0, "(C)"

;-------------------------------------------------------------------------------
; The routines that run in main memory
;-------------------------------------------------------------------------------
SL_Tmpl:
SL_tTest:					; Z=1 if the bank is writable
SL_b1:		ldx	#$00
		stx	$F4
		stx	$FE30
		lda	#$A5
		sta	$8000
		cmp	$8000
		bne	:+
		lda	#$5A
		sta	$8000
		cmp	$8000
:		php
SL_o1:		ldx	#$00
		stx	$F4
		stx	$FE30
		plp
		rts
SL_tPut:					; write A, step on
SL_b2:		ldx	#$00
		stx	$F4
		stx	$FE30
		ldy	#$00
		sta	(SL_OUT),Y
SL_o2:		ldx	#$00
		stx	$F4
		stx	$FE30
		inc	SL_OUT
		bne	:+
		inc	SL_OUT+1
:		rts
SL_tCopy:					; copy SL_LEN bytes, step on
SL_b3:		ldx	#$00
		stx	$F4
		stx	$FE30
		ldy	#$00
:		lda	(SL_REF),Y
		sta	(SL_OUT),Y
		iny
		cpy	SL_LEN
		bne	:-
		tya
		clc
		adc	SL_OUT
		sta	SL_OUT
		bcc	:+
		inc	SL_OUT+1
:
SL_o3:		ldx	#$00
		stx	$F4
		stx	$FE30
		rts
.ifdef SL_WITH_CALL
SL_tCall:					; its service entry, X = its bank
SL_b4:		ldx	#$00
		stx	$F4
		stx	$FE30
		jsr	$8003
SL_o4:		ldx	#$00
		stx	$F4
		stx	$FE30
		rts
.endif
SL_TMPL_LEN	= * - SL_Tmpl
	.assert	SL_TMPL_LEN < 256, error, "unpack.inc: routines too long"
