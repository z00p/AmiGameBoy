# Changes

## 3.2.1

AmiGameBoy 3.2.1, community version: a Game Boy and Game Boy Color emulator for AGA Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on Aminet: misc/emu/AmiGameBoyCE.lha.

**RTG on a PiStorm**
- **Blank white picture fixed**: with version 2.0 of the Emu68 graphics driver (VideoCore.card), RTG games stopped on a white picture and the Amiga had to be reset. They now play.
- **Cause**: the new driver uses an interrupt at each screen refresh. AmiGameBoy switched that interrupt off while a game was running. RTG now leaves it on.
- **3.2 and older**: these stop with the new driver unless INTERRUPT=NO is set as a ToolType of DEVS:Monitors/VideoCore. 3.2.1 doesn't need it.

**AGA and AGA 030**: only the version number and dates have changed.

**Upgrading from 3.2**: unpack over it. AmiGameBoy.config and the saves are kept.

**Requirements**: as 3.2.

**Known issues** (all as 3.2)
- Cartridges with a clock: the time isn't saved.
- AHI on the AGA screen: untested.
- Menu = 4:3: a dark side shows grey where a requester is over it, until the requester closes.
- The Super Game Boy's own sound isn't played. A few games have their music only there; the Super Game Boy Off line gives them their Game Boy music.

**Tried on real hardware**: an A1200 with a PiStorm (Emu68 26.0, VideoCore.card 2.0, Picasso96 3.7.0, HDMI), with a test build of the same fix. Infinity and Mario Tennis, which both stopped in 3.2, now play. Other graphics boards have not been tried with this version.

**Install**: unpack AmiGameBoy-3.2.1.lha and start AGA, AGA 030 or RTG in the AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the settings and the saves. No games are included: use cartridge images you may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound, Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad), Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or RTG), the Sound Output, your machine and what you saw.

SHA-256 of AmiGameBoy-3.2.1.lha: 34d85c26348d66683e760c1400da03ff5eb20492da7aacf476cbb782c34e054d

## 3.2

AmiGameBoy 3.2, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Battery saves**
- **Always a whole save on the disk**: the old .sav is kept until the new one is
  complete. If saving is interrupted (the power goes, a drive drops out), the
  save is put right the next time you insert the cartridge.
- **No change missed**: 3.1 could take a changed save for an unchanged one and
  not offer to write it. This was rare: the same data had to move by exactly
  128 bytes.
- **Write-protected saves** are left alone, and a message says the save was not
  written. 3.1 replaced them.
- A .sav file keeps its file comment and protection bits.

**Settings file (AmiGameBoy.config)**
- It is written the same way. Before, a full disk could leave it empty.

**Cartridges**
- **File size and header disagree**: these cartridges now load by the size of the
  file. Before, they could show the wrong data or crash.
- A 512-byte file gives a message. Before, it stopped the machine.

**Picture**
- **Sprite colours (AGA and AGA 030, mono games)**: right in games that change
  the colours on nearly every line. Before, sprites lower down the picture could
  get the wrong ones.
- **Window layer (AGA and RTG)**: starts on the right line when a game switches
  the background off for part of the picture.
- Sprite data copied from the top of the memory map is read from the right place.

**Upgrading from 3.1**: unpack over it. AmiGameBoy.config and the saves are kept.

**Requirements**: as 3.1.

**Known issues** (all as 3.1)
- Cartridges with a clock: the time isn't saved.
- AHI on the AGA screen: untested.
- Menu = 4:3: a dark side shows grey where a requester is over it, until the
  requester closes.
- The Super Game Boy's own sound isn't played. A few games have their music
  only there; the Super Game Boy Off line gives them their Game Boy music.

**Tried on real hardware**: an A1200 with a PiStorm (Emu68, HDMI), with test
builds of the same code:
- Saves: an automatic test of all three programs. A game started three times
  finds its save each time; failed, interrupted and write-protected saves leave
  the old one whole. RTG also on a hard disk and a network drive.
- RTG: The Machine and Super Mario Land DX.
- AGA: Bonk's Revenge and Killer Instinct, in their Super Game Boy colours and
  borders.

The cartridge and picture fixes were tested in WinUAE with small test cartridges,
against the Mesen emulator. A real power cut during a save has not been tried.

**Install**: unpack AmiGameBoy-3.2.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad,
the settings and the saves. No games are included: use cartridge images you
may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics
in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030
or RTG), the Sound Output, your machine and what you saw.

SHA-256 of AmiGameBoy-3.2.lha: c4c407e69cdaaa1894b53c211c4102a61c42b5a2697fcff2c17c6e537ddad5b2

## 3.1

AmiGameBoy 3.1, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Picture**
- **Left edge (AGA and AGA 030, mono games)**: the thin light line at the left
  edge of dark pictures is gone (Rhythm Land's title screen, Sam Mallard).
- **AGA 030 is faster**: each picture takes 1.2 to 1.5 ms less to draw
  (measured in WinUAE as a 68030/50). Sam Mallard skips about 40 % fewer
  pictures. Most other games play as before.
- **Missing sprites (mono games)**: some games lost all but two of their
  sprites at times. The ring of dots in Quartet is complete again.

**Battery saves**
- **A failed save keeps the old one**: when a save can't be written (disk full
  or write-protected), a message says so, the old .sav file stays as it was
  and the cartridge stays in. Before, the old save could be lost.
- **Eject** asks before it drops a game that hasn't been saved.
- **64 KB saves** on MBC3 cartridges are kept in full. Before, only the first
  2 KB were.

