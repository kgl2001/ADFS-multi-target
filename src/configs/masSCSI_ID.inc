.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for Master ADFS with SCSI drivers, one device per SCSI ID
; --------------------------------------------------------------------
; As masSCSI (ADFS 1.50), but hard drive n is the device at SCSI ID n, LUN 0,
; instead of LUN n of an ACB-4000 type controller at SCSI ID 0.
; Version 1.50id (ROM header "150id"): the "id" suffix marks the SCSI ID build (see VERSION in adfs.asm).

TARGETOS		:=	3		; 3=Master
FLOPPY		:=	1		; Floppy drivers
HD_SCSI		:=	1		; SCSI drivers
SCSI_IDS	:=	1		; drives 0-3 = SCSI IDs 0-3, LUN 0
TRIM_REDUNDANT	:=	1		; make room for the SCSI ID code
TRIM_PADDING	:=	1
;
USE65C12		:=	1		; use 65C12 opcodes
		.pc02		; USE65C12

.endif
