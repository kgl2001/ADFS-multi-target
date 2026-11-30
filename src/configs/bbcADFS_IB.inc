.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for BBC ADFS with SCSI drivers, split over two sideways banks so
; that it doesn't raise PAGE
; --------------------------------------------------------------------------
; ADFS 1.30 (floppy + SCSI) for a Model B with sideways RAM (not IntegraB-specific).
; Two images, made by one link (see src/OVL.asm):
;   bbcADFS_IB.rom    (ADFS130IBL) - the filing system and all its
;                     workspace; sideways RAM bank x, write-enabled
;   bbcADFS_IB_hi.rom (ADFS130IBH) - the less used parts (most *commands,
;                     OSGBPB, *RUN, *CAT/*EX/*INFO, *HELP, OSWORD &70-&73);
;                     bank x+1, RAM or ROM
; Each of those parts is copied into an area at the top of the lower bank's
; code when it is used.

TARGETOS		:=	1		; 1=BBC B (also B+)
FLOPPY		:=	1		; Floppy drivers
HD_SCSI		:=	1		; SCSI drivers
TRIM_REDUNDANT	:=	1
TRIM_PADDING	:=	1
SWRAM_SPLIT	:=	1		; see src/OVL.asm

.endif
