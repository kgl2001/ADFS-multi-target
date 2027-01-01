.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for BBC ADFS with SCSI drivers, split over two sideways banks so
; that it doesn't raise PAGE, with a drive mapping set by *SCSIMAP
; --------------------------------------------------------------------------
; ADFS 1.30srsm (floppy + SCSI) for a Model B with sideways RAM.  Each hard
; drive 0-3 can be any host adaptor (&FC40, &FC44, &FC48, &FC4C), SCSI ID
; (0-7) and LUN (0-7), set with *SCSIMAP and kept in the ROM's own sideways
; RAM bank.  As built, as standard ADFS: drive n is LUN n of SCSI ID 0 on
; &FC40.  Runs from sideways RAM (see HAR in hardware.inc).
; Two images, made by one link (see src/OVL.asm):
;   bbcADFS_SRSM.rom    (ADFS13SSMR) - the filing system: write-enabled
;                                     sideways RAM, any bank
;   bbcADFS_SRSM_hi.rom (ADFS13SSM)  - overlays, and a packed copy of the
;                                     other image: RAM or ROM, any bank

TARGETOS		:=	1		; 1=BBC B (also B+)
FLOPPY		:=	1		; Floppy drivers
FLOPPY_TIMEOUT	:=	1		; a floppy command gives up after 5s ('Not found')
HD_SCSI		:=	1		; SCSI drivers
TRIM_REDUNDANT	:=	1
TRIM_PADDING	:=	1
TRIM_SHARED	:=	1		; share duplicated code (see the TRIM_SHARED blocks)
SENSE_LEN4	:=	1		; REQUEST SENSE asks for 4 bytes, not 0 (SCSI-2 drives: none)
BOOTSTR_SEG	:=	1		; the boot strings just after the header (one page)
SWRAM_SPLIT	:=	1		; see src/OVL.asm
SELF_LOAD	:=	1		; bank x+1 restores an empty bank x at reset
SCSI_IDS	:=	1		; select by ID, with a timeout
SCSI_MULTI_HA	:=	1		; up to four host adaptors
SCSI_MAP	:=	1		; ...and the *SCSIMAP drive mapping
HA_FREEFIRST	:=	1		; ...waits for bus free before the adaptor check
SCSI_BLK512	:=	1		; ...which can mark drives with 512-byte blocks

.endif
