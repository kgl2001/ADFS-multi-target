.ifndef __CONFIG_INC__
__CONFIG_INC__:

; Build file for a loader ROM for masSCSI_HA (see src/SWRLoad.asm)
; --------------------------------------------------------------------------
; Put this ROM in a bank numbered above a spare sideways RAM bank: at reset it
; unpacks masSCSI_HA (ADFS 1.50ha) into that bank, so no *SRLOAD is needed.

.define LD_IMAGE "../build/masSCSI_HA.rom"
.define LD_TITLE "ADFS 1.50ha loader"

.endif
