# AmiGameBoy

**AmiGameBoy 3.2.1, community version** (1 January 2027). Download: the LhA archive on the [Releases](https://github.com/z00p/AmiGameBoy/releases) page, or Aminet misc/emu/AmiGameBoyCE.lha.

AmiGameBoy is a Game Boy and Game Boy Color emulator for AGA Amigas, in
68020+ assembly. It plays .gb and .gbc cartridges with sound, battery
saves and a CD32 pad, on the AGA screen or on a graphics board (RTG).

It is by Juan Antonio Gómez Gálvez, Ville Helin and z00p: Juan's
AmiGameBoy (menu and display), Ville's Game Boy engine Wzonka-Lad, and
z00p's community version that joins them, with sound and Game Boy Color.
While a game runs it takes over the machine.

## Which icon to start
There are three programs. All three have the same menu.

```
  AGA       Game Boy and Game Boy Color on the AGA screen, and the
            Super Game Boy's colours and borders. For fast machines:
            PiStorm, BigMig, 68060 cards.
  AGA 030   Game Boy only, on the AGA screen. For an A1200 with a
            68030/50 and other machines too slow for colour.
  RTG       Game Boy and Game Boy Color on a graphics board (a 16-bit
            Picasso96 screen mode), with a screen surround, the Super
            Game Boy's colours and borders, and a big menu on 1920x1080
            and 1280x720 screens. For PiStorm RTG, BigMig and other
            graphics boards.
```

AGA and RTG can play their sound through AHI instead of Paula, in
stereo: a choice in the Sound menu (see Sound menu below). There is no
separate AHI program any more.

Mono cartridges look the same in AGA and AGA 030 (Juan's display);
RTG draws them in the menu's palette. Coming from 1.0 on a 68030/50:
AGA 030 is the program to start now (AGA is the colour one).

## Requirements
- An AGA Amiga (A1200, A4000 or an AGA FPGA core) with AmigaOS 3.0 or
  later.
- A 68020 or better. AGA 030: a 68030 at 50 MHz or faster for full
  speed. AGA and RTG: a much faster machine (a PiStorm runs colour
  games at full speed).
- RTG: Picasso96 and a 16-bit screen mode. The program picks the mode
  itself (960x540 first, then 640x480, then the smallest that fits),
  or plays in the one picked in Display > RTG mode (see The menu).
  The big menu needs a 1920x1080 or 1280x720 Picasso96 mode and the
  graphics memory for a screen of it; without them the menu is the
  classic one.
- Sound Output AHI (AGA and RTG): AHI 4 or later (ahi.device) with a
  driver for your sound output, such as Emu68's HDMI audio driver on a
  PiStorm, and a 68040 or 68060.
- Memory: about four times the size of the cartridge plus 256 KB, fast
  RAM for preference (a 1 MB cartridge needs about 4.3 MB free, a 4 MB
  one about 16.5 MB). The RTG program takes about 100 KB more.
- asl.library (part of AmigaOS).

## Starting a game
Workbench: start one of the programs. In the menu choose Insert, pick a
cartridge, then Power ON. The Insert requester lists drawers and .gb /
.gbc files only; change the pattern in the requester to see other names.
If the drawer it remembers has gone, it opens in the drawer named by
the icon's GAMES ToolType (GAMES=Work:GameBoy, say), else in the
program's own drawer.

Shell: AGA game.gb (or AGA 030 or RTG; put the name in quotes when it
has a space: "AGA 030" game.gb). RTG also takes RTGMODE=AUTO,
RTGMODE=800x600 or RTGMODE=$<ModeID> on the line or as a ToolType of
the icon: the screen mode games play in, which wins over the RtgMode
line. AGA and RTG also take AHIMODE (see Sound menu below).

Project icons: give a cartridge an icon whose default tool is one of
the programs (with its path); a double click then starts the game.

Esc goes back to the menu, Continue carries on with the game. No games
are included: use cartridge images you may legally have.

## Sound menu
The Sound menu (all three programs; after Options, before Display in
RTG) has Juan's Sound Emulation item, moved from Options, then:

Sound Output:
```
  Paula   the Amiga's own sound chip, as always. The default.
  AHI     the sound goes through AHI, to an AHI sound card or the
          PiStorm's HDMI audio. The game's four channels are mixed in
          stereo, each on the side the game puts it. Greyed below a
          68040, and always in AGA 030.
```

AHI Mode (greyed while Sound Output is Paula):
```
  The first line shows the mode, such as "AHI: UAE :16 bit HIFI
  Stereo++", or "AHI default" for AHI Prefs' default mode.
  Pick AHI Mode...   AHI's mode requester. Picking a mode also sets
                     Sound Output to AHI.
  Automatic          the default mode in AHI Prefs.
```

Tip: with the PiStorm's HDMI audio the low latency mode plays more
smoothly. Automatic picks it unless AHI Prefs says otherwise.

AHI on the AGA screen is untested. With the PiStorm's HDMI sound (Emu68
HDMI modes) it's only heard if the AGA picture also goes out through
that HDMI; other AHI drivers (WinUAE, sound cards) play as normal. With
an Emu68 HDMI mode the AGA program says so in a requester when you
choose AHI or a mode, and its window title reads "Sound: AHI (AGA:
heard only with the AGA picture on the PiStorm HDMI)".

