DA65=da65
BUILDDIR=build


ROMNAMES= 	masIDE \
		masMMC_hog_SD \
		masMMC_hog_SDT \
		masMMC_hog_SD2 \
		masMMC_hog_SD2T \
		masMMC_hog_SD3 \
		masMMC_hog_SD3T \
		masBM_XDFS \
		masSCSI \
		masVFS \
		bbcSCSI \
		bbcSCSI_AH \
		bbcIDE \
		elkIDE \
		elkSCSI \
		bbcSCS2 \
		bbcIDEF \
		bbcIDE_hog \
		bbcIDE_hog_JGH_133r23 \
		bbcIDE_hog_DC \
		elkSCSI_hog \
		elkSCSI_mince \
		elkIDE_hog \
		masVFS_Pi1MHz \
		bbcVFS_Pi1MHz_lo \
		bbcVFS_Pi1MHz_hi \
		bbcSCSI_ID \
		masSCSI_ID \
		masSCSI_HA \
		masSCSI_SM \
		bbcADFS_SR \
		bbcADFS_SRID \
		bbcADFS_SRHA \
		bbcADFS_SRSM \
		masSCSI_SM_LD \
		masSCSI_HA_LD \
		masSCSI_SMF \
		masSCSI_SMF_LD


ROMS=$(addsuffix .rom, $(addprefix $(BUILDDIR)/, $(ROMNAMES)))

TARGETS = $(BUILDDIR)/ $(ROMS) $(BUILDDIR)/adfsroms.ssd

all:: roms ssd compares

# The Model B + IntegraB VFS is two ROMs (bbcVFS_Pi1MHz_lo/_hi, see
# src/configs/bbcVFS_Pi1MHz_lo.inc).  Copies are also made under their release
# names, without an extension, so they can go straight onto a file server.
# Keep VFSIB in step with VERBASE in the bbcVFS_Pi1MHz configs.
VFSIB=VFS202IB
VFSIB_ROMS=$(BUILDDIR)/$(VFSIB)LO $(BUILDDIR)/$(VFSIB)HI

# Release names of the ADFS builds made here (ADFS-multi-target): copies
# without an extension, for a file server or disc, named A + version + the
# build letters.  The plain name is the file to install: the ROM (the split
# builds' upper bank, which installs its RAM image; the single-ROM builds),
# or on the Master the loader ROM.  A name ending in R is the image for
# sideways RAM, to load by hand: the split builds' lower bank (RAM image),
# or the Master image without its loader.  Split builds: one link makes both
# images, the upper one as build/<name>_hi.rom (src/OVL.asm).
ADFS_REL_PAIRS = \
	A130ID:bbcSCSI_ID.rom \
	A130SR:bbcADFS_SR_hi.rom     A130SRR:bbcADFS_SR.rom \
	A130SRID:bbcADFS_SRID_hi.rom A130SRIDR:bbcADFS_SRID.rom \
	A130SRHA:bbcADFS_SRHA_hi.rom A130SRHAR:bbcADFS_SRHA.rom \
	A130SRSM:bbcADFS_SRSM_hi.rom A130SRSMR:bbcADFS_SRSM.rom \
	A150ID:masSCSI_ID.rom \
	A150HA:masSCSI_HA_LD.rom     A150HAR:masSCSI_HA.rom \
	A150SM:masSCSI_SM_LD.rom     A150SMR:masSCSI_SM.rom \
	A150SMF:masSCSI_SMF_LD.rom   A150SMFR:masSCSI_SMF.rom
ADFS_REL = $(foreach p,$(ADFS_REL_PAIRS),$(BUILDDIR)/$(firstword $(subst :, ,$(p))))
rel_src = $(BUILDDIR)/$(word 2,$(subst :, ,$(filter $(notdir $(1)):%,$(ADFS_REL_PAIRS))))

roms: $(ROMS) $(VFSIB_ROMS) $(ADFS_REL)

# the release disc images (DFS for each machine, and ADFS with both), from the
# release-named files: see scripts/mkdiscs.py
discs: roms
	python3 scripts/mkdiscs.py $(BUILDDIR) src/includes/revision.inc

# check the overlay rules of the split ADFS builds (needs python3)
check: roms
	python3 scripts/ovlcheck.py $(BUILDDIR)/bbcADFS_SR.dbg
	python3 scripts/ovlcheck.py $(BUILDDIR)/bbcADFS_SRID.dbg
	python3 scripts/ovlcheck.py $(BUILDDIR)/bbcADFS_SRHA.dbg
	python3 scripts/ovlcheck.py $(BUILDDIR)/bbcADFS_SRSM.dbg