**Cartridges**
- **Cartridges with a clock (MBC3)**: the clock runs at the right speed and
  games can set it. It starts from zero at each Power ON. Before, a game that
  set its clock overwrote part of its save.
- **Insert**: a cartridge file that can't be read to the end is no longer left
  half loaded.

**Settings file (AmiGameBoy.config)**
- **Super Game Boy off for single games (AGA and RTG)**: the line
  `Super Game Boy Off = Animaniacs` starts that game as a plain Game Boy, with
  its Game Boy music. Other Super Game Boy games keep their border and
  colours. One game a line, by the name shown in the menu.
- The file can be up to 8 KB long. Before, lines after the first 2 KB were
  ignored.

**Upgrading from 3.0**: unpack over it. AmiGameBoy.config and the saves are
kept. A new settings file has the Animaniacs line; add it to an existing one
by hand.

**Requirements**: as 3.0.

**Known issues**
- Cartridges with a clock: the time isn't saved.
- AHI on the AGA screen: untested (as 3.0).
- Menu = 4:3: a dark side shows grey where a requester is over it, until the
  requester closes (as 3.0).
- The Super Game Boy's own sound isn't played. A few games have their music
  only there; the Super Game Boy Off line gives them their Game Boy music.

**Tried on real hardware**: an A1200 with a PiStorm (Emu68, HDMI), with
AGA 030 test builds that had the same fixes:
- Rhythm Land: the line at the left edge of the title screen is gone.
- Quartet: the full ring of dots, on the countdown and in play.
- Sam Mallard plays well with the faster drawing.

The left-edge fix in the AGA program, the save changes and the cartridge
clock have only been tested in WinUAE.

**Install**: unpack AmiGameBoy-3.1.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad,
the settings and the saves. No games are included: use cartridge images you
may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics
in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030
or RTG), the Sound Output, your machine and what you saw.

SHA-256 of AmiGameBoy-3.1.lha: 559d38273f36964c48163379e331663b03e2c936ec126fe1aba0f9110052549b

## 3.0

AmiGameBoy 3.0, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Sprites (AGA and AGA 030, mono games)**
- **Overlapping sprites**: where two sprites overlap, the one further left is
  drawn on top, as on a Game Boy. Before, their colours mixed.
- **Sprites switched off**: when a game switches its sprites off, they're no
  longer drawn and wiped anyway. On a 68030/50 Escape 2042 shows about 14 %
  more frames (measured in WinUAE).

**Cartridges**
- **8 MB on AGA 030**: it took cartridges of up to 2 MB; now, like AGA and
  RTG, up to 8 MB. Mono homebrew comes that big now (Alentejo - Tinto's Law,
  4 MB). A 4 MB cartridge needs about 16.5 MB of free memory.

**Sound**
- **Channel 1 at start-up**: it starts as the Game Boy's start-up leaves it,
  switched on at volume 0, instead of off. You won't hear a difference; a
  game that reads the sound status now sees what it would on a Game Boy.
  Super Game Boy cartridges start with it off, as on a Super Game Boy.

**Upgrading from 2.9**: unpack over it. AmiGameBoy.config and the saves are
kept.

**Requirements**: as 2.9.

**Known issues**
- AHI on the AGA screen: untested (as 2.9).
- Menu = 4:3: a dark side shows grey where a requester is over it, until the
  requester closes (as 2.9).
- Rhythm Land's title screen: a thin line at the left edge on a real A1200
  (AGA). 2.9 shows it too; WinUAE doesn't.
- Super Game Boy music: a few games play their music only on the Super Game
  Boy's own sound (Animaniacs), which isn't emulated. Untick Super Game Boy
  to hear their Game Boy music.

**Tried on real hardware**: an A1200 with a PiStorm (Emu68, HDMI 1080p 60),
with the test build the release was made from:
- AGA 030: Alentejo - Tinto's Law (4 MB) to the game; the sprite test
  cartridges.
- AGA: Animaniacs with its Super Game Boy border and colours.
- Rhythm Land, sound throughout.

The release programs are that test build with the 3.0 version text.

**Install**: unpack AmiGameBoy-3.0.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad,
the settings and the saves. No games are included: use cartridge images you
may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics
in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030
or RTG), the Sound Output, your machine and what you saw.

SHA-256 of AmiGameBoy-3.0.lha: ab1649beb1e3dbe80bdb39e5dbbf13de795f9cd9f7383c1d8467ae10cfb999ed

## 2.9

AmiGameBoy 2.9, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Sound menu**
- **Sound menu**: all three programs have a Sound menu after Options. It
  holds Juan's Sound Emulation item, moved from Options, then Sound Output
  and AHI Mode.
- **Sound Output**: Paula (the default) or AHI, in the AGA and RTG programs.
  AHI plays on an AHI sound card or the PiStorm's HDMI audio, in stereo, and
  is greyed below a 68040. AGA 030 is Paula only.
- **AHI Mode**: shows the mode in use. Pick AHI Mode... opens AHI's mode
  requester in the middle of the menu, in the menu's font, with the current
  mode selected. Automatic uses AHI Prefs' default mode. Long mode names show
  in full.
- **AHI's own Paula modes**: the game plays on Paula directly. Through AHI
  they gave only clicks.
- **Saved**: changes take effect at the next Power ON or Continue. Save Prefs
  keeps them. A prefs file from 2.8 or before loads as Paula.
- **What played**: after a game that should have used AHI, the menu's title
  bar says "Sound: AHI: <mode name>", or "Sound: Paula" and the reason.
- **AHIMODE=OFF|AUTO|<mode ID>**: a ToolType or Shell word, now in AGA and
  RTG. It wins over the saved setting for that run.
