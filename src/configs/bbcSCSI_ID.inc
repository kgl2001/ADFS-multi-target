.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for BBC ADFS with SCSI drivers, one device per SCSI ID
; ------------------------------------------------------------------
; As bbcSCSI (ADFS 1.30), but hard drive n is the device at SCSI ID n, LUN 0,
; instead of LUN n of an ACB-4000 type controller at SCSI ID 0.  This is for
; SCSI drives with their own controller (or SCSI2SD/BlueSCSI and the like).
; Selecting an ID with nothing there gives 'Not found' after about 1/4 s.
; Version 1.30id: the "id" suffix marks the SCSI ID build (see VERSION in adfs.asm).

TARGETOS		:=	1		; 1=BBC B (also B+)
FLOPPY		:=	1		; Floppy drivers
HD_SCSI		:=	1		; SCSI drivers
SCSI_IDS	:=	1		; drives 0-3 = SCSI IDs 0-3, LUN 0
TRIM_REDUNDANT	:=	1		; make room for the SCSI ID code
TRIM_PADDING	:=	1

.endif
