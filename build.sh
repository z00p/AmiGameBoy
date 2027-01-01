#!/bin/sh
# Assemble AmiGameBoy with vasm (Devpac mode). Output: build/AmiGameBoy (menu build)
#   sh build.sh                 normal build
#   sh build.sh embed ROM       test build with ROM inside, no menu -> build/AmiGameBoy_embed + run/AmiGameBoy
#   sh build.sh hymenu [out]    hybrid engine behind Juan's menu -> build/AmiGameBoy_hy
#   sh build.sh rel [dir]       the release: dir/AGA, dir/AGA 030, dir/RTG (default build/rel)
#   sh build.sh relahi [dir]    the RTG program with its sound through AHI: dir/RTG AHI (HY_AHI, src/hybrid/ahi.s)
#   sh build.sh snd [dir]       the Sound menu (AGB_SOUNDMENU, src/hybrid/sndmenu.s): dir/AGA, dir/AGA 030, dir/RTG;
#                               AGA and RTG carry AHI (a menu choice, Paula by default), AGA 030 has it greyed
# Extra assembler switches: VASMDEFS="-DAutoExit=600" sh build.sh embed roms/x.gb
cd "$(dirname "$0")" && mkdir -p build run
defs="$VASMDEFS"; out=build/AmiGameBoy
# BUILDNAME="2.7 Menu Trim" sh build.sh rel: a test build's name in the menu's window and screen
# titles ("AmiGameBoy 2.7 Menu Trim", src/hybrid/menu.s HY_BNAME), so a test build can be told
# from a release. Unset (releases): the titles as before, byte for byte.
if [ -n "$BUILDNAME" ]; then
  case "$defs" in *HY_BNAME*) ;; *)
    printf 'HyWTitle:\tdc.b\t"AmiGameBoy %s",0\nHySTitle:\tdc.b\t"AmiGameBoy %s"\n' "$BUILDNAME" "$BUILDNAME" > build/bname.i
    defs="$defs -DHY_BNAME -I../../build" ;;
  esac
fi
if [ "$1" = embed ]; then
  [ -f "$2" ] || { echo "no ROM: $2"; exit 1; }
  python tools/embed_rom.py "$2" build/embed.bin || exit 1
  echo '	INCBIN	"../build/embed.bin"' > src/embed.i
  defs="-DEMBED=1 $defs"; out=build/AmiGameBoy_embed
fi
if [ "$1" = spike ]; then   # stage 0 engine spike: sh build.sh spike ROM [out]
  [ -f "$2" ] || { echo "no ROM: $2"; exit 1; }
  cp "$2" build/spike_rom.bin; out=${3:-build/AmiGB_spike}
  cd src/engine && ../../tools/vasmm68k_mot.exe -devpac -m68020 -Fhunkexe -nosym -maxerrors=0 \
    $defs -o "../../$out" spike.asm > ../../build/spike.log 2>&1
  rc=$?; cd ../..
  grep -E "^(error|fatal)" build/spike.log | sort | uniq -c | head -40
  echo "vasm exit $rc ($out); $(grep -c '^warning' build/spike.log) warnings"
  exit $rc
fi
if [ "$1" = hybrid ]; then  # stage 1 hybrid, cartridge inside: sh build.sh hybrid ROM [out]
  [ -f "$2" ] || { echo "no ROM: $2"; exit 1; }
  cp "$2" build/hybrid_rom.bin; out=${3:-build/AmiGB_hybrid}
  cd src/hybrid && ../../tools/vasmm68k_mot.exe -devpac -m68020 -Fhunkexe -nosym -maxerrors=0 \
    -I../engine -I.. $defs -o "../../$out" hybrid.asm > ../../build/hybrid.log 2>&1
  rc=$?; cd ../..
  grep -E "^(error|fatal)" build/hybrid.log | sort | uniq -c | head -40
  echo "vasm exit $rc ($out); $(grep -c '^warning' build/hybrid.log) warnings"
  exit $rc