- **AHI on the AGA screen**: untested. With the PiStorm's HDMI audio it's
  only heard if the AGA picture also goes out through that HDMI, and the AGA
  program says so in a requester when AHI is chosen. Other AHI drivers play
  as normal.
- **RTG AHI**: no longer in the package. AHI is a Sound menu choice in AGA
  and RTG instead.

**Big RTG menu**
- **Whole width**: on a 1920x1080 or 1280x720 screen the big menu now fills
  the screen from side to side, with no dark sides. The boxes get wider; the
  text, logo and pictures keep their size and shape and sit in the middle of
  their boxes. The labels beside the settings line up at the left of their
  group.
- **Menu = 4:3**: this line in AmiGameBoy.config gives the 2.8 layout, a 4:3
  area with dark sides. The sides are painted dark again when a requester
  that was over them closes.

**Other**
- **Insert**: if the drawer the requester remembers has gone, it opens in
  the drawer named by the icon's GAMES ToolType, else the program's own
  drawer, instead of the list of volumes.

**Upgrading from 2.8**: unpack over it. AmiGameBoy.config and the saves are
kept. RTG AHI can be deleted: in RTG choose Sound > Sound Output > AHI and
Save Prefs.

**Requirements**: as 2.8. Sound through AHI needs AHI 4 or later with a
driver and a 68040 or 68060.

**Known issues**
- AHI on the AGA screen: untested.
- Menu = 4:3: a dark side shows grey where a requester is over it, until
  the requester closes.

**Tried on real hardware**: an A1200 with a PiStorm (Emu68, HDMI 1080p 60),
with the test builds the release was made from:
- RTG with Paula and with AHI through Emu68's HDMI audio (Super Mario Bros.
  Deluxe); the choice kept by Save Prefs across a restart.
- Pick AHI Mode... and the AHI Mode submenu with a long mode name; one of
  AHI's own Paula modes (Tetris).
- The AGA warning requester; Insert when the remembered drawer had gone.
- The whole-width big menu with the labels at the left, and Super Mario
  Land 2 started from it.

The release programs are those test builds with the credits box centred in
the whole-width menu (RTG, tested in WinUAE) and the 2.9 version text.

Not tried on hardware: AHI heard on the AGA screen; Menu = 4:3.

**Install**: unpack AmiGameBoy-2.9.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad,
the settings and the saves. No games are included: use cartridge images you
may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics
in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030
or RTG), the Sound Output, your machine and what you saw.

SHA-256 of AmiGameBoy-2.9.lha: b82c5a53848a986576a52b29f92c22e64c2b5bebf4d681de346ca3feb2776a47

## 2.8

AmiGameBoy 2.8, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**New**
- **RTG AHI** (a fourth program): the RTG program with its sound through AHI
  instead of Paula. The four channels are mixed in stereo, each on the side
  the game puts it, at the AHI mode's rate. On a PiStorm with Emu68's HDMI
  audio driver the sound comes out of the HDMI with the picture. The mode is
  AHI Prefs' default, or AHIMODE=$<mode ID> as a ToolType or Shell word;
  AHIMODE=OFF plays on Paula. Without ahi.device, or when the mode will not
  open, the sound is Paula's. The mix costs about 2 to 5% of the time of a
  frame on a fast 68040 (measured in WinUAE).
- **Even scrolling at 60 Hz** (RTG and RTG AHI): on a screen that runs at
  60 Hz, with Pacing on 60 Hz, each picture is now timed by the screen
  itself rather than by the Amiga's own 59.8 Hz frame, so no picture is
  dropped and scrolling no longer jitters. The program checks the screen's
  rate each time play starts; on a 50 Hz screen, with Pacing on 50 Hz or
  Smooth, or on a graphics board that does not wait for the screen, it
  plays as 2.7 did.

**Fixes**
- **Wzonka-Lad 1.20** (all four programs, AGA 030 too): Ville Helin's fixes
  for the LY=LYC flag through the vertical blank, writes to LYC, the HBlank
  status and the I/O interrupts. The one change seen in games: a line 0
  interrupt now comes inside line 153, where the hardware raises it (Ninja
  Gaiden Shadow, Castlevania Legends and the Chantey demo use it).

**Upgrading from 2.7**: unpack over it. AmiGameBoy.config and the saves are
kept; RTG AHI reads the same settings file.

**Requirements**: as 2.7. RTG AHI also needs AHI 4 or later with a driver.

**Known issues**: none.

**Tried on real hardware**: an A1200 with a PiStorm (HDMI 1080p 60, Emu68's
HDMI audio driver): RTG and RTG AHI with Tobu Tobu Girl and D-Fuzed, 30 s
timed takes: 1 to 4 pictures dropped in 1800 (2.7: 126 to 203), no gaps in
the AHI sound.

**Tested in WinUAE**: RTG on the uaegfx board keeps the 2.7 timing (the check
sees a board that does not wait); with the 2.8 changes left out the programs
are byte for byte those of 2.7.

**Install**: unpack AmiGameBoy-2.8.lha and start AGA, AGA 030, RTG or RTG AHI
in the AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the
pad, the settings and the saves. No games are included: use cartridge images
you may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu, AHI); Multivac (icons and graphics
in Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030,
RTG or RTG AHI), your machine and what you saw.

SHA-256 of AmiGameBoy-2.8.lha: 946ddba131650b91cc8992f115309e729dbddab68b7f5b1ba525ef10eef5098f

## 2.7

