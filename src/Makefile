BUILDDIR=../build
SCRIPTS=../scripts

AS=ca65
ASFLAGS=-g --relax-checks --auto-import
LD=ld65
LDFLAGS=
DA65=da65
DBGSYMS=$(SCRIPTS)/ld65debugsymbols.pl

# this is used when generating symbols
ROMNO=1

INCS=			$(wildcard includes/*.inc)

ADFS=			adfs
IDE_DRIVERS=		IDE_Driver IDE_DriverBGET IDE_DriverBPUT IDE_DriverBGETBPUT IDE_DriverSvc5
IDE_DRIVERS_F=		IDE_Driver_Fast IDE_DriverBGET IDE_DriverBPUT IDE_DriverBGETBPUT IDE_DriverSvc5
SCSI_DRIVERS=		SCSI_Driver SCSI_DriverBGET SCSI_DriverBPUT SCSI_DriverBGETBPUT SCSI_DriverSvc5
SCSI_DRIVERS_VFS=	SCSI_Driver SCSI_DriverBGET                 SCSI_DriverBGETBPUT SCSI_DriverSvc5
SCSI2_DRIVERS=		SCSI2_Driver SCSI2_DriverBGET SCSI2_DriverBPUT SCSI2_DriverBGETBPUT SCSI2_DriverSvc5
MMC_DRIVERS=		MMC_Driver MMC_DriverBGET MMC_DriverBPUT MMC MMC_UserPort MMC_DriverBGETBPUT MMC_DriverSvc5
STARMAP=		starmap
FLOPPY_DRIVERS= 	floppy floppy_nmi_A floppy_nmi_B floppy_nmi_C floppy_nmi_D
FLOPPY_DRIVERS_ELK= 	floppy floppy_elk floppy_nmi_A floppy_nmi_D
TUBE_DRIVERS=		TubeCheckAddrAndClaim TubeStartXfer
VFS_EXTRAS=		VFS_Config VFS_Mouse

.PHONY: all compares comparedirs

all:: ensure-ROMNAME dir-${ROMNAME} $(BUILDDIR)/$(ROMNAME).rom $(BUILDDIR)/$(ROMNAME).noi

ensure-%:
	@ if [ "${${*}}" = "" ]; then \
        	echo "Environment variable $* not set"; \
        	exit 1; \
    	fi

dir-%:
	$(shell mkdir -p $(BUILDDIR))
	$(shell mkdir -p $(addprefix $(BUILDDIR)/, ${*}))


OBJS_masIDE= 			$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_masSCSI=   		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_masVFS=   			$(ADFS) $(SCSI_DRIVERS_VFS) 	$(TUBE_DRIVERS) $(STARMAP) $(VFS_EXTRAS)
OBJS_masVFS_Pi1MHz=   			$(ADFS) $(SCSI_DRIVERS_VFS) 	$(TUBE_DRIVERS) $(STARMAP) $(VFS_EXTRAS)
OBJS_bbcVFS_Pi1MHz_lo=			$(ADFS) $(SCSI_DRIVERS_VFS) 	$(TUBE_DRIVERS) $(STARMAP) VFS_Config VFS_Far
OBJS_bbcVFS_Pi1MHz_hi=			VFS_Upper VFS_Far VFS_Mouse VFS_TubeHost VFS_Gxr
OBJS_masMMC_hog_SD= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masMMC_hog_SDT= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masMMC_hog_SD2= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masMMC_hog_SD2T= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masMMC_hog_SD3= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masMMC_hog_SD3T= 		$(ADFS) $(MMC_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP)
OBJS_masBM_XDFS= 		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcIDE= 			$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcIDE_hog=		$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcIDE_hog_JGH_133r23=	$(ADFS) $(IDE_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcIDE_hog_DC=		$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcIDEF= 			$(ADFS) $(IDE_DRIVERS_F) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcSCSI= 			$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcSCSI_ID= 		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_masSCSI_ID=   		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_masSCSI_HA=   		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP)
OBJS_masSCSI_SM=   		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP)
OBJS_bbcADFS_SR=		OVL $(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcADFS_SRID=		OVL $(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcADFS_SRHA=		OVL $(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcADFS_SRSM=		OVL $(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_masSCSI_SM_LD=		SWRLoad
OBJS_masSCSI_HA_LD=		SWRLoad
OBJS_masSCSI_SMF=   		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) FloppyFar
OBJS_masSCSI_SMF_LD=		SWRLoad FloppyFar $(FLOPPY_DRIVERS)
OBJS_bbcSCSI_AH=		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_bbcSCS2= 			$(ADFS) $(SCSI2_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_elkIDE=			$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS)
OBJS_elkSCSI= 			$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS_ELK)
OBJS_elkSCSI_hog=		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS_ELK)
OBJS_elkSCSI_mince=		$(ADFS) $(SCSI_DRIVERS) 	$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS_ELK)
OBJS_elkIDE_hog=		$(ADFS) $(IDE_DRIVERS) 		$(TUBE_DRIVERS) $(STARMAP) $(FLOPPY_DRIVERS_ELK)

LINK_masIDE=		default
LINK_masSCSI=		default
LINK_bbcIDE=		default
LINK_bbcIDE_hog=	default
LINK_bbcIDE_hog_JGH_133r23=default
LINK_bbcIDE_hog_DC=	default
LINK_bbcIDEF=		default
LINK_bbcSCSI=		default
LINK_bbcSCSI_ID=	default
LINK_masSCSI_ID=	default
LINK_masSCSI_HA=	masSCSI_HA
LINK_masSCSI_SM=	masSCSI_SM
LINK_bbcADFS_SR=	bbcADFS_SR
LINK_bbcADFS_SRID=	bbcADFS_SRID
LINK_bbcADFS_SRHA=	bbcADFS_SRHA
LINK_bbcADFS_SRSM=	bbcADFS_SRSM
LINK_masSCSI_SM_LD=	swrload
LINK_masSCSI_HA_LD=	swrload
LINK_masSCSI_SMF=	masSCSI_SMF
LINK_masSCSI_SMF_LD=	swrload_flp
# loader ROMs: the image each one packs (after linking) and carries
LDIMG_masSCSI_SM_LD=	masSCSI_SM
LDIMG_masSCSI_HA_LD=	masSCSI_HA
LDIMG_masSCSI_SMF_LD=	masSCSI_SMF
# ...and where the packed image must end, if not at the end of the ROM
LDEND_masSCSI_SMF_LD=	FarSwitch
LINK_bbcSCSI_AH=	default
LINK_bbcSCS2=		default
LINK_elkIDE=		default
LINK_elkSCSI=		elkSCSI
LINK_elkSCSI_hog=	elkSCSI_hog
LINK_elkSCSI_mince=	elkSCSI_hog
LINK_elkIDE_hog=	elkSCSI_hog
LINK_masMMC_hog_SD=	masMMC_hog
LINK_masMMC_hog_SDT=	masMMC_hog
LINK_masMMC_hog_SD2=	masMMC_hog
LINK_masMMC_hog_SD2T=	masMMC_hog
LINK_masMMC_hog_SD3=	masMMC_hog
LINK_masMMC_hog_SD3T=	masMMC_hog
LINK_masBM_XDFS=	default
LINK_masVFS=		masVFS
LINK_masVFS_Pi1MHz=	masVFS_Pi1MHz
LINK_bbcVFS_Pi1MHz_lo=	bbcVFS_Pi1MHz_lo
LINK_bbcVFS_Pi1MHz_hi=	bbcVFS_Pi1MHz_hi

.PRECIOUS: $(addsuffix /config.inc, $(addprefix $(BUILDDIR)/, $(ROMNAMES)))

$(BUILDDIR)/%/config.inc: configs/%.inc
	cp $< $@

$(BUILDDIR)/$(ROMNAME)/%.o $(BUILDDIR)/$(ROMNAME)/%.lst: %.asm $(BUILDDIR)/$(ROMNAME)/config.inc $(INCS)
	$(AS) $(ASFLAGS) $(ASFLAGS2) -I $(BUILDDIR)/$(ROMNAME) -I includes $< -o $@ -v -l $(basename $@).lst

$(BUILDDIR)/%.rom $(BUILDDIR)/%.dbg: \
		$(addprefix $(BUILDDIR)/${ROMNAME}/, $(addsuffix .o, ${OBJS_${ROMNAME}})) \
		$(addprefix linkscripts/, $(addsuffix .lnk.cfg, ${LINK_${ROMNAME}}))
	$(LD) $(LDFLAGS) --dbgfile $(basename $@).dbg -C $(filter %.lnk.cfg, $^) -o $@ -m $(basename $@).map $(filter %.o, $^)
	@if grep -q '^SELF_LOAD' $(BUILDDIR)/$(ROMNAME)/config.inc; then \
		python3 $(SCRIPTS)/lzpack.py copy $@ $(BUILDDIR)/$(ROMNAME)_hi.rom $(basename $@).dbg OVL_Reset SL_Sig 16 && \
		python3 $(SCRIPTS)/lzpack.py embed $@ $(BUILDDIR)/$(ROMNAME)_hi.rom $(basename $@).dbg SL_Blob || { rm -f $@; exit 1; }; fi
	@if [ -n "$(LDIMG_$(ROMNAME))" ]; then \
		python3 $(SCRIPTS)/lzpack.py embed $(BUILDDIR)/$(LDIMG_$(ROMNAME)).rom $@ $(basename $@).dbg SL_Blob $(LDEND_$(ROMNAME)) || { rm -f $@; exit 1; }; fi
	$(SCRIPTS)/ca65lstupdate.pl $(basename $@).dbg $(BUILDDIR)/$(ROMNAME)

$(BUILDDIR)/%.noi: $(BUILDDIR)/%.dbg
	$(DBGSYMS) --romno "$(ROMNO)" $< $@

clean::
	-rm $(BUILDDIR)/*.rom
	-rm $(BUILDDIR)/*.map
	-rm $(BUILDDIR)/*.dbg
	-rm $(BUILDDIR)/*.noi
	-rm $(BUILDDIR)/config.inc
	-rm $(BUILDDIR)/$(ROMNAME)/*.lst
	-rm $(BUILDDIR)/$(ROMNAME)/*.lst.rel
	-rm $(BUILDDIR)/$(ROMNAME)/*.o
