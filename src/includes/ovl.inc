;*******************************************************************************
;* ovl.inc - overlays for an ADFS split over two sideways banks (SWRAM_SPLIT)  *
;* See OVL.asm.  In other builds OVL/OVLEND do nothing.                        *
;*******************************************************************************
.ifndef __OVL_INC__
__OVL_INC__:

; Overlay numbers.  0 means "in the lower bank" (no overlay).
OVL_NONE	= 0
OVL_DISP	= 1		; *command dispatcher, *HELP
OVL_GBPB	= 2		; OSGBPB 1-4
OVL_GBPB58	= 3		; OSGBPB 5-8
OVL_CAT		= 4		; *CAT, *EX, *INFO, *LCAT, *LEX, *DESTROY
OVL_RUN		= 5		; *RUN, *LIB, *BACK
OVL_COMPACT	= 6		; *COMPACT
OVL_COPY	= 7		; *COPY
OVL_RENAME	= 8		; *RENAME
OVL_MISC1	= 9		; *ACCESS, *CDIR, *TITLE, *BYE, *MOUNT, *DISMOUNT
OVL_MISC2	= 10		; *FREE, *MAP, *DELETE, *REMOVE, OSWORD &70-&73
OVL_COUNT	= 10

; Code between OVL "seg" and OVLEND goes in overlay segment seg.
.macro OVL seg
  .ifdef SWRAM_SPLIT
		.pushseg
		.segment seg
  .endif
.endmacro
.macro CMDOVL num			; overlay number in a *command table entry
  .ifdef SWRAM_SPLIT
		.byte	num
  .endif
.endmacro
.macro ERRUP num, text		; error number and text, text in the upper bank
  .local txt
		.byte	num, 0			; (an empty message tells GenerateError...)
		.word	txt			; (...to fetch it from the upper bank)
		.pushseg
		.segment "upper_errs"
txt:		.byte	text, 0
		.popseg
.endmacro
.macro OVLEND
  .ifdef SWRAM_SPLIT
		.popseg
  .endif
.endmacro

.endif