AmiGameBoy 2.7, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**New**
- **RTG screen mode choice** (RTG): the screen mode games play in can be
  picked. Display > RTG mode > Pick mode... opens a screen mode requester with
  the modes the program can use; Automatic goes back to the program's own
  choice. Kept as RtgMode in AmiGameBoy.config, written when picked.
  RTGMODE=800x600 (or AUTO, or a $ModeID) as a ToolType or Shell word wins
  over the file. A mode that will not open falls back to Automatic, and the
  menu's screen title says so. The big menu keeps its own size.
- **Display menu** (RTG): a new pull-down menu after Options holds the
  picture settings: Black Border, Screen mode on Exit, Video Emulation; LCD
  Colours, Super Game Boy; Bezel, Scanlines, Scanline style; RTG mode. Options
  keeps the rest. Each submenu opens beside its item. The big menu's Screen
  Options is as in 2.6: there is no mode row in it.
- **Big menu** (RTG): full-size close and depth gadgets in the window title
  bars; the close gadget still asks before quitting. The main window reaches
  down to a small margin above the foot of the screen, its rows spread out
  evenly, where 2.6 left an empty band under the buttons.
- **Cartridges over 2 MB** (AGA and RTG): 4 MB colour cartridges such as
  Shantae and Donkey Kong Country load and play, battery saves included. The
  limit is 8 MB, the most an MBC5 cartridge can address. A 4 MB cartridge
  needs about 16.5 MB of free memory. AGA 030 keeps the 2 MB limit.

**Fixes**
- **LCD status timing** (AGA and RTG, Game Boy Color games): a game that reads
  the LCD status to wait for the gap at the end of a line now sees the gap
  start where the hardware starts it. It used to start late, so games that
  copy graphics in that gap copied less on each line and fell behind: Shantae
  is one.
- **Name field** (all three programs): the menu's Name shows the cartridge's
  title only. Colour cartridges showed a stray "À" at the end (the Game Boy
  Color flag), and some showed the bytes after the title (Donkey Kong Country:
  "DK COUNTRY BDDE").

**Upgrading from 2.6**: unpack over it. AmiGameBoy.config and the saves are
kept. The RtgMode line is added the first time a mode is picked.

**Requirements**: as 2.6. AGA and AmigaOS 3.0 or later. AGA 030: 68020 or
better, a 68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG
also needs Picasso96 and a 16-bit screen mode. Memory: about four times the
cartridge's size plus 256 KB.

**Known issues**: none.

**Tried on real hardware**: an A1200 with a PiStorm (AGA and RTG, HDMI 1080p
60): the RTG mode choice (960x540 picked, kept after Save Prefs and a
restart); the big menu's title gadgets, layout and Display menu; Shantae on
AGA and RTG from the logo to the inventory, with a battery save; Petris,
Infinity and Wario Land 3 with the LCD status fix; the Name field.

**Tested in WinUAE**: the RTG mode choice (Shell word, ToolType, config, a mode
that fails to open, Super Game Boy border in a chosen mode); the menus at 1080
and 720; Donkey Kong Country, Shantae and other 4 MB cartridges; with the new parts
left out the programs are byte for byte those of 2.6.

**Install**: unpack AmiGameBoy-2.7.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu); Multivac (icons and graphics in
Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.7.lha: 8da52a440b35b830993cdd3121287a6861e012a3c70bccb42d89da239eb4a57c

## 2.6

AmiGameBoy 2.6, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**New**
- **60 Hz by default** (all three programs): the menu's Screen setting has
  three choices: NTSC (60Hz), the new default, plays at full speed with one
  picture for each screen frame, for HDMI and modern displays; PAL (50Hz) is
  2.5's timing, for 15 kHz CRTs that don't take 60 Hz; PAL Smooth gives even
  motion on a 50 Hz screen at about 84% speed. Kept in AmiGameBoy.config as
  Pacing = 60 Hz | 50 Hz | Smooth (written when you change it).
- **Super Game Boy on the AGA program**: cartridges made for the Super Game
  Boy show its colours and border on the AGA screen too, as on RTG, with the
  same Super Game Boy tick in the Options menu. AGA 030 stays mono.
- **Scanline styles** (RTG): seven settings, the same as in the other
  community emulators: Off, Hard 25%, Hard 50%, Hard 75%, Blended light,
  Blended and Blended strong. Scanlines On/Off plus a Style choice, in the
  Options menu and the big menu (Style takes the place of the classic menu's
  Refresh row). Config: Scanlines = On | Off and ScanlineStyle = 25 | 50 | 75 |
  blendlight | blend | blendstrong. Scanlines cover the game only, not the
  bezel or the Super Game Boy border.
- **Wzonka-Lad 1.12 fixes**: Ville Helin's latest processor, timer,
  interrupt and sound fixes (AGA and RTG; AGA 030 without the new timer, which
  costs too much on a 68030). blargg's cpu_instrs, instr_timing and dmg_sound
  tests now pass.

**Fixes**
- **Castlevania Legends** (Super Game Boy, AGA and RTG): the picture went
  black about ten seconds into stage 1. The game's sound code writes to the
  pad register in a way that looks like an empty Super Game Boy packet, which
  was run as a one-byte one and blacked the palette. Empty packets are now
  ignored, as on the real Super Game Boy. In since 2.3.

**Upgrading from 2.5.1**: unpack over it. AmiGameBoy.config and the saves are
kept. A file without a Pacing line plays at 60 Hz: pick PAL (50Hz) in the menu
for a 50 Hz CRT.

**Requirements**: as 2.5.1. AGA and AmigaOS 3.0 or later. AGA 030: 68020 or
better, a 68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG
also needs Picasso96 and a 16-bit screen mode. The RTG program can't choose
the HDMI rate: on a PiStorm it is set at boot in the Emu68 config.txt.

**Known issues**: none.

**Tried on real hardware**: an A1200 with a PiStorm (AGA, AGA 030 and RTG,
HDMI 1080p 60): Castlevania Legends, Arcade Classic No. 1 and Super Mario Land
2 with the Super Game Boy on AGA and RTG; the three Screen choices and the
setting kept after a restart; the seven scanline styles, kept after a
restart; Wario Land 3 in colour on AGA; Link's Awakening DX in Super Game Boy
mode on RTG; Dangerous Demolition in colour on RTG; Super Mario Land 2 on AGA
030.

**Tested in WinUAE**: blargg and mooneye test ROMs; dmg_sound 12/12 on AGA and
RTG; the Super Game Boy cartridges of 2.5.1; with the new parts left out the
programs are byte for byte those of 2.5.1.

**Install**: unpack AmiGameBoy-2.6.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine and its 1.12 fixes) and z00p (community
version, sound, Game Boy Color, Super Game Boy, big menu); Multivac (icons and
graphics in Juan's original), Ventzislav Tzvetkov (later small fixes to
Wzonka-Lad), Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.6.lha: 0a410191d727e0c077f4c006773effe104228962e5048cdcd206d7f162781d00