Changes take effect at the next Power ON or Continue. Save Prefs keeps
them (in S:AmiGameBoy.prefs; files from older versions load as Paula).

AHIMODE, on the Shell line or as a ToolType of the icon, wins over the
saved choice; a menu choice replaces it until the program quits:
```
  AHIMODE=OFF          Paula
  AHIMODE=AUTO         AHI, AHI Prefs' default mode
  AHIMODE=$001A0000    AHI, the mode with that ID (hex; 0x001A0000 too)
```
A mode that no longer exists gives the saved mode, then the default.

After a game the menu window's title says what the sound played on
when AHI was chosen:
```
  Sound: AHI: <mode name>     (on AGA with an Emu68 HDMI mode, the
                              title quoted above)
  Sound: Paula (no ahi.device)          AHI isn't installed.
  Sound: Paula (the AHI mode didn't open)
                                        the mode won't open, or another
                                        program has it.
  Sound: Paula (AHI stopped, Paula took over)
                                        the AHI driver stopped during
                                        the game.
  Sound: Paula (AHI mode too slow: pick a low latency mode)
                                        the mode mixed in large bursts
                                        and the sound dropped out.
  Sound: Paula (AHI needs a 68040 or 68060)
  Sound: Paula (an AHI Paula mode: Paula plays direct)
                                        the mode was one of AHI's own
                                        Paula modes, so the game played
                                        on Paula without going through
                                        AHI.
```

The mix costs about 2 to 5% of the time of a frame on a fast 68040
(measured in WinUAE).

## Controls
Keyboard (always active):
```
  Cursor keys                Up, Down, Left, Right
  Left Amiga or Left Shift   A
  Left Alt or Space          B
  Del                        Select
  Help                       Start
  Esc                        back to the menu
```

Joystick in port 2: fire = A, second fire = B. Use the keyboard for the
other buttons. With a two-button joystick or pad, set Joy type to
Standard Joypad in the menu: the second fire can then never be taken
for CD32 pad buttons. A CD32 pad still works with that setting; if a
pad adapter loses its buttons with it, pick another Joy type. The RTG
program remembers the Joy type you pick (see the settings file).

CD32 pad in port 2:
```
  Red      A
  Blue     B
  Green    B
  Yellow   Select
  Play     Start
  A shoulder button held with Play goes back to the menu.
```

## The settings file
Each program writes the file AmiGameBoy.config beside itself the first
time it starts, and reads it each time it starts. Edit it with any text
editor; delete it to get the defaults back. LCD Colours and Super Game
Boy are in the AGA program's Options menu too, and in the RTG program's
Display menu with Bezel, Scanlines, Scanline style and RTG mode: a tick
there changes the line in the file (the bezel shows from the next
Continue, Super Game Boy from the next Power ON). In the RTG big menu,
Surround, Scanlines and Style in Screen Options set the same lines (see
The menu). The menu's Screen setting writes the Pacing line. One
setting per line:

```
  Pacing = 60 Hz  all programs. 60 Hz plays at full speed with one
                 picture for each screen frame (HDMI, modern screens);
                 on a screen that runs at 60 Hz the RTG program times
                 each picture by the screen itself, so scrolling is
                 even. 50 Hz is the PAL timing of 2.5 and before, for
                 15 kHz CRTs that don't take 60 Hz. Smooth gives even
                 motion on a 50 Hz screen at about 84% speed. The
                 menu's Screen setting: NTSC (60Hz), PAL (50Hz), PAL
                 Smooth. No line: 60 Hz.
```

