		.include "config.inc"
		.include "os.inc"
		.include "workspace.inc"
		.include "hardware.inc"

		.export HD_CommandBGETBPUTsector

		.segment "hd_driver_bget_bput"

;;
;; Set up a hard drive command for for BGET/BPUT
;; ---------------------------------------------
HD_CommandBGETBPUTsector:
		pha
		jsr	WaitEnsuring			; Wait for ensuring to complete
.ifdef SCSI_IDS
		lda	WKSP_ADFS_203,X			; Drive+sector b16-b20
		jsr	SCSI_SelectA			; Select the drive's SCSI ID
.if .def(SCSI_MAP) && (.def(SWRAM_SPLIT) || .def(FLOPPY_FAR))
		bcs	:+				; (LAB5B is out of range here)
		jmp	GenerateError			; No device there: A=&25, 'Not found'
:
.else
		bcc	LAB5BJmpGenerateError		; No device there: A=&25, 'Not found'
.endif
.else
		jsr	SCSI_StartCommand2		; Set SCSI to command mode
.endif
		pla
		jsr	SCSI_SendCMDByte		; Send command
		lda	WKSP_ADFS_203,X
		sta	WKSP_ADFS_333_LASTACCDRV
.ifdef SCSI_IDS
		and	#$1F				; LUN 0 (the drive is the SCSI ID)
.ifdef SCSI_MAP
		ora	HA_LUN				; ...or the drive's mapped LUN
.endif
.endif
		jsr	SCSI_SendCMDByte		; Send sector address
		lda	WKSP_ADFS_202,X
		jsr	SCSI_SendCMDByte
		lda	WKSP_ADFS_201,X
		jsr	SCSI_SendCMDByte
		lda	#$01				; Send '1 sector'
		jsr	SCSI_SendCMDByte
		lda	#$00
		jmp	SCSI_SendCMDByte