## 2.5.1

AmiGameBoy 2.5.1, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

A bug-fix release: two fixes, everything else as in 2.5.

**Fixes**
- **Super Game Boy colours** (RTG): a cartridge that changes the screen
  settings partway down the picture while it sends its Super Game Boy colours
  had them read from the wrong place, so its screen went black after the
  logo. They are now read row by row with the settings each row was shown
  with. Arcade Classic No. 1 (Asteroids and Missile Command) shows its title,
  border and colours. Not new in 2.5: 2.4 did the same.
- **Long file names** (AGA, AGA 030 and RTG): picking a cartridge whose file
  name has 65 or more characters wrote past a buffer in the menu, and the next
  Insert crashed with error 80000004 (or hung). The name is now cut to 64
  characters for that check. The bug dates from Juan's original menu.

**Upgrading from 2.5**: unpack over it. AmiGameBoy.config and the saves are
kept.

**Requirements**: as 2.5. AGA and AmigaOS 3.0 or later. AGA 030: 68020 or
better, a 68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG
also needs Picasso96 and a 16-bit screen mode.

**Known issues**: none.

**Tried on real hardware**: an A1200 with a PiStorm (RTG, 1080p): Arcade
Classic No. 1 with its border and colours, Surround Auto and Scanlines On; then
Teenage Mutant Ninja Turtles (a 67-character file name) and Arcade Classic No.
1 again in the same session, which crashed in 2.5 and loads in 2.5.1.

**Tested in WinUAE**: eight other Super Game Boy cartridges look the same as in
2.5; the long-name crash and its fix with both Turtles games; with the fixes
left out the programs are byte for byte those of 2.5.