```
  Red = A        what a pad button does. Buttons: Red, Blue, Green,
                 Yellow, L, R, Play. Choices: A, B, Select, Start, Up,
                 Down, Left, Right, Nothing.
  Pad = CD32 pad how the CD32 pad is read. CD32 pad is the usual way;
                 KTRL CD32+ is another way for pads and adapters whose
                 buttons flicker or drop out with the first.
  Pad 2 = CD32 pad  AGA and RTG, two-player Super Game Boy games:
                 the same choice for the pad in port 1 (player 2). Not
                 in the file unless you add it; without it, CD32 pad.
  Blend = On     RTG: each picture mixed with the one before, as the
                 LCD did, so games that flicker sprites look steady.
  Bezel = On     RTG: a screen surround round the picture.
  Scanlines = Off  RTG: On gives the picture scanlines, like a CRT,
                 in the style below. The game only, not the bezel or
                 the Super Game Boy border.
  ScanlineStyle = 50  RTG: 25, 50 or 75 (Hard: the lower part of each
                 Game Boy line darkened by 25, 50 or 75%), blendlight,
                 blend or blendstrong (Blended: each line mixed with the
                 one below, then darkened). Kept while Scanlines is Off.
  Colours = LCD  AGA and RTG, Game Boy Color games: LCD softens the
                 colours as the Game Boy Color's own screen showed
                 them; Raw shows them as the game sets them. A file
                 from 2.0 has no Colours line, so LCD: add the line
                 Colours = Raw to change it.
  Super Game Boy = Auto  AGA and RTG: Auto shows the Super Game Boy
                 colours and border of cartridges made for it; Off
                 gives the plain Game Boy look. A file from 2.2 or
                 before has no such line, so Auto. See Super Game Boy
                 below.
  Super Game Boy Off = Animaniacs  AGA and RTG: that game always starts
                 as a plain Game Boy, whatever the line above says. One
                 game a line, by the name the menu shows for it. A new
                 file has the Animaniacs line.
  Joy type = Keyboard Only  RTG: the menu's Joy type (Amiga JoyStick,
                 Keyboard Only, CD32 Joypad or Standard Joypad). Written
                 when you pick one in the menu; it wins over the one
                 saved by Save Prefs. Without the line, Save Prefs' one.
  Menu = Classic RTG: the classic menu even where the big one would
                 open. Menu = 4:3: the big menu in a 4:3 area in the
                 middle of a wide screen, with dark sides, as in 2.8.
                 Neither is in the file unless you add it.
  RtgMode = Auto RTG: the screen mode games play in. Auto lets the
                 program pick; a mode picked in Display > RTG mode is
                 written as its $ModeID (800x600 works too). RTGMODE=
                 on the Shell line or as a ToolType wins over it.
```

CD32 pads tried on an A1200: a KTRL CD32 with "CD32 pad"; a Mega Multi
adapter in CD32 mode with "KTRL CD32+" (its Start button does not come
through: use Help on the keyboard).

Pad test: PadTest.gb, beside the programs, is a small test cartridge.
Load it from the menu like a game: it lists the Game Boy buttons with
the pad buttons that drive them by default, and each box fills while
the Game Boy sees that button held (keyboard, joystick or pad). If a
pad button flickers or does not fill its box, try the other Pad line.

## Super Game Boy
AGA and RTG programs (not AGA 030). Cartridges made for the Super Game
Boy send it their colours and a border picture; the programs show them
as the Super Game Boy did: the game in its colours, with the border
round it (on RTG in place of the screen surround). The whole border is
on the screen (on RTG the game is drawn a size smaller where it would
not fit).

The Super Game Boy tick is in the Options menu (RTG: Display menu).
Ticked (the default) is Auto; unticked is Off, the plain Game Boy look.
The tick writes the line Super Game Boy = Auto (or Off) in
AmiGameBoy.config and counts from the next Power ON. In the big menu,
Surround sets the bezel and Super Game Boy together (see The menu), and
the ticks keep in step: ticking Super Game Boy ticks Bezel, unticking
Bezel unticks Super Game Boy.

