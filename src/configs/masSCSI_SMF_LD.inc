.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for the loader ROM for masSCSI_SMF (see src/SWRLoad.asm)
; --------------------------------------------------------------------------
; At reset it unpacks masSCSI_SMF (ADFS 1.50smf) into a spare sideways RAM
; bank, as the masSCSI_SM loader does, and it also holds ADFS's floppy
; driver (FLOPPY_BANK, see FloppyFar.asm).  It must stay in the machine:
; ADFS calls the driver in this ROM's bank.  The ADFS settings below are
; masSCSI_SMF's, which the driver is assembled with.

.define LD_IMAGE "../build/masSCSI_SMF.rom"
.define LD_TITLE "ADFS 1.50smf loader"
FLOPPY_BANK	:=	1		; this ROM holds the floppy driver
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
