.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for Master ADFS, one hard drive per SCSI host adaptor, no floppy
; --------------------------------------------------------------------------
; ADFS 1.50ha: hard drive n is the device at SCSI ID 0, LUN 0 on the host
; adaptor at &FC40+4n (&FC40, &FC44, &FC48, &FC4C).  Other IDs and LUNs aren't
; used.  No floppy drivers, to make room.  The adaptor is chosen by patching
; the code's adaptor addresses (HAR in hardware.inc), so load it into sideways
; RAM; from ROM only the drive on &FC40 can be used.

TARGETOS		:=	3		; 3=Master
HD_SCSI		:=	1		; SCSI drivers
SCSI_IDS	:=	1		; select by ID, with a timeout; LUN 0
SCSI_MULTI_HA	:=	1		; ...ID 0 on adaptor n (see SCSI_SelectA)
HA_FREEFIRST	:=	1		; ...waits for bus free before the adaptor check
TRIM_REDUNDANT	:=	1
TRIM_PADDING	:=	1
SENSE_LEN4	:=	1		; REQUEST SENSE asks for 4 bytes, not 0 (SCSI-2 drives: none)
;
USE65C12		:=	1		; use 65C12 opcodes
		.pc02		; USE65C12

.endif