Cartridges made for both the Game Boy and the Game Boy Color that have
Super Game Boy extras run as a real Super Game Boy runs them: in mono,
with its colours and border. Untick Super Game Boy to play them as a
Game Boy Color game.

Two-player Super Game Boy games (Wario Blast, Bomberman GB and others)
read player 2 from port 1, the mouse port: a CD32 pad or a joystick
(fire = A, second button = B). Unplug the mouse first, or player 2
drifts. Player 1 stays on port 2 and the keyboard. With a Mega Multi
or similar adapter in port 1, add the line Pad 2 = KTRL CD32+. Players
3 and 4 read as nothing pressed.

The Super Game Boy's own sound is not played. A few games play their
music only through it (Animaniacs): add a line such as
Super Game Boy Off = Animaniacs to the settings file and that game
starts as a plain Game Boy, with its Game Boy music, while the others
keep the Super Game Boy.

## Battery saves
A game that saves keeps its battery RAM in a .sav file beside the
cartridge, with the cartridge's name (Game.gb, Game.sav). Saves of up
to 128 KB are kept. The file is loaded when the cartridge is inserted.
When you insert another cartridge, eject or quit and the save has
changed, the program asks before it writes the file. So to keep a save:
Esc to the menu, then Quit, Insert or Eject, and answer Save. Don't
switch off or reset from inside a game.
If the file can't be written (a full or write-protected disk), a message
says so, the old .sav stays as it was and the cartridge stays in. Make
room and save again. A .sav that is protected against writing is left
alone, with the same message.
While it saves, the program keeps the old file until the new one is
complete, under a name like AmiGameBoy.1a2b3c4d.old (.tmp for
the new one). They are gone again when it is done. If the power went or
a drive dropped out in that moment, leave them there: the save is put
right when you next insert the cartridge.

## The menu
LCD fade is the choice of palette for mono games: Grey, Green, Blue or
Red. Save Prefs writes the settings to S:AmiGameBoy.prefs.

Display menu (RTG): the picture settings, after the Options menu:
Black Border, Screen mode on Exit and Video Emulation (Juan's, greyed
as in his original); LCD Colours and Super Game Boy; Bezel, Scanlines
and Scanline style; RTG mode. The AGA programs keep these in the
Options menu.

RTG mode (Display menu): the screen mode games play in. The item shows
the mode in use, or Automatic. Pick mode... opens a screen mode
requester with the modes the program can use; Automatic goes back to
the program's own choice (960x540 first, then 640x480, then the
smallest that fits). The choice is written to AmiGameBoy.config at once
(RtgMode line) and used the next time the game screen opens. A mode
that will not open is passed over for Automatic, and the menu's screen
title says so.
The menu itself keeps its own screen.

Big menu (RTG): with a 1920x1080 Picasso96 mode, else a 1280x720 one,
the RTG program opens the menu on a screen of that size: the same menu
across the whole width of the screen, drawn at the screen's own
sharpness with a clear font and a redrawn logo and controller pictures.
The boxes get wider; the text and pictures keep their size and sit in
the middle of their boxes, and the labels beside the settings start at
the left of their group. The line Menu = 4:3 in AmiGameBoy.config
gives the old layout instead: a 4:3 area in the middle of the screen
with dark sides (painted dark again when a requester that was over
them closes). Games play in the mode set by RTG mode (above).
Without either mode, or with the line Menu = Classic, the menu is the
classic one. The mouse pointer keeps its normal size (small at
1920x1080).

The big menu's Screen Options has these settings in place of the
Emulation Speed box (never active):
```
  Surround   Off: no bezel and no Super Game Boy, the plain Game Boy
             look. Bezel: the screen surround, Super Game Boy off.
             Auto (the default): cartridges made for the Super Game
             Boy with its colours and border, the rest with the bezel.
             Kept as the Bezel and Super Game Boy lines of
             AmiGameBoy.config (Off: both Off; Bezel: Bezel = On and
             Super Game Boy = Off; Auto: Bezel = On and Super Game
             Boy = Auto). A file with Super Game Boy = Auto and
             Bezel = Off shows as Auto, with the bezel on.
  Scanlines  Off or On, the Scanlines line.
  Style      the scanline style (Hard 25%, 50%, 75%, Blended light,
             Blended, Blended strong), the ScanlineStyle line.
```
All three keep in step with the Display menu. In the RTG classic menu,
Scanline style is in the Display menu and Style takes the place of the
Refresh row. The big menu's windows have full-size close and depth
gadgets in their title bars.

