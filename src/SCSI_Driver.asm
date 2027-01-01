		.include "config.inc"
		.include "workspace.inc"
		.include "os.inc"
		.include "hardware.inc"

		.export HD_Command
		.export CommandDone
.ifdef SCSI_IDS
		.export SCSI_ReturnA
.endif

		.segment "hd_driver_1"


;;
;; Hard drive hardware is present. Check what drive is being accessed.
;;
HD_Command:
.ifndef HD_SCSI_VFS
		ldy	#$06
		lda	($B0),Y                     	; Get drive
		ora	WKSP_ADFS_317_CURDRV        	; OR with current drive
  .ifdef FLOPPY
		bmi	CommandExecFloppyOp         	; Jump back with 4,5,6,7 as floppies
  .endif
.endif
		jsr	SCSI_StartCommand           	; Write &01 to SCSI, returns Y=0


;;; TubeCheckAddrAndClaim must be linked in here

		.segment "hd_driver_2"


; Do a data transfer to/from a hard drive device
; ----------------------------------------------


		;Do a SCSI data transfer
		;-----------------------
		ldy	#5				; Get command
		lda	($B0),Y
		jsr	SCSI_send_byteA			; Send to SCSI data port
		iny
		lda	($B0),Y				; Get Drive
		ora	WKSP_ADFS_317_CURDRV		; OR with current drive
.ifdef HD_SCSI_VFS
		cmp	#$FF
		bne	@sk1
.ifdef USE65C12
		inc	A
.else				; NMOS: A was #$FF
		lda	#$00
.endif
@sk1:
.endif
		sta	WKSP_ADFS_333_LASTACCDRV
.ifdef SCSI_IDS
		and	#$1F				; LUN 0 (the drive is the SCSI ID)
.ifdef SCSI_MAP
		ora	HA_LUN				; ...or the drive's mapped LUN
.endif
.endif
		jmp	L814C				; Send rest of command block
;;
L814A:		lda	($B0),Y				; Get a command block byte
L814C:		jsr	SCSI_send_byteA			; Send to SCSI data port
		jsr	SCSI_WaitforReq			; Wait until SCSI REQ
		bpl	L8159				; If SCSI says enough command
		bvs	L8159				; bytes sent, jump ahead
		iny					; Keep sending command block
		bne	L814A				; until SCSI says 'stop!'
L8159:		ldy	#$05
		lda	($B0),Y				; Get Command
		and	#$FD				; Lose bit 1
		eor	#$08				; Is Command &08 or &0A?
.ifdef HD_SCSI_VFS
		bne	@sk2
		jmp	HD_DataTransfer256
@sk2:
.else
		beq	HD_DataTransfer256		; Jump if not Read or Write
.endif
		jsr	SCSI_WaitforReq			; Wait until SCSI busy
		clc					; CC=Read
		bvc	L816A				; Jump past with Read
		sec					; CS=Write
L816A:		ldy	#$00				; Initialise Y to 0
		bit	ZP_ADFS_FLAGS			; Accessing Tube?
		bvc	L817C				; No, jump ahead to do the transfer
		ldx	#<WKSP_ADFS_227_TUBE_XFER
		ldy	#>WKSP_ADFS_227_TUBE_XFER	; XY=>Tube address
		lda	#$00				; A=0
		php					; Save CC/CS state
		rol	A				; A=0/1 for Read/Write
		jsr	TubeStartXfer406				; Claim the Tube
		plp					; Restore CC/CS state
;;
;; Do a data transfer to/from SCSI device
;; --------------------------------------
L817C:		jsr	SCSI_WaitforReq			; Check SCSI status
		bmi	CommandDone			; Transfer finished, get and return result
		bit	ZP_ADFS_FLAGS			; Check Tube/Direction flags
		bvs	L819B				; Jump for Tube transfer
		bcs	L818E				; Jump for I/O read
;;
;;			    I/O write
		lda	($B2),Y				; Get byte from memory
 .if .def(HD_SCSI_VFS)
 	.if  (!.def(HD_SCSI_VFS_NO_INVERT))
		eor	#$FF
	.endif
 .endif
		HAR	sta, SCSI_DATA			; Write to SCSI data port
.if .def(USE65C12) && (!.def(HD_SCSI_VFS))
		bra	L8193				; Jump to update address
.else
		bcc	L8193				; Jump to update address
.endif
;;
L818E:		HAR	lda, SCSI_DATA			; Read byte from SCSI data port
		sta	($B2),Y				; Store byte in memory
L8193:		iny					; Point to next byte
		bne	L817C				; Loop for 256 bytes
		inc	$B3				; Increment address high byte
		jmp	L817C				; Loop for next 256 bytes
;;
L819B:		bcs	L81A5				; Jump for Tube read
		lda	TUBEIO				; Get byte from Tube
 .if .def(HD_SCSI_VFS)
 	.if  (!.def(HD_SCSI_VFS_NO_INVERT))
		eor	#$FF
	.endif
 .endif
		HAR	sta, SCSI_DATA			; Write byte to SCSI data port
