.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for Master ADFS with a drive mapping set by *SCSIMAP, no floppy
; --------------------------------------------------------------------------
; ADFS 1.50sm: each hard drive 0-3 can be any host adaptor (&FC40, &FC44,
; &FC48, &FC4C), SCSI ID (0-7) and LUN (0-7), set with *SCSIMAP and kept in
; the ROM's own sideways RAM bank.  As built, as standard ADFS: drive n is
; LUN n of SCSI ID 0 on &FC40.  No floppy drivers, to make room.  Load it
; into sideways RAM (see HAR in hardware.inc).

TARGETOS		:=	3		; 3=Master
HD_SCSI		:=	1		; SCSI drivers
SCSI_IDS	:=	1		; select by ID, with a timeout
SCSI_MULTI_HA	:=	1		; up to four host adaptors
SCSI_MAP	:=	1		; ...and the *SCSIMAP drive mapping
HA_FREEFIRST	:=	1		; ...waits for bus free before the adaptor check
SCSI_BLK512	:=	1		; ...which can mark drives with 512-byte blocks
TRIM_REDUNDANT	:=	1
TRIM_PADDING	:=	1
SENSE_LEN4	:=	1		; REQUEST SENSE asks for 4 bytes, not 0 (SCSI-2 drives: none)
;
USE65C12		:=	1		; use 65C12 opcodes
		.pc02		; USE65C12

.endif