Joy type (RTG, big and classic menu): the one you pick is kept at once
in AmiGameBoy.config (Joy type line) and comes back the next time the
program starts, without Save Prefs.

## Not supported
- AGA 030: Game Boy Color-only cartridges (refused with a message);
  dual-mode cartridges run in mono.
- Cartridges over 8 MB: refused.
- The link cable, the Game Boy Camera and the Game Boy Printer.
- AGA 030: Super Game Boy features. AGA and RTG: the Super Game Boy's
  own sound, and players 3 and 4 in its multi-player games. A few
  games play their music only on the Super Game Boy (Animaniacs): with
  Super Game Boy unticked they play it as on a Game Boy.
- From the original menu, not connected in this version: frozen games
  (snapshots), cheats and the monitor. Keyboard, joystick and CD32 pad
  are always active, whatever the Joy type (Standard Joypad: see
  Controls above).
- AGA: a picture with more than 255 colours at once loses some (rare).
- MBC3 cartridges with a clock: the clock runs, but it starts at zero
  each Power ON. The .sav file holds the game's save, not the time.
Cartridge types MBC1, MBC2, MBC3 and MBC5 are handled.

## Credits
- Juan Antonio Gómez Gálvez: AmiGameBoy, the menu and the display.
- Ville Helin: Wzonka-Lad, the Game Boy engine.
- z00p: the community version, sound, Game Boy Color, Super Game Boy.
- Multivac: icons and graphics in Juan's original.
- Ventzislav Tzvetkov: later small fixes to Wzonka-Lad.
- Afrotechmods / FAmiga: the CD32 pad read.

## Licence and source
AmiGameBoy is free software under the GNU General Public License,
version 2 (see COPYING). It comes with no warranty. Juan's code is used
and relicensed with his consent; Wzonka-Lad is GPL-2. The CD32 pad
reader (cd32pad.s, cd32read.s) is under the MIT licence, see
cd32pad.LICENSE in the source, and so is the big menu kit (rtgmenu.s),
see rtgmenu.LICENSE.

The full source is in the Source drawer (see its ReadMe.txt), and at
https://github.com/z00p/AmiGameBoy where problems can be reported too:
please give the game, the program (AGA, AGA 030 or RTG), your
machine and what you saw.