fi
if [ "$1" = rel ] || [ "$1" = relahi ] || [ "$1" = snd ]; then  # the 2.0 release programs: sh build.sh rel [dir] -> dir/AGA, dir/AGA 030, dir/RTG
  d=${2:-build/rel}; mkdir -p "$d"
  r251=${FIX-"-DHY_REL251"}   # 2.5.1 version text (FIX= : the 2.5 release)
  mfix=${FIX-"-DHY_FIX251B"}   # after 2.5, all three programs: Insert with a file name of 65+ characters (FIX= : none)
  com="$mfix -DHY_REL20 -DHY_REL21 -DHY_REL22 -DHY_REL23 -DHY_REL24 -DHY_REL25 $r251 -DHY_ASLWIDE -DGBC_ADCZ -DHY_LUPA -DHY_CD32KIT -DHY_SAVE128 -DHY_CD32LATCH=200 -DHY_IDLEC -DHY_JRPOLL -DHY_VOLPCT=50 -DHY_CREDZ -DHY_CREDVH -DWZ_DAA -DWZ_HFLAGS -DWZ_SPFLAGS -DWZ_EIDELAY -DHY_WYLINE -DHY_JOYPAD2 $defs"
  # 2.6: the Wzonka-Lad 1.12 fixes, sound included (docs/wz112-log.md, 26 Nov 2026); the AGA 030
  # program without WZ112_TIMER (its cost on the 68030). WZ= : without them (FIX= WZ= : the 2.5 release,
  # WZ= alone: 2.5.1)
  # 2.8 (z00p, 10 Dec 2026): the Wzonka-Lad 1.20 fixes (WZ_SYNC120: LY=LYC through VBlank, LYC
  # writes, HBlank STAT, I/O interrupts; docs/wz120-log.md) in all four programs, AGA 030 too.
  # W120= leaves them out. V28= leaves out every 2.8 change (the 2.7 programs: tools/ahigate.sh)
  w120=${W120-"-DWZ_SYNC120"}
  [ "${V28-x}" = "" ] && w120=""
  wz=${WZ-"-DWZ_SYNC112 $w120"}
  wz030=${WZ030-${WZ-"-DWZ_SYNC112 -DWZ112_NOTIMER $w120"}}
  # 2.6 (27 Nov 2026): Pacing = the menu's Screen setting, 60 Hz by default, 50 Hz and Smooth to pick
  # (HY_PACEOPT, docs/pacing-26.md), the 2.6 version text, and the Super Game Boy on the AGA program
  # only (SGB_AGA, docs/sgb-aga-log.md; AGA 030 and RTG without it), and zero-length SGB packets
  # dropped (SGB_LEN0, the Castlevania Legends black screen). P26= : none of the 2.6 changes;
  # SGBAGA= : no SGB on AGA; WZ= (the 2.5.x releases) leaves all of them out
  p26=${P26-"-DHY_PACEOPT -DHY_REL26 -DSGB_LEN0"}
  sgbaga="-DSGB_AGA -DSGB_P2 -DHY_FIX251"; [ "${SGBAGA-1}" = "" ] && sgbaga=""
  if [ "${WZ-x}" = "" ]; then p26=""; sgbaga=""; fi
  com="$com $p26"
  # 2.7 (30 Nov 2026), AGA and RTG (the AGA 030 program since 21 Dec 2026, R8030 below):
  # HY_ROM8M: carts over 2 MB, up to the 8 MB an MBC5 can address (docs/rom8m-log.md);
  # GBC_STATRD: STAT reads see the mode at their dot in the line (src/engine/gbc.s gbc_statrd,
  # docs/rom8m-log.md: Shantae). ROM8M= / STATRD= leave one out; V27= or WZ= leave both out
  r8=${ROM8M-"-DHY_ROM8M"}; [ "$r8" = 1 ] && r8="-DHY_ROM8M"
  srd=${STATRD-"-DGBC_STATRD"}; [ "$srd" = 1 ] && srd="-DGBC_STATRD"
  # 2.7 Polish (30 Nov 2026), all three programs: GBC_NAMEFIX, the Name field as the header has it
  # (src/hybrid/namefix.s: no CGB flag shown as a last character)
  nfx="-DGBC_NAMEFIX"
  # 2.7 release candidate (30 Nov 2026): the 2.7 version text (HY_REL27: titles and About)
  r27="-DHY_REL27"
  # 2.8: the version text (HY_REL28), all four programs
  r28="-DHY_REL28"; [ "${V28-x}" = "" ] && r28=""
  if [ "${V27-x}" = "" ] || [ "${WZ-x}" = "" ]; then r8=""; srd=""; nfx=""; r27=""; fi
  if [ "${WZ-x}" = "" ]; then r28=""; fi
  com="$com $nfx $r27 $r28"
  # relahi: the RTG program only, its sound through AHI (HY_AHI: src/hybrid/ahi.s, docs/ahi-log.md)
  # stage 2 (docs/ahi-log.md): HY_AHISTEREO, NR51 routes each channel left, right or both and NR50
  # scales each side; HY_AHIHPF, the output's high-pass (the DMG's, as Mesen 2); HY_AHINOISE, the
  # noise LFSR at its true clock on the virtual voice; HY_AHIFAST, the renderer sums a span's
  # whole bytes before one multiply (the same output, faster). AHI2= : stage 1
  ahi2=${AHI2-"-DHY_AHISTEREO -DHY_AHIHPF -DHY_AHINOISE -DHY_AHIFAST"}
  ahi=""; [ "$1" = relahi ] && ahi="-DHY_AHI $ahi2"
  # snd (13 Dec 2026, sound-menu-spec.md): a Sound menu in all three programs (AGB_SOUNDMENU:
  # Sound Output Paula/AHI, AHI Mode, Sound Emulation moved out of Options; src/hybrid/sndmenu.s).
  # AGA and RTG carry AHI (relahi's switches) as a menu choice, Paula by default; AGA 030 has no
  # AHI code (AHI greyed). No separate RTG AHI program. Without snd every program is as before.
  # 14 Dec: RTG snd also GBC_BORDFILL (rtgmenu.s RmnBFInstall: the 4:3 side borders come back dark
  # after a window was over them, not pen 0 grey).
  # 15 Dec (z00p: "widen the screen in the menu and use the full real estate"): RTG snd also
  # GBC_WIDEMENU, the big menu across the whole width of a widescreen mode (no side borders; Y, the
  # pictures and the font as the 4:3 area's); "Menu = 4:3" in AmiGameBoy.config gives the 4:3 area.
  # WIDE= leaves it out (the 14 Dec programme)
  # 15 Dec (z00p: "left align the labels but keep the selection text centered"): GBC_WIDELABEL, at
  # the full width the labels left of the gadgets start at one x per column. WLABEL= leaves it out
  # 16 Dec (z00p: centre the top right information text): GBC_WIDECRED, at the full width each
  # credit line keeps its 4:3 middle. WCRED= leaves it out
  wcred=${WCRED-"-DGBC_WIDECRED"}
  wlabel=${WLABEL-"-DGBC_WIDELABEL $wcred"}
  wide=${WIDE-"-DGBC_WIDEMENU $wlabel"}
  # 3.2.1 (1 Jan 2027): HY_REL321 on top (titles and About "3.2.1"); R321= leaves it out (the 3.2 text).
  # 3.2 (30 Dec 2026): HY_REL32 on top (titles and About "3.2"); R32= leaves it out (the 3.1 text).
  # 3.1 (25 Dec 2026): HY_REL31 on top (titles and About "3.1"); R31= leaves it out (the 3.0 text).
  # 3.0 (21 Dec 2026): HY_REL30 on top (titles and About "3.0"); R30= leaves it out (the 2.9 text).
  # 2.9 (16 Dec 2026): the release is the snd programs with the 2.9 version text (HY_REL29: titles
  # and About). R29= leaves it out: the programs as tested (the Sound Menu 13 Dec builds)
  snd=""; rtgn="RTG${ahi:+ AHI}"
  if [ "$1" = snd ]; then snd="-DAGB_SOUNDMENU"; ahi="-DHY_AHI $ahi2"; com="$com ${R29--DHY_REL29} ${R30--DHY_REL30} ${R31--DHY_REL31} ${R32--DHY_REL32} ${R321--DHY_REL321}"; fi
  # after 2.9 (20 Dec 2026): DMG sprite priority in Juan's renderer, AGA and AGA 030 (HY_OBJXPRI,
  # src/hybrid/objpri.s, docs/objpri-log.md); OBJX= leaves it out (the 2.9 programs)
  objx=${OBJX-"-DHY_OBJXPRI"}
  # 21 Dec 2026: carts over 2 MB in the AGA 030 program too (HY_ROM8M, as AGA and RTG since 2.7):
  # mono homebrew has 4 MB carts now (Alentejo - Tinto's Law, MBC5). R8030= leaves it out
  r8030=${R8030-"$r8"}
  # 21 Dec 2026: channel 1 starts as the boot ROM leaves it, on at volume 0 (HY_BOOTCH1, sound.s
  # HySndInit; NR52 $F1, the SGB $F0), all three programs. BOOTCH1= leaves it out
  com="$com ${BOOTCH1--DHY_BOOTCH1}"
  # tests: DIWF=n the AGA 030 window start fraction (HY_DIWFRAC, 2 in a release); T030="-D..." more
  # switches for the AGA 030 program only (the Rhythm Land edge tests, 22 Dec 2026)
  # 22 Dec 2026: "Super Game Boy Off = <game>" config lines start the named games as a plain
  # Game Boy (SGB_GAME, src/hybrid/sgbgame.s: SNES-side music, Animaniacs), AGA and RTG.
  # SGBGAME= leaves it out
  sgbg=${SGBGAME-"-DSGB_GAME"}
  # 24 Dec 2026 (docs/savefix-log.md), all three programs: HY_SAVEFIX, a failed save never costs the
  # old one, Eject asks, a failed Insert (src/hybrid/savefix.s); HY_RTC, the MBC3 clock and 64 KB MBC3
  # saves (rtc.s); HY_CFG8K, AmiGameBoy.config up to 8 KB. SAVEFIX= leaves them out
  com="$com ${SAVEFIX--DHY_SAVEFIX -DHY_RTC -DHY_CFG8K}"
  # 24 Dec 2026 (docs/oambug-log.md), all three programs: WZ_OAMBUG, the DMG's sprite memory bug only
  # while the PPU scans OAM and only on the scanned row, so sprites copied by the CPU in VBlank
  # stay (it cleared all but two in any mode). OAMBUG= leaves it out
  com="$com ${OAMBUG--DWZ_OAMBUG}"
  # 24 Dec 2026 (docs/tskip-log.md), AGA 030 only: HY_TSKIP, the dirty-tile scan reads the marks first and
  # skips the passes with nothing to redraw (src/hybrid/tskip.s): ~1.3 ms a picture on a 68030/50.
  # TSKIP= leaves it out
  tskip=${TSKIP--DHY_TSKIP}
  # 29 Dec 2026 (docs/review2-log.md), the rest of the 24 Dec review. All three programs: HY_BANKFIX, ROM banks
  # from the file's size and wrapped as on the cartridge (src/hybrid/bankfix.s); WZ_DMAECHO, sprite DMA from
  # $F2-$FF. AGA and AGA 030: HY_COPFULL, room in the copper list for every register on every line. RTG
  # and AGA: GBC_WINOFF, the window's lines count while the BG is off. RTG: HY_RTGFAIL, a screen
  # that can't be used is closed again. REV2= leaves them all out
  rev2=${REV2--DHY_BANKFIX -DWZ_DMAECHO -DHY_COPFULL -DGBC_WINOFF -DHY_RTGFAIL}
  # HY_SAVE2: a .sav or the config is swapped for its new one so that one of them is always there, and
  # the "unsaved" sum misses nothing (src/hybrid/savesafe.s). SAVE2= leaves it out
  rev2="$rev2 ${SAVE2--DHY_SAVE2}"
  com="$com $rev2"
  # 25 Dec 2026 (docs/edge-log.md), AGA and AGA 030: HY_PEN0BANK, colour 0 black and Juan's colours in
  # bank 4 (src/hybrid/pen0bank.s), so no light line down the left edge of dark pictures (gone in
  # z00p's A1200 photo). PEN0= leaves it out
  pen0=${PEN0--DHY_PEN0BANK}
  if [ "$1" != relahi ]; then
  VASMDEFS="$com $objx $pen0 $r8 $srd $wz $sgbaga ${sgbaga:+$sgbg} -DHY_GBC -DGBC_RENDER -DGBC_AGA -DHY_WAVERST -DGBC_STATWR -DGBC_APEN0=0 -DHY_DIWFRAC=2 -DGBC_CCOPT -DGBC_CCDEF -DGBC_CCMENU $snd ${snd:+$ahi}" sh build.sh hymenu "$d/AGA" || exit 1
  VASMDEFS="$com $objx $pen0 $r8030 $wz030 $tskip -DHY_DIWFRAC=${DIWF-2} $snd $T030" sh build.sh hymenu "$d/AGA 030" || exit 1
  fi
  # 2.5: the RTG big menu (1920x1080, else 1280x720, else the classic menu); BIGSIZE=720: a 720 test
  big="-DGBC_BIGMENU -DGBC_BIG43 -DGBC_BIGFONT=1 -DGBC_BIGSIZE=${BIGSIZE-1080} -DGBC_BIGLAYOUT -DGBC_BIGHIRES"
  joy="-DGBC_JOYCFG"   # Joy type kept in AmiGameBoy.config; joy="" leaves it out (Juan's prefs only)
  fix=${FIX-"-DHY_FIX251"}   # after 2.5: SGB VRAM transfers per tile row (Arcade Classic No. 1); FIX= sh build.sh rel = the 2.5 release
  # 2.6: Arnold's seven scanline settings on the RTG screen (src/hybrid/scanlines.s, 27 Nov 2026).
  # SCAN= leaves them out; WZ= does too (so WZ= is still 2.5.1 and FIX= WZ= still 2.5)
  scan=${SCAN-${WZ-"-DGBC_RSTYLE"}}
  # 2.7 (30 Nov 2026): full-size close and depth gadgets in the big menu's title bars
  # (src/hybrid/biggads.s); the RTG screen mode for play: RTGMODE=, the menu's Mode line, the
  # config's RtgMode (src/hybrid/rtgchoice.s). V27= : none of the 2.7 changes (the 2.6 release,
  # byte for byte)
  # 2.7 Menu Trim (30 Nov 2026, after the A1200 test of the first pass): no Mode row in the big
  # menu (the pull-down item, RTGMODE= and the config keep the choice); a Display menu after
  # Options with the picture's items (src/hybrid/dispmenu.s)
  # 2.7 Polish (A1200 photos of the Menu Trim build): the Display submenus at their item's right
  # edge (GBC_SUBPOS, dispmenu.s); the big menu's main window stretched 9/8 down to the screen's foot,
  # the space shared out evenly (GBC_BIGFILL, bigmenu.s)
  v27=${V27-"-DGBC_BIGGADS -DGBC_RTGMODE -DGBC_MDNOROW -DGBC_DISPMENU -DGBC_SUBPOS -DGBC_BIGFILL"}
  if [ "${WZ-x}" = "" ]; then v27=""; fi
  # 2.8, both RTG programs (docs/jitter-log.md, 10 Dec 2026): on a display whose flips come at
  # 60 Hz (measured at the screen's open, HY_DPAUTO) with Pacing = 60 Hz, the display paces the
  # pictures (HY_DISPPACE=60: no chipset VBL wait, every picture shown, a missed blank caught up),
  # else the chipset as in 2.7; no task switch in the flip's busy-wait (HY_DPFORBID: the HDMI
  # sound driver's worker). DP28= leaves them out; V28= or WZ= too
  dp=${DP28-"-DHY_DISPPACE=60 -DHY_DPAUTO -DHY_DPFORBID"}
  if [ "${V28-x}" = "" ] || [ "${WZ-x}" = "" ]; then dp=""; fi
  # 3.2.1 (1 Jan 2027), RTG: HY_RTGTHAW, the OS's level 6 and software interrupts stay on in play, so a graphics driver's
  # refresh interrupt is answered (VideoCore.card 2.0: 3.2 stopped on its first picture). THAW= leaves it out
  thaw=${THAW--DHY_RTGTHAW}
  # tests, RTG only: RTGX="-D..." more switches (HY_RTGWATCH=1|2, where a stuck game sticks, src/hybrid/rtgwatch.s)
  VASMDEFS="$com $r8 $srd -DHY_GBC -DGBC_RENDER -DGBC_RTG -DGBC_RTGMENU -DGBC_RPTR -DGBC_BLEND -DGBC_RBEZ -DGBC_RSCAN     -DGBC_RBEZON -DHY_WAVERST -DGBC_STATWR -DGBC_RMENU -DGBC_CCOPT -DGBC_CCDEF -DGBC_CCMENU -DSGB -DSGB_P2 $sgbg $big $joy $fix $wz $scan $v27 $dp $thaw $ahi $snd ${snd:+-DGBC_BORDFILL} ${snd:+$wide} $RTGX" sh build.sh hymenu "$d/$rtgn" || exit 1
  exit 0
fi
if [ "$1" = hymenu ]; then  # hybrid with Juan's menu, no cartridge inside: sh build.sh hymenu [out]
  out=${2:-build/AmiGameBoy_hy}
  cd src/hybrid && ../../tools/vasmm68k_mot.exe -devpac -m68020 -Fhunkexe -nosym -maxerrors=0 \
    -I../engine -I.. -DHY_MENU $defs -o "../../$out" hybrid.asm > ../../build/hymenu.log 2>&1
  rc=$?; cd ../..
  grep -E "^(error|fatal)" build/hymenu.log | sort | uniq -c | head -60
  echo "vasm exit $rc ($out); $(grep -c '^warning' build/hymenu.log) warnings"
  exit $rc
fi
cd src && ../tools/vasmm68k_mot.exe -devpac -nocase -m68020 -Fhunkexe -nosym -maxerrors=0 \
  $defs -o "../$out" AmiGameBoy_Main.asm > ../build/build.log 2>&1
rc=$?; cd ..
grep -E "^(error|fatal)" build/build.log | head -20
[ $rc = 0 ] && [ "$1" = embed ] && cp "$out" run/AmiGameBoy
echo "vasm exit $rc ($out); $(grep -c '^warning' build/build.log) warnings"
exit $rc
