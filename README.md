# ADFS-multi-target
 Acorn ADFS built for BBC/ELK/MAS SCSI/SCSI2/IDE/MMC

 This is an attempt to make a single-source ADFS. It is by no means finished and any suggestions / pull requests
 will be welcome.

 The existing versions of ADFS listed below should be produced byte-perfectly and the Makefile has a target for producing comparison disassemblies to compare against original roms (included in the orgroms folder):


## ROMS from MDFS.net

The following ROMS were taken from MDFS.net on the dates noted. The 157 (MMC) ROM on MDFS.net seems to have 
further optimisations that are not covered as there appear to be bugs present. The current 157 is taken from
Hoglet's repo.

The original binaries for these ROMs are in /src/orgroms

| Machine       | ROM #         | HD    | Builds| Cmp   | Notes
|---------------|---------------|-------|-------|-------|---------
| Electron      | 100[^1]       | SCSI  | Y     | Y     |
|               | 103[^1]       | IDE   | Y     | Y     |
| BBC B/+       | 130[^1]       | SCSI  | Y     | Y     |
|               | 133[^2]       | IDE   | Y     | Y     |
| Master        | 150[^1]       | SCSI  | Y     | Y     |
|               | 153[^1]       | IDE   | Y     | Y     |
| Master 3.50   | 203[^1]       | SCSI  | N     |       | Rom not tested

[^1]: The roms above were downloaded from mdfs.net on 17 Feb 2021
[^2]: The roms above were downloaded from mdfs.net on 8  Mar 2024

## ROMS from Hoglet's 157 repo

These roms were taken from Hoglet's "[ADFS](https://github.com/hoglet67/ADFS)" repo on [82c7b3b](https://github.com/hoglet67/ADFS/commit/82c7b3bebc43ed34d7e7975214bbf2ab0b6adb73). 

These ROM represent the original Master 150 ADFS ROM and a set of ROMs containing modifications for different
IDE, MMC, Internal VFS port devices 

|File   | Port                                          |Turbo  |Floppy |Address|Builds | Cmp
|-------|-----------------------------------------------|-------|-------|-------|-------|--------
|SD     | User port                                     |  N    |  N    | FE60  |   Y   |  Y
|SDT    | User port                                     |  Y    |  N    | FE60  |   Y   |  Y
|SD2    | Internal[^3] user port                        |  N    |  N    | FE80  |   Y   |  Y
|SD2T   | Internal[^3] user port                        |  Y    |  N    | FE80  |   Y   |  Y
|SD3    | Econet user port                              |  N    |  N    | FEA0  |   Y   |  Y
|SD3T   | Econet user port                              |  Y    |  N    | FEA0  |   Y   |  Y
|ORIG   | Original ADFS 150 SCSI + Floppy               |  -    |  Y    | FC40  |   Y   |  Y
|MM     | Memory mapped SPI port for BeebFPGA           |  -    |  ?    | FEDC  |   N   |  
|IDE    | IDE Patched ADFS e.g. for DataCentre / JGH?   |  -    |  Y    | FC40  |   Y   |  N[^5]
|IDE2   | IDE Test version[^4]                          |  -    |  Y    | FC40  |   N   |  
|IDFS   | Internal[^3] VFS SCSI                         |  0    |  N    | FE8x  |   N   |  
|XDFS   | Second external at VFS address                |  -    |  N    | FC44  |   Y   |  Y

[^3]: Master internal port for VFS boards
[^4]: Code shifted along by one byte, to try to validate referenced are still correct
[^5]: The code in Hoglet's repo appears to be behind MDFS.net - testing and rationalisation required

# New builds

## SCSI2 
This is a build for an experimental SCSI board using a Zilog Z53C series controller. 

## IDE Fast

This is an experimental build to create a faster IDE FS - especially for use with the PiTubeDirect

- sector transfers are not repeated (this was added to overcome difficulties in earlier patching)
- the status byte is not checked before each byte transferred (this is unnecessary)
- tube transfer use the tube FIFO full flags rather than the 24us delay (this may cause problems on real ULAs)

In initial testing this provides a x10 speed increase. 

This is a pre-alpha experiment and should NOT be used on any drives containing precious data! 

So far this has only been tested on a DataCentre IDE adaptor with a Compact Flash card. 

## BBC/Auto-hazel

This is an experimental build for the Blitter board using the "Auto-Hazel" feature. Currently
only the SCSI driver is built

## VFS 2.02ib - Pi1MHz VFS for a Model B with an IntegraB

The Pi1MHz VFS (masVFS_Pi1MHz) built for a BBC Model B with an IntegraB board, so that
BBC Domesday can run on it. Plain 6502 code, split over two 16K sideways RAM banks:
VFS202IBLO (the filing system, bbcVFS_Pi1MHz_lo) in any bank x and VFS202IBHI (video
commands, mouse and trackerball, bbcVFS_Pi1MHz_hi) in bank x+1. Each half keeps its
workspace in its own bank, so VFS does not raise PAGE. Both banks must be write-enabled
RAM, and Domesday needs banks 4-7 for itself.