**Install**: unpack AmiGameBoy-2.5.1.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu); Multivac (icons and graphics in
Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.5.1.lha: 25698f4ba312fda3795ebd2ae94ee9015f72bc82822e5516b2364db39bcf95ed

## 2.5

AmiGameBoy 2.5, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Three programs** (as in 2.4)
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50.
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen, with the
  Super Game Boy.

**What is new** (RTG)
- **Big menu**: with a 1920x1080 Picasso96 mode (else 1280x720) the menu opens
  on a screen of that size: Juan's layout in a 4:3 area at the top, drawn at
  the screen's own sharpness, with a clear font and a redrawn logo and
  controller pictures. With neither mode, or with the line Menu = Classic in
  AmiGameBoy.config, the menu is as in 2.4. Games use the same screen modes as
  before.
- **Surround and Scanlines in the menu** (big menu): the Emulation Speed box
  (never active) is gone; Screen Options has Surround (Off / Bezel / Auto) and
  Scanlines (Off / On). Off: no bezel, no Super Game Boy. Bezel: the bezel,
  Super Game Boy off. Auto, the default: Super Game Boy cartridges with their
  own border and colours, the rest with the bezel. Both follow the Options menu
  and are kept in the Bezel and Super Game Boy lines of AmiGameBoy.config.
- **Options menu ticks in step** (big menu): ticking Super Game Boy ticks Bezel;
  unticking Bezel unticks Super Game Boy.
- **Joy type remembered**: picking a Joy type writes the line
  "Joy type = Amiga JoyStick | Keyboard Only | CD32 Joypad | Standard Joypad" to
  AmiGameBoy.config at once. At start that line wins over S:AmiGameBoy.prefs.
  Save Prefs works as before. Big and classic menu.
- **AGA and AGA 030**: unchanged from 2.4 apart from the version text.

**Upgrading from 2.4**: unpack over it. AmiGameBoy.config and the saves are
kept. A config with Super Game Boy = Auto and Bezel = Off shows as Surround
Auto in the big menu, with the bezel on.

**Requirements**: as 2.4. AGA and AmigaOS 3.0 or later. AGA 030: 68020 or
better, a 68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG
also needs Picasso96 and a 16-bit screen mode. Big menu: a 1920x1080 or
1280x720 Picasso96 mode and the graphics memory for a screen of it.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer. The Super Game Boy's own sound; players 3 and 4 in its multi-player
games. AGA 030 refuses colour-only cartridges and runs dual-mode ones in mono.
AGA: more than 255 colours in one picture are capped (rare).

**Known issues**: none.

**Tried on real hardware**: an A1200 with a PiStorm (RTG), test builds of this
menu at 1920x1080 and 1280x720, both opening cleanly. With Wario Land II and
Tetris: the layout, Surround (Off, Bezel, Auto), Scanlines and the Options menu
ticks, with the settings kept after a restart.

**Tested in WinUAE** (RTG): Joy type kept in AmiGameBoy.config and read back at
start (1920x1080 and 1280x720); the 1280x720 menu when there is no 1920x1080
screen; the menu clicks, Options menu picks and config lines of the layout.

**Install**: unpack AmiGameBoy-2.5.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy, big menu); Multivac (icons and graphics in
Juan's original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.5.lha: d36f7075b5204b73e9f720569292920f94b2401d01a9a341d8eb42fd1777a309

## 2.4

AmiGameBoy 2.4, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Three programs** (as in 2.3)
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50.
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen, with the
  Super Game Boy.

**What is new**
- **Player 2 in two-player Super Game Boy games** (RTG): once a game asks for
  two pads (Wario Blast, Bomberman GB and others), player 2 is read from port 1,
  the mouse port: a CD32 pad or a joystick (fire = A, second button = B, CD32
  buttons as set for player 1). Player 1 stays on port 2 and the keyboard.
  Unplug the mouse first, or player 2 drifts.
- **"Pad 2 = CD32 pad | KTRL CD32+"** in AmiGameBoy.config: how the pad in port 1
  is read, as the Pad line does for port 2. Without the line, CD32 pad; add
  Pad 2 = KTRL CD32+ for a Mega Multi or similar adapter.
- **AGA and AGA 030**: unchanged from 2.3 apart from the version text.

**Upgrading from 2.3**: unpack over it. AmiGameBoy.config and the saves are
kept.

**Requirements**: as 2.3. AGA and AmigaOS 3.0 or later. AGA 030: 68020 or
better, a 68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG
also needs Picasso96 and a 16-bit screen mode.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer. The Super Game Boy's own sound; players 3 and 4 in its multi-player
games. AGA 030 refuses colour-only cartridges and runs dual-mode ones in mono.
AGA: more than 255 colours in one picture are capped (rare).

**Known issues**: none.

**Tested** on an A1200 with a PiStorm (RTG): a two-pad test cartridge with a
KTRL CD32 pad in port 1 and a PlayStation pad on a CD32 adapter in port 2, a
two-player battle in Wario Blast, Link's Awakening DX in one player. In WinUAE
(RTG): the Super Game Boy test cartridge (27/27), Pokémon Red and Yellow, Link's
Awakening DX, Mole Mania (option on and off), GB Corp, Wario Blast and KOF '95
give the same pictures as 2.3; the Pad 2 line.

**Install**: unpack AmiGameBoy-2.4.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy); Multivac (icons and graphics in Juan's
original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.4.lha: c8f7d5005c8782e1d2669a4b3a9cf477f0cebc255d7e51b2b09455367b0e4274

## 2.3

AmiGameBoy 2.3, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color, Super Game Boy). Also on
Aminet: misc/emu/AmiGameBoyCE.lha.

**Three programs** (as in 2.2)
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50.
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen, now with
  the Super Game Boy.

**What is new**
- **Super Game Boy** (RTG only): cartridges made for the Super Game Boy show
  its colours and its border. The whole border is on the screen; the game is
  drawn a size smaller where it would not fit. The border takes the place of
  the screen surround.
- **Options menu**: a "Super Game Boy" tick (ticked = Auto, the default;
  unticked = Off, the plain Game Boy look). It writes
  "Super Game Boy = Auto|Off" in AmiGameBoy.config and counts from the next
  Power ON.
- **Game Boy and Game Boy Color cartridges** with Super Game Boy extras run as
  a real Super Game Boy runs them: in mono, with its colours and border. Untick
  Super Game Boy to play them as a Game Boy Color game.
- **AGA and AGA 030**: unchanged from 2.2 apart from the version text.

**Upgrading from 2.2**: unpack over it. AmiGameBoy.config and the saves are
kept. A 2.2 file has no Super Game Boy line, so Auto; the menu tick adds it.

**Requirements**: AGA and AmigaOS 3.0 or later. AGA 030: 68020 or better, a
68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG also needs
Picasso96 and a 16-bit screen mode. Memory: about twice the cartridge's size
plus 256 KB; the RTG program about 100 KB more than in 2.2.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer. The Super Game Boy's own sound. AGA 030 refuses colour-only cartridges
and runs dual-mode ones in mono. AGA: more than 255 colours in one picture are
capped (rare).

**Known issues**
- Two-player Super Game Boy games read player 2 as nothing pressed.

(GB Corp, listed here at release, works with Super Game Boy on: the white
screen was the game's own pause between screens, caught in a test grab.)

**Tested** on an A1200 with a PiStorm (RTG): our own Super Game Boy test
cartridge, Wario Land II, the Options menu tick. In WinUAE (RTG): the test
cartridge (27 scenes, every picture as modelled from the Pan Docs description),
Pokémon Red and Yellow, Donkey Kong '94, Kirby's Dream Land 2, Mole Mania,
Link's Awakening DX, Tetris DX and Sam Mallard; Mole Mania with the option off;
Game Boy Color games. Super Game Boy off costs no measurable speed.

**Install**: unpack AmiGameBoy-2.3.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color, Super Game Boy); Multivac (icons and graphics in Juan's
original), Ventzislav Tzvetkov (later small fixes to Wzonka-Lad),
Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.3.lha: 79617eb7510bbc4aca2610f18d88dc3617fc96368d4f4a5a3bff96c207236587

## 2.2

AmiGameBoy 2.2, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color). Also on Aminet:
misc/emu/AmiGameBoyCE.lha.

**Three programs** (as in 2.1)
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50.
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen.