.if .def(USE65C12) && (!.def(HD_SCSI_VFS))
		bra	L817C				; Loop for next byte
.else
		bcc	L817C				; Loop for next byte
.endif
;;
L81A5:		HAR	lda, SCSI_DATA			; Get byte from SCSI data port
		sta	TUBEIO				; Write to Tube
.if .def(USE65C12) && (!.def(HD_SCSI_VFS))
		bra	L817C				; Loop for next byte
.else
		bcs	L817C				; Loop for next byte
.endif
;;
CommandDone:						; L81AD
		jsr	TubeRelease			; Release Tube and restore screen
L81B0:		jsr	SCSI_WaitforReq			; Wait for SCSI data ready
		HAR	lda, SCSI_DATA			; Get result byte
		jsr	SCSI_WaitforReq			; Wait for SCSI data ready
		tay					; Save result
		jsr	SCSI_GetStatus			; Get SCSI status
		and	#$01
		beq	L81B0				; Loop to try to get result again
		tya					; Get result back
		HAR	ldx, SCSI_DATA				; Get second result byte
		beq	L81CA				; OK, jump to return result
		jmp	L82A5				; Return result=&7F
;;
L81CA:		tax					; Save result in X
		and	#$02				; Check b1
		beq	L81D2				; If b1=0, return with &00
		jmp	SCSI_RequestSense		; Get status from SCSI and return it
;;
L81D2:		lda	#$00				; A=0 - OK
SCSI_ReturnA:
L81D4:
.ifdef SCSI_TRACE
		jsr	TraceRes			; (debug: &FF, then the result)
.endif
		ldx	$B0				; Restore XY pointer
.if .def(TRIM_SHARED) && .def(FLOPPY)
		jmp	NOERR				; ldy $B1, and #$7F, rts (floppy_nmi_D.asm)
.else
		ldy	$B1
.ifdef HD_SCSI_VFS
		and	#$FF
.else
		and	#$7F				; Lose bit 7, set EQ from result
.endif
		rts					; Return with result in A
.endif

;; Not SCSI Read or Write
;; ----------------------
HD_DataTransfer256:
		ldy	#$00
		bit	ZP_ADFS_FLAGS			; Check ADFS status flag
		bvs	L821F				; Jump if Tube being used
L81E1:		jsr	SCSI_WaitforReq
		bmi	CommandDone			; Jump to get result and return
		bvs	L81F4
L81E8:		lda	($B2),Y
 .if .def(HD_SCSI_VFS)
 	.if  (!.def(HD_SCSI_VFS_NO_INVERT))
		eor	#$FF
	.endif
 .endif
		HAR	sta, SCSI_DATA
		iny
		bne	L81E8
.ifdef SCSI_BLK512
		jmp	NextPage
.else
		inc	$B3
.ifdef USE65C12
		bra	L81E1
.else
		bvc	L81E1
.endif
.endif
;;
L81F4:
.ifdef HD_SCSI_VFS
		jsr	SCSI_WaitforReq
.endif
		HAR	lda, SCSI_DATA
		sta	($B2),Y
		iny
		bne	L81F4
.ifdef SCSI_BLK512
NextPage:
		jsr	Odd512				; first half of a 512-byte block?
		bcs	:+				; then the same page again
		inc	$B3
:		jmp	L81E1
.else
		inc	$B3
.ifdef USE65C12
		bra	L81E1
.else
		bvs	L81E1
.endif
.endif
;;
L8200:
.ifdef SCSI_BLK512
		jsr	Odd512				; first half of a 512-byte block?
		bcs	L820D				; then the same Tube address again
.endif
		inc	WKSP_ADFS_228
		bne	L820D
		inc	WKSP_ADFS_229
		bne	L820D
		inc	WKSP_ADFS_22A
L820D:		ldx	#<WKSP_ADFS_227_TUBE_XFER
		ldy	#>WKSP_ADFS_227_TUBE_XFER
		rts

;;;  TubeStartXfer must be linked in here

		.segment "hd_driver_3"


L821F:		ldx	#<WKSP_ADFS_227_TUBE_XFER
		ldy	#>WKSP_ADFS_227_TUBE_XFER
L8223:		jsr	SCSI_WaitforReq
		bpl	L822B
		jmp	CommandDone			; Jump to get result and return
;;
L822B:		bvs	L8245
		php
		lda	#$06
		jsr	TubeStartXferSEI_406
L8233:
.ifndef HD_SCSI_VFS
		nop
		nop
		nop
.endif
		lda	TUBEIO				; Read from Tube
 .if .def(HD_SCSI_VFS)
 	.if  (!.def(HD_SCSI_VFS_NO_INVERT))
		eor	#$FF
	.endif
 .endif
		HAR	sta, SCSI_DATA			; Write to SCSI data
		iny
		bne	L8233
		jsr	L8200
		plp
.ifdef USE65C12
		bra	L8223
.else
		bvc	L8223
.endif
;;
L8245:		php
		lda	#$07
		jsr	TubeStartXferSEI_406