It includes the Tube host code, for machines with no DNFS/DFS to provide it. Domesday also
needs a Graphics Extension ROM (patched to work in IntegraB shadow modes) and IBOS in
OSMODE 1.

See src/configs/bbcVFS_Pi1MHz_lo.inc for why this is built from the Master code, and how
that is adapted for the Model B.

*HELP shows a revision after the version, e.g. "Videodisc FS 2.02ib r3":
- r1: first release.
- r2: the lower half holds &B0 in its workspace byte ?(&DF0+ROM) - its private page, in
  its own bank (&80-&BF: workspace in sideways ROM space, so PAGE isn't raised) - instead
  of &F0, which means workspace in Hazel, which a Model B doesn't have. The upper half
  already held &BC.
- r3: the upper half starts its mouse/video state afresh at every reset. That state is
  swapped between page 9 and the upper bank's private workspace many times a second (the
  100Hz poll), and a BREAK in the middle of a swap could leave the saved copy holding
  rubbish, which nothing put right until VFS was reloaded. Only the upper half's code
  changes; the lower half just shows r3.

## Version numbers of the new builds

The two digits after the point can't express these variants without clashing with
other people's builds. In the scheme described in src/adfs.asm (after JGH), the last
digit's top three bits are the driver type, as a number: 000 SCSI, 001 IDE, 010
Dossytronics SCSI2, 011 MMC, 100 drivers in a parallel ROM (Dave Hitchens' builds); 101-111
would make the digit 10-15, so can't be used. So these builds keep the base version (1.30,
or 1.50 on the Master) and are marked by letters after it, in the version text only. The
binary version at &8008 stays the BCD of the last two digits (&30, &50). The text form is
X.YZ(comments)(space)(rN).

This README (and the source comments) call each build by its version as *HELP shows it:
1.30srsm, 1.50sm and so on. The version string in the ROM header keeps each original's
form, "1.30" in Acorn's Model B ADFS and "150" in the Master's, so there it reads
"1.30srsm" and "150sm". Release files have no dot (it separates directories in Acorn
filing systems): A130SRSM, A150SM (see "Release files" below).

Whether ADFS raises PAGE is shown by its workspace byte ?(&DF0+ROM): &00-&3F workspace in
main memory, &40-&7F disabled, &80-&BF hidden in sideways ROM space, &C0-&FF Hazel. The
split builds hold &BF there: their private page, &BF00 in their own bank.

| Letters | Meaning
|---------|------------------------------------------------------------------------------
| sr      | split over two sideways banks, workspace in sideways RAM; doesn't raise PAGE
| id      | hard drives at SCSI IDs 0-3, LUN 0, rather than LUNs 0-3 of SCSI ID 0
| ha      | one hard drive per SCSI host adaptor (&FC40, &FC44, &FC48, &FC4C), at ID 0, LUN 0
| sm      | each hard drive mapped to any adaptor, SCSI ID and LUN with *SCSIMAP

*HELP adds a revision, as in JGH's "1.33r23": the number and letters say what the ROM is,
and the revision which release of it, e.g. "Advanced DFS 1.30srid r5". All these builds
share one revision number (REVISION_NUM in src/includes/revision.inc), and each release is tagged in
git.

- r1: first release.
- r2: split builds hold &BF in ?(&DF0+ROM), not &3F (which claimed workspace at &3F00 in
  main memory); this also fixes *COMPACT <SP> <LP> giving 'Bad compact' for start pages
  below &40. The single-ROM builds only change their revision text.
- r3: split builds: the ROM installs its RAM image at reset if it isn't present, and
  the two can be in any banks (see "Self-loading" below). r2 and r3 don't mix:
  an r2 RAM image rejects an r3 ROM ("No ADFS overlays"), and an r3 ROM won't install
  its RAM image while an r2 one is present. Use a matching ROM and RAM image.
  The single-ROM builds only change their revision text; the Master ones (1.50ha, 1.50sm)
  also get loader ROMs (see "Self-loading" below).
- r4: *SCSIMAP builds (1.30srsm, 1.50sm): drives with 512-byte blocks (`*SCSIMAP ... 512`).
  Multi-adaptor builds (1.30srha, 1.50ha, 1.30srsm, 1.50sm): the adaptor check waits for the bus
  to be free, so a drive that's slow to release the bus no longer causes 'Not found' or
  'No directory'; and it can't select a drive after a selection timed out, so the other
  drives keep working without BREAK. Split builds: the ROM's title is "ADFS overlay
  r4" (a byte shorter), so an r3 RAM image rejects an r4 ROM ("No ADFS overlays")
  rather than running with the wrong overlays. To upgrade, clear the RAM image's bank
  (or reload it) and press BREAK. The other builds only change their revision text.