**What is new**
- **Processor**: the CPU fixes of Wzonka-Lad 1.10 and 1.11 by Ville Helin:
  DAA, the half-carry flag of ADD HL and CCF, the flags of ADD SP and LD HL,SP+e,
  and the one-instruction delay after EI. Blargg's cpu_instrs now fails only
  test 02 (the timer), down from six; Mooneye's daa and rapid_di_ei pass. No
  speed cost on a 68030/50.
- **Fixed**: a black band between the stage and Mega Man V's panel while it
  slides up or down (AGA and AGA 030).
- **Fixed**: a two-button pad with Joy type set to Standard Joypad could send
  the game back to the menu now and then (issue #8). With Standard Joypad a
  CD32 pad read now only counts when the pad identifies itself; CD32 pads keep
  working with that setting. The other Joy types read the pad as 2.1 did.

**Upgrading from 2.1**: unpack over it. AmiGameBoy.config and the saves are
kept.

**Requirements**: AGA and AmigaOS 3.0 or later. AGA 030: 68020 or better, a
68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG also needs
Picasso96 and a 16-bit screen mode. Memory: about twice the cartridge's size
plus 256 KB.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer, Super Game Boy features. AGA 030 refuses colour-only cartridges and
runs dual-mode ones in mono. AGA: more than 255 colours in one picture are
capped (rare).

**Known issues**: none.

**Tested** on an A1200 with a PiStorm (AGA, AGA 030 and RTG) and in WinUAE
(68020 and 68030 settings): the Top 50 and Top 30 game sets, the Game Boy test
ROMs and 12 games compared frame by frame with Mesen.

**Install**: unpack AmiGameBoy-2.2.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine, and the 1.10/1.11 CPU fixes in this
release) and z00p (community version, sound, Game Boy Color); Multivac (icons
and graphics in Juan's original), Ventzislav Tzvetkov (later small fixes to
Wzonka-Lad), Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.2.lha: dbcfb030792dd67d61ad8305e04c259d0ee5f68647c03ac304f2724bb751a959

## 2.1

AmiGameBoy 2.1, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. By Juan Antonio Gómez Gálvez
(AmiGameBoy: menu and display), Ville Helin (Wzonka-Lad: the Game Boy engine)
and z00p (community version: sound, Game Boy Color). Also on Aminet:
misc/emu/AmiGameBoyCE.lha.

**Three programs** (as in 2.0)
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50.
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen.

**What is new**
- **Colours**: Game Boy Color games show LCD colours by default, softened as
  the Game Boy Color's own screen showed them. `Colours = Raw` in
  AmiGameBoy.config shows them as the game sets them.
- **Options menu**: LCD Colours tick in AGA and RTG; Bezel and Scanlines ticks
  in RTG. A tick changes the line in AmiGameBoy.config.
- **Sound**: the four channels at the Game Boy's own balance, quieter than 2.0
  and level with other Amiga emulators.
- **Speed**: Final Fantasy Legend II and Mega Man V faster on a 68030/50.
- **Pad test**: PadTest.gb, beside the programs, shows each Game Boy button as
  the emulator sees it (keyboard, joystick or CD32 pad).
- **Fixed**: the light line at the left edge of the AGA picture (mono and
  colour); Dangan GB2's first stage.
- **Credits**: Juan Antonio Gómez Gálvez, Ville Helin and z00p alike in the
  screen title and the main window; Wzonka-Lad credited to its author, Ville
  Helin.

**Upgrading from 2.0**: unpack over it. An AmiGameBoy.config from 2.0 has no
Colours line, so colour games start in LCD colours; untick LCD Colours in the
Options menu, or add `Colours = Raw`, for 2.0's colours.

**Requirements**: AGA and AmigaOS 3.0 or later. AGA 030: 68020 or better, a
68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG also needs
Picasso96 and a 16-bit screen mode. Memory: about twice the cartridge's size
plus 256 KB.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer, Super Game Boy features. AGA 030 refuses colour-only cartridges and
runs dual-mode ones in mono. AGA: more than 255 colours in one picture are
capped (rare).

**Known issues**: none.

**Tested** on an A1200 with a PiStorm (AGA, AGA 030 and RTG) and in WinUAE
(68020 and 68030 settings).

