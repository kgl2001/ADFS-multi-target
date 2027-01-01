.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for Master ADFS with *SCSIMAP and floppies, floppy driver apart
; --------------------------------------------------------------------------
; ADFS 1.50smf: as 1.50sm (masSCSI_SM: each hard drive 0-3 can be any host
; adaptor, SCSI ID and LUN, set with *SCSIMAP), with floppy drives too.  The
; floppy driver is in the loader ROM (masSCSI_SMF_LD), not in this image, and
; is called in that ROM's bank (see FloppyFar.asm).  Load this image with
; that loader, which also tells it where the driver is.

TARGETOS		:=	3		; 3=Master
FLOPPY		:=	1		; Floppy drives...
FLOPPY_FAR	:=	1		; ...with the driver in the loader's bank
FLOPPY_TIMEOUT	:=	1		; a floppy command gives up after 5s ('Drive not ready')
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