- r5: *SCSIMAP builds: a drive that's still spinning up after power-on, or stopped by
  *BYE, no longer gives Disc error 70 at :0/000200. Most drives since the ACB-4000, in
  SCSI-1 or SCSI-2 mode, report errors in the extended form (error code &70); ADFS
  didn't recognise the 'not ready' in it and used up its retries at once. Now it sends
  the drive START UNIT and retries for about 20s (see "ADFS 1.30srsm / 1.50sm" below)
  (#13). SCSI-2 drives:
  REQUEST SENSE asks for 4 bytes, not 0, so such a drive (a Seagate ST39173, say) no
  longer hangs ADFS at BREAK; the *SCSIMAP builds wait for it, the others give Disc
  error 70 (see "SCSI-2 drives" below). In every build but 1.30id and 1.50id, which
  have no room. *BYE sends the park command again if the drive reports an error, so a
  drive not used since BREAK stops first time (#11). No floppy
  drive: 1.50smf and the Model B split builds give 'Not found' after a few seconds
  instead of hanging (see "No floppy drive" below). New: 1.50smf, *SCSIMAP on the
  Master with floppies. Split builds: the ROM's title is "ADFS overlay (r5)", two bytes
  longer, so every r4 RAM image rejects an r5 ROM ("No ADFS overlays"), and the 1.30srsm
  RAM image now also checks the revision in the title, so later revisions needn't move
  anything. To upgrade, clear the RAM image's bank (or reload it) and press BREAK; on the
  Master, clear the bank holding an r4 1.50sm or 1.50ha image, as the loader keeps any
  copy it finds. Release files have new names (see "Release files" below). 1.30id and
  1.50id only change their revision text.

| Build        | ROM header version | *HELP       | &8008 | Release files (see below)
|--------------|--------------------|-------------|-------|--------------------------
| bbcSCSI_ID   | 1.30id             | 1.30id r5   | &30   | A130ID
| masSCSI_ID   | 150id              | 1.50id r5   | &50   | A150ID
| bbcADFS_SR   | 1.30sr             | 1.30sr r5   | &30   | A130SR, A130SRR
| bbcADFS_SRID | 1.30srid           | 1.30srid r5 | &30   | A130SRID, A130SRIDR
| bbcADFS_SRHA | 1.30srha           | 1.30srha r5 | &30   | A130SRHA, A130SRHAR
| masSCSI_HA   | 150ha              | 1.50ha r5   | &50   | A150HA, A150HAR
| bbcADFS_SRSM | 1.30srsm           | 1.30srsm r5 | &30   | A130SRSM, A130SRSMR
| masSCSI_SM   | 150sm              | 1.50sm r5   | &50   | A150SM, A150SMR
| masSCSI_SMF  | 150smf             | 1.50smf r5  | &50   | A150SMF, A150SMFR

These four builds also set up the extended vectors differently. The original code
writes the ROM number into every byte of its table that is &FF, so a filing system
routine whose address had an &FF byte (e.g. &A5FF) got a wrong vector; that happened to
OSGBPB while these builds were being made. The table now holds just the addresses.

## Release files

Each release has the ROMs as files with no extension, named A (ADFS), the version
without its dot and the build letters, ready for a file server, a ROM programmer or an
emulator. The plain name is the one to install; a name ending in R is the image for
sideways RAM, for loading by hand:

| Build    | Install this                      | Sideways RAM image, by hand
|----------|-----------------------------------|----------------------------------
| 1.30id   | A130ID (ROM)                      | -
| 1.30sr   | A130SR (ROM: installs A130SRR)    | A130SRR (the RAM image)
| 1.30srid | A130SRID (ROM)                    | A130SRIDR
| 1.30srha | A130SRHA (ROM)                    | A130SRHAR
| 1.30srsm | A130SRSM (ROM)                    | A130SRSMR
| 1.50id   | A150ID (ROM)                      | -
| 1.50ha   | A150HA (loader: installs A150HAR) | A150HAR (the image)
| 1.50sm   | A150SM (loader)                   | A150SMR
| 1.50smf  | A150SMF (loader, which stays in use for the floppies) | A150SMFR

A Model B split build's ROM stays in use (it holds the overlays), and so does 1.50smf's
loader (it holds the floppy driver); the 1.50ha and 1.50sm loaders are only needed at
reset. Up to r4 the files were named ADFS130SR, ADFS13SID, ADFS13SHA, ADFS13SSM (each
with an R form), bbcSCSI_ID, masSCSI_ID, masSCSI_HA, masSCSI_SM, masHA_LDR and masSM_LDR.

The release also has disc images with the same files: a DFS disc for each machine
(`adfs-r5-modelb.ssd`, `adfs-r5-master.ssd`), where DFS's seven-character names leave
out the A and the version (SRSM, SRSMR, SMF...), and an ADFS disc with everything
(`adfs-r5.adf`, ADFS M: 320K, 80 tracks single sided; in directories B and M). Each has a short 40-column README (`*TYPE README`;
the Model B's ADFS has no *TYPE, so read it there from the DFS disc). `make discs`
builds them (scripts/mkdiscs.py).

## Check a new SCSI drive's sector size before ADFS uses it

ADFS expects 256-byte sectors. Its SCSI read loop has no byte count: it stores whatever
the drive sends until the drive stops. A drive with bigger sectors sends more than ADFS
asked for, and the extra is written past the end of the buffer. The free space map is
read first, and its buffer is followed by ADFS's own workspace (the current drive, the
current directory and library, and more). So reading such a drive overwrites that
workspace: with zeros from a blank drive, or with the drive's data. Later operations
can then go to the wrong place, including another drive. This applies to every build,
and to any access that reads the drive: *MOUNT, *CAT :n, or the reading of drive 0 at
BREAK. (See issue #12.)

Most SCSI hard drives come formatted with 512-byte sectors. So before giving a new
drive a drive number, check its sector size with HDSCAN or SCSIDIAG (BeebSCSI host
adaptor utilities), then either:

- low-level format it to 256-byte sectors with HDFORM (any build), or
- in the *SCSIMAP builds (r4 and later), map it with `512` at the end of its *SCSIMAP
  line, and prepare it with HDFORM, keeping 512-byte sectors.

A drive formatted that way must always be used with the same setting: a 512-byte drive
mapped without `512`, or moved to a build without *SCSIMAP, overflows the same way.
Drives with larger sectors (1024 or 2048 bytes, such as CD-ROMs) can't be used by ADFS
at all. If a drive was mounted by mistake, press CTRL-BREAK before writing anything.

A drive with 256-byte sectors that hasn't been prepared for ADFS is safe: ADFS reports
'Broken directory', and *FREE (which always shows the current drive) shows nonsense,
until HDFORM is run on it.

## SCSI drives at SCSI IDs - ADFS 1.30id (BBC) and 1.50id (Master)

bbcSCSI_ID and masSCSI_ID are ADFS 1.30 and 1.50 with hard drive n at SCSI ID n, LUN 0,
instead of LUN n of an ACB-4000 type controller at SCSI ID 0. This is for SCSI drives that
have their own controller, and for SCSI2SD, BlueSCSI and the like. It's the SCSI_IDS
option in the SCSI driver. With the floppy drivers, hard drives are 0-3, at SCSI IDs 0-3.

- Selecting an ID with nothing there times out after about 120ms, and the access fails
  with 'Not found' (error &25, as the ACB-4000 gives for a missing LUN). It's tried twice,
  not 16 times like other errors, so a missing drive costs under half a second (43cs
  measured for *MOUNT). *BYE parks drives 3 to 0 once each.
- The LUN bits are cleared in every command (CDB byte 1), and Request Sense is sent to the
  failing drive's ID.
- To make room, these builds also leave out some padding, an unreachable floppy routine and
  the hidden "and Hugo." text (TRIM_PADDING), and TRIM_REDUNDANT's redundant code. That
  includes the check for the cursor right key at BREAK in bbcSCSI_ID: A+BREAK and F+BREAK
  still work. On the Master the SCSI selection code is at the end of the ROM, to keep the
  *HELP strings within one page.

## ADFS 1.30sr / 1.30srid - ADFS that doesn't raise PAGE, for a Model B with sideways RAM

bbcADFS_SR is ADFS 1.30 (floppy and SCSI) split over two sideways banks so that it keeps
all its workspace in sideways RAM, and PAGE stays at &E00. Other filing systems still
raise PAGE as usual. bbcADFS_SRID is the same with SCSI_IDS. One link makes both images
of each:

| Part  | File                          | Release name  | Contents
|-------|-------------------------------|---------------|-----------------------------------
| lower | bbcADFS_SR.rom                | A130SRR       | the filing system and its workspace
| upper | bbcADFS_SR_hi.rom             | A130SR        | overlays, and a packed copy of the RAM image
| lower | bbcADFS_SRID.rom              | A130SRIDR     | as above, SCSI IDs
| upper | bbcADFS_SRID_hi.rom           | A130SRID      |
| lower | bbcADFS_SRHA.rom              | A130SRHAR     | as above, one drive per host adaptor
| upper | bbcADFS_SRHA_hi.rom           | A130SRHA      |
| lower | bbcADFS_SRSM.rom              | A130SRSMR     | as above, drive mapping (*SCSIMAP)
| upper | bbcADFS_SRSM_hi.rom           | A130SRSM      |

Each build is a ROM and a RAM image. The ROM (overlays, and a packed copy of the RAM image)
has the plain release name: from r3 it's the only file most people need. The RAM image (the
filing system itself, which runs from sideways RAM) ends in R. In the source they're the
lower bank (bbcADFS_*.rom, the RAM image) and the upper bank (bbcADFS_*_hi.rom, the ROM).
(Below, "bank x" is the RAM image's bank, and "bank x+1" the ROM's; since r3 they can be
any two banks, though the bank directly above is still the usual place.)

- The RAM image's bank must be write-enabled sideways RAM; if it isn't, ADFS switches
  itself off. The ROM can be in a ROM socket or sideways RAM. The RAM image needn't be
  loaded at all: the ROM installs it at reset (see "Self-loading" below), so the ROM is
  all most people need; the RAM image is there for reloading by hand (an upgrade, or a
  clean copy with the default *SCSIMAP settings).
  Nothing in it is IntegraB-specific.
- Battery-backed sideways RAM (IntegraB, IFEL boards) keeps ADFS, and *SCSIMAP settings,
  over power-off. A 32K FRAM (e.g. FM18W08, which has the 62256 static RAM pinout) does the
  same without a battery, and holds both banks x and x+1: fit it as a 32K RAM, with the
  same socket mods (R/W and the upper address lines). FRAM is fast enough for a sideways
  slot, but reads wear it as well as writes, so use a current part rated for around 10^14
  cycles rather than an old low-endurance one.
- Unlike the split VFS, the two don't call each other: almost all ADFS code uses the
  workspace, which the upper bank can't see. Instead, the filing system calls (OSFILE,
  OSFIND, OSARGS, OSBGET/OSBPUT), the disc drivers and the service calls stay in bank x,
  and the rest (the *command dispatcher and most commands, OSGBPB, *RUN, *CAT/*EX/*INFO,
  *HELP, *OPT, OSWORD &70-&73, and most error messages) is kept in bank x+1. Each of those
  parts is copied into a 768-byte area at the top of bank x's code when it's used. See
  src/OVL.asm.
- A *command takes about 45ms longer, for loading the dispatcher and then the command.
  Loading and saving, and reading and writing open files, run at the same speed as 1.30.
- Without bank x+1, files can still be loaded, saved and read (BREAK still mounts the
  boot drive, and other drives can be named in file names, e.g. ":1.FILE"). But the
  current drive and directory can't be changed, because *MOUNT, *DIR and the other
  *commands all go through the command dispatcher, which is an overlay: they, and
  OSGBPB, give "No ADFS overlays". *HELP ADFS shows nothing, and other errors keep
  their numbers but have no message. ADFS looks for its ROM at every BREAK (in the bank
  the ROM gave it at service call 1), and treats
  it as missing if its entry in the MOS ROM type table is 0, so *UNPLUG on it (IBOS, or
  any utility that clears the entry) takes effect from the next BREAK, as for any ROM.
- Floppy transfers to the workspace are by NMI. In case an interrupt routine in another
  ROM has its bank paged in when the NMI comes, the NMI routine pages bank x in for each
  byte (13 cycles more, about 30 cycles from DRQ to the data access, out of 64).

scripts/ovlcheck.py checks the overlay rules from ld65's debug file; `make check` runs it.

## ADFS 1.30srha - one hard drive per SCSI host adaptor (Model B, sideways RAM)

bbcADFS_SRHA is 1.30sr for up to four SCSI host adaptors, each at its own address: hard
drive n is the device at SCSI ID 0, LUN 0 on the adaptor at &FC40+4n:

| Drive | Adaptor
|-------|---------
| 0     | &FC40-&FC43
| 1     | &FC44-&FC47
| 2     | &FC48-&FC4B
| 3     | &FC4C-&FC4F

Other IDs and LUNs on each adaptor aren't used. Floppies are drives 4-7 as usual. This is
for mixing, say, a real SCSI disc on one adaptor with a Pi1MHz BeebSCSI on another (its
address is set with `Harddisc_addr` in the Pi1MHz configuration; BeebSCSI0 is the image
it gives at ID 0).

- Every instruction that addresses the adaptor is written `HAR op, reg` (in
  includes/hardware.inc). In this build the macro also lists the address of each one's
  operand (segment HA_SITES), and SCSI_UseHA rewrites their low bytes when a command
  goes to a different adaptor from the last one. So the build has to run from sideways
  RAM, as the split builds do anyway; the transfer loops are unchanged.
- Before each selection ADFS checks that the adaptor is there (the data register test it
  uses at BREAK). A drive with no adaptor gives 'Not found' straight away; one whose
  adaptor is there but with nothing at ID 0 gets the usual selection timeout. Since r4
  it first waits (up to about 6ms) for the bus to be free: a drive that's slow to let go
  of the bus after a command was still driving the data lines, so the test failed and
  the next command (often the part-sector read at the end of a file load) gave 'Not
  found', 'No directory' or a confused directory. This applies to all four multi-adaptor
  builds (1.30srha, 1.50ha, 1.30srsm, 1.50sm).
- A selection that no drive answers leaves the adaptor's SEL line set (only the target's
  BSY, or reset, clears it). Since r4 the adaptor check writes &80 and &00 rather than
  &5A and &A5, so it can't select a drive while SEL is left set (&80 selects only ID 7,
  normally the host's own), and the next real selection clears it: after 'Not found'
  for an empty ID, the other drives on that adaptor carry on working without BREAK.
  (Drives at ID 7 aren't supported on these builds.)
- At BREAK ADFS looks for any of the four adaptors. As with 1.30srid, if there's nothing
  at drive 0, use CTRL-F-BREAK (or *MOUNT another drive).
- To make room in bank x, a few small routines used only by overlays have a copy in each
  overlay that uses them, the *HELP banner moved into its overlay, and two more error
  messages moved to bank x+1.

masSCSI_HA (1.50ha) is the same for the Master, as a single 16K ROM. Master ADFS already
keeps its workspace in its own RAM, so it doesn't need splitting, but to make room it
has no floppy drivers: drives 4-7 give 'Not found'. Load it into sideways RAM (banks
4-7); run from ROM it can't change its adaptor addresses, so only drive 0 (&FC40) works.

## ADFS 1.30srsm / 1.50sm - drive mapping with *SCSIMAP

bbcADFS_SRSM (Model B, split, as 1.30srha) and masSCSI_SM (Master, single ROM, no floppy,
as 1.50ha) let each hard drive 0-3 be any host adaptor (&FC40, &FC44, &FC48, &FC4C), SCSI
ID (0-7) and LUN (0-7):

    *SCSIMAP                    show the mapping
    *SCSIMAP <Drv> <Adr> <ID> <LUN> (512)
                                <Adr> is the adaptor: 0-3 for &FC40, &FC44, &FC48, &FC4C
                                512: the drive has 512-byte blocks (256 or nothing: 256)
    *SCSIMAP 2 0 0 1            drive 2 = LUN 1 of SCSI ID 0 on the adaptor at &FC40
    *SCSIMAP 3 1 2 0 512        drive 3 = SCSI ID 2 on &FC44, a drive with 512-byte blocks

As built, drive n is LUN n of SCSI ID 0 on &FC40, as in standard ADFS, so with no
*SCSIMAP it works like 1.30 (or 1.50) with an ACB-4000 type controller or BeebSCSI.
With the mapping, one build covers the original LUN layout, drives at SCSI IDs, two
controllers with two LUNs each, one drive per adaptor, or any mix.

- The mapping is kept in the ROM's own sideways RAM bank, so it survives BREAK, and
  power-off too where that RAM is battery-backed (IntegraB, IFEL boards). Otherwise set it
  in !BOOT, or *SRSAVE the configured bank.
- *SCSIMAP dismounts the drive first, as *DISMOUNT does: its files are closed (with the
  old mapping) and, if it was the current drive, it's forgotten. If the bank is
  write-protected, *SCSIMAP gives 'ADFS bank read-only' and changes nothing. (The split
  Model B build can't run with its bank write-protected anyway: its workspace is there.)
- The drive's LUN goes in each command and in Request Sense; selection uses the mapped
  ID, with the same 'Not found' handling as 1.30srha.
- A drive that's stopped (after *BYE) or still spinning up after power-on reports 'not
  ready'. Most drives since the ACB-4000, in SCSI-1 or SCSI-2 mode, report it in the
  extended form, which ADFS alone shows as Disc error 70 at :0/0002xx (&70 is the
  extended form's code, and the sense key lands in the middle byte). ADFS then
  sends it START UNIT, which normally waits until the drive is up to speed, and pauses
  about 1.2s before each retry (Escape ends the pause), so the 16 retries cover about
  20s: enough for a drive that has only just been powered on and is still testing itself,
  which refuses the START or doesn't wait. A dead drive gives its error after those 20s.
- Drives with 512-byte blocks (since r4): many SCSI drives can't be formatted to the
  256-byte sectors ADFS uses. With 512 in the mapping, ADFS keeps each of its 256-byte
  sectors in one 512-byte block, writing it to both halves and reading both halves into
  the same page, so ADFS sector n is block n and the drive gives half its
  space (still up to &200000 sectors, numbered 0 to &1FFFFF: 512MB). *SCSIMAP shows such drives with 512 at
  the end. Format one with HDFORM from the BeebSCSI host adaptor utilities: it offers
  to keep 512-byte blocks instead of a low-level format. A drive's discs aren't
  interchangeable between the two settings, and a 512-byte drive mapped without 512
  overwrites ADFS's workspace (see "Check a new SCSI drive's sector size" above). (*HELP shows the short form, to fit
  40 columns.)
- The Model B build makes room by also moving the 'Data lost' message to bank x+1, keeping
  a copy of the 'Aborted' error in each overlay that uses it, checking for bank x+1 by
  comparing version strings (so the ROM and RAM image must also be the same version),
  leaving out the cursor-right-at-BREAK check (A+BREAK and F+BREAK still work), and
  (since r4) keeping copies of two small filename routines in the overlays that use them.

## ADFS 1.50smf - *SCSIMAP with floppies on the Master

masSCSI_SMF (1.50smf) is 1.50sm with floppy drives 4-7 back. To make room, the floppy
driver isn't in the ADFS image: it's in the image's loader ROM (A150SMF, see below),
and ADFS calls it in the loader's bank. The loader must stay in the machine, in a ROM
socket or a sideways RAM bank, and the image goes into a spare sideways RAM bank, so it
takes two banks to 1.50sm's one; the loader also holds the packed image, so nothing is
*SRLOADed. Everything else is as 1.50sm: *SCSIMAP, 512-byte drives, and the same
drive numbers (drives 0-3 hard drives, 4-7 floppies, or 0-7 floppies with no hard drive).

- On a Master all of ADFS's workspace is in HAZEL (&C000-&DFFF), which code in any
  bank can reach, so the floppy driver runs in the loader's bank unchanged. ADFS
  calls its four entry points through far-call stubs (src/FloppyFar.asm); the driver
  calls nothing in ADFS but the Tube claim and release, of which the loader has its
  own copy (src/includes/tubeclaim.inc, shared with adfs.asm).
- The bank switch is done by code at &BF00 that is the same in both images. A disc
  command block that ADFS keeps in its own image is copied to the stack for the call,
  as the driver can't see ADFS's bank from its own.
- At every reset, the loader writes its own bank number into the ADFS image (also when
  it finds the image already there), so it can be in any bank. If 1.50smf is loaded some
  other way, the hard drives work but the floppies give 'Not found'.
- As with 1.50sm, *UNPLUG the built-in ADFS (bank 13 on a Master 128).

## SCSI-2 drives: REQUEST SENSE asks for 4 bytes (SENSE_LEN4)

After a disc error ADFS asks the drive for its error details with REQUEST SENSE, and
reads four bytes, then the status and message. Acorn's ADFS asks for length 0, which
SCSI-1 reads as four bytes but SCSI-2 reads as none: a drive that sends none leaves ADFS
waiting for ever for the third byte, so any error from it hangs the machine. SCSIDIAG's
SCSI-1 mode (option 9) fixes that only once the drive is running: a drive keeps that
setting on the disc, and a Seagate ST39173 sends nothing until it has spun up, so it hung
ADFS at BREAK while it spun up, or when stopped (Enable Motor Start fitted). With
SENSE_LEN4 ADFS asks for 4, which every drive reads as four bytes; the *SCSIMAP builds then
see 'not ready' and start the drive. In the Model B split builds and 1.50sm, 1.50ha, 1.50smf.
To make room in the split builds, they also share the channel pointer sum (ChanSectorPtr,
TRIM_SHARED), and their boot strings (*OPT 4) sit just after the ROM header
(BOOTSTR_SEG), where a change can't push them across a page.

## No floppy drive: a timeout instead of a hang (1.50smf and the Model B split builds)

With no floppy drive connected (or a drive that gives no index pulses without a disc),
the 1770 never finishes spinning the motor up, so the command never ends and ADFS waits
for ever: at BREAK on a Master configured DIR with no hard drive, or at the first access
to a floppy drive (with no hard drive, drive 0 is floppy drive 0). Acorn's ADFS 1.30 and
1.50 do the same, and *CONFIGURE NODIR only avoids it at BREAK.

In 1.50smf and the Model B split builds (1.30sr, 1.30srid, 1.30srha, 1.30srsm:
FLOPPY_TIMEOUT), each
floppy command gives up after 5 seconds -
longer than any real one: motor spin-up 1.2s, a restore from track 79 at the slowest
step rate 2.4s, or five revolutions looking for a sector - and reports 'Not found', as
for a hard drive that isn't there. ADFS's retries are stopped, and any command that
starts within about a second of a timeout fails at once, so a whole operation (a *CAT,
or mounting at BREAK) gives its error after one timeout; a command typed later gets the
full 5 seconds again, in case a disc has been put in. After an error at BREAK the Master
shows its * prompt, as it does after any disc error at BREAK. It takes 39 bytes of the
Model B's lower bank; to make room, 1.30srid, 1.30srha and 1.30srsm also share some duplicated code
(TRIM_SHARED, 45 bytes: the same code reached by a branch or jmp instead of a second copy,
checked by running the same tests on the old and new ROMs and comparing the output and
disc images). 1.30id and 1.50id don't have room for it.

## Self-loading - the ROM installs the RAM image, and loader ROMs for the Master

Each Model B split build's ROM (A130SR, A130SRID, A130SRHA, A130SRSM) carries a
packed copy of its RAM image, and since r3 the two can be in any banks. So with the ROM in
EPROM, the RAM image's bank can be plain sideways RAM that loses its contents at
power-off: no *SRLOAD, and no other filing system needed to load ADFS.

- At each reset, the ROM acts on service call 1, which comes before the RAM image
  looks for its overlays (at service call 2). It looks through the other banks for its
  RAM image (the same version string, and the same code), and if it's there - even
  *UNPLUGged - just tells it which bank the overlays are in.
- If it isn't anywhere, the ROM unpacks a copy (well under a second) into the bank
  directly below itself if that bank has no entry in the MOS ROM type table, no valid ROM
  header and can be written to, or else into the highest other bank that qualifies, and
  enters it in the table. The MOS offers each service call to the banks from 15 down: a
  copy below the ROM is offered call 1 next, and a copy above it is handed the
  call by the ROM. Either way ADFS starts as if it had been there all along, with
  no BREAK needed.
- Nothing is ever written over a RAM image that's already there, so *SCSIMAP settings in
  battery-backed RAM are kept. On RAM that loses its contents, they go back to the default
  at each power-on, so put the *SCSIMAP commands in !BOOT.
- Battery-backed sideways RAM, where there is some, is the best place for the RAM image:
  it's installed once and kept, with its *SCSIMAP settings.
- With IBOS, *CONFIGURE FILE names a bank: if the RAM image ends up in some other bank,
  configure that bank. To put the RAM image in a particular bank, *SRLOAD it there (and
  clear any copy that was loaded elsewhere) and press BREAK: the ROM finds it.
- If a RAM image of another revision is present (e.g. r4 with an r5 ROM), the ROM does
  nothing, and that RAM image reports "No ADFS overlays": reload it, or clear its bank,
  to upgrade.
- A bank of sideways RAM holding data with no ROM header (a RAM disc, say) looks empty, so
  it could be overwritten if it's the bank below the ROM, or the highest free one
  when that isn't free.

The Master builds that need sideways RAM (masSCSI_SM, masSCSI_HA, masSCSI_SMF) are single 16K images,
so there's no ROM half to carry them. Instead there's a loader ROM for each:

| File                  | Release name | Loads
|-----------------------|--------------|-----------------------------
| masSCSI_SM_LD.rom     | A150SM       | masSCSI_SM (ADFS 1.50sm), released as A150SMR
| masSCSI_HA_LD.rom     | A150HA       | masSCSI_HA (ADFS 1.50ha), released as A150HAR
| masSCSI_SMF_LD.rom    | A150SMF      | masSCSI_SMF (ADFS 1.50smf), released as A150SMFR; and holds its
|                       |              | floppy driver, so it stays in use (see 1.50smf above)

Put the loader ROM in any bank. At the first service call after a reset, the loader looks
for the image in every bank (even *UNPLUGged), and if there's no copy, unpacks the image into the bank directly below itself if that has no table entry, no
valid ROM header and can be written to, or else into the highest other bank that does, and
enters it in the table. It then clears its own table entry, so it isn't
called again until the next reset (the 1.50smf loader's bank is still used: ADFS calls
its floppy driver there directly, without the ROM table). The MOS offers each service call to the banks from 15
down: a copy below the loader is offered the current call next, and a copy above it (which
the MOS has already passed) is handed the call by the loader, which returns its reply. So
the copy sees every call of the reset, and no BREAK is needed. Unlike ZMMFS, which copies
itself again at every power-on and CTRL-BREAK, the loader never writes over a copy that's
already there, so *SCSIMAP settings in battery-backed RAM are kept. That includes a copy
of another revision: to upgrade, clear that bank and press BREAK.

The packing is done after linking by scripts/lzpack.py (an LZ format with gamma-coded
lengths, about 55-70% of the original size); src/includes/unpack.inc is the 6502 unpacker,
shared by both. The unpacker writes to the other bank through three short routines it
copies into main memory (the bottom of the stack page for the
Model B ROMs, page &09 for the loaders).

# Building

    make roms       build every ROM into build/ (and the release-named copies)
    make discs      the release disc images, in build/ (see "Release files")
    make check      also check the overlay rules of the split builds
    make            roms, plus an .ssd of them and comparison disassemblies

`make roms` does everything for the self-loading ROMs; there's no separate step:

- Model B split builds (bbcADFS_SR, SRID, SRHA, SRSM): one ld65 link makes both images,
  bbcADFS_xx.rom (the RAM image) and bbcADFS_xx_hi.rom (the ROM). src/Makefile then runs
  scripts/lzpack.py twice on the ROM: `copy` puts the first 16 bytes of the RAM image's
  OVL_Reset at SL_Sig (how the ROM recognises its own RAM image), and `embed` packs the
  whole 16K RAM image into the ROM at SL_Blob, the end of the overlays. The release-named
  copies (A130SRSM = the ROM, A130SRSMR = the RAM image, etc.) are made after that.
- Master loader ROMs (masSCSI_SM_LD, masSCSI_HA_LD, released as A150SM and A150HA):
  the top-level Makefile builds the image (masSCSI_SM / masSCSI_HA) first, then always
  rebuilds the loader: src/SWRLoad.asm takes the image's header with .incbin, and after
  linking, src/Makefile runs `lzpack.py embed` to pack the image into the loader at
  SL_Blob. The image each loader carries is set by LDIMG_<name> in src/Makefile, and its
  title by LD_TITLE in src/configs/<name>.inc.
- masSCSI_SMF_LD (A150SMF) also links the floppy driver, and the far-call code at
  &BF00 (link script swrload_flp), so the packed image must end before it:
  LDEND_masSCSI_SMF_LD in src/Makefile names the symbol it must stop at. Its config
  repeats masSCSI_SMF's settings, which the driver is assembled with: keep the two
  in step.
- If a packed image doesn't fit in the space left, lzpack.py stops the build with the
  sizes. It also unpacks what it packed and compares it with the original before writing,
  so a packing fault can't produce a ROM that installs a bad copy.
- To pack an image by hand: `python3 scripts/lzpack.py pack <16K image> <out>`.

For fault finding, the *SCSIMAP Model B build can log its SCSI commands: add
`SCSI_TRACE := 1` to src/configs/bbcADFS_SRSM.inc and build. Each command goes into a
256-byte ring at &0A00 in main memory (the RS423/cassette input buffer; the next
position is at &09FF): the drive byte at selection, each command byte, then &FF and the
result. A failed selection shows as the drive byte then FF 25. To make room this build
leaves out the 'Compaction recommended' message, so it's for debugging only; never
release one.

# Tools required

[cc65](https://cc65.github.io/) - ca65 and ld65, the assembler and linker (V2.19 used)

python3 - for packing the self-loading images (scripts/lzpack.py) and make check

perl 5.0 - for extracting symbols

[dfs](https://github.com/dominicbeesley/dfs-0.4) - for the .ssd

[da65](https://cc65.github.io/doc/da65.html) (part of cc65) - needed for comparisons



# TODO / Not attempted / No roms available to test against

- Master Compact
- Electron PRES 1.15
- Electron MMC 1.07
- BBC MMC 1.37
- Master has suspect WaitForData for MMC?!?!
- Master MMC series of suspect nops replacing dead code?
- Floppy NMI code might be simplified
- Electron floppy NMI code contains a large glob or raw disassembly