**Install**: unpack AmiGameBoy-2.1.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin (Wzonka-Lad: the Game Boy engine) and z00p (community version, sound,
Game Boy Color); Multivac (icons and graphics in Juan's original), Ventzislav
Tzvetkov (later small fixes to Wzonka-Lad), Afrotechmods / FAmiga (CD32 pad
read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.1.lha: 67996252a695b615ad3b380291750dd212d3efaf745cb6686c0d340876a7d6ae

## 2.0

AmiGameBoy 2.0, community version: a Game Boy and Game Boy Color emulator for AGA
Amigas, on the AGA screen or a graphics board. Juan Antonio Gómez Gálvez's
AmiGameBoy (menu and display) with the Game Boy engine of Wzonka-Lad by Ville
Helin and Ventzislav Tzvetkov. Also on Aminet: misc/emu/AmiGameBoyCE.lha.

**Three programs**
- **AGA**: Game Boy and Game Boy Color on the AGA screen, for fast machines
  (PiStorm, BigMig, 68060 cards).
- **AGA 030**: Game Boy only, for an A1200 with a 68030/50 (in place of 1.0's AGA).
- **RTG**: Game Boy and Game Boy Color on a 16-bit Picasso96 screen.

**What is new**
- **Game Boy Color**: colour-only and dual-mode cartridges play in colour in AGA
  and RTG.
- **RTG**: screen mode picked automatically, picture at the largest whole scale.
  Settings in AmiGameBoy.config: `Bezel = On` (screen surround, default on),
  `Blend = On` (LCD blend, steadies flickering sprites, default on),
  `Scanlines = Off` (default off).
- **Saves**: battery saves of up to 128 KB (e.g. Last Crown Warriors).
- **CD32 pad**: a steadier read (all buttons solid on a KTRL CD32), and
  `Pad = KTRL CD32+` in AmiGameBoy.config for pads and adapters whose buttons
  flicker or drop out (e.g. a Mega Multi adapter in CD32 mode). Read based on
  FAmiga's, by Afrotechmods.
- **Fixed**: Infinity now runs (it needs Game Boy Color); Chantey's intro band
  and house room; Last Crown Warriors' story pages (black, as on the hardware);
  the menu's cartridge info reads the whole header; the Help page shows the pad
  layout in use; "(GPL-2)" in the menu.
- **Sound**: a wave-channel note restarts from the start of its waveform, as on
  the Game Boy (AGA and RTG).
- **Insert requester**: wider.

**Requirements**: AGA and AmigaOS 3.0 or later. AGA 030: 68020 or better, a
68030/50 for full speed. AGA and RTG: a PiStorm-class machine; RTG also needs
Picasso96 and a 16-bit screen mode. Memory: about twice the cartridge's size
plus 256 KB.

**Not supported**: cartridges over 2 MB, the link cable, the Game Boy Camera and
Printer, Super Game Boy features. AGA 030 refuses colour-only cartridges and
runs dual-mode ones in mono. AGA: more than 255 colours in one picture are
capped (rare).

**Known issues**
- Final Fantasy Legend II and Mega Man V run slower on a 68030/50.
- AGA and AGA 030: a thin light line can show down the left edge of the picture
  (cosmetic).

**Tested** on an A1200 with a PiStorm (AGA and RTG; KTRL CD32 and Mega Multi
pads) and in WinUAE (68020 and 68030 settings).

**Install**: unpack AmiGameBoy-2.0.lha and start AGA, AGA 030 or RTG in the
AmiGameBoy drawer. Upgrading from 1.0: unpack over it; on a 68030/50 start AGA
030 from now on. ReadMe.txt and AmiGameBoy.guide have the keys, the pad, the
settings and the saves. No games are included: use cartridge images you may
legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin and Ventzislav Tzvetkov (Wzonka-Lad: the Game Boy engine), Multivac (icons
and graphics in Juan's original), z00p (community version, sound, Game Boy
Color), Afrotechmods / FAmiga (CD32 pad read).

**Problems**: please open an issue with the game, the program (AGA, AGA 030 or
RTG), your machine and what you saw.

SHA-256 of AmiGameBoy-2.0.lha: 11e6a7e0993a5b602079b89e562cebd182ec1fff9e91e98497d90b7b41a1c62a

## 1.0

AmiGameBoy 1.0, community version: a Game Boy emulator for AGA Amigas, for an
A1200 with a 68030/50 and faster machines. Juan Antonio Gómez Gálvez's
AmiGameBoy (menu and display) with the Game Boy engine of Wzonka-Lad by Ville
Helin and Ventzislav Tzvetkov. Also on Aminet: misc/emu/AmiGameBoyCE.lha.

**What is new**
- **Engine**: Wzonka-Lad's Game Boy engine runs the games behind Juan's menu and
  AGA display. One program, AGA.
- **Sound**: four channels on Paula.
- **Cartridges**: MBC1, MBC2, MBC3 and MBC5 up to 2 MB. Battery saves in a .sav
  file beside the cartridge.
- **Controls**: keyboard, joystick and CD32 pad together. Pad defaults: red A,
  blue B, green B, yellow Select, play Start; a shoulder button with play goes
  back to the menu. Buttons editable in AmiGameBoy.config.
- **Starting**: Shell (`AGA game.gb`), project icons, or Insert in the menu. The
  Insert requester lists cartridges and drawers only.
- **Display**: palettes that change down the screen are followed line by line.
- **Speed**: waiting loops in games are skipped, for the 68030/50.
- **Source**: included, GPL-2.

**Requirements**: AGA, 68020 or better (68030/50 or faster recommended), about
twice the cartridge's size plus 256 KB of memory, AmigaOS 3.0 or later.

**Not supported**: Game Boy Color-only cartridges (refused with a message), the
colour mode of dual-mode cartridges (they run in mono), the link cable, Super
Game Boy features.

**Known issues**
- Infinity hangs before its title.
- Last Crown Warriors: the story pages show a grey background (cosmetic).
- Chantey: a white band in the intro (cosmetic).
- Final Fantasy Legend II and Mega Man V run slower on a 68030/50.
- Cartridges with a 128 KB save (e.g. Last Crown Warriors) are untested.

**Tested** on an A1200 with a PiStorm and in WinUAE (68020 and 68030 settings).

**Install**: unpack AmiGameBoy-1.0.lha, start AGA in the AmiGameBoy drawer.
ReadMe.txt and AmiGameBoy.guide have the keys, the pad and the saves. No games
are included: use cartridge images you may legally have.

**Credits**: Juan Antonio Gómez Gálvez (AmiGameBoy: menu and display), Ville
Helin and Ventzislav Tzvetkov (Wzonka-Lad: the Game Boy engine), Multivac (icons
and graphics in Juan's original), z00p (community version, sound).

**Problems**: please open an issue with the game, your machine and what you saw.

SHA-256 of AmiGameBoy-1.0.lha: 2b09d30fa7e22595a83dfb1f6f985e047dc24aeae53d8e478b2b408f74b7e42c