# (a split build's _hi image is made by the link of its lower one; a loader
# is rebuilt after its image, below)
.SECONDEXPANSION:
$(ADFS_REL): $$(subst _hi.rom,.rom,$$(call rel_src,$$@))
	cp $(call rel_src,$@) $@

$(BUILDDIR)/$(VFSIB)LO: $(BUILDDIR)/bbcVFS_Pi1MHz_lo.rom
	cp $< $@
$(BUILDDIR)/$(VFSIB)HI: $(BUILDDIR)/bbcVFS_Pi1MHz_hi.rom
	cp $< $@

.PHONY: FORCE

# a loader ROM (src/SWRLoad.asm) carries its image's header and a packed copy
# of it: always rebuild it, after the image
$(BUILDDIR)/masSCSI_SM_LD.rom: $(BUILDDIR)/masSCSI_SM.rom FORCE
	rm -f $(BUILDDIR)/masSCSI_SM_LD/SWRLoad.o $(BUILDDIR)/masSCSI_SM_LD.rom
	make -C src ROMNAME=masSCSI_SM_LD
$(BUILDDIR)/masSCSI_HA_LD.rom: $(BUILDDIR)/masSCSI_HA.rom FORCE
	rm -f $(BUILDDIR)/masSCSI_HA_LD/SWRLoad.o $(BUILDDIR)/masSCSI_HA_LD.rom
	make -C src ROMNAME=masSCSI_HA_LD
$(BUILDDIR)/masSCSI_SMF_LD.rom: $(BUILDDIR)/masSCSI_SMF.rom FORCE
	rm -f $(BUILDDIR)/masSCSI_SMF_LD/SWRLoad.o $(BUILDDIR)/masSCSI_SMF_LD.rom
	make -C src ROMNAME=masSCSI_SMF_LD

$(BUILDDIR)/%.rom: FORCE
	make -C src ROMNAME=${*}

ssd: roms $(BUILDDIR)/adfsroms.ssd

$(BUILDDIR)/adfsroms.ssd:
	#dfs tool from https://github.com/dominicbeesley/dfs-0.4
	dfs form -80 $@
	dfs title $@ "ADFS_DOB"
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ELKM100" $@ $(BUILDDIR)/elkSCSI_mince.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ELKH100" $@ $(BUILDDIR)/elkSCSI_hog.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS100" $@ $(BUILDDIR)/elkSCSI.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS103" $@ $(BUILDDIR)/elkIDE.rom
#	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS107" $@ elkMMC.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS130" $@ $(BUILDDIR)/bbcSCSI.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFSH30" $@ $(BUILDDIR)/bbcSCSI_AH.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS133" $@ $(BUILDDIR)/bbcIDE.rom
#	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS137" $@ bbcMMC.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS134" $@ $(BUILDDIR)/bbcSCS2.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS150" $@ $(BUILDDIR)/masSCSI.rom
	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS153" $@ $(BUILDDIR)/masIDE.rom

	dfs add -l 0xFFFF8000 -e 0xFFFF8000 -f "ADFS13F" $@ $(BUILDDIR)/bbcIDEF.rom

	dfs read -w "*.*" -i -d ~/hostfs/roms65 $@


