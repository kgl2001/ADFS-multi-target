.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for BBC ADFS with SCSI drivers, split over two sideways banks so
; that it doesn't raise PAGE
; --------------------------------------------------------------------------
; ADFS 1.30srid (floppy + SCSI, drives at SCSI IDs 0-3 - see bbcSCSI_ID.inc) for a
; Model B with sideways RAM (not IntegraB-specific).
; Two images, made by one link (see src/OVL.asm):
;   bbcADFS_SRID.rom    (ADFS13SIDR) - the filing system and all its
;                     workspace; sideways RAM bank x, write-enabled
;   bbcADFS_SRID_hi.rom (ADFS13SID) - the less used parts (most *commands,
;                     OSGBPB, *RUN, *CAT/*EX/*INFO, *HELP, OSWORD &70-&73);
;                     bank x+1, RAM or ROM
; Each of those parts is copied into an area at the top of the lower bank's
; code when it is used.

TARGETOS		:=	1		; 1=BBC B (also B+)
FLOPPY		:=	1		; Floppy drivers
FLOPPY_TIMEOUT	:=	1		; a floppy command gives up after 5s ('Not found')
HD_SCSI		:=	1		; SCSI drivers
TRIM_REDUNDANT	:=	1
TRIM_PADDING	:=	1
TRIM_SHARED	:=	1		; share duplicated code (see the TRIM_SHARED blocks)
BOOTSTR_SEG	:=	1		; the boot strings just after the header (one page)
SENSE_LEN4	:=	1		; REQUEST SENSE asks for 4 bytes, not 0 (SCSI-2 drives: none)
SWRAM_SPLIT	:=	1		; see src/OVL.asm
SELF_LOAD	:=	1		; bank x+1 restores an empty bank x at reset
SCSI_IDS	:=	1		; drives 0-3 = SCSI IDs 0-3, LUN 0

.endif