## History
Juan began AmiGameBoy in 1996-97; his last public version, 0.96, is on
Aminet (misc/emu/AmiGameBoy.lha). In 2026 he sent his sources for the
community to carry on. Version 1.0 kept his menu and his AGA display
and ran the games on Wzonka-Lad's engine, which added the timer, the
memory controllers, battery saves and four-channel sound. Version 2.0
adds Game Boy Color on AGA and RTG, saves of up to 128 KB, a steadier
CD32 pad read and a choice of two ways to read it.
Version 2.1 shows Game Boy Color games in LCD colours (Raw is a tick
in the Options menu away), puts Bezel and Scanlines in the RTG menu,
sets the sound at the Game Boy's own balance (quieter than 2.0), runs
Final Fantasy Legend II and Mega Man V faster on a 68030/50, adds the
pad test cartridge, removes the light line at the left edge of the AGA
picture and fixes Dangan GB2's first stage.
Version 2.2 brings the processor fixes of Wzonka-Lad 1.10 and 1.11 by
Ville Helin (DAA, the half-carry flags, the stack pointer additions,
the delay after EI), removes a black band under Mega Man V's sliding
panel, and stops a two-button pad on Standard Joypad from sending the
game back to the menu.
Version 2.3 adds the Super Game Boy to the RTG program: the colours
and borders of cartridges made for it, with a tick in the Options menu
to turn it off.
Version 2.4 reads player 2 from port 1 in two-player Super Game Boy
games.
Version 2.5 gives the RTG program a big menu on 1920x1080 and 1280x720
screens, with Surround and Scanlines in it, and keeps the Joy type in
AmiGameBoy.config.
Version 2.5.1 fixes the Super Game Boy colours of Arcade Classic No. 1
and a crash after picking a cartridge with a long file name.
Version 2.6 plays at 60 Hz by default (50 Hz and PAL Smooth in the
Screen setting), brings the Super Game Boy to the AGA program, the
seven scanline styles to RTG and Wzonka-Lad 1.12's fixes, and fixes
the black screen in Castlevania Legends.
Version 2.7 lets the RTG program play in a screen mode of your choice,
moves the picture settings to a Display menu in the RTG program, gives
the big menu full-size title bar gadgets and a layout that fills the
screen, loads 4 MB cartridges on AGA and RTG, fixes the LCD status
timing of Game Boy Color games (Shantae) and shows only the title in
the Name field.
Version 2.8 adds the RTG AHI program (the sound through AHI, so over
the HDMI on a PiStorm), makes scrolling even in the RTG programs on a
60 Hz screen, and brings the fixes of Wzonka-Lad 1.20 by Ville Helin
to all four programs.
Version 2.9 adds a Sound menu: Paula or AHI in both the AGA and the RTG
program, so there is no separate RTG AHI program. The RTG big menu now
fills the whole width of a widescreen mode (Menu = 4:3 for the old
layout), and Insert no longer opens on the list of volumes when its
remembered drawer has gone.
Version 3.0 draws overlapping sprites in mono games as a Game Boy does
on AGA and AGA 030 (the one further left on top), loads cartridges of
up to 8 MB in AGA 030 too, and starts sound channel 1 as the Game Boy's
start-up leaves it.
Version 3.1 removes the thin light line at the left edge of the picture
on AGA and AGA 030, draws faster on AGA 030, shows sprites that went
missing in some mono games (Quartet), keeps the old save when a new one
can't be written, runs the clock of cartridges that have one, and can
switch the Super Game Boy off for single games.
Version 3.2 makes saving safer still: there is always a whole save on
the disk, even if saving is interrupted, and write-protected saves and
the settings file are looked after too. It also loads cartridge files
whose size and header disagree, and fixes some sprite colours on AGA.
Version 3.2.1 fixes RTG games that stopped on a blank white picture on a
PiStorm with version 2.0 of the Emu68 graphics driver (VideoCore.card).

## Source and building

```
Licence: GNU GPL version 2 (COPYING). The CD32 pad reader
(src/hybrid/cd32pad.s, and cd32read.s with FAmiga's changes by
Afrotechmods) is under the MIT licence (src/hybrid/cd32pad.LICENSE), and
so is the big RTG menu kit (src/hybrid/rtgmenu.s, rtgmenu_data.s and the
fonts data/rmfont_*.bin, data/rmmark_*.bin) with the RTG mode choice
(src/hybrid/rtgmode.s, rtgmode_data.s): src/hybrid/rtgmenu.LICENSE. The
AHI sound module in src/ahi is MIT too (src/ahi/LICENSE).

  src/                 Juan Antonio Gómez Gálvez's AmiGameBoy (menu,
                       GadToolsBox window code, graphics in data/)
  src/engine/          the Game Boy engine, from Wzonka-Lad 1.03 by
                       Ville Helin
  src/hybrid/          the community version: Juan's display on the
                       engine, sound, CD32 pad, the menu's glue, and
                       Game Boy Color (gbc_*.s: the colour engine, the
                       line renderer, the AGA and RTG displays), the
                       Super Game Boy (sgb.s; sgbaga.s on AGA), the big
                       RTG menu (bigmenu.s on rtgmenu.s; redrawn
                       pictures in data/hires_*.bin), the Sound menu
                       (sndmenu.s) and the sound through AHI (ahi.s)
  src/ahi/             the AHI sound module (stereo output through
                       AHI while the machine is taken over)
  build.sh             the build script
  tools/embed_rom.py   for the test builds with a cartridge inside
  tools/padtest_rom.py makes PadTest.gb (Python 3)

Building: vasm 68k, Motorola syntax (vasmm68k_mot, not included, from
http://sun.hasenbraten.de/vasm/), expected as tools/vasmm68k_mot.exe;
edit build.sh for another name. Then

  sh build.sh snd build/rel

gives the three released programs: build/rel/AGA, build/rel/AGA 030 and
build/rel/RTG. The switches each one uses are listed in build.sh.
src/hybrid/hybrid.asm is the main file.
```