L824B:
.ifdef HD_SCSI_VFS
		jsr	SCSI_WaitforReq
.else
		nop					; 3xNOP delay for Tube I/O
		nop
		nop
.endif
		HAR	lda, SCSI_DATA			; Read SCSI data
		sta	TUBEIO				; Write to Tube
		iny
		bne	L824B
		jsr	L8200
		plp
.ifdef USE65C12
		bra	L8223
.else
		bvs	L8223
.endif
;;
;; Read result from SCSI and return it as a result
;; -----------------------------------------------
; Get the error details with REQUEST SENSE, reading four bytes into the error
; block, then status and message.  ADFS asked for length 0, which SCSI-1
; reads as four bytes; SCSI-2 reads it as none, and a drive that sends none
; left ADFS waiting for ever for the third byte.  Some SCSI-2 drives that are
; set to SCSI-1 behave so until they're up to speed (a Seagate ST39173 keeps
; that setting on the disc), so ADFS hung whenever such a drive reported
; 'not ready'.  With SENSE_LEN4 it asks for 4, which every drive reads as
; four bytes.
SCSI_RequestSense:
.ifdef SCSI_MAP
		lda	WKSP_ADFS_333_LASTACCDRV	; Select the drive (and its LUN)
		jsr	SCSI_StartCommand		; Set SCSI to command mode, returns Y=0
		lda	#$03
		tax
		tay
		jsr	SCSI_send_byteA			; Send &03 to SCSI
		lda	HA_LUN
		jsr	SCSI_send_byteA			; Send LUN to SCSI
L826F:
.ifdef SENSE_LEN4				; byte 4, the length: 4, not 0
		cpy	#$01
		bne	:+
		lda	#$04
:
.endif
		jsr	SCSI_send_byteA			; Send &00 to SCSI
		dey
		bpl	L826F				; Send 4 zeros: sends &03 ll &00 &00 &00 &00
.elseif .def(SCSI_IDS)
		lda	WKSP_ADFS_333_LASTACCDRV	; Select the drive's SCSI ID
		jsr	SCSI_StartCommand		; Set SCSI to command mode, returns Y=0
		lda	#$03
		tax
		ldy	#$04
		jsr	SCSI_send_byteA			; Send &03 to SCSI, returns A=0
L826F:
.ifdef SENSE_LEN4				; byte 4, the length: 4, not 0
		cpy	#$01
		bne	:+
		lda	#$04
:
.endif
		jsr	SCSI_send_byteA			; Send &00 to SCSI
		dey
		bpl	L826F				; Send 5 zeros: sends &03 &00 &00 &00 &00 &00 (LUN 0)
.else
		jsr	SCSI_StartCommand		; Set SCSI to command mode, returns Y=0
		lda	#$03
		tax
		tay
		jsr	SCSI_send_byteA			; Send &03 to SCSI
		lda	WKSP_ADFS_333_LASTACCDRV
		and	#$E0
		jsr	SCSI_send_byteA			; Send drive to SCSI
L826F:
.ifdef SENSE_LEN4				; byte 4, the length: 4, not 0
		cpy	#$01
		bne	:+
		lda	#$04
:
.endif
		jsr	SCSI_send_byteA			; Send &00 to SCSI
		dey
		bpl	L826F				; Send 4 zeros: sends &03 dd &00 &00 &00 &00
.endif
L8275:		jsr	SCSI_WaitforReq			; Wait for SCSI
		HAR	lda, SCSI_DATA			; Get byte from SCSI
		sta	WKSP_ADFS_2D0_ERR_SECTOR,X	; Store in error block
		dex
		bpl	L8275				; Loop to fetch four bytes, err, sec.hi, sec.mid, sec.lo
		lda	WKSP_ADFS_333_LASTACCDRV
.ifdef HD_SCSI_VFS
		cmp	#$FF
		beq	VFS_L823F
.endif
		and	#$E0
		ora	WKSP_ADFS_2D0_ERR_SECTOR+2	; ORA drive number with current drive
		sta	WKSP_ADFS_2D0_ERR_SECTOR+2
.ifdef HD_SCSI_VFS
VFS_L823F:
.endif
		jsr	SCSI_WaitforReq			; Wait for SCSI
		ldx	WKSP_ADFS_2D3_ERR_CODE		; Get returned error number
		HAR	lda, SCSI_DATA			; Get a byte from SCSI
		jsr	SCSI_WaitforReq			; Wait for SCSI
		HAR	ldy, SCSI_DATA			; Get another byte from SCSI
		bne	L82A5				; Second byte is non-zero, jump to return &7F
		and	#$02				; Test bit 1 of first byte
		bne	L82A5				; If set, jump to return &7F
.ifdef TRIM_SHARED
		jmp	SCSI_TxaReturnA			; txa, return the result (adfs.asm)
.else
		txa
		jmp	L81D4				; Return returned SCSI result
.endif

L82A5:		lda	#$FF				; Result=&FF
		jmp	L81D4				; Jump to return result
