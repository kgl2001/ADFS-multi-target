.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for a loader ROM for masSCSI_SM (see src/SWRLoad.asm)
; --------------------------------------------------------------------------
; Put this ROM in a bank numbered above a spare sideways RAM bank: at reset it
; unpacks masSCSI_SM (ADFS 1.50sm) into that bank, so no *SRLOAD is needed.

.define LD_IMAGE "../build/masSCSI_SM.rom"
.define LD_TITLE "ADFS 1.50sm loader"

.endif
