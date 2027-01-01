.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for BBC ADFS with SCSI drivers, split over two sideways banks so
; that it doesn't raise PAGE, with one hard drive per SCSI host adaptor
; --------------------------------------------------------------------------
; ADFS 1.30srha (floppy + SCSI) for a Model B with sideways RAM: hard drive n
; is the device at SCSI ID 0, LUN 0 on the host adaptor at &FC40+4n (&FC40,
; &FC44, &FC48, &FC4C).  Other IDs and LUNs aren't used.  The adaptor is
; chosen by patching the code's adaptor addresses (HAR in hardware.inc), so
; this build has to run from sideways RAM.
; Two images, made by one link (see src/OVL.asm):
;   bbcADFS_SRHA.rom    (ADFS13SHAR) - the filing system and all its
;                     workspace; sideways RAM bank x, write-enabled
;   bbcADFS_SRHA_hi.rom (ADFS13SHA) - the less used parts (most *commands,
;                     OSGBPB, *RUN, *CAT/*EX/*INFO, *HELP, OSWORD &70-&73);
;                     bank x+1, RAM or ROM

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
SCSI_IDS	:=	1		; select by ID, with a timeout; LUN 0
SCSI_MULTI_HA	:=	1		; ...ID 0 on adaptor n (see SCSI_SelectA)
HA_FREEFIRST	:=	1		; ...waits for bus free before the adaptor check

.endif