HOG15x_ORGS=$(addsuffix .da.s, $(addprefix compares/org/Hoglet15x/, $(notdir $(filter-out %.md, $(wildcard orgroms/Hoglet15x/*)))))
HOG13x_ORGS=$(addsuffix .da.s, $(addprefix compares/org/Hoglet13x/, $(notdir $(basename $(wildcard orgroms/Hoglet13x/*.rom)))))

COMPARES=	compares/org/masIDE.da.s \
	compares/org/masSCSI.da.s \
	compares/org/masVFS.da.s \
	compares/org/bbcIDE.da.s \
	compares/org/bbcSCSI.da.s \
	compares/org/elkIDE.da.s \
	compares/org/elkSCSI.da.s \
	compares/new/masIDE.da.s \
	compares/new/Hoglet15x/SD.da.s \
	compares/new/Hoglet15x/SDT.da.s \
	compares/new/Hoglet15x/SD2.da.s \
	compares/new/Hoglet15x/SD2T.da.s \
	compares/new/Hoglet15x/SD3.da.s \
	compares/new/Hoglet15x/SD3T.da.s \
	compares/new/Hoglet15x/ORIG.da.s \
	compares/new/Hoglet15x/IDE.da.s \
	compares/new/Hoglet15x/XDFS.da.s \
	compares/new/masSCSI.da.s \
	compares/new/masVFS.da.s \
	compares/new/bbcIDE.da.s \
	compares/new/bbcSCSI.da.s \
	compares/new/elkIDE.da.s \
	compares/new/elkSCSI.da.s \
	$(HOG15x_ORGS) \
	$(HOG13x_ORGS) \
	compares/new/Hoglet13x/ADFS130.da.s \
	compares/new/Hoglet13x/ADFS133.da.s \
	compares/new/Hoglet13x/DC133.da.s \
	compares/new/Hoglet13x/JGH133.da.s \
	compares/new/Hoglet13x/ELK100.da.s \
	compares/new/Hoglet13x/ELK103.da.s \
	compares/new/Hoglet13x/ELK130E.da.s


compares: roms comparedirs $(COMPARES)

comparedirs:
	-mkdir -p compares
	-mkdir -p compares/org
	-mkdir -p compares/org/Hoglet15x
	-mkdir -p compares/org/Hoglet13x
	-mkdir -p compares/new
	-mkdir -p compares/new/Hoglet15x
	-mkdir -p compares/new/Hoglet13x

compares/org/Hoglet13x/%.da.s: orgroms/Hoglet13x/%.rom
	$(DA65)  --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/Hoglet15x/%.da.s: orgroms/Hoglet15x/%
	$(DA65)  --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/masIDE.da.s: orgroms/ADFS153
	$(DA65)  --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/masSCSI.da.s: orgroms/ADFS150
	$(DA65)  --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/masVFS.da.s: orgroms/VFS170
	$(DA65)  --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/bbcSCSI.da.s: orgroms/ADFS130
	$(DA65) --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/bbcIDE.da.s: orgroms/ADFS133
	$(DA65) --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/elkSCSI.da.s: orgroms/ADFS100
	$(DA65) --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/org/elkIDE.da.s: orgroms/ADFS103
	$(DA65) --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@

compares/new/mas%.da.s: $(BUILDDIR)/mas%.rom
	$(DA65)  --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/new/bbc%.da.s: $(BUILDDIR)/bbc%.rom
	$(DA65)  --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@
compares/new/elk%.da.s: $(BUILDDIR)/elk%.rom
	$(DA65)  --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@

compares/new/Hoglet15x/%.da.s:$(BUILDDIR)/masMMC_hog_%.rom
	$(DA65) --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@

compares/new/Hoglet15x/%.da.s:$(BUILDDIR)/masBM_%.rom
	$(DA65) --cpu 65c02 --comments 4 --start-addr 0x8000 $< >$@
	sed -i 1,4d $@


#duplicates of our ROMS to compare against Hoglet's
compares/new/Hoglet15x/ORIG.da.s:compares/new/masSCSI.da.s
	cp $< $@
compares/new/Hoglet15x/IDE.da.s:compares/new/masIDE.da.s
	cp $< $@

compares/new/Hoglet13x/ADFS130.da.s:compares/new/bbcSCSI.da.s
	cp $< $@
compares/new/Hoglet13x/ADFS133.da.s:compares/new/bbcIDE_hog.da.s
	cp $< $@
compares/new/Hoglet13x/JGH133.da.s:compares/new/bbcIDE_hog_JGH_133r23.da.s
	cp $< $@
compares/new/Hoglet13x/DC133.da.s:compares/new/bbcIDE_hog_DC.da.s
	cp $< $@
compares/new/Hoglet13x/ELK100.da.s:compares/new/elkSCSI_hog.da.s
	cp $< $@
compares/new/Hoglet13x/ELK103.da.s:compares/new/elkIDE_hog.da.s
	cp $< $@
compares/new/Hoglet13x/ELK130E.da.s:compares/new/elkSCSI_mince.da.s
	cp $< $@


clean: $(addprefix clean-, $(ROMNAMES))
	-rm $(COMPARES)
	-rm $(BUILDDIR)/adfsroms.ssd
	-rm $(VFSIB_ROMS)

clean-%:
	make -C src clean ROMNAME=${*}