# Attributions & Acknowledgments

**Sparky Stereo OS** stands on the shoulders of giants.
It is Daniel Ramos's (Capitain Jack) edition of SparkyLinux (https://sparkylinux.org, by Paweł "pavroo" Pijanowski), built on Debian and KDE Plasma, and almost every line of code it ships was written by someone else first.
This document names them: the projects, the people inside them, the specifications, the communities, the partners, the inspirations and the family that made this edition possible.
Our contribution lies in making stereo 3D and deep colour a property of the open desktop stack, and in fixing each program where it breaks on the way to the screen, not in claiming to have invented any of it.

Names are given as each project gives them: in its about box, its copyright file or its Debian packaging, and for the people who reviewed our patches, as their public profiles show them.
Contact details are left out on purpose.

## Kubik

[Dionatan Simioni](https://github.com/dionatansimioni/kubik) wrote Kubik, a tiling style for KDE Plasma, under GPL-3.0-or-later.
The Google partner translated the tray and desktop entries into eight more languages.
KDE's translation teams supplied the terminology for the tray, manager and keyboard shortcuts.

## The Walk

[Dionatan Simioni](https://github.com/dionatansimioni/the_walk) wrote The Walk, a walk in the Swiss Alps in one web page with its own WebGPU renderer and a WebGL2 twin, under MIT.
Its stereoscopic mode (half side by side and anaglyph, row 1261) and the skill reference `stereo-two-cameras/references/a-web-page-with-its-own-renderer.md` are built on his renderer.
The anaglyph uses Eric Dubois' least-squares red-cyan matrices (2001).

## Repairing a machine that does not start

The live session carries the tools of SparkyLinux's Rescue edition (queue row 890); nothing of them is rebuilt here.
[SparkyLinux](https://sparkylinux.org) and Paweł "pavroo" Pijanowski made the Rescue edition, its menu (`sparky-obmenu-rescue`, GPL-3+) and Sparky Chrooter (GPL-3, 2015 to 2025, with the translators named in its copyright file), and carry Boot-Repair in their repository.
Yann Mrn wrote Boot-Repair (GPL-3.0+, with a part under MIT).
Petter Nordahl-Hagen wrote chntpw, the Offline NT Password and Registry Editor (GPL-2), which Javier Fernandez-Sanguino Peña packaged for Debian.
Neil Brown wrote mdadm (GPL-2+); its Debian packaging is by Daniel Baumann, Felix Lechner, Martin F. Krafft and Mario Joussen, as its copyright file names them.

## X3D in the browser

X_ITE: Holger Seelig and contributors, including Andreas Plesch, John Carlson, Simon Place and Glen Whitney.
The X3D Working Group and the Web3D Consortium maintain the scene format and its encodings.

The X_ITE release carries work by Shachaf Ben-Kiki (libgif), Silicon Graphics, Inc. and Google Inc. (libtess), the ammo.js contributors and Bullet Physics contributors, Jan de Vaan (CharLS), David Mzareulyan (apng-js), Chris Hafey (dicom-parser), Eugene Ware (jpeg-js), RII-UTHSCSA (the JPEG Lossless Decoder), Arseny Kapoulkine (meshoptimizer), Morten S. Mikkelsen (MikkTSpace) and Don McCurdy (mikktspace), Kyle Robinson Young and the nurbs contributors, Frederik De Bleser (opentype.js), Kyedo (woff2-encoder), Amit Kumar Gupta (fast-xml-parser), and Mark Kellogg (GaussianSplats3D).
The release also carries notices for Google (Draco and Material icons), the Khronos Group (glTF Sample Viewer and glTF Interactivity Engine), Mark Callow and the Khronos KTX contributors, and the Droid, PT Sans and Ubuntu font authors and contributors.
Brandon Jones and Colin MacKenzie IV provide gl-matrix for glTF interactivity. OpenJPEG names Université catholique de Louvain, Benoit Macq, Antonin Descampe, Francois-Olivier Devaux, Herve Drolon and the FreeImage Team, Yannick Verschueren, David Janssens, the Centre National d'Etudes Spatiales and CS Systemes d'Information.
The browser package carries the release's full notice texts.

## Weather applets and animated image readers

Weather Report: Luís Gabriel Lima, Bohdan Onofriichuk, Friedrich W. H. Kossebau, Petri Damstén, Ismael Asensio.

Advanced Weather Widget: Petar Nedyalkov, rcspam, Mizu Ikki, ydimitrof, Katze-942, KassLavender, JoshuaKimsey, Zhuocheng-Lang.

KImageFormats, libjxl, libavif, Qt SVG.

Brotli (RFC 7932, by Jyrki Alakuijala and Zoltan Szabadka), whose decoder reads the JPEG XL metadata boxes the stereo layer finds compressed.

Blender, Cycles, ExifTool, Exiv2.

Sparky Stereo Real Weather, the realistic look of the weather icons, carries two outside pictures, each credited in the form its own page asks for:

- The Moon: NASA's Scientific Visualization Studio, CGI Moon Kit (visualizer Ernie Wright, scientist Noah Petro), from the Lunar Reconnaissance Orbiter's camera (LROC, Arizona State University, the WAC colour mosaic) and laser altimeter (LOLA) teams. The kit's page asks: "Please give credit for this item to: NASA's Scientific Visualization Studio".
- The Sun: the STEREO mission and its SECCHI instrument consortium, an EUVI 304 Å picture taken by STEREO Ahead on 10 May 2024 at 11:55:45 UT, shown in false colour. The STEREO notice asks: "Courtesy of STEREO/SECCHI consortium."

## Screen reader and accessibility effects

Brad Hiebert-Treuer, Sarri Al Nashashibi, Daniel Scharstein.

Joanmarie Diggs, Federico Mena Quintero, Mike Gorse.

Lubos Lunak, Sebastian Sauer, Vlad Zahorodnii, Christian Nitschkowski, Martin Gräßlin, Nicolas Fella, Martin Riethmayer, Tomaz Canabrava.

## polkit

David Zeuthen.

## Spectacle screenshot reconciliation

Boudhayan Gupta, David Redondo, Noah Davis, Vlad Zahorodnii, Daniel Campos Ramos.

Fredrik Lundh, Alex Clark, NumPy Developers.

Martin Gräßlin, Pier Luigi Fiorini, Xaver Hugl.

Kai Uwe Broulik, Mohanraj Velayutham, Pranav Kunjir, Frog Chen.

---

## OpenGL quad-buffer programs, swept in ORDER 26

OpenSceneGraph, whose project lead is Robert Osfield.
`glxgears`, ported to GLX by Brian Paul and carried by the Mesa demos.
The programs the sweep tried (Blender, ParaView, FreeCAD, Jmol, RasMol, Gwyddion, MeshLab) belong to their own projects and are credited on their pages.

---

## TV Calibrator and its Android port, in Brazilian Portuguese (row 906)

- **TV Calibrator** is [Slidebean](https://github.com/slidebean/tv-calibrator)'s app for the iPhone; the method, the test patterns and the English texts are theirs. Code under CC BY-NC 4.0, credit line "TV Calibrator by Slidebean".
- **The Android port** is [tv-calibrator-android](https://github.com/saqlain1020/tv-calibrator-android) by **saqlain1020** (the commit's author is Saqlain Riaz), unofficial and not tied to Slidebean. The translation work is done on top of that one commit and offered to its author as it stands.
- **Plain-words checks** for the Portuguese glossary were not made against any maker's manual yet; no manual is credited.

## In memoriam: Luis Carlos de Alencar, "Cau"

**Luis Carlos de Alencar**, "Cau", was Daniel's master on Linux.
He is the one who introduced Daniel to Linux, back in the 1990s, and he paved the way for Daniel to become what he is today.
He did not live to see this edition, and it carries what he started: every package built here, every driver fixed and every program taught to show two eyes goes back to the day Cau sat him in front of Linux for the first time.

**Obrigado, Cau.**

## Lavinha Campos, "Laví"

**Lavinha Campos**, "Laví", Daniel's second first mother, stands alongside Cau in this thanks, and she is here to see this edition.

**Obrigado, Laví.**

---

## Milton Ponson and Christoph Dorn, Daniel's arms, and Ian Jacobs

Daniel calls Milton and Christoph his arms.

**Milton Ponson**, mathematician, chairs the W3C [Procedural Memory Knowledge Representation Community Group](https://www.w3.org/groups/cg/pm-kr/) with Daniel, and he was the first to see the potential in [Knowledge3D](https://github.com/danielcamposramos/Knowledge3D).

**Christoph Dorn**, a main contributor to Knowledge3D and a member of the PM-KR group, who coined "semantic gravity cohered by meaning", is, in Daniel's words, so far the one person who really got it.

**Ian Jacobs**, of the W3C team that looks after the Community Groups, heard Daniel out when PM-KR had to answer for itself, and showed this edition the way into the W3C's working groups.

Milton and Christoph are named among the participants in the [PM-KR repository](https://github.com/w3c-cg/pm-kr).

**Thank you, Milton, Christoph and Ian.**

**Dave Raggett**, W3C veteran and lead of the Cognitive AI Community Group, whose feedback on declarative and procedural knowledge shaped the direction of PM-KR.

### The W3C PM-KR Community Group, its members and their organisations

Every member of the group, as the W3C lists them on 14 October 2026 ([participants](https://www.w3.org/groups/cg/pm-kr/participants), [former participants](https://www.w3.org/groups/cg/pm-kr/former-participants/)), and the early contributors named in the [PM-KR repository](https://github.com/w3c-cg/pm-kr):

- Chairs: **Milton Ponson** (Rainbow Warriors Core Foundation) and **Daniel Ramos** (EchoSystems AI Studios).
- **Hanna Abi Akl** (Inria)
- **Xavier Aimé** (Cogsonomy)
- **Majid Babaei** (affiliated with the University of the Fraser Valley)
- **Oserebameh Beckley**
- **Damir Cavar** (Indiana University)
- **Aswin Chandrasekaran** (affiliated with Zoho Corporation)
- **Hsin Yi Chen**
- **Shaun Conway** (ixo.world)
- **Matthieu Dionne** (affiliated with the University of Ottawa)
- **Christoph Dorn**
- **Aaron Goh** (affiliated with Modern Relay)
- **Iris Johnson** (affiliated with NHL Stenden)
- **Thanh Le**
- **Paul Murdock**
- **Nitin Pasumarthy** (affiliated with LinkedIn)
- **Antonio Luigi Pinna**
- **Dave Richardson** (Spectacular Voyage LLC)
- **Anisa Rula** (University of Brescia)
- **Henrique Santos** (Rensselaer Polytechnic Institute)
- **Saatvika Sathi**
- **Stewart Smith** (Advanced Projects Group)
- **Charles Waweru**

The members who have since left the group, with the same thanks:

- **Alex Higuera** (Digital Credentials Consortium)
- **Heraldo Luciano**
- **Adam Sobieski** (Phoster, Inc.)

And the early contributors the repository names among the group's first ingressors: **Jonathan DeRouchie**, and the **OpenFn** organisation, which brought real-world validation.

---

## Core Philosophy: Adaptation, Not Invention

**What we did NOT invent:**
- Stereoscopy itself: Charles Wheatstone described binocular vision and the stereoscope in 1838.
- The packings of a stereo picture: side by side, top and bottom, frame packing, checkerboard, row and column interleaving, frame sequential (ITU-T H.264 and H.265, Annex D; [HDMI®](https://www.hdmi.org/resource/brand) 1.4).
- Anaglyph, and its colour matrices (Eric Dubois, 2001).
- Quad-buffer OpenGL, EGL multiview windows and Vulkan multiview (Khronos).
- Stereo photo files: MPO (CIPA DC-007) and JPS (VRex), and the PNG `sTER` chunk.
- Matroska's `StereoMode` (RFC 9559).
- Wayland's subsurfaces, `wp_viewporter` and the compositor model.
- KWin, Plasma, KDE Frameworks, Qt, Debian's packaging, SparkyLinux and its tools.

**What we DID contribute:**
- **One format inside the desktop:** programs hand KWin full side by side, two complete pictures with each eye at the resolution it has, left eye first, declared once (`kde-stereo-content-v1`, `libstereo-declare`), and KWin's outputs convert it for each screen: a 3D television's HDMI® 3D modes, anaglyph, or the left eye on a 2D screen.
- **The separation rule:** a window's 2D part and its 3D area are separate surfaces, so menus and text stay crisp at one eye's size while the 3D area carries both eyes.
- **The depth rules for the desktop:** sunk, screen and popped planes, text at its element's depth, effects of a few pixels.
- **A fix in each program where stereo or deep colour broke**, in that program's own style, listed below with the people who wrote the program.
- **Fixes offered to the projects they belong to**, the merged ones listed with their maintainers in [Merged outside Sparky Stereo](docs/upstream-merges.md) (section 7).
- **The edition's packaging:** our patches on Debian's own source packages, role tasks for gamers, designers, creators, musicians, scientists, students and simmers, and a system that keeps itself small.

---

## 0. Foundations

### 0.1 Debian, the mother distribution

**Source**: [Debian Project](https://www.debian.org/) **License**: the Debian Free Software Guidelines; each package under its own licence

**What Debian provides**:
- The whole base: Debian 14 "Forky", its packages, its archive and its policy.
- The packaging we build on: every program we change is Debian's own source package with our patches added, Debian's rules and package split kept, and `+stereo3dN` added to its version.
- "Powered by Debian" stands in the edition's wordmark on purpose.

**Credit**: the Debian Project and every Debian developer and maintainer since 1993.
By name, the Debian maintainers of the packages we carry with our patches, as their packaging records them:

| Package | Debian maintainers |
|---|---|
| KWin, KFileMetaData | Debian Qt/KDE Maintainers; Aurélien Couderc, Patrick Franz |
| Qt (qtbase), Qt Multimedia | Debian Qt/KDE Maintainers; Patrick Franz |
| Analitza, KAlgebra, Dragon Player, KolourPaint, Dolphin, Partition Manager | Debian Qt/KDE Maintainers; Aurélien Couderc |
| KIO, KIconThemes | Debian Qt/KDE Maintainers; Aurélien Couderc, Patrick Franz |
| kio-extras | Debian Qt/KDE Maintainers; Aurélien Couderc, Pino Toscano |
| ffmpegthumbs | Debian Qt/KDE Maintainers; Aurélien Couderc, Pino Toscano, Scarlett Moore |
| Kalzium | Debian Qt/KDE Maintainers; Aurélien Couderc, Sune Vuorela |
| Kubrick | Debian Qt/KDE Maintainers; Aurélien Couderc, Daniel Schepler, Lisandro Damián Nicanor Pérez Meyer, Sune Vuorela |
| Marble | Debian Qt/KDE Maintainers; Aurélien Couderc, Matthias Geiger |
| Krita | Debian Qt/KDE Maintainers; Pino Toscano |
| KScreen, libkscreen, Spectacle, KInfoCenter, KImageFormats | Debian Qt/KDE Maintainers; Aurélien Couderc, Patrick Franz; Scarlett Moore (KScreen) |
| plasma-wayland-protocols | Debian Qt/KDE Maintainers; Aurélien Couderc, Pino Toscano |
| Okular | Debian Qt/KDE Maintainers; Aurélien Couderc, Patrick Franz |
| Calligra | Debian Qt/KDE Maintainers; Pino Toscano |
| Haruna, MpvQt | Debian KDE Extras Team; Aurélien Couderc (Haruna), Scarlett Moore (MpvQt) |
| digiKam, Showfoto | Debian KDE Extras Team; Steve M. Robbins |
| Kdenlive, MLT | Patrick Matthäi |
| Mesa | Debian X Strike Force; Andreas Boll |
| Xwayland | Debian X Strike Force; Timo Aaltonen |
| egl-wayland | Timo Aaltonen |
| FFmpeg | Debian Multimedia Maintainers; Reinhard Tartler, James Cowgill, Sebastian Ramacher |
| mpv | Debian Multimedia Maintainers; Alessandro Ghedini, Reinhard Tartler, James Cowgill, Sebastian Ramacher |
| VLC | Debian Multimedia Maintainers; Reinhard Tartler, Benjamin Drung, Mateusz Łukasik, Sebastian Ramacher |
| Avogadro libraries | Debichem Team; Drew Parsons |
| Netgen | Debian Science Maintainers; Kurt Kremitzki, Francesco Ballarin |
| GNU Octave | Debian Octave Group; Sébastien Villemot, Rafael Laboissière |
| FreeCAD | FreeCAD Packaging Team; Tobias Frost, Kurt Kremitzki |
| Bino | Debian QA Group, which keeps it alive in Debian |
| protontricks | Debian Games Team; Stephan Lachnit |
| libcapi20 (carried unchanged) | Rolf Leggewie; Jan-Michael Brummer |

### 0.2 SparkyLinux and Paweł "pavroo" Pijanowski

**Source**: [SparkyLinux](https://sparkylinux.org/) **License**: GNU GPL for its own tools; each package under its own licence

**What SparkyLinux provides**:
- The distribution this edition belongs to: a Debian-based system that follows Debian closely, ready to use out of the box, with its own repositories, keyring and tools.
- **sparkybackup**, which makes a live ISO from a running system: the way Sparky builds its images, and the way this edition will build its own.
- The Sparky look: the Plymouth theme `sparky-lines`, Daniel's edit of the theme of Debian 8 "Jessie", with his own background and Sparky logo; the edition's SPARKYOS / POWERED BY DEBIAN / STEREO 3D EDITION wordmark is built from that logo's exact pixels (provenance in section 12).
- That theme's background without its logo (**Juliette Taka Belin** and **Aurélien Couderc**'s Debian 8 "Jessie" lines theme, edited by Paweł and Daniel) is also the background of Kubabbar Glass's loading screen, which shows the Sparky logo of the edition's artwork package where it is installed.
- Daniel's Sparky Black look (2019, "a simple mix of various themes, glowglass + oxygen"): its Plasma style's translucency levels are the ones both stereo looks carry, Sparky Stereo Oxygen and Kubabbar Glass (queue row 125).

**Paweł "pavroo" Pijanowski**, the creator and maintainer of SparkyLinux:
- Built SparkyLinux and has kept it going, year after year, as a free and community-minded Debian derivative.
- Personally encouraged Daniel to take his first steps with GitHub and to deepen his Bash and Linux automation skills; many of the habits behind this edition's scripts were formed on SparkyLinux.
- With Daniel, developed [Sparky-OS](https://github.com/Sparky-OS) from their SparkyLinux work, giving its small-business server and workstation goals an identity of their own; this repository lives there.
- His server and his packages stay his: changes to them go to him first, and the edition tells him what it publishes.

**Our gratitude**: there is no Sparky Stereo OS without SparkyLinux, and no SparkyLinux without Paweł.
The edition is Daniel's; SparkyLinux is Paweł's; the credit line on every package and page says both.

### 0.3 KDE

**Source**: [KDE](https://kde.org/), code at [invent.kde.org](https://invent.kde.org/) **License**: GPL, LGPL and others, per project

**What KDE provides**: Plasma, KWin, KDE Frameworks and the applications, the desktop this edition is built for and the only one it ships.
Daniel has loved KDE since his early days with Linux.
Our KDE changes live in forks on invent.kde.org, offered back to KDE as one patch set.

**Credit**: the KDE community; the people of each KDE program are named in the sections below.

**Spanish wording**: the Spanish strings of the edition take the interface terms of KDE's own Spanish catalogues (KScreen, KWin, Dolphin, Gwenview, System Settings) as their glossary; those catalogues are the work of KDE's Spanish translation team, in these files by Eloy Cuadra. Rows 507 and 626 (2026-11-29) took System Settings' own name (Preferencias del sistema, from System Settings and the window switcher's settings), the Date & Time, Firewall and KAlgebra words and KScreen's page name from the same team's catalogues, in these files by Eloy Cuadra as well; the glossary is in edition-packaging's page on a language added after the fact. plasma-discover's catalogue successor carries Nicolas Fella's upstream commit 264ecfde ("Add missing Qt::Qml link", KDE Discover, 2026-09-07) so it builds on KDE Frameworks 6.32, and plasma-desktop's his 69df118b ("Add missing Qt::Qml link", Plasma Desktop, 2026-09-07).

**A new account's GTK theme (queue row 1221)**: kde-gtk-config's one-time update `gtk_theme`, which writes Breeze when an account has no GTK theme yet, is Mikhail Zolotukhin's (d892dc2, "Upgrade theme to Breeze GTK on startup", 2020, KDE bug 416635), with Fabian Vogt's later `g_settings_sync()` (6c00c6c, 2025); `kconf_update`, which runs it and reads the system's `kconf_updaterc` below the account's own, is KDE Frameworks' KConfig (the KConfig contributors), and `kded6`, which starts it at a login, is KDE Frameworks' KDED. The edition names that one update done in `/etc/xdg/kconf_updaterc` (sparky-stereo-gtk). Sergey Katunin's open merge requests (kde-gtk-config !150, plasma-workspace !7101) and KDE bug 404226 with its duplicate 421240 were read as the upstream state.

### 0.3.1 Desktop search, recovery and file management

The edition's desktop defaults and small patches ([kde-desktop-defaults](skills/kde-desktop-defaults/SKILL.md)) build on these KDE projects.
Names below come from their application author lists, the copyright records of the code and tests used here, and the upstream build-fix commits.
They credit the original work; they do not replace each project's full contributor list.

| Project | Work we build on | People named by its records |
|---|---|---|
| [plasma-workspace](https://invent.kde.org/plasma/plasma-workspace) | Logout greeter, session management and its tests | Martin Graesslin, David Edmundson, Aleix Pol Gonzalez; Nicolas Fella and Tobias Fella for the upstream build fixes |
| [plasma-workspace](https://invent.kde.org/plasma/plasma-workspace): the task manager's models and the Default Applications page (queue rows 679 and 680) | A pin of a program that is not installed is hidden and comes back when it is installed; the browser page's Defaults names the Stereo Browser | Eike Hein for the task and launcher models, Fushan Wen for their tests and for hiding a `preferred://` launcher with no default (d6a49375); Nicolas Fella for keeping a missing launcher's fallback data (1a9cf89a), which our change builds on; Joseph Wenninger, Méven Car and Tobias Fella for the Default Applications page; Christoph Wolk for the menu's refresh after a program database change (plasma-desktop merge request 6586); Nate Graham, who confirmed and triaged KDE bug 438611 (a pin left after its program is removed) |
| [xdg-utils](https://gitlab.freedesktop.org/xdg/xdg-utils) | What `xdg-open`, `xdg-mime` and `xdg-settings` read in a KDE session, the readers the edition's defaults are tested against | Kevin Krammer and Jeremy White; Fathi Boudra and Rex Dieter; Google Inc. for `xdg-settings` |
| [qBittorrent](https://www.qbittorrent.org/) | The edition's torrent program and the default for `.torrent` files and magnet links (row 680) | the qBittorrent project: Christophe Dumez, its author, Vladimir Golovnev, sledgehammer999 and Mike Tzou among the people its copyright record names; Christian Marillat packages it in Debian |
| [aria2](https://aria2.github.io) | The seeder of the torrent rows (skill `stereo-proof-rig`, `scripts/torrent-row`): a file the row made, seeded on the container's loopback | Tatsuhiro Tsujikawa, its author, with Ross Smith II and Nils Maier, as its copyright record names them |
| [Dolphin](https://invent.kde.org/system/dolphin) | File context menus, Places panel, toolbar and tests | Felix Ernst, Méven Car, Elvis Angelaccio, Emmanuel Pescosta, Frank Reininghaus, Peter Penz, Sebastian Trüg, David Faure, Aaron J. Seigo, Rafael Fernández López, Kevin Ottens, Holger Freyther, Max Blazejak, Michael Austin; Stefan Monov, Mathieu Tarral, Cvetoslav Ludmiloff, Kai Uwe Broulik and Sebastian Englbrecht |
| [Partition Manager](https://invent.kde.org/system/partitionmanager) | Partition selection, operation queue, authentication and progress | Volker Lanz, Andrius Štikonas, Teo Mrnjavac, Chantara Tith, Pali Rohár, Hugo Pereira Da Costa, Caio Jordão Carvalho; Abhijeet Sharma, René J.V. Bertin and Huzaifa Faruqui |
| [KPMcore](https://invent.kde.org/system/kpmcore) | Filesystem creation, labels and command execution | Volker Lanz, Andrius Štikonas, Teo Mrnjavac, Pali Rohár, Shubham Jangra, Arnaud Ferraris, Gaël PORTAY, Yuri Chornoivan, Chantara Tith, Huzaifa Faruqui, Caio Jordão Carvalho and David Edmundson |
| [KIO](https://invent.kde.org/frameworks/kio) | Places actions and application and terminal launch jobs | David Faure, Kevin Ottens, Rafael Fernández López, Kai Uwe Broulik, Harald Sitter, and the KIO contributors |

The one-time UEFI restart builds on Plasma Workspace's Leave and session code by **Matthias Ettrich**, **Urs Wolfer**, **Martin Graesslin**, **David Edmundson**, **Aleix Pol Gonzalez** and **Marco Martin**. The session runner credits **Aaron Seigo** and **Natalie Clarius**. Kicker's system entries credit **Eike Hein**.
The existing [Desktop Session KCM](https://invent.kde.org/plasma/plasma-desktop/-/tree/master/kcms/ksmserver) names **Oswald Buddenhagen**, **Kurt Granroth**, **Kevin Ottens** and **Carl Schwan**.
**Kai Uwe Broulik** aligned the Leave notice with UEFI terminology and **Nikolay Kochulin** added the scheduled bootloader notices.
The [systemd-logind interface](https://www.freedesktop.org/software/systemd/man/latest/org.freedesktop.login1.html) supplies the firmware capability and setter, with the permission work by [**Lennart Poettering**](https://github.com/systemd/systemd/commit/c78e6f9e7b29656faf130e697a74e7f30ccaf6a2) and the related systemctl integration by [**Jan Janssen**](https://github.com/systemd/systemd/commit/a4921cf4e2acde70eeaa0da8f040da6a058206b4).

The one-time restart for anti-cheat games (row 190) is the second entry of the same Restart Options, on the same Leave, session runner and Kicker code.
It asks GRUB for its entry with **GNU GRUB**'s own `grub-reboot` and the `next_entry` handling of `00_header` (the Free Software Foundation's copyright, carried in Debian by the Debian GRUB Maintainers), through **polkit**'s `pkexec` (see the polkit section).
The entry's kernel line is the kernel's: the **lockdown LSM** written by **David Howells** (Red Hat, `security/lockdown/lockdown.c`), the `sysctl.*` boot parameter of `fs/proc/proc_sysctl.c`, `nohibernate` and the IOMMU options of `Documentation/admin-guide/kernel-parameters.txt`; the guard that never lets it run over a hibernated system reads the swap header the way **initramfs-tools**' own resume script does (credited in the hibernation table).
The start's notice and the step after a resume are **systemd** units (`ConditionKernelCommandLine`, the sleep targets' wants, ordered before Debian's `grub2-common.service`), and the hibernation the anti-cheat start switches off is what **systemd-logind** answers to `CanHibernate`, as credited above.
The requirements it is measured against are **Epic Online Services**' announcement of Easy Anti-Cheat Linux v2 (2026-10-14).
The checker's rules follow **Bazzite**'s `ujust check-anticheat` (Universal Blue, Apache-2.0), by **Ted O'Hayer** and **stellaberrant** as its commits name them: the well-known key names, the boot manager's PCRs, the unsigned-module taint, the Valve and handheld rules.
Its proof runs in a virtual machine made from the **Debian Cloud Team**'s `nocloud` testing image, with **swtpm** (Stefan Berger, IBM Corporation), **OVMF** (TianoCore EDK II) and **virt-firmware** (**Gerd Hoffmann**, with Emanuele Giuseppe Esposito and Vitaly Kuznetsov, as its Debian copyright names them), whose `--enroll-generate` made the throwaway platform key.

The unit converter's currency change is credited in section 6, with Plasma Add-ons.
Plasma's search proof also uses [KRunner](https://invent.kde.org/frameworks/krunner), [Milou](https://invent.kde.org/plasma/milou) and [KUnitConversion](https://invent.kde.org/frameworks/kunitconversion).
Task recovery uses [KGlobalAccel](https://invent.kde.org/frameworks/kglobalaccel), [System Monitor](https://invent.kde.org/plasma/plasma-systemmonitor) and KWin.
Terminal launch uses [Konsole](https://invent.kde.org/utilities/konsole).
The KDE Frameworks and application contributors provide those facilities.
The build and test jobs come from KDE's [CI utilities](https://invent.kde.org/sysadmin/ci-utilities) and [CI images](https://invent.kde.org/sysadmin/ci-images).

Removable-drive formatting uses these filesystem utilities through KPMcore.
Names come from their source copyright headers and Debian copyright records.

| Project | Work we build on | People named by its records |
|---|---|---|
| [dosfstools](https://github.com/dosfstools/dosfstools) | FAT32 creation and volume labels | Linus Torvalds, Remy Card, David Hudson, H. Peter Anvin, Roman Hodek, Werner Almesberger, Daniel Baumann, Andreas Bombe and Pali Rohár; Andreas Bombe maintains it in Debian |
| [exfatprogs](https://github.com/exfatprogs/exfatprogs) | exFAT creation and volume labels | Namjae Jeon, Hyunchul Lee, David Timber and Gary S. Brown; LG Electronics and the exfatprogs contributors; Sven Hoexter maintains it in Debian |
| [ntfs-3g](https://github.com/tuxera/ntfs-3g) | NTFS creation and volume labels | Anton Altaparmakov, Richard Russon, Szabolcs Szakacsits, Erik Sornes, Yura Pakhuchiy, Jean-Pierre Andre and Matthew J. Fanto; Tuxera and the ntfs-3g Development Team; Laszlo Boszormenyi (GCS) maintains it in Debian |

The independent filesystem checks use `blkid` from [util-linux](https://github.com/util-linux/util-linux).
Its command and library copyright records name Andreas Dilger, Andries Brouwer, Theodore Ts'o, Kay Sievers, Karel Zak, Bastian Friedrich, Corentin Chary, Mike Hommey, Andrew Nayenko, Jeroen Oortwijn, Jiro SEKIBA, Philipp Marek, Milan Broz, Alejandro Martinez Ruiz, Eric Sandeen, Rolf Fokkens and Zeeshan Ali (Khattak), alongside Red Hat and the util-linux contributors.

- **Okular** ([graphics/okular](https://invent.kde.org/graphics/okular), GPL-2.0-or-later): the edition's build puts the page view's desk one step behind the window and its paper at the window's plane (queue row 121). Its page view (`part/pageview.cpp`) is by Enrico Ros, Albert Astals Cid, Wilco Greven, Christophe Devriese, Laurent Montel, Dirk Mueller and Klarälvdalens Datakonsult AB (KDAB), as the file names them, with every Okular contributor since.
- **Calligra Words** ([office/calligra](https://invent.kde.org/office/calligra)), row 121. The Words canvas credits Reginald Stadlbauer, David Faure, Thomas Zander, Inge Wallin and Boudewijn Rempt. The shared canvas paint also credits Marijn Kruisselbrink. Words' About data lists Carl Schwan, Pierre Ducroquet and C. Boemann as maintainers. The stereo canvas uses the view map by Thomas Zander.

### 0.3.2 Stereo icon authoring study and first helper

Sparky Stereo Plasma Theme Studio and its authoring study build on Qt Widgets, Qt SVG, KConfig, KIconThemes and Stereo KWin.
The helper moves chosen SVG groups in two views and keeps the original drawing in its project copy.
The first packaged authoring slice adds continuous depth with undo, ten catalogues, colour schemes and Plasma SVG parts in one copied project.
KDE's colour editor and Plasma explorer work on private project copies; model, animation and texture helpers remain later work.

- [Oxygen Icons](https://invent.kde.org/frameworks/oxygen-icons), whose `scalable/devices/video-television.svgz` from release 6.28.0 is the proof drawing: **Nuno F. Pinheiro, David Vignoni, Jakob Petsovits, David J. Miller, Johann Ollivier Lapeyre, Kenneth Wimer and Riccardo Iaconelli**, named in that release's `AUTHORS`.
  The project copy retains its original drawing, `AUTHORS` and `COPYING`; the artwork is LGPL-3.0-or-later with Oxygen's artwork clarification.
- [Plasma SDK](https://invent.kde.org/plasma/plasma-sdk), whose explorer sources inform the integration design: **Sebastian Kügler** for IconExplorer and its KTextEditor picker, **Marco Martin** for the theme explorer, and **Carl Schwan** for the look-and-feel explorer's current build integration.
- **The Oxygen Project, Daniel Ramos and EchoSystems AI studios**, from Sparky Stereo Oxygen's own metadata and notice, for the real Plasma panel SVG and colour scheme used to verify shared projects.
  The colour source header credits **Benoit Marchand** for the Oxygen Dark title-text contrast change.
- [KColorSchemeEditor](https://invent.kde.org/plasma/plasma-workspace/-/tree/master/kcms/colors/editor): **Olivier Churlaud, Jeremy Whiting and Matthew Woehlke**, named by its application author list.
- [KIconEdit 4.4.0](https://download.kde.org/Attic/extragear/kiconedit-4.4.0.tar.bz2), inspected as the earlier KDE icon editor: **Thomas Tanghus, John Califf and Laurent Montel**, from `AUTHORS`.
- [Glaxnimate](https://invent.kde.org/graphics/glaxnimate), studied for the later animation helper: **Mattia Basaglia**, from its project copyright and maintainer record.

No 3D model is included in this slice.
These names credit the records inspected, rather than replacing each project's complete contributor list.

### 0.3.3 The whole Oxygen suite (queue row 59)

Daniel, 2026-10-14: "we need the entire oxygen suite from kde".
The edition carries the Oxygen pieces Debian testing no longer has, from KDE's own trees and Debian's last packaging ([carrying a package Debian removed](skills/edition-packaging/references/carrying-a-package-debian-removed.md)).
Names come from each project's `AUTHORS`, copyright records and commits, and from the trailer lines of each Debian changelog.

| Piece | Work we build on | People named by its records |
|---|---|---|
| [Oxygen](https://invent.kde.org/plasma/oxygen), the widget style built for Qt 5 | KDE's oxygen 6.7.4 release, its Qt 5 style and library | Hugo Pereira Da Costa, Matthew Woehlke, Long Huynh Huu, Thomas Luebking, Casper Boemann, René J.V. Bertin, Christoph Feck, Zhigalin Alexander, Vlad Zahorodnii, Sandro Giessl, Riccardo Iaconelli and Maksim Orlovich; Debian's packaging by Aurélien COUDERC, Maximiliano Curia, Patrick Franz, Norbert Preining, Jonathan Riddell, Pino Toscano, Scarlett Clark and Harald Sitter |
| [oxygen-gtk](https://invent.kde.org/plasma/oxygen-gtk), the engine for GTK 2 programs | Release 1.4.6 and the later fixes of its master branch | Hugo Pereira Da Costa, Ruslan Kabatsayev and Cédric Bellegarde, on Robert Staudinger's NULL engine; Matt Whitlock for the tree view crash fix, Heiko Becker, Nicolas Fella and Andreas Sturmlechner for the build fixes; Debian's packaging by Kai Wasserbäch, Fathi Boudra, Felix Geyer, Ralf Jung and Boyuan Yang. For the engine reading Plasma's folders and fonts (+sparky2): Hugo Pereira Da Costa's diagnosis in KDE bug 364693; the technique of openSUSE's `qt-config-path.patch` (build service request 320464 from the account XRevan86 into KDE:Extra, accepted by Raymond Wooninck, 2015), carried in Gentoo by Andreas Sturmlechner (2017); Qt's own reading of the two font string forms, by Jonas Karlsson (OpenType weights and their table) and Eskil Abrahamsen Blomfeldt (older strings told apart) |
| [Oxygen fonts](https://invent.kde.org/unmaintained/oxygen-fonts) | Release 5.4.3 and the later glyph fix | Vernon Adams, the fonts' designer; Miro Hrončok for the ď and ť fix, Matthias Klumpp for the metainfo; Debian's packaging by Jonathan Riddell, Maximiliano Curia, Scarlett Clark, Harald Sitter, Scott Kitterman, Sandro Knauß, Pino Toscano and Matthias Klumpp |
| oxygen-gtk's GTK 3 branch, measured and not carried | The engine GTK 3.24 no longer loads | Hugo Pereira Da Costa and Ruslan Kabatsayev; Debian's packaging by Dmitry Smirnov, Philip Muškovac and Felix Geyer |
| [Oxygen icons](https://invent.kde.org/frameworks/oxygen-icons), with the icon cache it had lost (queue row 850b) | KDE Frameworks 6.32's oxygen-icons and the fix after its tag that removes the three "go-first copy.svg" entries | Nuno Pinheiro for the fix (commit 5bfe4322, KDE bug 528955); Debian's packaging by Maximiliano Curia, Jonathan Riddell, Philip Muškovac, Aurélien COUDERC, Alessandro Ghersi, Norbert Preining, Rohan Garg, Scarlett Clark, Patrick Franz, Sandro Knauß and Modestas Vainius |
| [plasma-integration](https://invent.kde.org/plasma/plasma-integration), Plasma's platform theme built for Qt 5 | KDE's plasma-integration 6.7.4 release, its Qt 5 platform theme | Aleix Pol Gonzalez, Martin Gräßlin, Kevin Ottens, Harald Sitter, Marco Martin, Friedrich W. H. Kossebau, Dmitry Shachnev, David Faure, Alejandro Fiestas Olivares, Piotr Henryk Dabrowski, Martin Klapetek, Lukáš Tinkl, David Redondo, David Edmundson and Red Hat Inc (the portal file dialog); Debian's packaging by Aurélien COUDERC, Maximiliano Curia, Patrick Franz, Norbert Preining, Pino Toscano and Scott Kitterman |

### 0.4 Conectiva and its programmers

**Source**: [Conectiva on Wikipedia (in Portuguese)](https://pt.wikipedia.org/wiki/Conectiva), [APT-RPM](https://en.wikipedia.org/wiki/APT-RPM), [Synaptic](https://en.wikipedia.org/wiki/Synaptic_(software)), [Exame on Conectiva's history](https://exame.com/tecnologia/conectiva-linux-sistema-operacional-do-parana-que-quase-venceu-o-windows-no-brasil-dos-anos-2000/)

Conectiva was Brazil's own Linux distribution, founded in Curitiba, Paraná, on 28 August 1995 by Arnaldo Carvalho de Melo and a group of friends, to bring Linux to Portuguese and Spanish speakers.
Its programmers gave the free software world more than a distribution:
- **Arnaldo Carvalho de Melo**, its founder, a Linux kernel developer to this day.
- **Marcelo Tosatti**, who maintained the stable Linux kernel while at Conectiva.
- **Alfredo Kojima**, creator of the Window Maker window manager, who ported Debian's APT to RPM (apt-rpm).
- **Gustavo Niemeyer**, who carried apt-rpm forward.
- And the team behind **Synaptic**, the graphical package manager created at Conectiva that Debian users still open today.

Conectiva joined MandrakeSoft in 2005, which became Mandriva.
**Our gratitude**: for proving, in Brazil and in Portuguese, that Linux could be ours.

### 0.5 deb-multimedia

**Source**: [deb-multimedia.org](https://www.deb-multimedia.org/), maintained by Christian Marillat

Daniel's own media programs (VLC, mpv, OBS, HandBrake) come from deb-multimedia, so the edition's FFmpeg and mpv patches are being moved onto its packages rather than Debian's.

---

### 0.6 The Internet, layer by layer, and the Web

Every package, every merge and every message of this project travelled over the Internet, and Daniel is a fan of the model that explains it: the seven layers of Open Systems Interconnection, from the wire up to the application.
So the thanks are given layer by layer, to some of the many thousands of people who made it possible.

**The model itself**: **Hubert Zimmermann**, who described the seven-layer architecture in "OSI Reference Model: The ISO Model of Architecture for Open Systems Interconnection" (IEEE Transactions on Communications, 1980), and the ISO and IEC committees that published it as [ISO/IEC 7498-1](https://www.iso.org/standard/20269.html).

| Layer | What it does | People we thank | The specification |
|---|---|---|---|
| 1. Physical | Bits on a wire, a fibre or the air | **Robert Metcalfe** and **David Boggs** (Ethernet, Xerox PARC, 1973); **Charles K. Kao** (light in optical fibre, Nobel Prize in Physics 2009); **Vic Hayes** (chair of IEEE 802.11, wireless LAN) | IEEE 802.3, IEEE 802.11 |
| 2. Data link | Frames between neighbours | The same Ethernet and Wi-Fi families; **Radia Perlman** (the spanning tree protocol, which keeps bridged networks free of loops) | IEEE 802.3, IEEE 802.1D |
| 3. Network | Packets across networks | **Paul Baran** (distributed networks, RAND) and **Donald Davies** (packet switching, who named the packet, NPL); **Leonard Kleinrock** (the theory, and the ARPANET's first message at UCLA in 1969); **Bob Taylor** and **Larry Roberts** (who started and led the ARPANET); **Vint Cerf** and **Bob Kahn** (the Internet Protocol) | [RFC 791](https://www.rfc-editor.org/rfc/rfc791) (IP), [RFC 8200](https://www.rfc-editor.org/rfc/rfc8200) (IPv6) |
| 4. Transport | Reliable streams and datagrams | **Vint Cerf** and **Bob Kahn** ("A Protocol for Packet Network Intercommunication", 1974); **David P. Reed** (UDP) | [RFC 9293](https://www.rfc-editor.org/rfc/rfc9293) (TCP), [RFC 768](https://www.rfc-editor.org/rfc/rfc768) (UDP) |
| 5. Session | Trusted conversations | **Taher Elgamal** (SSL at Netscape, the ancestor of TLS) | [RFC 8446](https://www.rfc-editor.org/rfc/rfc8446) (TLS 1.3) |
| 6. Presentation | Text and data every machine can read | **Joe Becker**, **Lee Collins** and **Mark Davis** (Unicode); **Ken Thompson** and **Rob Pike** (UTF-8, 1992); **Nathaniel Borenstein** and **Ned Freed** (MIME) | [The Unicode Standard](https://www.unicode.org/standard/standard.html), [RFC 3629](https://www.rfc-editor.org/rfc/rfc3629) (UTF-8), [RFC 2045](https://www.rfc-editor.org/rfc/rfc2045) (MIME) |
| 7. Application | What people use | **Steve Crocker** (RFC 1, 1969, which began the Requests for Comments); **Jon Postel** (the RFC Editor and the keeper of the Internet's numbers for nearly thirty years); **Ray Tomlinson** (network email and its @, 1971); **Elizabeth "Jake" Feinler** (the ARPANET's Network Information Center and its host names); **Paul Mockapetris** (the Domain Name System, 1983); **Tim Berners-Lee** and **Robert Cailliau** (the World Wide Web, at CERN) | [RFC 5321](https://www.rfc-editor.org/rfc/rfc5321) (SMTP), [RFC 1034](https://www.rfc-editor.org/rfc/rfc1034) and [RFC 1035](https://www.rfc-editor.org/rfc/rfc1035) (DNS), [RFC 9110](https://www.rfc-editor.org/rfc/rfc9110) (HTTP) |

And the bodies that keep it open: the [IETF](https://www.ietf.org/), the [RFC Editor](https://www.rfc-editor.org/), [IANA](https://www.iana.org/), the [IEEE 802](https://www.ieee802.org/) committees, the [Unicode Consortium](https://home.unicode.org/) and the W3C.

**The Web and the W3C.**
**Tim Berners-Lee** invented the Web and gave it to everyone, and in 1994 he founded the [World Wide Web Consortium](https://www.w3.org/about/) "to ensure the long-term growth of the web"; he remains its Emeritus Director.
Sparky Stereo OS builds on W3C work every day (SVG, WebXR and WebXR Layers, Media Capabilities and WebCodecs), and the W3C's people opened doors for it in October 2026:

- **Chris Needham**, co-chair of the [Media and Entertainment Interest Group](https://www.w3.org/groups/ig/me/), who gave Daniel the floor to present the path for 3D on the web on 13 October 2026 ([minutes](https://www.w3.org/2026/10/13-me-minutes.html)), and **Hyojin Song** of LG Electronics, who introduced him there;
- **Ian Jacobs** of the W3C team, who answered how a two-person volunteer distribution can take part and pointed it to the right groups;
- **Milton Ponson**, who chairs the [Procedural Memory Knowledge Representation Community Group](https://www.w3.org/groups/cg/pm-kr/) with Daniel.

**Our gratitude**: the Internet and the Web were given away so that anyone could build on them, and this project is one of the things built.

## 1. Where it started: the people behind the 3D

### 1.1 Vadim Asadov and iZ3D (special thanks)

**Source**: [the 3D origin story](https://github.com/danielcamposramos/sony-bravia-linux/blob/main/docs/3d-origin-story.md), [the iZ3D driver source](https://github.com/bo3b/iZ3D)

In February 2011, Daniel could not afford iZ3D's hardware.
He wrote to **Vadim Asadov**, CEO of iZ3D, the San Diego company behind the 22" passive-polarized 3D monitor and the DirectX driver that forced stereo 3D into games that never shipped with it, with a market-entry pitch for Brazil and a dream: "multiple stereo rendering or capturing to achieve an real hologram", in his own words of 2011.
Vadim answered the business case honestly, and then **gifted Daniel a full "iZ3D All Outputs" licence** (2 February 2011).
That licence is how Max Payne played in anaglyph stereo on an ordinary monitor, years before Daniel touched a 3D television, and it is where this edition began.

After iZ3D closed, Vadim and his team gave the driver's source to the community under the MIT licence, kept at [bo3b/iZ3D](https://github.com/bo3b/iZ3D) by **Bo3b Johnson**, and carried forward by [wiz3D](https://github.com/Stereopticon-Org/wiz3D) (**Eff**, effcol).
Daniel owes Vadim one, and says so here, by name.

### 1.2 Joe Penna

In late 2010, running the iZ3D demo driver, Daniel pitched stereo 3D and YouTube's `yt3d` tags to **Joe Penna** (MysteryGuitarMan), the Brazilian YouTuber famous for his editing, who owned two identical cameras.
Joe's first 3D test went up on 30 December 2010, already tagged for YouTube's 3D player, and "3D Maestro" followed on 1 February 2011.
Joe went on to direct feature films (*Arctic*, *Stowaway*).
**Thank you**, Joe, for taking the tip and showing an audience what two cameras can do.

### 1.3 Michael Jackson and *Captain EO*

**Michael Jackson**, for the songs that have supported Daniel his whole life, to this day.
And for ***Captain EO*** (1986), the 3D film made for Disney's parks, directed by Francis Ford Coppola with George Lucas as executive producer, which carries Daniel's favourite song of all time: **"Another Part of Me"**, first heard in *Captain EO* and released on *Bad* in 1987.
Stereo 3D, music and a theme park: everything this edition is for, in seventeen minutes.

### 1.4 George Lucas

For pushing 3D: producing *Captain EO*, bringing *Star Wars* back to cinemas in 3D, and driving digital cinema, which made 3D cinemas practical.

### 1.5 James Cameron

For ***Avatar*** (2009), the film that brought audiences back to 3D cinemas all over the world, and for the 3D camera system he built with Vince Pace to film it, which pushed cinemas to install 3D projection.

### 1.6 IMAX and its engineers

For **IMAX 3D**.
IMAX was founded in Canada in 1967 by **Graeme Ferguson, Roman Kroitor, Robert Kerr and William C. Shaw**, and its engineers built the first permanent IMAX 3D theatre in Vancouver for Expo 86, where the first IMAX 3D film, *Transitions* (Colin Low and Tony Ianzelo, National Film Board of Canada), was shown.
Their giant screens taught a generation what depth can feel like.

### 1.7 Nikola Tesla

The engineer Daniel set out to follow, as his own profile says: "willing to take Nikola Tesla's steps in research and development of new technology to ease human suffering".

### 1.8 Aaron Swartz

> "Information is power. But like all power, there are those who want to keep it for themselves."
> — Aaron Swartz, *Guerilla Open Access Manifesto* (2008), an epigraph of Daniel's engineering thesis

For open information and open standards.
This edition's documents are licensed under Creative Commons, whose technical work he helped build, and written in Markdown, which he helped shape.
The same fight goes on in display standards: in 2024 the HDMI Forum refused an open-source HDMI® 2.1 implementation for Linux.
Two years later that link is in AMD's open driver: in the kernel since Linux 7.2, and [switched on by default in Linux 7.4](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/gpu/drm/amd/amdgpu/amdgpu_drv.c?h=v7.4#n224), the kernel this edition ships.

### 1.9 Albert Einstein

> "If we knew what we were doing, it would not be called research."
> — attributed to Albert Einstein, an epigraph of Daniel's engineering thesis

### 1.10 Nelson Mandela

> "It always seems impossible until it's done."
> — 👨🏿‍⚖️ Nelson Mandela, the phrase on Daniel's personal website

### 1.11 Mentors, friends and inspirations

- **Sergio Pinheiro**, for mentorship.
- **Engels Espíritos**, for inspiration.
- **Eric Joseph Diolé**, "Zé Dilone", Daniel's mentor in web design, who introduced him to balthaser.com, a web design landmark known worldwide in its day, kept now only by the Wayback Machine ([its oldest capture, 10 May 2000](https://web.archive.org/web/20000510030857/http://www.balthaser.com/)). It was built in Flash: with a Flash emulator such as [Ruffle](https://ruffle.rs/) in the browser, it still plays.
- **Ney Milhomem**, a close friend and visual artist (*artista plástico*), Daniel's partner in design back in the day.

### 1.12 *Short Circuit*, its writers, and Eric Allard

**S. S. Wilson** and **Brent Maddock**, who wrote ***Short Circuit*** (1986, directed by John Badham), for the most incredible film about AI, and for Number 5, "Johnny 5", the best robot ever made.

**[Eric Allard](https://www.linkedin.com/in/eric-allard-001802125/)**, Daniel's friend and an engineer like him, was the film's robotics supervisor, credited for "realizing" the robots ([Wikipedia](https://en.wikipedia.org/wiki/Short_Circuit_(1986_film))).
Syd Mead's design for Number 5 was greatly influenced by Eric's sketches, and John Badham named him the film's "most valuable player".
Most of Number 5's arm movements came from a telemetry suit worn on the puppeteer's upper body, a sensor in every joint carrying the operator's movements to the machine: an early precursor of today's digital motion capture.

In Daniel's own words: "I believe in Robonality™."
The word is Eric's: Robonality™ is Eric Allard's trademark (US trademark application [99047765](https://tsdr.uspto.gov/#caseNumber=99047765&caseType=SERIAL_NO&searchType=statusSearch)).
And for its music, which Daniel played many times while building this edition: "Who's Johnny" (Theme from *Short Circuit*, 1986), sung by **El DeBarge** and written by **Peter Wolf** and **Ina Wolf** and produced by Peter Wolf ([Wikipedia](https://en.wikipedia.org/wiki/Who%27s_Johnny)), and the film's score by **David Shire** ([Wikipedia](https://en.wikipedia.org/wiki/Short_Circuit_(1986_film))).
For Daniel, AI will soon "feel" like Johnny.

---

## 2. The display path

### 2.0 David Fattal and DisplayXR (special thanks)

**Source**: [DisplayXR](https://github.com/DisplayXR/displayxr-runtime), the open OpenXR runtime for 3D displays; our thread with David: [#1928](https://github.com/DisplayXR/displayxr-runtime/issues/1928).

**David Fattal**, co-founder of Leia Inc. and DisplayXR's maintainer, gave this edition his encouragement, his time and his effort, and supported it with the kind of display he builds.
In October 2026:
- he agreed that Sparky Stereo OS ships the DisplayXR runtime;
- he invited us to package it with him;
- he ran our KWin window-geometry publisher on a real Samsung Odyssey 3D, where the position it published matched the painted pixel in all 269 captures;
- he found the one bug that run could find, and told us exactly how to reproduce it.

**Thank you, David.**

The edition's DisplayXR package (ORDER 58, [Sparky-OS/displayxr-packaging](https://github.com/Sparky-OS/displayxr-packaging)) is built from DisplayXR's release tag with the work of the people in its records:
- DisplayXR is a fork of [Monado](https://monado.freedesktop.org/), by Collabora, Ltd. and the Monado contributors (DisplayXR's NOTICE);
- its build carries displayxr-mcp and displayxr-common, by The DisplayXR Project and its contributors;
- programs reach it through the OpenXR loader of the Khronos Group, as Debian packages it;
- it joins the `openxr1-active-runtime` alternatives group of Debian's Monado packaging, maintained by Rylie Pavlik, so both runtimes stay selectable.

**The runtime's start-up heap fault (queue row 762c, 2026-11-21)** was found in libXext's Generic Event code, in the work of the people in X.Org's records:
- libXext's `Xge.c` is by Peter Hutterer, and its `extutil.c` by Jim Fulton (MIT X Consortium); the change that frees the extension record at the last display (ed8d50ba, 2012) is by Chase Douglas, signed off by Peter Hutterer; Alan Coopersmith maintains the file today;
- the fix follows the technique of libXrandr's `Xrandr.c` (Jim Gettys) and of libXext's own extensions, which keep their record for the life of the process;
- David Fattal reported the same symptom in DisplayXR (#2711); the runtime's private X displays and its display hotplug thread are by byungjul and David in DisplayXR's history;
- Valgrind (Julian Seward and its developers) named the write; the debug symbols came from Debian's X Strike Force packaging.
- The edition's libxext 2:1.3.4-1+stereo3d1, which carries the fix, is Debian's packaging of libXext 1.3.4 by the Debian X Strike Force (its 2:1.3.4-1 upload by Sven Joachim and Timo Aaltonen), with Helmut Grohne's `noudeb` build profile from Debian bug 1024924; the fix's upstream form was built and tested with libXext's own CI job on freedesktop.org's ci-templates.

### 2.1 The Linux kernel

**Wireless regulatory database (row 1018).** The Debian kernel team carries Ben Hutchings's certificate patch with Romain Perier's certificate update. Ben Hutchings and Romain Perier maintain Debian's wireless-regdb packaging. Seth Forshee and Chen-Yu Tsai maintained upstream wireless-regdb and supplied the two upstream signing certificates. Johannes Berg is named for cfg80211 and nl80211 in Linux MAINTAINERS. The guest radio and association tests use Jouni Malinen's mac80211_hwsim, hostapd and wpa_supplicant.

**Source**: [kernel.org](https://www.kernel.org/) **License**: GPL-2.0 **What we changed**: amdgpu lists and signals the HDMI® 3D modes a display's EDID declares and times frame packing; full side by side handled in the DRM core, i915, nouveau and amdgpu; nouveau gains 16 bits per colour on Turing and newer; a fix for rumble-less gamepads in hid-betopff; VKMS, the virtual display driver, sets HDMI® 3D modes and composes and writes back the frame of both eyes, on Louis Chauvet's configfs series.
**Credit**: Linus Torvalds and the kernel's developers; the DRM maintainers Dave Airlie and Simona Vetter; Damien Lespiau, whose 2013 change let Intel's i915 offer HDMI® stereo modes; Alastair Bridgewater, whose 2017 series gave nouveau HDMI® 3D output ([0f18d2765ab1](https://github.com/torvalds/linux/commit/0f18d2765ab1)), with Ilia Mirkin's review on the list; the nouveau maintainers Lyude Paul and Danilo Krummrich; Mohamed Ahmed, whose nouveau display series (HDMI® deep colour, IMP mode validation, GB20x display) our kernel carries; AMD's display team; Jim Cromie, whose nouveau fix our kernel carries; Zhenhao Wan, whose nouveau `GETPARAM_GRAPH_UNITS` fix our kernel carried with it in October 2026; Tomasz Pakuła, whose EV_BTN input series ([RFC, January 2026](https://lwn.net/Articles/1052809/)) our kernel carries from build 17; Rodrigo Siqueira and Haneen Mohammed, who created VKMS; Louis Chauvet and José Expósito, whose VKMS configfs work our stereo tests build on; Thomas Wood, for IGT's kms_3d; Adam Jackson and Hans Verkuil, for edid-decode.

**The HDMI® 3D core prepared for dri-devel as an RFC (ORDER 166)** builds on the kernel's own HDMI® 3D work, named from its commits: **Damien Lespiau**'s series of 2013 (the stereo flags of all eight HDMI® 1.4a 3D structures in the mode uAPI, the STEREO_3D client cap, the per-connector opt-in, the mandatory stereo modes, the frame packing timing, the 3D field of the vendor InfoFrame and its helpers); **Thomas Wood**, who added the parsing of 3D_Structure_ALL and 3D_Structure_X (2013); **Thierry Reding**, who wrote the generic HDMI® InfoFrame helpers in `drivers/video/hdmi.c` (2012); **Gustavo Padovan**, whose helper is now `drm_mode_get_hv_timing()` (2014); **Ville Syrjälä**, who moved the stereo flag check into `drm_mode_validate_basic()` (2017); **Jani Nikula**, who fixed the parsing of 3D modes from the HDMI® VSDB (2023); **Cristian Ciocaltea**, whose HDMI® 2.0 work in the HDMI® state helper the TMDS rate patch sits on; and **Adrian Betschart**, whose amdgpu HDMI® 3D series of September 2026 found the same six-byte top-and-bottom InfoFrame need on a JVC projector. The IGT companion builds on **Louis Chauvet**'s VKMS configfs series v7.

**Security fixes our kernel carries from stable and mainline** (build 17, ORDER 627): **Hyunwoo Kim**, who found and fixed CVE-2026-99288 ("NoisyTCP", [his advisory](https://seclists.org/oss-sec/2026/q4/715)) and wrote its follow-up on refcount ordering, with **Eric Dumazet** and **Kuniyuki Iwashima** reviewing and **Paolo Abeni** merging; **Eric Dumazet**, whose fix carries CVE-2026-98432's RCU rule to `ipv6_opt` (reviewed by Hangbin Liu, Jiayuan Chen and Kuniyuki Iwashima, tested by Linkui Xiao), and **Yingjie Wang**, who did the same for `saved_syn` (reviewed by Kuniyuki Iwashima and Eric Dumazet); **Ruide Cao** and **Ren Wei** (MPTCP, reviewed by Matthieu Baerts), **Josef Bacik** (io_uring), **Xiang Mei**, **Weiming Shi**, **Tu Dinh**, **Kaho Jiang**, **Juergen Gross**, **Jan Beulich**, **David Woodhouse**, **Samuel Thibault**, **Michal Pecio**, **Giorgi Kobakhia**, **Dominik Maier** and **YuanZhe Liu**, the authors of the other fixes of series group 46; the stable maintainers **Greg Kroah-Hartman** and **Sasha Levin**, whose linux-7.3.y form we carry; and the kernel CVE team, whose records ([vulns.git](https://git.kernel.org/pub/scm/linux/security/vulns.git)) name what each release fixes.

**Build 18 (ORDER 636)** moves the kernel onto the stable release 7.3.4, so group 46's fixes and every other fix of 7.3.2 to 7.3.4 come with the release, in the form **Greg Kroah-Hartman** and **Sasha Levin** released. It carries three TCP fixes that only mainline has: **Eric Dumazet**'s, so an IPv6 SYN-ACK no longer reads a freed `ireq->pktopts` (reported by **Anvik Loitongbam** and **Yingjie Wang**, reviewed by **Jiayuan Chen**, **Neal Cardwell** and **Kuniyuki Iwashima**, merged by **Paolo Abeni**), and **Hyunwoo Kim**'s two, no coalescing of segments after a FIN and a request socket use-after-free in Fast Open's accept() (reviewed by **Eric Dumazet** and **Kuniyuki Iwashima**, merged by **Jakub Kicinski**). Five of our patches follow 7.3.4's own changes to the code they touch: **Bartu Alev** and **Marco Scardovi** (asus-wmi), **Antheas Kapenekakis** (oxpec), **John Fisher** and **YuBiao Wang** (amdgpu's page-table updates).

**Build 19 (ORDER 606)** moves the kernel onto the stable release 7.3.7, released by **Greg Kroah-Hartman** and **Sasha Levin**, on the **Debian kernel team**'s 7.3.6-1 configuration (its changelog names **Salvatore Bonaccorso** and **Uwe Kleine-König**). It carries 21 security fixes of stable-rc 7.3.8-rc1 that no 7.3.y release has yet: **Masami Hiramatsu** (kprobes), **Julian Anastasov** (IPVS), **Nguyen Ngoc Thang** and **Luiz Augusto von Dentz** (Bluetooth), **Yevgeny Kliteynik** (mlx5, reviewed by **Alex Vesker**), **Kai Vehmanen** (HD audio, reported by **Michal Grzelak**), **Filipe Manana** (btrfs, reviewed by **Qu Wenruo** and **David Sterba**), **Ard Biesheuvel** (EFI, reviewed by **Ilias Apalodimas**, tested by **Jasmeet Bhatia**), **Eric Dumazet** (IPv6 multicast, reviewed by **Hangbin Liu** and **Ido Schimmel**), **Alexei Starovoitov** (BPF), **Shravya KN** (tg3, reviewed by **Simon Horman**), **Zack Rusin** (vmwgfx, reported by **Yunfeng Li**, reviewed by **Maaz Mombasawala**), **Miklos Szeredi** (FUSE and virtiofs) and **Sebastian Reichel** (SPI, tested by **Alexander Shiyan**); syzbot and Sashiko reported several of them. Thirteen files of build 18 left the series because the release itself now has their change, so the kernel takes it from its authors through stable: **Hyunwoo Kim**, **Eric Dumazet** and **Yingjie Wang** (the TCP and socket fixes of group 47), **Charlie-cy Wu** and **Mark Anthony Agarro** (mt76: management frames before a connection), **Hao Li** (slub sheaves), **Ahmed Yaseen** (asus-wmi fan curves), **Takashi Iwai** (USB audio boot quirk), and **Techie Ernie** and **Gustavo Evgucci**, whose two Bluetooth USB ids mainline already listed. In the same release **Fangzhi Zuo**'s FreeSync EDID quirk brings its own KUnit case, which build 19's amdgpu run passes.

**The groups our kernel carries beside its own patches** (build 19's series, author names from each patch): the Debian kernel team's patches, by **Ben Hutchings**, **Bastian Blank** and **Robert Holmes**, with **Serge Hallyn**'s switch for unprivileged user namespaces as Debian carries it; **Masahito S**'s BORE scheduler, ADIOS I/O scheduler and Piece-Of-Cake idle CPU selector; CachyOS's fixes and series by **Eric Naim**, **Peter Jung**, **Christoffer Sandberg**, **Xie Yuanbin**, **Taylor Hewetson**, **Huang Shijie**, **Cole Leavitt**, **Yaroslav Bolyukin** (VESA DSC), **PastellaPNG** and **BreadJS** (Samsung Galaxy Book sound), with **Oleksandr Natalenko**'s form of BBRv3, the congestion control of **Van Jacobson**, **Neal Cardwell**, **Yuchung Cheng**, **Soheil Hassas Yeganeh**, **Priyaranjan Jha**, **Yousuk Seung**, **Kevin Yang**, **Arjun Roy** and **David Morley**; the Open Gaming Collective's handheld series by **Luke D. Jones**, **Derek J. Clark**, **Matías Martínez**, **Hijae Song**, **CVMagic**, **Matthew Anderson**, **fewtarius**, **Bouke Sybren Haarsma**, **Matthew Schwartz**, **Idotoho Reimon Simanjuntak**, **Ahmed Yaseen**, **Philip Mueller**, **Antheas Kapenekakis**, **NaKyle**, **Robert Beckett**, **Alexander Egorov**, **Andrey Smirnov** and **Vishal Badole**; **Kenny Levinsen** (evdev), **Thadeu Lima de Souza Cascardo** and **Jesse Zhang** (amdgpu), **Arun R Murthy** (eDP), **Fangzhi Zuo** and **Tomasz Pakuła** (HDMI 2.1 gaming features).

**Build 20** moves the kernel onto Linux 7.4, released by **Linus Torvalds**, on the **Debian kernel team**'s 7.4-1~exp1 configuration. It takes **Masahito S**'s own 7.4 forms of the BORE scheduler (7.0.6) and the Piece-Of-Cake idle CPU selector (3.0.2), and CachyOS's 7.4 forms where they exist. Five fixes of the 7.4 stable queue come before the first point release has them: **Michael McAllister**'s (the HCI device is unregistered before its transmit buffer is freed) and **Yaohan Li**'s (the receive callbacks wait for the protocol's teardown) in Bluetooth, **Maoyi Xie**'s in the rtw88 USB receive path, and **Tomás Senart**'s and **Hang Zhengyang**'s in io_uring. OpenZFS's support for 7.4 is **Rob Norris**'s work, reviewed by **Brian Behlendorf** and **Tony Hutter**, who also declared the supported kernel; the edition carries those commits on **Debian's ZFS packaging** of 2.4.5. With it come dkms 3.5.2 (**Simone Caronni**, **Daniel Dadap**, **Aurelien Aptel**, **Andreas Beckmann**, **Leonid Bloch**, **Kuan-Ying Lee** and jfhs since 3.4.4), the sched_ext schedulers 1.1.5 (**Andrea Righi**, **Piotr Górski**, **Changwoo Min**, **Tejun Heo**, **Galih Tama**, RitzDaCat, **Kumar Kartikeya Dwivedi**, **David Dai**, **Mohit Mishra**, **Daniel Hodges**, **Lee Trager**, **Hui Su**, **Gavin Guo** and others since 1.1.4) and CachyOS's rules for ananicy 1.1.50 (Kirill, Luracasmus and **Marlon Kranz** since 1.1.49). The kernel settings follow CachyOS-Settings in leaving the huge page collapse threshold to the kernel, a change by sigdie. Three functions that Debian's 7.4 configuration loses are kept: the coreboot firmware options renamed by **Sean Rhodes** (the loss in Debian found by **Tim Pambor**), **Luka Gejak**'s rtw88 driver for the RTL8723BS in place of the staging one, and DAX for virtio file systems (**Miklos Szeredi**'s change of its option). NVIDIA's open modules follow **NVIDIA**'s own Linux 7.4 forms from 620.85.02. The 580 modules for older cards build on 7.4 with **Peter Jung**'s patch from CachyOS's package (committed there by **Vasiliy Stelmachenok**), made of the same NVIDIA forms. Three more fixes of the 7.4 stable queue, for hands-free audio on Intel Bluetooth controllers, are **Zijun Hu**'s. The scheduler loader offers what the schedulers package ships through **Vladislav Nepogodin**'s and **Piotr Górski**'s commits in scx-loader.

**The DisplayLink module on 7.4** is evdi's own work: **Hans van Essen** moved it to Linux 7.4 and **Łukasz Spintzyk** (DisplayLink) made each header's probe stand by itself. The edition carries the two commits on **Harlan Lieberman-Berg**'s Debian package of evdi, first packaged by **Hanno Stock**; **Andreas Beckmann** reported the failure in Debian.

**The way to 7.4** went through its release candidates, released by **Linus Torvalds**. It takes the forms each upstream made for 7.4: the Debian kernel team's 7.4~rc4-1~exp1 (its changelog names **Bastian Blank**, **Salvatore Bonaccorso** and **Loïc Minier**), **Masahito S**'s BORE, and CachyOS's 7.4 branches. In 7.4 the Rust binder of **Alice Ryhl** is the only binder, since **Carlos Llamas** removed the C driver; group 11 leaves because **Fangzhi Zuo**'s and **Tomasz Pakuła**'s work is in mainline, as are **Harinn**'s and **Arun R Murthy**'s fixes; and **Bartu Alev**'s names for the TUF keyboard codes take the place of 17/0024. Three of our files follow 7.4's own moves, made by their authors: **Sean Rhodes** gave the firmware attributes class a public header (the Zotac Zone driver includes it), **Andy Shevchenko** removed `gpio_set_value_cansleep()` (the aw87xxx codec calls what it did), and nouveau's connector holds its EDID as `struct drm_edid` again, read the way 7.4's nouveau reads it (**Mohamed Ahmed**'s maximum bpc change).

### 2.2 Mesa

**Source**: [mesa3d.org](https://mesa3d.org/) **License**: MIT **What we changed**: OpenGL quad buffer, EGL multiview windows and two-layer Vulkan swapchains become one full side by side picture, declared to KWin; a Vulkan layer does the same over drivers outside Mesa.
**Credit**: Brian Paul, who started Mesa in 1993, and the Mesa developers.
The GLX files that patch 0045 (a stereo child is declared once its window is viewable, ORDER 50c) changes are `src/glx/dri_common.c`, `dri_common.h`, `dri3_glx.c` and `drisw_glx.c`; by Mesa's own commit history their main authors are Adam Jackson, Kristian Høgsberg, Mike Blumenkrantz, Emma Anholt, Keith Packard, Marek Olšák, Dave Airlie, Emil Velikov, Ian Romanick, Jeremy Huddleston and Kristóf Ralovich.
Row 830 (a declared surface's lifetime, November 2026) rests on Mesa's Wayland EGL platform, `src/egl/drivers/dri2/platform_wayland.c`, whose header names its authors Kristian Høgsberg and Benjamin Franzke, and on libwayland, by Kristian Høgsberg, Benjamin Franzke, Jason Ekstrand, Jonas Ådahl, Marek Chalupa, Giulio Camuffo, Yong Bakos, Keith Packard and Junio C Hamano with Intel, Collabora, Red Hat, Klarälvdalens Datakonsult, NVIDIA and Samsung, as its copyright file records them.
Its search of upstream found Pierre-Eric Pelloux-Prayer's [amdgpu winsys import and destroy race fix](https://gitlab.freedesktop.org/mesa/mesa/-/commit/ee625bbb02), reviewed by Marek Olšák, in Mesa 26.2.5 and later (26.2.5's release notes list it), and in mpv llyyr's [handling of an unknown output in `wl_surface.enter`](https://github.com/mpv-player/mpv/commit/f4d13e1c2c).
Row 835 (November 2026) carries that commit in the edition's mpv with the one it is built on, Dudemanguy's [handling of all outputs disappearing](https://github.com/mpv-player/mpv/commit/3847a8157f6e), and gives libstereo-declare a connection of its own for the outputs, through libwayland's `wl_display_connect_to_fd` and its event queues, by the libwayland authors named above.
The Kopper test series also carries Mike Blumenkrantz's [Present event-selection correction](https://gitlab.freedesktop.org/mesa/mesa/-/commit/b258e2a051761868734f09774295ee9cee5f7e8d), dated 6 October 2026; it remains outside the package recipe pending integration review.
Row 607 (December 2026) moves the series onto Mesa 26.2.8 as Debian packages it (26.2.8-2), the work of the Debian X Strike Force: its uploaders Timo Aaltonen, Andreas Boll and Emilio Pozuelo Monfort, with the patches Debian carries by Daniel van Vugt and Khem Raj. Patch 0042 leaves because Silvio Vilerino's upstream commit c963b6c8 is in Mesa 26.2.8, and Pierre-Eric Pelloux-Prayer's winsys fix above is in the base. The row's branch on Mesa 26.3.1 (Debian's 26.3.1-1, never merged) drops patches 0020 and 0022 because Timur Kristóf's DRM format modifiers for GFX6 to 8 (merge request 41557) are in that release.
The move to Mesa 26.3.2 on Debian's 26.3.2-2 (December 2026) extends that branch, its rig and its method.
Its packaging is by Timo Aaltonen and the Debian X Strike Force; patches 0020 and 0022 leave for Timur Kristóf's merge request 41557.
The fallback kept for GFX6 to GFX8 cards closes again what that work opened (ac/surface, radv and radeonsi, Timur Kristóf) and two later changes that rest on it: David Rosca's modifiers for radv's video images and Samuel Pitoiset's removal of an older import path.
Its table also names a change on every chip that the edition takes as it is: Jack Boykin's removal of decode tier 3 from radv ([cc8531448615](https://gitlab.freedesktop.org/mesa/mesa/-/commit/cc85314486156ecd872c4934887ab686f6ceb5c9)), reviewed by David Rosca.
On Debian's 26.3.3-1 the series carries Timur Kristóf's four commits of [merge request 47435](https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/47435), reviewed by Pierre-Eric Pelloux-Prayer, which keep layouts with bit 31 set from Chromium and the programs built on it (patches 0050 to 0053); the page on layouts also reads **Thomas Anderson**'s own correction in Chromium, which is not carried.
Its lists were compared on Mesa's DRM shim, which answers as a chip that is not there.
Mesa's anti-lag layer, which gives `VK_AMD_anti_lag` to Vulkan drivers other than radv, is kept as the edition's patch 0049: Daniel Schürmann wrote it, with work by Hans-Kristian Arntzen, Thomas H.P. Andersen, Eric Engestrom and Cooper Morgan, as the history of `src/vulkan/anti-lag-layer` names them; its pacing carries the correction **sung** wrote for the same code in radv's frame pacer ([4fee582ed15a](https://gitlab.freedesktop.org/mesa/mesa/-/commit/4fee582ed15a46556d4fbe46b82e0df6b75843bd), "use the time any queue is busy as the frame time"); one loop of it follows Georg Lehmann's [strict aliasing change](https://gitlab.freedesktop.org/mesa/mesa/-/commit/5ecf1f763242).
The reading of what other systems ship found Nicolas James's [low_latency_layer](https://github.com/Korthos-Software/low_latency_layer), which Kyle Gospodnetich packages for Bazzite; it is a different program and is not carried.

### 2.3 NVIDIA's open GPU kernel modules and egl-wayland

**Source**: [open-gpu-kernel-modules](https://github.com/NVIDIA/open-gpu-kernel-modules), [egl-wayland](https://github.com/NVIDIA/egl-wayland) **License**: MIT and GPL-2.0 (kernel modules); MIT (egl-wayland) **What we changed**: 3D modes built from the display's HDMI® stereo block, and HDMI® deep colour at the depth the display declares, up to 16 bits; egl-wayland learns the two-view window (NVIDIA's own EGL does not take the second view yet, so programs on NVIDIA's driver get their two views from Mesa over NVIDIA's Vulkan driver).
**Credit**: NVIDIA, for opening its kernel modules.
**GPU vendors' repositories**: the edition lets NVIDIA's CUDA and AMD's ROCm keep updating while the display driver stays ours, with apt's pinning rules ([apt_preferences(5)](https://manpages.debian.org/testing/apt/apt_preferences.5.en.html), by the APT developers).
NVIDIA's container toolkit, published twice as different builds of the same versions, was reported to NVIDIA in [nvidia-container-toolkit#2137](https://github.com/NVIDIA/nvidia-container-toolkit/issues/2137).

### 2.4 Xwayland

**Source**: [X.Org](https://www.x.org/) **License**: MIT **What we changed**: four patches give a redirected X11 child window a surface of its own, so a 3D area inside an X11 program can be its own stereo layer.
Since 24.1.13-1+stereo3d5 (ORDER 560) a stereo window's two eyes also reach the compositor whole when Xwayland has no glamor, on a machine without 3D acceleration: on the shared memory backend the pixmap that holds both eyes gets a buffer, is flipped to the window's surface and has both eyes damaged, with a test in Xwayland's own suite.
**Credit**: the X.Org Foundation and the Xwayland developers.
The change of ORDER 560 stands on work the project's history names: **Michel Dänzer**'s Present support without glamor (commit abe3a082, 2024) and his script that tests Xwayland under a headless Weston (250db870, 2020), the Present code of **Roman Gilg** (2018), and the shared memory backend as **Olivier Fourdan** shaped it; the test runs under [Weston](https://gitlab.freedesktop.org/wayland/weston), by the Wayland developers.
Since 24.1.15-1+stereo3d2 (ORDER 561) a stereo window keeps both eyes when its present cannot be flipped (a child window of its own over it, an offset, a frame of another size), and Mesa 26.1.6-1+stereo3d22 takes the declaration back, shows the left view and tells the person where an X server still copies the pair.
That work stands on the Present extension and its DRI3 loader by **Keith Packard** (2013) and **Boyan Ding** (2015), the Xwayland Present code of **Roman Gilg** (2018) with **Michel Dänzer**'s later work on it, the window buffers of Xwayland (Red Hat, 2019), the software GLX path of **George Sapountzis** (2008, 2010), and **Mike Blumenkrantz**'s zink selection in GLX (Mesa merge request 25640, 2023).
The move to Xwayland 26.1.0 (December 2026) is on Timo Aaltonen's Debian packaging of it (2:26.1.0-1); patch 0015 is **Thomas H.P. Andersen**'s merge request 2399, still open there.

### 2.5 KWin

**Source**: [plasma/kwin](https://invent.kde.org/plasma/kwin) **License**: GPL-2.0-or-later **What we changed**: per-eye scene passes, stereo windows and subsurfaces, HDMI® 3D modes and virtual 3D outputs, network screens (a Cast device thrown to) with a monitor's 3D formats and eye swap and "Throw to" in the window menu, whose anaglyph stream uses Eric Dubois's matrices, and depth on the desktop.
**Credit**, as KWin names its authors: Matthias Ettrich, Cristian Tibirna, Daniel M. Duley, Luboš Luňák, Martin Flöser (formerly Martin Gräßlin), David Edmundson, Roman Gilg, Vlad Zahorodnii and Xaver Hugl, and every KWin contributor.
**Fixes carried from KWin's Plasma/6.7 branch** (ORDER 449, in Stereo KWin 6.7.4-2+stereo3d47, upstream's own commits with their authors): **Vlad Zahorodnii**'s 5f587fb72b of 6.7.6, the surface extension state removed with its extension (KWin bug 510116, a crash), with the reporters who traced it on that bug; **Xaver Hugl**'s 37d327ce46 of 6.7.6, hidden items no longer occlude the damage of the windows below them, with **Rafał Domecki**, who wrote the change on master; and **Vlad Zahorodnii**'s 0de99deddb of 6.7.5, the xdg_popup's parent surface as a QPointer, with **zhang shoucheng**, who wrote the change on master.
**A window that resizes itself stays where the person can reach it** (queue rows 642 and 1105, Stereo KWin 6.7.4-2+stereo3d74, upstream's own commits with their authors): **Vlad Zahorodnii**'s 1073df28 (a window the program resizes grows about its centre) and 18b044c2 (it is kept where the person can reach it) of KWin 6.8, with the twenty commits of his they stand on (the xdg window geometry, the move resize tracking, the gravities, the interactive move and resize confinement), **Yifan Zhu** as co-author of 1ac1bd1833; and from KWin's Plasma/6.7 branch on the same files, **zhang shoucheng**'s 17b4440514 (a window above the screen pulled back by its height) and 706e4892c6 (a crash in CustomTile::moveByPixels) and **Xaver Hugl**'s b0474eae4c (flatpak programs with a wrong app ID).
**Effects we are bringing back** (studied in KWin's history; their code returns with its headers and these names): the Resize effect's scaled drawing while a window resizes, by **Thomas Lübking** (2010), for headsets; the old Desktop Cube's cylinder and sphere modes and the C++ Flip Switch, by **Martin Flöser** (then Martin Gräßlin, 2008), for curved virtual monitors and stereo switchers; Present Windows' layouts, by **Rivo Laks** (2007) and **Lucas Murray** (2008), whose flexible grid comes from Komposé 0.5.4 by **Hans Oischinger**, for a headset overview; and Snap Helper, by Lucas Murray (2009), the model for a placement debug overlay.
Their living successors, which we make stereo: the QML Flip Switch and Cover Switch by **Ismael Asensio**, and the Qt Quick 3D Desktop Cube by **Vlad Zahorodnii**.
**Plasma Stereo VR Home** (queue row 1092, Stereo KWin 6.7.4-2+stereo3d71 and the package `plasma-stereo-vr-home`): the home is a scene effect on KWin's QuickSceneEffect and SceneView by **Vlad Zahorodnii**, drawing windows through the window thumbnail (**Martin Flöser** (then Martin Gräßlin), **David Edmundson**, **Vlad Zahorodnii**), and it starts on a screen by its shortcut as the Qt Quick 3D Desktop Cube of kdeplasma-addons does (**Vlad Zahorodnii**). Its laser moves KWin's own pointer through KWin's input (**Martin Flöser** (then Martin Gräßlin), **Roman Gilg**, **Vlad Zahorodnii**, **Harald Sitter**, as input.cpp and pointer_input.cpp name them) with the hovered-window finder and the pointer position limiter of KWin merge request 8671 by **Stanislav Aleksandrov**, carried with his authorship. KRunner opens in front of the person: the KRunner framework by **Aaron Seigo**, **Ryan P. Bitanga**, **Jordi Polo**, **David Edmundson**, **Kai Uwe Broulik** and **Alexander Lohnau**, and Plasma's KRunner in plasma-workspace by its authors. The pose stopping is told through the edition's problems engine, sparky-stereo-problems, by **Daniel Ramos (Capitain Jack)**. Its package builds against KWin's installed development files, from Debian's KWin packaging by the **Debian Qt/KDE Maintainers** (**Aurélien Couderc**, **Patrick Franz**) and KWin's CMake package, whose dependency lines are by **Vlad Zahorodnii**, **Joshua Goins**, **Devin Lin** and **Antonio Rojas**.
**USB-C glasses recognised by their published EDIDs** (queue row 132, Stereo KWin 6.7.4-2+stereo3d68), in the output configuration store **Xaver Hugl** wrote: the EDIDs come from the [Linux Hardware Project](https://github.com/linuxhw/EDID)'s database and the Linux users who uploaded their probes to it (XREAL Air, Nreal Light, VITURE, Rokid Air and Max, TCL SmartGlasses, and the 32:9 control); **Nick Andrade**, whose [xrdome](https://github.com/SDNick484/xrdome) records both modes of a VITURE Pro XR and an XREAL Air 2 Pro; **Sefa Eyeoglu** (Scrumplex), whose [drm/misc issue 53](https://gitlab.freedesktop.org/drm/misc/kernel/-/issues/53) records the XREAL Air and Air 2 Pro; **pgratz**, whose NVIDIA forum report records the VITURE Beast; **8796n**, whose [obs-nyan-real-3dof](https://github.com/8796n/obs-nyan-real-3dof) ties TCL's SmartGlasses to the RayNeo Air series; and **Kevin Durbin**, whose [xreal-linux](https://github.com/kevindurb/xreal-linux) notes describe the XREAL 1S across its modes.
**PC headsets as displays, studied** (queue row 759, Part 1; nothing built yet): the kernel's non-desktop rules, as its commits name their authors: **Dave Airlie** (the property and the first headset quirk, 2017), **Keith Packard**, **Philipp Zabel** (the Windows Mixed Reality, Oculus Rift and PlayStation VR quirks, 2018, and Microsoft's extension for head-mounted displays, 2022), **Lubosz Sarnecki**, **Ryan Pavlik**, **Andres Rodriguez**, **Jan Schmidt**, **Jani Nikula** (DisplayID's primary use, 2023) and **Ralph Campbell**; [Monado](https://monado.freedesktop.org/)'s headset drivers, read for each family's power-up and lens data: the Windows Mixed Reality driver by **Philipp Zabel**, **Nis Madsen**, **Jan Schmidt** (the calibration and its key, after pH5's wmr-config), **Jakob Bornecrantz**, **Mateo de Mayo** and **Nova King**, the Vive Pro 2 driver by **Beyley Cardellio**, and Collabora, Ltd. and the Monado contributors; the headsets' EDIDs from the [Linux Hardware Project](https://github.com/linuxhw/EDID)'s database and the Linux users who uploaded their probes (Acer, Dell, HTC, Oculus, Samsung, Sony, Sensics and Valve headsets), and the Bigscreen Beyond's from [drm/misc issue 39](https://gitlab.freedesktop.org/drm/misc/kernel/-/issues/39) by **Sefa Eyeoglu** (Scrumplex); the VESA DSC series that the Vive Pro 2's highest timings need, by **Yaroslav Bolyukin**, already carried in the edition's kernel.

### 2.6 KScreen and libkscreen

**Source**: [plasma/kscreen](https://invent.kde.org/plasma/kscreen), [plasma/libkscreen](https://invent.kde.org/plasma/libkscreen) **License**: GPL-2.0-or-later (KScreen), LGPL-2.1-or-later (libkscreen) **What we changed**: the display's 3D modes appear beside its other modes, labelled, never chosen automatically.
**Credit**: Daniel Vrátil, Sebastian Kügler, Alejandro Fiestas Olivares, Martin Klapetek, Aleix Pol Gonzalez, Kai Uwe Broulik, David Edmundson, David Redondo, Nate Graham, Roman Gilg, Xaver Hugl, Martin Flöser, Daniel Nicoletti, Frederik Gladhorn, Méven Car and Oliver Beard.

### 2.7 plasma-wayland-protocols

**Source**: [libraries/plasma-wayland-protocols](https://invent.kde.org/libraries/plasma-wayland-protocols) **License**: LGPL-2.1-or-later **What we changed**: `kde-stereo-content-v1`, the one declaration a program makes for a window or a subsurface, and `libstereo-declare` beside it.
**Credit**: Aleix Pol Gonzalez, David Edmundson, Marco Martin, Martin Flöser, Oleg Chernovskiy and Pier Luigi Fiorini.
Version 7 of `kde-stereo-content-v1` tells a surface the person's element limit, the step of depth inside a window (queue row 121); Stereo KWin sends it from the option it reads beside the sunk and popped limits, in `options.cpp` by **Matthias Ettrich**, **Luboš Luňák** and **Martin Gräßlin**, and the surface code of **Martin Gräßlin** and **Vlad Zahorodnii**.

### 2.8 Qt

**Source**: [qt.io](https://www.qt.io/), [codereview.qt-project.org](https://codereview.qt-project.org/) **License**: LGPL-3.0 or GPL-2.0 **What we changed**: stereo EGL window surfaces, a stereo `QOpenGLWidget` as its own surface while the 2D window stays mono, translucent windows keeping their depth; in Qt Multimedia, every stereo packing taken apart in the video output; in Qt SVG, every CSS colour painted at the precision CSS sets.
**Credit**: The Qt Company and the Qt Project's contributors; Qt Multimedia's copyright holders also include Research In Motion and Jolla.
Qt SVG's colour work builds on its developers' own, most of all **Hatem ElKharashy** and **Robert Löhning**, whose `resolveColor()` test our change extends.
Our first Qt change was reviewed within hours by **Tim Blechmann**, with **Artem Dyomin, Nils Petter Skålerud and Jøger Hansegård** as reviewers.
Paper depth (queue row 121) lets a widget declare rectangles inside it at their own depth, drawn per eye in Qt Widgets' repaint path (The Qt Company's `qwidget.cpp`, `qwidgetrepaintmanager.cpp` and `qwidgetwindow.cpp`, with Intel Corporation among `qwidget.cpp`'s holders), and gives every Qt program's print preview (The Qt Company's `QPrintPreviewWidget`) its desk one step behind the window and its paper at the window's plane.
The edition's qt6-base +stereo3d24 carries **David Edmundson**'s Wayland change d6d2a75cdbfe (a subsurface that moves asks for its parent's next frame instead of exposing it at once), reviewed by **David Redondo**, and places a stereo `QOpenGLWidget`'s own window with the technique of Qt's own `QWindowContainer` (queue row 863).
The per-eye render scale for stereo OpenGL widgets builds on **The Qt Company Ltd.** and the **Qt Project** contributors' QOpenGLWidget, QWaylandEglWindow and GLES swapchain in qtbase. The Fraqtive team on ORDER 743 found the dock overlap and proposed separating buffer scale from widget geometry.

### 2.8a The browser: Waterfox and Mozilla's Gecko

**Source**: [Waterfox](https://github.com/BrowserWorks/Waterfox), our fork [Sparky-OS/stereo-waterfox](https://github.com/Sparky-OS/stereo-waterfox); Mozilla's Gecko and WebRender, under the Mozilla Public License 2.0 **What we changed**: WebXR's flat display and the camera hack, both handed to KWin as one declared full side-by-side surface, video marks, CSS depth; with the browser's own compositor in software (software WebRender), the pair keeps its stereo mark through the buffer read back for the compositor, so it is declared on that route too (ORDER 616).
**Credit**: BrowserWorks Ltd and **Alex Kontos**, who makes Waterfox; Mozilla and Firefox's contributors for Gecko and WebRender.
The software route rests on the Wayland native compositor for software WebRender that **Robert Mader** added to Firefox (Mozilla bug 1711224, 2021: the native surfaces in shared memory buffers that the edition's declaration now reaches).
The flat WebXR display's separation (ORDER 750d) rests on Mozilla's WebXR implementation in `dom/vr`: the session code our patch changes (`dom/vr/XRSession.cpp`) was written mostly by **Daosheng Mu**, **Imanol Fernandez**, **Emilio Cobos Álvarez**, **Simon Giesecke** and **Kearwood Gilbert**, among the authors that file's history in Mozilla's repository names (read on 2026-11-19).
The inline stereo session builds on the immersive fit and test rig from row 760.
Its request path, where the gesture rule changes, is Kearwood Gilbert's `dom/vr/XRSystem.cpp`; the gamepad that moves the flat viewer goes through Gecko's gamepad service, `dom/gamepad/GamepadManager.cpp`, whose history in Mozilla's repository names **Daosheng Mu** for most of it, with **Chih-Yi Leu**, who moved the gamepad API onto its present channel, and **Chung-Sheng Fu** (read on 2026-12-18).
Its tests run the **Immersive Web Community Group**'s [WebXR samples](https://github.com/immersive-web/webxr-samples) unmodified (MIT; `inline-stereo.html` © 2026 and `immersive-vr-session.html` © 2018 The Immersive Web Community Group, read at commit 6d548461), with the group's [`@webxr-input-profiles/motion-controllers`](https://github.com/immersive-web/webxr-input-profiles) 1.0.0 that the samples import (W3C Software and Document License, by its contributors, as the repository's LICENSE.md says).
The placement of the flat display's two eye cameras (the eyes a fixed distance apart, the screen plane at the screen's distance, brought forward to twice the nearest thing) follows **Paul Bourke**'s ["Calculating Stereo Pairs"](https://paulbourke.net/stereoscopy/stereorender/) (July 1999), with convergence set from the scene's depth as NVIDIA's "3D Vision Automatic Best Practices Guide" (BPG-05394-001, July 2010, by **John McDonald**, as its change history names him) advises.
**Chris H-C** wrote Mozilla's [use counter generator](https://github.com/mozilla-firefox/firefox/commit/1892a9e1eb8796621c2680891d0e27ac7b3bbd58) and [mapping to Glean metrics](https://github.com/mozilla-firefox/firefox/commit/ac6241a7d1288d8f94ddda398ca2ce6efd55d48a), which the edition adapts to omit its own CSS depth property.

### 2.9 The stereo virtual machine

[A virtual machine with a 3D display](docs/stereo-vm.md) builds on these projects.
Names come from each project's records: source headers, MAINTAINERS, git history and Debian's control files.

- **[QEMU](https://www.qemu.org/)** (our fork: [Sparky-OS/qemu](https://github.com/Sparky-OS/qemu/tree/stereo3d)): started by Fabrice Bellard and developed by its community. Gerd Hoffmann wrote virtio-gpu, where the stereo scanouts are added; Marc-André Lureau maintains QEMU's graphics. QEMU's policy declines AI-generated code, so our changes stay in the fork.
- **[SPICE](https://www.spice-space.org/)** (spice, spice-gtk, spice-protocol and spice-common; our forks on [freedesktop.org](https://gitlab.freedesktop.org/danielcamposramos)): the most frequent authors in their histories are Frediano Ziglio, Christophe Fergeau, Marc-André Lureau, Alexander Larsson, Alon Levy and Victor Toso. Frediano Ziglio's symbol-visibility work is what our library builds rely on, and Marc-André Lureau reviewed and merged our crash fix ([spice-gtk !159](https://gitlab.freedesktop.org/spice/spice-gtk/-/merge_requests/159)).
- **[Karton](https://invent.kde.org/system/karton)** (our fork: [danielcamposramos/karton](https://invent.kde.org/danielcamposramos/karton/-/tree/stereo3d)): Aaron Rainbolt, its initial developer, and Derek Lin.
- **Debian's packaging** we build on: Michael Tokarev for QEMU, spice and spice-protocol (Debian QEMU Team); Jeremy Bícha, Laurent Bigonville and Lin Qigang for spice-gtk (Debian GNOME team).
- **[GTK](https://gitlab.gnome.org/GNOME/gtk)** (the stereo GtkGLArea of the edition's gtk4 build, ORDER 137): Emmanuele Bassi wrote GtkGLArea (the copyright line of gtk/gtkglarea.c, 2014); Matthias Clasen wrote GtkGraphicsOffload and the subsurface offload that the stereo area hands its picture over with (the author line of gtk/gtkgraphicsoffload.c and the 2023 copyright of gsk/gskoffload.c), with Benjamin Otte; Robert Mader's recent work on the Wayland subsurface code (gdk/wayland/gdksubsurface-wayland.c) is what the area attaches through. Debian's packaging: Simon McVittie and Jeremy Bícha (the Uploaders of gtk4's source package, Debian GNOME team). The protocol the area declares with is `kde_stereo_content_v1`, carried from [libstereo-declare](https://github.com/Sparky-OS/libstereo-declare).
- **GTK's colour states** (the format and colour state of the edition's GtkGLArea, queue row 137, milestone 3): Matthias Clasen wrote GdkColorState and GdkCicpParams (the copyright lines of gdk/gdkcolorstate.c and gdk/gdkcicpparams.c, 2024) and GDK's Wayland colour management, with Benjamin Otte, Sebastian Wick and Jeremy Bícha (the history of gdk/wayland/gdkwaylandcolor.c); the area's colour state is theirs, handed on unchanged. The tone curve the area's colour test predicts with is KWin's own (src/core/colorpipeline.cpp, Xaver Hugl, 2024). The X11 child window of a stereo area and its clipping under its siblings are queue row 160's work in Stereo KWin and Mesa.
- **GTK 3** (the stereo GtkGLArea of the edition's gtk+3.0 build, queue row 137, milestone 4; names from the file headers and the gtk-3-24 history of each file): Emmanuele Bassi wrote GtkGLArea (the copyright line of gtk/gtkglarea.c, 2014) and GDK's GL contexts (gdk/gdkglcontext.c), with Alexander Larsson and Matthias Clasen, who wrote most of the later changes to both; GDK 3's Wayland windows and subsurfaces (gdk/wayland/gdkwindow-wayland.c) are mostly the work of Jonas Ådahl, Jasper St. Pierre, Carlos Garnacho, Olivier Fourdan and Matthias Clasen, and Robert Mader added the frame callbacks of surfaces a program makes itself (d3316a37, 2021); GtkWindow carries the copyright line of Peter Mattis, Spencer Kimball and Josh MacDonald and the GTK+ Team's; the OpenGL Area demo is Emmanuele Bassi's, Matthias Clasen's and Alexander Larsson's. The API takes GTK 4's names, so GdkColorState and GdkCicpParams follow Matthias Clasen's and Benjamin Otte's design. The protocols the area speaks, from their XML copyright lines: wp_color_management_v1 by Sebastian Wick, Erwin Burema, AMD, Collabora, Xaver Hugl and Red Hat; wp_viewporter and zwp_linux_dmabuf_v1 by Collabora. Debian's packaging: Simon McVittie, Dmitry Shachnev and Jeremy Bícha (the Uploaders of gtk+3.0, Debian GNOME team).
- **[Celluloid](https://github.com/celluloid-player/celluloid)** (3D films in 3D in the edition's celluloid build, queue row 137): written by gnome-mpv (the copyright line of its sources, since 2014) with Connor Duncan, Gaurav Narula, Harenome Ranaivoarivony Razanajato, Michael Heyns, Mingye Wang (Arthur2e5), Patrick Griffis, Sun, gipawu, tista500 and xuzhen (its AUTHORS file). Debian's packaging: Ximin Luo and Danial Behzadi (the Uploaders of its source package, Debian Multimedia Maintainers). The project does not take changes written with AI assistance, so our patch stays in the edition's package.
- **[mpv](https://mpv.io/)'s render API** (one view of a 3D video per render call, mpv-dmo +stereo3d12): wm4 wrote the render API in 2018 ("client API: deprecate opengl-cb API and introduce a replacement API", libmpv/render.h and video/out/vo_libmpv.c); Kacper Michajłow, der richter and Dudemanguy have kept it since (the files' history). The parameter we add sits beside theirs and changes nothing for a client that does not pass it.

### 2.10 The test benches

The [vkms-stereo-bench](tools/vkms-stereo-bench/README.md) and [hibernate-bench](tools/hibernate-bench/README.md) tools run on these projects, besides QEMU, IGT's `kms_3d` and edid-decode, credited above.
Names come from each project's Debian copyright records.

- **[mmdebstrap](https://gitlab.mister-muffin.de/josch/mmdebstrap/)**: Johannes Schauer Marin Rodrigues, its author and its Debian maintainer. It builds the bench's root file system of Debian testing plus the edition's packages, with no root needed.
- **[BusyBox](https://busybox.net/)**: the BusyBox developers, among them Erik Andersen, its first author in Debian's records. The bench's guest runs a static BusyBox as its init and shell.
- **[swtpm](https://github.com/stefanberger/swtpm)**: Stefan Berger and IBM Corporation. The software TPM 2.0 of hibernate-bench.
- **[apitrace](https://apitrace.github.io/)**: Jose Fonseca and Zack Rusin, as Debian's records name them. It records a screensaver's OpenGL calls once, so its picture with and without the stereo layer can be compared call for call.
- **[Valgrind](https://valgrind.org/)**: Julian Seward and the Valgrind developers. Its memcheck found the memory GL Snake's light read without ever setting it.
- **Docker's default seccomp profile** ([moby/profiles](https://github.com/moby/profiles)): the Moby project. The screensaver audit runs under it with one personality added, so programs can run with address randomisation off.
- **[OpenStreetMap](https://www.openstreetmap.org/copyright)**: © OpenStreetMap contributors, data under the Open Database License. Mapscroller shows their map; the audit keeps only the coordinates it asks for and draws synthetic tiles there, storing none of OpenStreetMap's.

---

## 3. Video

| Program | Licence | What we changed | Credit |
|---|---|---|---|
| [FFmpeg](https://ffmpeg.org/) | LGPL-2.1-or-later | The H.264, H.265 and VVC frame packing SEI kept for every frame, and the stream's own declaration first; a Matroska pair's display size read as one plane only when a view of the frame as declared cannot be a whole picture | Fabrice Bellard, who started FFmpeg in 2000, Michael Niedermayer and the FFmpeg developers; the Matroska demuxer's stereo display multiplier by Aaron Colwell (2015, committed by wm4), the muxer's one-plane display size by Michael Niedermayer (2013) and James Almer (2016) |
| [mpv](https://mpv.io/) | LGPL-2.1-or-later | Layout read from the stream, every packing unpacked, the video in its own layer; a Matroska pair's display size read as one plane only when it must be | The mpv developers; our change was merged by **Kacper Michajłow** |
| [MKVToolNix](https://mkvtoolnix.download/) | GPL-2.0-or-later | Nothing changed for the display size; its `mkvmerge`, `mkvinfo` and `mkvpropedit` make and check the fixtures of the shape of an eye | Moritz Bunkus and the MKVToolNix contributors |
| [MpvQt](https://invent.kde.org/libraries/mpvqt) | LGPL | A stereo video layer below the window | George Florea Bănuș |
| [Haruna](https://invent.kde.org/multimedia/haruna) | GPL-3.0-or-later | 3D videos in the layer, controls identical in both eyes | George Florea Bănuș, Muhammet Sadık Uğursoy |
| [VLC](https://www.videolan.org/) | GPL-2.0-or-later | VLC Stereo: the SEI and Matroska's StereoMode read, both views shown | VideoLAN and the VLC team, among them Jean-Baptiste Kempf and Rémi Denis-Courmont |
| [Dragon Player](https://apps.kde.org/dragonplayer/) | GPL-2.0 or GPL-3.0 | Every packing of H.264 Table D-8 (V15, 08/2024; D-9 in V16, 06/2026), an input menu, Swap Eyes | Eike Hein, Harald Sitter, Marco Martin, Nate Graham |
| [Kdenlive](https://kdenlive.org/) and [MLT](https://www.mltframework.org/) | GPL-2.0-or-later, LGPL-2.1-or-later | A clip knows its packing; renders write the SEI and StereoMode; the monitor in 3D by default, 3D render presets (H.264 and HEVC, MP4 and Matroska), clips of any packing taken apart side by side in MLT, thumbnails from the left eye (ORDER 61e) | Kdenlive: Jean-Baptiste Mardelle, Nicolas Carion, Julius Künzel, Vincent Pinon, Eric Jiang, Simon A. Eugster, Jason Wood. MLT: Charles Yates, Dan Dennedy (Meltytech) |
| [Bino](https://bino3d.org/) | GPL-3.0-or-later | Any input, always full side by side out; a right-eye-first fix | Martin Lambers |
| [PlasmaTube](https://apps.kde.org/plasmatube/) | GPL-3.0-or-later | 3D from the stream, the `yt3d` tags or the frame's shape | Linus Jahn, Devin Lin, Joshua Goins |
| [Plank Player](https://invent.kde.org/plasma/plank-player) | GPL-2.0-or-later | The video as its own declared surface, OSD in both eyes | Aditya Mehra |

### 3.1 Phone display and movie renderer

Checked 11 October 2026.
These projects support the phone display implementation and its emulated proofs; release packaging is still pending.
Names and licences below come from the linked source headers and project records.
Existing KWin, libkscreen, Qt and FFmpeg credits above also apply.

| Project | Source record and licence | Credit and contribution |
|---|---|---|
| KRdp | [Session source](https://github.com/KDE/krdp/blob/22af703f87b7a14150ade68218274e99f8618650/src/AbstractSession.cpp), KDE LGPL alternatives; [video source](https://github.com/KDE/krdp/blob/22af703f87b7a14150ade68218274e99f8618650/src/VideoStream.cpp), GPL-2.0-or-later | KDE, Aleix Pol Gonzalez and Arjen Hiemstra; Pascal Nowack and GNOME Remote Desktop for the video code KRdp credits. Virtual-output capture and RDP transport. |
| KPipeWire | [Encoder factory](https://github.com/KDE/kpipewire/blob/46c2d619f26e8f7bf59547a28c64913948665184/src/pipewireproduce.cpp), KDE LGPL alternatives | KDE and Aleix Pol Gonzalez. PipeWire capture and video encoding. |
| KPipeWire: the item that shows a stream (queue row 1309) | [PipeWireSourceItem](https://invent.kde.org/plasma/kpipewire/-/blob/master/src/pipewiresourceitem.cpp) and [PipeWireSourceStream](https://invent.kde.org/plasma/kpipewire/-/blob/master/src/pipewiresourcestream.cpp), KDE LGPL alternatives | Aleix Pol Gonzalez (the item and the stream), Red Hat and Jan Grulich (the stream). A window's live preview drawn per eye on a 3D output. |
| Plasma Desktop: the task manager's tooltip (queue row 1309) | [ToolTipInstance.qml](https://invent.kde.org/plasma/plasma-desktop/-/blob/master/applets/taskmanager/qml/ToolTipInstance.qml), LGPL-2.0-or-later | Sebastian Kügler, Martin Gräßlin, Kai Uwe Broulik, Roman Gilg and Nate Graham. The preview whose picture the row measures; its drop shadow kept for a pair shown in a layer. Niccolò Venerandi's upstream commit [11a9198c](https://invent.kde.org/plasma/plasma-desktop/-/commit/11a9198c6dc9700f94a672ce058e8f37d2785a09) ("applets/taskmanager: don't let the tooltip scrollbar cover thumbnails", merge request 4312, KDE bug 518402), carried unchanged in plasma-desktop +stereo3d6. |
| KDE Connect | [Virtual monitor plugin](https://github.com/KDE/kdeconnect-kde/blob/28d93d50d9dfcf49224525ce77ec42df88ee53f9/plugins/virtualmonitor/virtualmonitorplugin.cpp), KDE GPL alternatives | KDE, Aleix Pol i Gonzalez and Fabian Arndt. Paired discovery and virtual-monitor handoff. |
| KDE Connect remote desktop | [kdeconnect-kde !996](https://invent.kde.org/network/kdeconnect-kde/-/merge_requests/996) and [kdeconnect-android !673](https://invent.kde.org/network/kdeconnect-android/-/merge_requests/673), open merge requests, KDE GPL alternatives | Fabian Druschke: screencast over RDP with remote control on the desktop, and the embedded RDP client on Android. The phone headset's receiver is built on them. Aleix Pol Gonzalez's draft [!543](https://invent.kde.org/network/kdeconnect-android/-/merge_requests/543) explores the phone as an RDP host. |
| KDE Connect remote desktop receiver | [Desktop !996](https://invent.kde.org/network/kdeconnect-kde/-/merge_requests/996) and [Android !673](https://invent.kde.org/network/kdeconnect-android/-/merge_requests/673), KDE GPL alternatives | Fabian Druschke and the KDE Connect contributors. The paired handoff and embedded Android receiver extended by this work. |
| AndroidX Media3 | [Project](https://github.com/androidx/media), Apache-2.0 | Google and the AndroidX Media3 contributors. Local movie playback and stereo metadata extraction, including pull request #3439. |
| FreeRDP | [Android client](https://github.com/FreeRDP/FreeRDP/blob/87baff6c80e16087c146937bca81d2bdb788e236/client/Android/Studio/freeRDPCore/src/main/cpp/android_freerdp.c), Apache-2.0 | The FreeRDP contributors, Marc-Andre Moreau, Thincast Technologies, Martin Fleisz, Armin Novak and Bernhard Miklautz. Android RDP client and decoder integration. |
| Cardboard SDK | [Native API](https://github.com/googlevr/cardboard/blob/5969239e7c87f4cd64c8ec170ce1e7f4eb559e37/sdk/include/cardboard.h), Apache-2.0 | Google and the Cardboard contributors. Lens calibration, distortion meshes and eye textures. The repository's Unity plugin files have a separate licence and are outside this native viewer. |
| Universal Media Server | [Project record](https://github.com/UniversalMediaServer/UniversalMediaServer/blob/1b1cb16dce26a40da3774bf3bc31202a1049e25d/pom.xml), GPL-2.0 | Universal Media Server contributors, including SubJunk, credited in the upstream-review section below. Renderer profiles and movie delivery. |
| jUPnP and its Cling origins | [Project record](https://github.com/jupnp/jupnp/blob/dbe0782bcd8e3283ae2f8d177cc4014b19593084/pom.xml), CDDL-1.0; [Android service](https://github.com/jupnp/jupnp/blob/dbe0782bcd8e3283ae2f8d177cc4014b19593084/bundles/org.jupnp.android/src/main/java/org/jupnp/android/AndroidUpnpServiceImpl.java) | Kai Kreuzer, Christian Bauer and the jUPnP/Cling contributors. UPnP services used by UMS; studied as an Android alternative, not the chosen phone stack. |
| pupnp / Portable SDK for UPnP Devices | [COPYING](https://github.com/pupnp/pupnp/blob/79fc9f5dbd208888b220dcc0f4d0464bebbfa756/COPYING) and [THANKS](https://github.com/pupnp/pupnp/blob/79fc9f5dbd208888b220dcc0f4d0464bebbfa756/THANKS), BSD three-clause terms | Intel Corporation and the contributors named in THANKS. Native UPnP discovery and the Android movie renderer. |
| PhoneVR | [Project README](https://github.com/PhoneVR-Developers/PhoneVR/blob/7fdcebee4a662eb8a1c7a8b19774aac71820a772/README.md) and [licence](https://github.com/PhoneVR-Developers/PhoneVR/blob/7fdcebee4a662eb8a1c7a8b19774aac71820a772/LICENSE), GPL-3.0 | PhoneVR Developers and its contributors, including Harsha Raghu, whose [migration PR #410](https://github.com/PhoneVR-Developers/PhoneVR/pull/410) is the basis of the current-ALVR caller migration and emulated tracking/reprojection proof. Physical-device qualification remains separate. |
| ALVR | [Licence](https://github.com/alvr-org/ALVR/blob/e0d83b46168449cb0bb514770dd926b0ed85c55a/LICENSE), MIT | polygraphene, alvr-org and the ALVR contributors. The later tracked-headset transport. |
| UPnP AV and DLNA specifications | [MediaServer:4 and MediaRenderer:3 specifications](https://openconnectivity.org/developer/specifications/upnp-resources/upnp/mediaserver4-and-mediarenderer3/) | UPnP Forum, Open Connectivity Foundation and Digital Living Network Alliance. Discovery, media services and interoperability specifications; citing them does not imply certification. |

## 4. Science and engineering

| Program | Licence | What we changed | Credit |
|---|---|---|---|
| [Marble](https://apps.kde.org/marble/) | LGPL-2.1-or-later | The globe from one world and two cameras; since queue row 818 its Qt Quick item's pair, fitted to the person's limits, for the RadioGlobe widget | Torsten Rahn, Inge Wallin, Carlos Licea, Jens-Michael Hoffmann, Bernhard Beschow, Adam Dabrowski, Dennis Nienhüser, Pino Toscano and the many Marble authors |
| Marble's Earth maps shown by the RadioGlobe widget (Blue Marble and the city lights, in `marble-qt-data`) | Public domain | Shown as installed, by day and by night | Blue Marble: NASA Goddard Space Flight Center Earth Observatory; the Earth at night: Marc Imhoff of NASA GSFC, Christopher Elvidge of NOAA NGDC, and Craig Mayhew and Robert Simmon of NASA GSFC; as Marble's own map files credit them |
| Marble's map themes of the Moon and the planets (`sparky-stereo-marble-planets`) | Public domain | The Moon, Mercury, Venus, Mars and moons of Jupiter and Saturn installed for the stereo globe, as Marble's own map catalogue offers them | NASA, NASA/JPL-Caltech, NASA/SDIO and the Space Science Institute, courtesy of the USGS Astrogeology Research Program, as each theme's record states; the themes as KDE's Marble catalogue packages them |
| [KAlgebra](https://apps.kde.org/kalgebra/) and [Analitza](https://invent.kde.org/education/analitza) | GPL-2.0-or-later | The 3D plot drawn once per eye | Aleix Pol Gonzalez, Carl Schwan; KAlgebra also Swapnil Tripathi; Analitza also Percy Camilo Triveño Aucahuasi and Pino Toscano |
| [Kalzium](https://apps.kde.org/kalzium/) and [Avogadro](https://avogadro.cc/) | GPL-2.0-or-later, BSD-3-Clause | Molecules in stereo; why Kalzium drew no molecule with Avogadro 2 (KDE bug 463018) | Kalzium: Carsten Niehaus, Andreas Cord-Landwehr, Marcus D. Hanwell, Inge Wallin and others. Avogadro: Geoff Hutchison, Marcus D. Hanwell and Kitware |
| [Kubrick](https://apps.kde.org/kubrick/) | GPL-2.0-or-later | The cube once per eye | Ian Wadham |
| [Netgen](https://ngsolve.org/) | LGPL-2.0-or-later | `-stereo` that does what it says, its drawing area (a Tk and Togl child window) shown in 3D; rebased on Debian's 6.2.2606+dfsg1-3; the drawing area fitted to the person's depth limits, with Enable 3D on by default (row 50, step 5) | Joachim Schöberl; Debian packaging by the Debian Science Maintainers (Kurt Kremitzki, Tobias Frost, Francesco Ballarin, Drew Parsons) |
| [Jmol](https://jmol.sourceforge.net/) | LGPL-2.1 | `stereo 5` with `set perspectiveDepth off` as the full-width, left-eye-first setting (issue 58), the preset of the edition's build, whose display is a declared 3D area (ORDER 50 step 4) | Bob Hanson, who answered the question, and the Jmol developers; Debian's packaging by the Debichem Team |
| [ParaView](https://www.paraview.org/) | BSD-3-Clause | Its Crystal Eyes stereo re-tested on the edition: a declared pair on both routes and both cards; the draw-buffer warnings of issue 19038. The edition's ParaView (ORDER 50 step 5) offers one stereo output, the declared pair, with "Enable 3D" | Kitware and the ParaView developers; Scott Wittenburg (merge requests 7667 and 7994), Cory Quammen (merge request 7363), Mathieu Westphal (issue 19038); Debian's packaging by the Debian Science Maintainers and Alastair McKinstry, on whose source package ours is built |
| [Matplotlib](https://matplotlib.org/) | Matplotlib License (PSF-based) | Its 3D projection (mplot3d) read for the edition's own stereo module, python3-stereo-matplotlib, which lives outside Matplotlib | The Matplotlib development team |
| [PyMOL](https://github.com/schrodinger/pymol-open-source) | Open-Source PyMOL licence (its LICENSE file) | The open-source build with one stereo output, the quad buffer, shown by Stereo KWin; carried from Debian unstable (3.1.0+dfsg-1) | Warren L. DeLano, Jason Vertrees, Blaine Bell, Thomas Holder, Piotr Rotkiewicz, Tor Colvin and the other authors of its AUTHORS file; Schrodinger, LLC; Debian packaging by the Debichem Team (Michael Banck, Tatiana Malygina, Stuart Prescott and earlier packagers) |
| [OpenSCAD](https://openscad.org/) pull request 7112 | GPL-2.0-or-later | The optional stereo preview offered upstream, held until the 2026.11 release | Jordan Brown and Torsten Paul, who reviewed it, and Marius Kintel and the OpenSCAD developers |
| OpenSCAD 2026.11 in the edition (queue row 50, step 4) | GPL-2.0-or-later with the CGAL linking exception; Manifold Apache-2.0 | The package from upstream's 2026.11 release candidate, with the 3D view as a declared stereo pair fitted to the person's depth limits | Marius Kintel, OpenSCAD's maintainer, Claire Xenia Wolf, and the developers OpenSCAD's about box lists; Jordan Brown and Torsten Paul, who reviewed pull request 7112; Kristian Nielsen and Christian M. Amsüss, whose Debian packaging of 2021.01 is the base of ours; The Manifold Authors (Emmett Lalish), whose library is built in; Karl Ljungkvist, whose analysis on upstream issue 7205 tells which mimalloc versions OpenSCAD may link |
| [VTK](https://vtk.org/) | BSD-3-Clause | Read for the window-size bug: merge request 13642 (`vtkCamera::UpdateStereo`). The Qt adapter's draw-buffer state fault behind ParaView issue 19038, fixed in the edition's vtk9 (ORDER 50 step 5) with the technique of merge request 4818, which moved `QVTKOpenGLNativeWidget`'s blit to the state object. The colour-size warnings of a flat Qt view on Wayland, fixed in vtk9 +stereo3d2 with the technique of dc7b841a ("Do not query a missing depth attachment"); 29fc5a9b (issue 19474) had fixed the same warnings on macOS | Dan Lipsa; Cory Quammen (merge request 4818); Spiros Tsalikis (dc7b841a); Jaswant Panchumarti (29fc5a9b); Kitware and the VTK developers; Debian's packaging by the Debian Science Maintainers, Anton Gladky, Gert Wollny and Nico Schlömer, on whose source package ours is built |
| [Blender](https://www.blender.org/) | GPL-2.0-or-later | Every window a quad-buffer (Time Sequential) window, so a scene's stereoscopy shows at once; GHOST's EGL keeps the stereo request with two views on Wayland; a mono context instead of an exit when GLX has no stereo; the right eye follows mono frames after stereo stops | The Blender Foundation and the Blender developers, from Ton Roosendaal's first Blender on; Debian's packaging by the Debian Multimedia Maintainers and Matteo F. Vescovi; Viktor Pashaiev and Antoine Lassagne, whose changes to it name the Python modules Blender's scripts import |
| [GNU Octave](https://octave.org/) | GPL-3.0-or-later | `stereo` figure properties; in row 50 step 5 each 3D axes of a stereo figure fitted to the person's depth limits, Enable 3D in the figure's Tools menu, the welcome example in ten languages | John W. Eaton and the Octave developers (the files changed, `gl-render.cc`, `GLCanvas.cc` and `Figure.cc`, are the Octave Project Developers', 2008 to 2026); the Debian Octave Group, Sébastien Villemot and Rafael Laboissière, on whose source package ours is built |
| [FreeCAD](https://www.freecad.org/) | LGPL-2.1-or-later; Coin3D and Quarter BSD-3-Clause | In row 50 step 5 the 3D view drawn as a stereo pair fitted to the person's depth limits, the quad-buffer entry made to work as Enable 3D, built on Debian's 1.1.3+dfsg-3; in its second round a translucent pixel counted at the weighted mean of what it shows (two passes fogged through Coin's own `SoEnvironment`), and the Framebuffer render type drawn as a pair | The FreeCAD developers and the contributors its `src/Doc/CONTRIBUTORS` names (Jürgen Riegel, Werner Mayer and Yorik van Havre among them); Coin3D and Quarter, Kongsberg Oil & Gas Technologies AS and the Coin3D developers; Grzegorz Kwacz, whose pull request 30634 removed upstream's stereo views and named why (they did not work); the FreeCAD Packaging Team, Tobias Frost and Kurt Kremitzki, on whose source package ours is built |
| FreeCAD's contribution rules and reviews, for the skill [contrib-freecad](skills/contrib-freecad/SKILL.md) (ORDER 903) | `CONTRIBUTING.md`, `AGENTS.md` and `contrib/guidelines` in FreeCAD's LGPL-2.1-or-later tree; `AI_POLICY.md` CC BY 4.0; the Developers Handbook has no licence file and is quoted briefly with its page named | The rules quoted and linked with their lines; the reviews of thirty viewer pull requests quoted by number; FreeCAD's own lint scripts run as they are | Max Wilfinger (the contributor guidelines and `AGENTS.md`, pull request 33660), Pieter Hijma and Louis Gombert (`AI_POLICY.md`), Chris Hennes (`SECURITY.md`), the handbook's authors (PhoneDroid, Céleste Wouters, Frank Martinez, sliptonic and others); the reviewers quoted: Chris Hennes, Kacper Donat, João Matos, Céleste Wouters, Benjamin Nauck, Flaviu Tamas, mnesarco, FEA-eng, Pieter Hijma; Grzegorz Kwacz, whose pull request 30634 and issue thread set where the stereo view stands; Turan Furkan Topak, who asked to keep it |
| [GRASS GIS](https://grass.osgeo.org/), [KiCad](https://www.kicad.org/), [OpenSCAD](https://openscad.org/), [F3D](https://f3d.app/) | GPL family, BSD-3-Clause (F3D) | Stereo views; for F3D: libf3d as shared packages, the window as one declared stereo surface, a pair thumbnail for every model | The GRASS Development Team; Jean-Pierre Charras and the KiCad developers; Marius Kintel and the OpenSCAD developers; Mathieu Westphal, Michael Migliore, Kitware and the F3D-APP Foundation (F3D's LICENSE.md); Francois Mazen, who maintains F3D in Debian (its changelog), on whose source package ours is built |
| KiCad's 3D viewer and GRASS GIS's 3D view (NVIZ) in the edition (ORDER 50, step 3) | GPL family (the files changed are GPL-2.0-or-later in both) | The two programs' cameras fitted to the person's depth limits; the GRASS GUI on X11 when wxWidgets' GL canvas has no EGL | Mario Luzeiro, who wrote KiCad's 3D viewer camera and canvas, and the KiCad developers (AUTHORS.txt); Alex Shvartzkop, whose KiCad change fd160e7d ("Force x11 backend if wxWidgets or KiCad are built without EGL support") is the technique the edition's GRASS GUI takes; Bill Brown (USACERL), who wrote GRASS's ogsf view code, Pierre de Mouveaux and Martin Landa; Martin Landa and Anna Kratochvilova, who wrote the wxGUI 3D view; the GRASS Development Team; the Debian Electronics Team (Carsten Schoenert, Georges Khaznadar) and the Debian GIS Project, on whose source packages ours are built |
| [CloudCompare](https://www.cloudcompare.org/) | GPL-2.0-or-later (Debian's copyright file) | The 3D view in stereo: the stereo window gets its stereo format, one Enable 3D mode, the separation from the person's depth limits; upstream's side-by-side mode (pull request 2274) was read | Daniel Girardeau-Montaut and the CloudCompare contributors (EDF R&D, Telecom ParisTech); Debian's packaging, now with the Debian QA Group, by Alex Myczko, Adrian Bunk, Omar Zagonel El Laden and the maintainers its changelog names |
| [Spirula Studio](https://github.com/harry7557558/spirula-studio) | GPLv3 | Reconstruct and view 3D models in stereo with [our fork](https://github.com/Sparky-OS/spirula-studio) | Harry Chen and the Spirula Studio contributors. The models and code it builds on keep their own licences, as its LICENSES folder names them: BiRefNet (MIT, ZhengPeng), FlexGlue (MIT, Computer Vision and Geometry Lab), RoMaV2 (MIT, Johan Edstedt), GroundingDINO, SAM2 and GoPro Labs (Apache-2.0), DINOv3 and SAM3 (Meta's own licences) |

---

## 5. Pictures and files

| Program | Licence | What we changed | Credit |
|---|---|---|---|
| [Krita](https://krita.org/) | GPL-3.0-or-later | A 16-bit canvas on Wayland, a stereo canvas and depth layers | Halla Rempt, Dmitry Kazakov and the Krita developers; the depth layers' keys follow the input action model of Ayanami Kaine's temporary straight ruler (Krita merge request 2789) |
| [ArtCraft](https://github.com/storytold/artcraft) and its Craft apps | MIT OR Apache-2.0 | PhotoCraft and FilmCraft published with 3D; that work and LightCraft's are being moved onto their current versions, and the other apps are being planned (in development) | The ArtCraft Team and the ArtCraft contributors |
| [Spectacle](https://apps.kde.org/spectacle/) | LGPL-2.0-or-later | Captures of 3D windows saved as JPS and MPO | Boudhayan Gupta, Noah Davis, Marco Martin, David Redondo, Vlad Zahorodnii, Ahmad Samir, Aleix Pol Gonzalez, Ambareesh Balaji |
| [KImageFormats](https://invent.kde.org/frameworks/kimageformats) | LGPL-2.0-or-later | JPS and MPO plugins | Albert Astals Cid, Alex Merry, Halla Rempt, Brad Hards, Mirco Miranda, Daniel Novomeský and the other authors |
| [KFileMetaData](https://invent.kde.org/frameworks/kfilemetadata) | LGPL-2.1-or-later | A `stereo3dLayout` property for every stereo mark the specifications define | Alexander Stippich, Christoph Cullmann, Friedrich W. H. Kossebau, Igor Poboiko, Jos van den Oever, Joshua Goins and the other authors |
| [KIO](https://invent.kde.org/frameworks/kio), [Gwenview](https://apps.kde.org/gwenview/) | LGPL, GPL | Thumbnails that wait for a finished download; stereo photos in the viewer, in progress | David Faure and the KIO developers; Aurélien Gâteau and the Gwenview developers |
| [KIO](https://invent.kde.org/frameworks/kio) | LGPL-2.0-or-later | Thumbnails that keep a stereo file's two views, marked in the cache as the thumbnail specification allows | David Faure, Carsten Pfeiffer, Malte Starostik, Méven Car, Akseli Lahtinen and the KIO developers |
| [kio-extras](https://invent.kde.org/network/kio-extras) | LGPL-2.0-or-later | Thumbnails of stereo pictures (MPO, JPS, PNG with `sTER`, marked SVG) with both views | Carsten Pfeiffer, Malte Starostik, Andre Gemünd, Alexander Volkov, Kai Uwe Broulik, Pascal Létourneau and the kio-extras developers |
| [ffmpegthumbs](https://invent.kde.org/multimedia/ffmpegthumbs) and [FFmpeg](https://ffmpeg.org/) | GPL-2.0-or-later, LGPL-2.1-or-later | Thumbnails of stereo videos, read from the stream's and the container's marks | Dirk Vanden Boer (ffmpegthumbnailer), Heiko Schäfer and the ffmpegthumbs developers; Fabrice Bellard, Michael Niedermayer and the FFmpeg developers |
| [Dolphin](https://apps.kde.org/dolphin/) | GPL-2.0-or-later | Previews of stereo files in 3D (view, hover tooltip, information panel) and stereo icons, flat on 2D screens | Peter Penz, Frank Reininghaus, Méven Car, Konstantin Heil, Fredrik Höglund, Mark Gaiser and the Dolphin developers |
| [KIconThemes](https://invent.kde.org/frameworks/kiconthemes) | LGPL-2.0-or-later | A stereo request for icon themes with pictures for both eyes | Geert Jansen, Antonio Larrosa, Michael Pyne and the KIconThemes developers |
| [digiKam and Showfoto](https://www.digikam.org/) | GPL-2.0-or-later | Stereo photos in 3D in the album preview, light table, slideshow, image editor and Showfoto; a Showfoto crash at quit fixed | Gilles Caulier, Maik Qualmann, Michael Miller, Marcel Wiesweg, the founder Renchi Raju and the digiKam developers |
| [KolourPaint](https://apps.kde.org/kolourpaint/) | BSD-2-Clause, LGPL | Stereo pictures in 3D, edited as one side-by-side pair that keeps its stereo mark when saved | Clarence Dang (founder), Thurston Dang, Martin Koller (maintainer) and the KolourPaint authors |
| [GIMP](https://www.gimp.org/) | GPL-3.0-or-later | A stereo picture's canvas shown per eye through GTK 3's stereo area (guides, selections and tools at the screen in both eyes), "Enable 3D" and "Display Settings" in the View menu; the stereo pictures plug-in (MPO, JPS, PNS, the two eye layers, the two edit modes) packaged in ten languages; depth layers (a layer group at one depth, each eye's picture, the pop and sink keys, XCF, MPO, JPS and PNS from each eye) | Spencer Kimball and Peter Mattis (founders), the maintainers Michael Natterer and Jehan, Barak Itkin (the layer group's procedures the depth layer's follow), and, in the files we changed, Sven Neumann, Martin Nordholts, Ell, Øyvind Kolås (also GEGL and babl), Simon Budig, Bruno Lopes, Alx Sa, William Skaggs, Alexia Death, Alexandre Prokoudine, Henrik Brix Andersen, Niels De Graef and the GIMP developers; Debian's GNOME team for the 3.2.8 package; Diolinux, whose PhotoGIMP first held the plug-in |

**References for pictures**: [StereoPhoto Maker](https://stereo.jpn.org/eng/stphmkr/) by **Masuji Suto**, the stereo photographers' standard editor for more than twenty years, is the reference our MPO and JPS handling answers to, and its author has our offer of a native Linux build.
[libheif](https://github.com/strukturag/libheif), by **Dirk Farin**, **Joachim Bauch** and the struktur AG contributors, names HEIF's stereo pair group, the base of the planned reading of phones' spatial photos.

**Readers and thumbnailers every fresh image relies on, unchanged by us (queue row 642, measured file by file):** [libheif](https://github.com/strukturag/libheif) with [libde265](https://github.com/strukturag/libde265) (struktur AG) for HEIC and HEIF; [dav1d](https://code.videolan.org/videolan/dav1d) (VideoLAN and the dav1d authors) and the Alliance for Open Media's libaom for AVIF; [libjxl](https://github.com/libjxl/libjxl) (the JPEG XL Project) for JPEG XL; [LibRaw](https://www.libraw.org/) (LibRaw LLC) and [libkdcraw](https://invent.kde.org/graphics/libkdcraw) (Gilles Caulier and the KDE developers) for camera raw files and their thumbnails in [kdegraphics-thumbnailers](https://invent.kde.org/graphics/kdegraphics-thumbnailers); [glycin](https://gitlab.gnome.org/GNOME/glycin) (Sophie Herold), whose freedesktop thumbnailers KIO runs for HEIF, JPEG XL, QOI, DDS and other pictures; [ffmpegthumbnailer](https://github.com/dirkvdb/ffmpegthumbnailer) (Dirk Vanden Boer) for film and cover-art thumbnails; [GStreamer](https://gstreamer.freedesktop.org/) and its plugins.

**The defaults of queue row 642, continuation 1 (2026-12-06):** every still picture opens in [Gwenview](https://apps.kde.org/gwenview/) (KDE, as its own metadata names its developer), through the readers of Qt and [KImageFormats](https://invent.kde.org/frameworks/kimageformats) and, for raw photos, [LibRaw](https://www.libraw.org/) (LibRaw LLC, as its COPYRIGHT says; Alex Tutubalin writes its changelog and commits); films decode on the GPU through VLC's own VA-API module and the OpenGL interop of VLC 3.0 (VideoLAN and the VLC authors). Found while searching upstream first, to be carried with credit in the next step: LibRaw's snapshot 202611 (Nikon High Efficiency raw, Alex Tutubalin), libkdcraw b5ed7c4e (Canon CR3 in the raw extensions, Dmytro Melomanych), kio-extras bc8424f6 (a FLAC's picture of any type as its thumbnail, Méven Car).

**Thumbnails of queue row 642, continuation 12 (2026-12-07):** a Canon CR3 photo gets its thumbnail through [libkdcraw](https://invent.kde.org/graphics/libkdcraw) carrying Dmytro Melomanych's commit b5ed7c4e (committed by Albert Astals Cid; KDE bug 489045); a FLAC whose picture has another type than front cover, or keeps it in its Vorbis comment, gets it through [kio-extras](https://invent.kde.org/network/kio-extras) carrying Méven Car's bc8424f6 (KDE bug 460018) with Albert Astals Cid's 59b0a050, which keeps an invalid FLAC from crashing the thumbnailer; both read pictures through [TagLib](https://taglib.org/) (Scott Wheeler, Allan Sandfeld Jensen, Lukáš Lalinský, Tsuda Kageyu, Stephen F. Booth, Urs Fleisch and the TagLib contributors, as its copyright record names them). Radiance HDR pictures are read by KImageFormats' `kimg_hdr` (the KImageFormats authors). Debian's libkdcraw packaging (Debian Qt/KDE Maintainers; Aurélien Couderc, Scarlett Moore) is the base of the edition's first build of it.

**Raw photos of queue row 642, continuation 13 (2026-12-07):** a Nikon High Efficiency raw photo (a Nikon Z f's) opens through [LibRaw](https://www.libraw.org/)'s master at b94e53da2e, whose Nikon HE and HE* decoder and the bounds checks around it are Alex Tutubalin's (LibRaw LLC); the 0.22.3 to b94e53da2e range also carries work by Tony Ivanov, Juan Pablo Zambrano, Miloš Komarčević, Jiang Yaogeng, Thomas Fuchs and contributors named in LibRaw's history by handle only (y-g-jiang, nvnzno, Kalt2212, e8m-8). Debian's libraw packaging (Debian PhotoTools Maintainers; Matteo F. Vescovi, xiao sheng wen, Jeremy Bícha, Benjamin Drung, Gianfranco Costamagna, Devid Antonio Filoni and Luca Falavigna in its changelog) is the base of the edition's build, its symbols file kept the way the team keeps it (pkg-kde-tools' symbolshelper, by the Debian Qt/KDE Maintainers). KImageFormats' raw reader and libkdcraw are rebuilt on it unchanged.

**The decoder on two cards and copy-back by default (queue row 642, continuation 2, 2026-12-06):** VLC Stereo's patch 0047 asks the VA-API driver for a film's profile before VLC's own module takes it, with the technique of VLC 4's AV1 check, b7519c87c4 ("avcodec: vaapi: check AV1 capabilities") by **Thomas Guillem**, applied to every profile; the plan for NVIDIA's zero copy rests on VLC 4's `interop_vaapi.c` (VideoLAN and the VLC authors) and on **David Rosca**'s ea9463607f ("converter_vaapi: Don't use DeriveImage with ExportSurfaceHandle", already in VLC 3.0.24), whose remaining `vaDeriveImage` call is the pool's probe. The rig puts KWin on one card by reading KWin's virtual backend (`findRenderDevice()`, the KWin authors), and decodes MPEG-4 Part 2 on NVIDIA through [libvdpau](https://gitlab.freedesktop.org/vdpau/libvdpau) (NVIDIA and freedesktop.org).

**AV1 decoded by a graphics card in VLC Stereo (queue row 642, continuation 4, 2026-12-06):** VLC Stereo carries four of VLC 4's commits, each with its author's name in its patch header: **Wassim Lalaoui**'s 903ff61665 ("avcodec: fix av1 hardware decoding not being used even when it is available") and a73901c466 ("avcodec: feed the AV1 profile to the VA setup"), and **Thomas Guillem**'s b7519c87c4 ("avcodec: vaapi: check AV1 capabilities") and 9a22ccb72f ("avcodec: vaapi: increase picture count for AV1"); the hardware-only AV1 decoder they serve is **Steve Lhomme**'s (cd4d32f71b, "avcodec: add a hardware-only lavc AV1 video decoder with higher priority"), which VLC 3.0 builds for Windows only and the edition builds on Linux too.

**What opens a sound file, and VLC Stereo's first start (queue row 642, continuation 9, 2026-12-07):** a sound file opens in [Elisa](https://apps.kde.org/elisa/) (KDE, as its own metadata names its developer) for the types it plays, in [Haruna](https://invent.kde.org/multimedia/haruna) (George Florea Bănuș) for DSD, and in VLC Stereo for the rest; the raw Dolby TrueHD type follows IANA's registration of `audio/vnd.dolby.mlp` (Mike Ward, Dolby Laboratories, 2007), in the format of [shared-mime-info](https://gitlab.freedesktop.org/xdg/shared-mime-info) (freedesktop.org). VLC Stereo's patch 0056 keeps the window within the screen, as VideoLAN's issue 7641 asks (its reporter's diagnosis: the window's frame geometry larger than the available geometry); the rest of that window, its position on Wayland, is KWin's, fixed upstream by **Vlad Zahorodnii** (18b044c2, 1073df28, KWin's Plasma/6.8 branch), which the lane's plan carries into Stereo KWin.

**VLC Stereo's one resize (queue row 642, continuation 11, 2026-12-07):** patch 0057 takes the window's size from the display's request only, the rule of VLC 4's interface: its Qt video window handling, separated from the main interface by **Pierre Lamot** (f25ccfb9c0, 2465539ae6), resizes nothing when the video window is enabled, and its core asks for one window size with the aspect ratio, crop and zoom in the video window code **Rémi Denis-Courmont** reworked in 2021 and 2022 (`src/video_output/video_window.c`, among them 6f7e056e9c, "window: track display and video sizes").

**A decoding sentence for a video no hardware profile matches, and Qt's own device data kept (queue row 642, continuation 14, 2026-12-07):** libmedia-gpu-route 0.2.11 asks VA-API for the profiles [FFmpeg](https://ffmpeg.org/)'s VA-API decoder maps (`libavcodec/vaapi_decode.c` and `ff_vaapi_parse_hevc_rext_scc_profile`, the FFmpeg developers), not every profile [libva](https://github.com/intel/libva) lists (Intel and the libva developers); Qt Multimedia's patch 0054 keeps FFmpeg's own device data beside our notice with the technique of Qt's `HwFrameContextData::ensure` in the same file (`qffmpeghwaccel.cpp`, The Qt Company and the Qt Multimedia team).

**Sound files that played wrong or not at all in VLC Stereo (queue row 642, continuation 15, 2026-12-07):** VLC Stereo +stereo3d30 carries **Thomas Guillem**'s a02b93fd0b of VLC master ("ps: remove forced submodule": a file no demuxer reads is refused instead of played as silence), with the forced open that **François Cartegnie** restored in dc839a318b; **Marvin Scholz**'s 8b1217f8a9 of VLC master ("Add DSD FourCCs": DSF and DFF decoded by FFmpeg's DSD decoders); and, in its PipeWire output (Debian's vlc-plugin-pipewire, by **Rémi Denis-Courmont**), **Rémi Denis-Courmont**'s 661569265c of VLC master ("pipewire: fix channel order", pointed out by **Mathias Anderssén**), so a mono file is heard in both speakers and a multichannel one in the right ones. Its own fixes follow the maintainers' techniques: the Ogg demuxer sends the packets read before the first timestamp, starting the stream at zero as VLC 4's demuxer by **François Cartegnie** truncates a start before zero; the avcodec module takes FFmpeg's default layout for a stream without one, as its own path before FFmpeg 5.1 did; the avformat module lets libavformat seek to the end of the stream, as FFmpeg's file protocol does (the check came from **Derk-Jan Hartman**'s b5c566d923 of 2008). The noise of a Speex file was traced with [FFmpeg](https://ffmpeg.org/)'s native Speex decoder and [libspeex](https://www.speex.org/) (**Jean-Marc Valin** and the Xiph.Org Foundation) on the file without its first packet.

**An Ogg FLAC file played whole in VLC Stereo (queue row 642, continuation 16, 2026-12-07):** VLC Stereo +stereo3d31's two Ogg demuxer changes are ours and follow the maintainers' techniques: each FLAC packet's number of samples is read from its frame header with VLC's own `FLAC_ParseSyncInfo`, as the FLAC demuxer by **François Cartegnie** takes a frame's time from its header (6449a22a1e, "demux: flac: use frame pts"), and the first page is timed backwards from its granule as **François Cartegnie**'s first-page pass does for Speex, Opus and Vorbis; a packet that starts with the frame sync code ends the header packets, by the FLAC specification, RFC 9639 (**Martijn van Beurden** and **Andrew Weaver**, sections 8.1 and 10.1). The second Ogg FLAC sample was written by [GStreamer](https://gstreamer.freedesktop.org/)'s `flacenc` and `oggmux` (the GStreamer developers), whose header count showed the second fault. Read for digiKam's raw reader, not changed: [digiKam](https://www.digikam.org/)'s bundled LibRaw and its sync with LibRaw's snapshots by **Gilles Caulier**.

**A FLAC file's last frame in VLC Stereo (queue row 642, continuation 17, 2026-12-07):** VLC Stereo +stereo3d32's patch 0065 is ours and applies, where the FLAC packetizer reads a frame's block size, the rule **François Cartegnie** gave `FLAC_CheckFrameInfo` in 1db4d294ca ("packetizer: flac: do not check min frame size for fixed block": a short last frame of a fixed block size stream is taken), by the FLAC specification, RFC 9639 section 8.2 (**Martijn van Beurden** and **Andrew Weaver**). The samples that showed it were written by [FLAC](https://xiph.org/flac/)'s reference encoder `flac` (the Xiph.Org Foundation and the FLAC authors, as its copyright record names them), GStreamer's `flacenc` (the GStreamer developers) and FFmpeg's FLAC encoder. Read for the Sigma X3F and Raspberry Pi raw readers, not built: [LibRaw](https://www.libraw.org/)'s imported code policy (**Alex Tutubalin**), its X3F reader from Kalpanika's X3F tools (**Roland Karlsson**, as the code's notice names him) and its Raspberry Pi reader from **6by9**'s dcraw (as LibRaw's changelog names the project).

**Sample files of the media matrix (queue row 642), fetched once and never committed:** camera raw files from [raw.pixls.us](https://raw.pixls.us/), each released by its uploader under CC0 ("I hereby release it under the cc0 license into the public domain"); HEIF sequences from [heic2any](https://github.com/alexcorvi/heic2any) by **Alex Corvi** (MIT); the example HEIC and AVIF of libheif (struktur AG, the repository's licence).

---

## 6. System, sound and play

| Program | What it brings | Credit |
|---|---|---|
| [KInfoCenter](https://invent.kde.org/plasma/kinfocenter) | A page for each display's 3D modes and colour depths | Matthias Hoelzer-Kluepfel, Kai Uwe Broulik, Ismael Asensio, Pino Toscano |
| [Welcome Center (Plasma Welcome)](https://invent.kde.org/plasma/plasma-welcome) | The first run of a new account: the edition's pages come first in it, through a folder of pages shown before KDE's own, and a page can read a switch of its own (the edition's two patches); its kded module opens it once, and in its live mode in a live session; the pages' words name System Settings' pages in KDE's own translations, by the KDE translation teams | Felipe Kinoshita, Nate Graham and Oliver Beard, as its own about data names them, with the KDE community |
| [Sparky Welcome](https://github.com/sparkylinux) | SparkyLinux's first-run window, whose every element (its pages, AppCenter, Upgrade with the first run's language installation, About, System info, its community links and news feed) the Welcome Center carries; the Welcome Center's catalogues keep its German, Spanish and Polish words as its translators made them | Paweł "pavroo" Pijanowski; the first version of Sparky APTus AppCenter it grew from by Piotr "MoroS" Mrożek; its translations by Roy, jidan, Goro86, depaz, Jouko Tiilikainen, nemomen, Yodel Sinatra, ChourS and XalisRatt, as its copyright file names them |
| [org.kde.video](https://github.com/Sparky-OS/org.kde.video) | Video wallpapers and lock screens; in SparkyLinux since 2018 at Daniel's request, now in Sparky-OS with its author as maintainer, and the base of 3D backgrounds | Jeromy Streets |
| [stereo-wallpapers](https://github.com/halverneus/stereo-wallpapers) | The first video wallpapers shipped with the edition (`sparky-stereo-video-wallpapers`): two looping 3D clips, particles and waves, full side by side, marked so and carrying their provenance in their Matroska files, and the scripts that render them; public domain (CC0 1.0) | Jeromy Streets, made with Claude (Anthropic) |
| [anacron in Debian](https://tracker.debian.org/pkg/anacron) | Mains power triggering for scheduled maintenance jobs | Lance Lin, maintainer of Debian's mains rule, and Sam Bull, who requested the mains-only match in [#1148276](https://bugs.debian.org/1148276) |
| [PipeWire](https://pipewire.org/) | Sound, the model for this edition's stereo pipeline | Wim Taymans and the PipeWire developers |
| [OpenRGB](https://openrgb.org/) | Lighting control | Adam Honse and the OpenRGB contributors |
| [xpadneo](https://github.com/atar-axis/xpadneo) | Xbox wireless controllers | Florian Dollinger and Kai Krakow |
| [XScreenSaver](https://www.jwz.org/xscreensaver/) | The screensavers of the stereo show, each one qualified in 3D against its own 2D picture; Flurry's camera; GL Snake's second light given a place (it read memory never set), and at the viewer, a lamp or the sun as the user chooses | Jamie Zawinski and the many XScreenSaver authors; GL Snake by Jamie Wilkinson, Andrew Bennetts and Peter Aylett; Flurry by Calum Robinson; Debian's packaging by Tormod Volden |
| [protontricks](https://github.com/Matoking/protontricks) | Proton prefixes | Janne Pulkkinen |
| [Cosmic Shore](https://github.com/froglet-studio/Cosmic-Shore) and Amoebius, its own C# engine | The 3D output of the game's engine on Linux: the pair in its `Camera`, a window declared full side by side; MIT, "Copyright (c) 2022 - 2023 Froglet Games, Inc." | Froglet Games, Inc. and Garrett Milliron; the engine's and the game's contributors as the repository's own `Docs/TEAM.md` names them (Garrett, Caleb, Shombith, Yash, Iggy and others). Not endorsed by Froglet; the change is offered back as a branch, shipped by nobody until they say |
| [Silk.NET](https://github.com/dotnet/Silk.NET) and [GLFW](https://www.glfw.org/) | The window, the OpenGL binding and the native window library Amoebius runs on | Ultz Limited (2019 to 2020) and the .NET Foundation and Contributors (from 2021), as Silk.NET's licence file names them (MIT); Marcus Geelnard (2002 to 2006) and Camilla Löwy (2006 to 2019), as GLFW's licence file names them (zlib licence) |
| [Microsoft .NET](https://github.com/dotnet/dotnet) | SDK and desktop player dependency closure, including Microsoft.DotNet.PlatformAbstractions and Microsoft.Extensions.DependencyModel | .NET Foundation and Contributors (MIT), with the notices bundled in the SDK and NuGet packages |
| [Json.NET](https://github.com/JamesNK/Newtonsoft.Json) and [StbImageSharp](https://github.com/StbSharp/StbImageSharp) | Amoebius gameplay serialization and image loading | James Newton-King (MIT); StbImageSharpTeam (Unlicense or MIT), building on [Sean Barrett's stb](https://github.com/nothings/stb) |
| [FMOD](https://www.fmod.com/licensing) | Optional audio runtime and bank playback in Amoebius | FMOD Studio by Firelight Technologies Pty Ltd. (FMOD EULA) |
| [xUnit.net](https://xunit.net/) and [Microsoft Test Platform](https://github.com/microsoft/vstest) | Amoebius camera tests and test runner | James Newkirk, Brad Wilson, Marcin Dobosz and the xUnit.net contributors (Apache 2.0), and Microsoft and the Test Platform contributors (MIT) |
| [OpenAL Soft](https://github.com/kcat/openal-soft) | The legacy client's native OpenAL dependency, also restored by the engine test project | Chris Robinson and the OpenAL Soft contributors (LGPL 2.0 or later in the restored NuGet package) |
| [Phoronix Test Suite](https://www.phoronix-test-suite.com/) | Benchmarks | Michael Larabel |
| [Vibe](https://github.com/thewh1teagle/vibe) | Offline transcription | thewh1teagle |
| [whisper.cpp](https://github.com/ggml-org/whisper.cpp) and [ggml](https://github.com/ggml-org/ggml) | Vibe's speech inference and tensor engine | Georgi Gerganov and the ggml contributors |
| [Whisper](https://github.com/openai/whisper/blob/main/model-card.md) | The medium and large-v3-turbo speech models named by the Vibe preset integration | OpenAI |
| [Agent Skills (anthropics/skills)](https://github.com/anthropics/skills) | `anthropic-agent-skills`: 14 of the collection's skills, unchanged from one commit, linked for every partner program that reads skill folders (row 808); Apache License 2.0 | Anthropic, PBC, as each skill's LICENSE.txt names it; the repository's commits are by Lance Martin, Keith Lazuka, CJ Avilla, Peter Lai, Mahesh Murag, Kswan, Eric Harmeling, william qian, Matt Piccolella, Andrew Qu, zack-anthropic, Kenshiro Nakagawa, Felix Weinberger, Camaris, ant-andi and Allen Zhou |
| [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) | An entry of the edition's AppCenter (row 809): DeepSeek's agent harness (`@deepseek-ai/dsh`), a developer preview, installed from DeepSeek's current release on npm for the person who asks; MIT; built on Cordis by the cordiverse project | DeepSeek and the contributors of deepseek-ai/deepseek-harness |
| [Gemini CLI](https://github.com/google-gemini/gemini-cli) | An entry of the edition's AppCenter (row 809): Google's agent for the terminal (`@google/gemini-cli`), installed from Google's current release on npm for the person who asks; Apache License 2.0 | Google LLC and the contributors of google-gemini/gemini-cli |
| [Kimi Code CLI](https://github.com/MoonshotAI/kimi-code) | An entry of the edition's AppCenter (row 809): Moonshot AI's agent for the terminal (`@moonshot-ai/kimi-code`), installed from Moonshot AI's current release on npm, checked against its release workflow's build provenance; MIT | Moonshot AI and the contributors of MoonshotAI/kimi-code |
| [Qwen Code](https://github.com/QwenLM/qwen-code) | An entry of the edition's AppCenter (row 809): the Qwen team's agent for the terminal (`@qwen-code/qwen-code`), installed from its current release on npm, checked against its release workflow's build provenance; Apache License 2.0 | The Qwen team (Alibaba) and the contributors of QwenLM/qwen-code |
| The makers' agent harnesses read for the skills (row 810): [Codex CLI](https://github.com/openai/codex), [Mistral Vibe](https://github.com/mistralai/mistral-vibe), [ZCode](https://github.com/zai-org/ZCode), [Grok Build](https://github.com/xai-org/grok-build), the four entries above, and [Claude Code's documentation](https://code.claude.com/docs) | Their documented designs for planning, delegation, memory, permissions and verification, quoted with their sources in `ai-partners/references/lessons-from-open-harnesses.md` and `contrib-claude-code/references/extension-points-and-terms.md`; no code of any is carried; Codex CLI, Mistral Vibe, ZCode and Grok Build under the Apache License 2.0 | OpenAI and the contributors of openai/codex; Mistral AI and the contributors of mistralai/mistral-vibe; Zhipu (Z.ai) and the contributors of zai-org/ZCode; xAI and the contributors of xai-org/grok-build; Anthropic, PBC, for Claude Code's documentation |
| [node-semver](https://github.com/npm/node-semver) and [npm-pick-manifest](https://github.com/npm/npm-pick-manifest) | The rules by which the AppCenter's npm way counts a harness's packages before the download (ranges; the `latest` tag first, then the highest version that fits); no code of either is carried; ISC | The npm team, GitHub, and their contributors |
| The 29 font families bundled with the canvas-design skill | Arsenal SC, Big Shoulders, Boldonse, Bricolage Grotesque, Crimson Pro, DM Mono, Erica One, Geist Mono, Gloock, IBM Plex Mono and Serif, Instrument Sans and Serif, Italiana, JetBrains Mono, Jura, Libre Baskerville, Lora, National Park, Nothing You Could Do, Outfit, Pixelify Sans, Poiret One, Red Hat Mono, Silkscreen, Smooch Sans, Tektur, Work Sans and Young Serif; SIL Open Font License 1.1 | Their project authors as each font names them: The Arsenal Project Authors, LatinoType Limitada, IBM Corp., Santiago Orozco, Kimberly Geswein, Denis Masharov, and the Big Shoulders, Boldonse, Bricolage Grotesque, Crimson Pro, DM Mono, Geist, Gloock, Instrument Sans, Instrument Serif, JetBrains Mono, Jura, Libre Baskerville, Lora, National Park, Outfit, Pixelify Sans, Red Hat, Silkscreen, Smooch Sans, Tektur, Work Sans and Young Serif Project Authors |
| The third parties anthropics/skills' THIRD_PARTY_NOTICES.md names | Software in Anthropic's own environment for these skills, not in the edition's package: imageio 2.37.0 and imageio-ffmpeg 0.6.0 (BSD 2-Clause), FFmpeg 7.0.2 (GPL 3.0), Pillow 11.3.0 (MIT-CMU) | The imageio developers; the FFmpeg developers; Secret Labs AB, Fredrik Lundh, Jeffrey A. Clark and contributors |
| [PowerDevil](https://invent.kde.org/plasma/powerdevil), Plasma Workspace and KScreen | Native KDE power/idle settings, session management, locking and DPMS | The KDE contributors; Dario Freddi and Kai Uwe Broulik in PowerDevil's DPMS source |
| [power-profiles-daemon](https://gitlab.freedesktop.org/upower/power-profiles-daemon) | Profile holds, restoration and GPU power actions | Its contributors; Bastien Nocera and David Redondo in the daemon's copyright records |
| [systemd-zram-generator](https://github.com/systemd/zram-generator) | zram by hardware through its own `set!` directive: no zram unit on capable machines | Zbigniew Jędrzejewski-Szmek, Igor Raits and наб; Debian Rust Maintainers, Clay Stan, Ben Westover and Arnaud Ferraris in Debian's packaging records |
| [CachyOS-Settings](https://github.com/CachyOS/CachyOS-Settings) and the CachyOS kernel contributors | Sources for the edition's user-space tunables and game-performance hold pattern | Peter Jung, Vasiliy Stelmachenok, Vladislav Nepogodin, Jai Kumar, Pete Viri, Matias and phoropter, as recorded in the relevant settings/helper git history |
| The Cushion Swap File | The edition's swap: the area off at rest, switched on under memory pressure, switched off when the arithmetic shows it is safe | Daniel Ramos's design, his "Dynamic Swap Parachute" of 2026-08-01, with its rules and test harness |
| Linux's pressure stall information (PSI) | The kernel wakes the Cushion Swap File when memory stalls | Johannes Weiner; the trigger interface by Suren Baghdasaryan (`kernel/sched/psi.c`) |
| [swapspace](https://github.com/Tookmund/Swapspace) | Prior art: swap files created and removed on demand | Software Industry Promotion Agency of Thailand, Jeroen T. Vermeulen, Jacob Adams (Debian's copyright records) |
| [initramfs-tools](https://salsa.debian.org/kernel-team/initramfs-tools) | Hibernate from the installer's `/etc/initramfs-tools/conf.d/resume`: the Cushion Swap File's hook carries `RESUME_OFFSET` into the image as the snippet its init reads | maximilian attems, Jeff Bailey, David Härdeman, Martin Michlmayr, Michael Prokop, Scott James Remnant, Ben Hutchings and Benjamin Drung (Debian's copyright records) |
| [GRUB's recordfail in Debian's grub2](https://salsa.debian.org/grub-team/grub/-/blob/debian/2.14-4/debian/patches/quick-boot.patch) (`quick-boot.patch`, `quick-boot-lvm.patch`, `grub2-common.service`), systemd's `boot-complete.target` and `systemd-fsck`, and e2fsprogs' `logsave` | After a start that did not finish, GRUB's menu shows by itself at the next start and the file systems are checked: the mechanism Debian carries switched off, switched on by `sparky-stereo-boot` | Colin Watson, with Richard Laager and Robie Basak named as authors in the patch; Steve Langasek for the case where GRUB cannot write its environment block; the Debian GRUB Maintainers; the systemd contributors; Theodore Ts'o and the e2fsprogs contributors |
| [logrotate](https://github.com/logrotate/logrotate) | Weekly rotation of the Cushion Swap File's log, one week kept | Erik Troan, Preston Brown, Elliot Lee, Miloslav Trmac, Dan Walsh, Peter Vrabec, Jesse Keating, Tomas Smetana, Christian Göttsche and Kamil Dudka (its copyright records) |
| [beep](https://github.com/spkr-beep/beep) | The PC-speaker tones of Sparky Beep's service announcements and of Daniel's AutoMountBKP backup | Johnathan Nightingale, its author; Hans Ulrich Niedermann, its maintainer since 2018; Peter Tirsek, Andreas Hochsteger, Rick Franchuk, Serge Winitzki and Ryan Weaver, named in its credits; Gerfried Fuchs, who maintained it in Debian for years |
| The melodies in [Sparky Beep](https://github.com/Sparky-OS/sparky-beep)'s compositions | Simplified beep arrangements of well-known tunes | "Happy Birthday": Mildred J. Hill and Patty Smith Hill ("Good Morning to All", 1893); "Ode to Joy": Ludwig van Beethoven (Symphony No. 9, 1824); "Twinkle Twinkle Little Star": the French melody "Ah! vous dirai-je, maman" (1761), words by Jane Taylor (1806); the Super Mario Bros. theme: Koji Kondo (Nintendo, 1985); the Star Wars main title: John Williams (1977). Sparky Beep's service tones are Daniel's own, made by hand in 2020, before any AI partner; Claude, Jules and Codex revamped the package in 2025, and Claude added the composer with the scale, alert, startup, shutdown and success tunes |
| [linux-base](https://salsa.debian.org/kernel-team/linux-base) (linux-sysctl-defaults) | systemd's sysctl defaults in Debian, `vm.max_map_count = 1048576`: the reason the edition's sysctl file is named 70 | Ben Hutchings, Salvatore Bonaccorso and Gioele Barabucci (Debian's copyright records) |
| [Fedora's SwapOnZRAM change](https://fedoraproject.org/wiki/Changes/SwapOnZRAM) | Prior art for zram swap by default, which the edition keeps only where the hardware needs it | Chris Murphy, the change owner |
| [KAuth](https://invent.kde.org/frameworks/kauth) and [KCMUtils](https://invent.kde.org/frameworks/kcmutils) | The Memory page in System Settings and its privileged write | The KDE Frameworks contributors |
| [adduser](https://salsa.debian.org/debian/adduser) | `EXTRA_GROUPS` and `ADD_EXTRA_GROUPS`, which give every new desktop user the edition's groups ([user-groups](skills/user-groups/SKILL.md)) | Guy Maor, Roland Bauerschmidt, Joerg Hoh, Stephen Gran, John Zaitseff, Marc Haber, Jason Franklin and the others in Debian's copyright records, back to Ian Murdock, Sven Rudolph and Ted Hajek |
| [AccountsService](https://gitlab.freedesktop.org/accountsservice/accountsservice) | System Settings' Users page, whose Debian packaging creates accounts with adduser | Red Hat, Inc., William Jon McCann, James M. Cape and Canonical in its copyright records; Alessio Treglia for Debian's packaging |
| [base-passwd](https://salsa.debian.org/debian/base-passwd)'s "Users and Groups in the Debian System" | What each system group means | Joey Hess, Colin Watson and David Mandelberg |
| [Calamares](https://calamares.io/) | The installer's users module and its `defaultGroups`, and its `SetupSudoJob`, beside which the edition's choice of sudo without the password writes its rule ([user-groups](skills/user-groups/SKILL.md)) | Teo Mrnjavac and Adriaan de Groot, its maintainers through the years, and the community maintainers Anke Boersma and Evan James (its AUTHORS file); SparkyLinux's `users.conf` by Paweł "pavroo" Pijanowski |
| [sudo](https://www.sudo.ws/) | `visudo -c`, which checks the installer's rule for sudo without the password before it takes its name, and the `sudoers.d` rules the choice relies on | Todd C. Miller, sudo's maintainer (its copyright file and changelog) |
| [v4l-utils](https://git.linuxtv.org/v4l-utils.git/) and Linux's CEC framework | cec-ctl and the CEC ioctl interfaces used by the TV controller | The Linux media contributors; Cisco Systems, Inc. and its affiliates in cec-ctl's copyright records |
| [systemd](https://github.com/systemd/systemd), [procps-ng](https://gitlab.com/procps-ng/procps), GLib/Gio and PolicyKit | Native settings readers, sessions, D-Bus clients and profile authorization | Their contributors and Debian maintainers |
| [Wine](https://www.winehq.org/), Proton, [DXVK](https://github.com/doitsujin/dxvk), [gamescope](https://github.com/ValveSoftware/gamescope) | Windows games on Linux | Alexandre Julliard and the Wine developers, CodeWeavers, Philip Rebohle, Valve |
| [DXVK swapchain resize correction](https://github.com/doitsujin/dxvk/commit/3dbf33cb2205dd0d573cbc7a65e3855d97a4800b) | Uses the requested dimensions for the first resized D3D11 presentation; upstream commit 3dbf33cb2205dd0d573cbc7a65e3855d97a4800b, backported in the edition's DXVK recipe | ficool2 |
| [VRto3D](https://github.com/oneup03/VRto3D) | SteamVR games on 3D displays | oneup03 |
| [KHARVOX](https://github.com/CactusVRStudios/KHARVOX) (MIT) | The base of DOOM (2016) in stereo on the desktop, seen on the front page: a DOOM (2016) VR conversion mod | CactusVRStudios, with ODevStudio and vinionsinho (from the repository's contributors) |
| [FlightGear](https://www.flightgear.org/) and [SimGear](https://gitlab.com/flightgear/simgear) ([our branches](https://github.com/Sparky-OS/flightgear)) | The flight simulator in stereo on the desktop through quad-buffer windows, with its OpenXR headset path kept, approved in four independent reviews | FlightGear's developers and SimGear's contributors, including Fernando García Liñán for the [Compositor](https://wiki.flightgear.org/Compositor) and James Hogan for the osgXR and OpenXR integration ([VR](https://wiki.flightgear.org/Virtual_reality)) |
| [OpenSceneGraph](https://github.com/Sparky-OS/OpenSceneGraph) | The engine under FlightGear and Speed Dreams, whose stereo modes these fixes use | Robert Osfield, Don Burns and the contributors named in its [AUTHORS.txt](https://github.com/openscenegraph/OpenSceneGraph/blob/master/AUTHORS.txt) |
| [Speed Dreams](https://github.com/Sparky-OS/speed-dreams-code) | Stereo buffer detection for its OpenSceneGraph renderer; the edition's package of upstream's main (queue row 706): the race in two eyes, Enable 3D, the first start at the screen's mode, the saved display choices kept through its versioned settings files, its TrueType fonts kept as upstream ships them | Its contributors, including Bernhard Wymann for the common graphics feature layer, Simon Wood for the earlier stereo investigation ([#529](https://sourceforge.net/p/speed-dreams/tickets/529/)), Xavier Del Campo Romero for renderer-default work ([#284](https://forge.a-lec.org/speed-dreams/speed-dreams-code/pulls/284)), for drawing the text with SDL_ttf and replacing the GLF textures with TrueType fonts and their licence files (code 76dc8890, data 3f25099, 69a169f, 2576822, c1c9e02), Mart Kelder for the versioned settings files (`filesetup.cpp`), Jean-Philippe Meuret for the Display options page, Anri Dellal for the menu fonts chosen by language (#322); the fonts by their own records: Droid Sans (Google Corporation, Apache-2.0), Jura (Daniel Johnson, OFL-1.1), Liberation Sans (Google Corporation and Red Hat, OFL-1.1) |
| [TORCS](https://github.com/Sparky-OS/torcs) and [PLIB](https://github.com/Sparky-OS/plib) | A stereo drawable for PLIB's native stereo cameras; since queue row 693 the game starts in stereo with "Enable 3D" and "3D display settings..." in its Display options, a new account starts at the screen's mode, the separation is fitted to the person's depth limits, and its 3D sentences show in ten languages through glyph files made at build time | Eric Espie and Bernhard Wymann for TORCS ([simu.h](https://torcs.sourceforge.net/api/simu_8h.html)), whose upstream master (1.3.9-test1, [code](https://sourceforge.net/p/torcs/code/)) was searched first; Steve J. Baker for [PLIB](https://plib.sourceforge.net/); the Debian Games Team, with Markus Koschany's packaging of 1.3.7+dfsg-5, on which the edition's source is built; DejaVu (Bitstream Vera and the DejaVu contributors) and Noto Sans CJK (Google and Adobe) for the added glyphs |
| [DreamChess](https://github.com/dreamchess/dreamchess) | The edition's 3D chess in stereo (queue row 692): the board drawn once per eye from two parallel cameras fitted to the person's depth limits, the stars at infinity, the menus and the pointer at the screen, picking from the camera between the eyes, the interface's text read as UTF-8 so the edition's sentences show in its ten languages; GPL-3.0 | Andrew Ball, Annie Kirkpatrick, Brandon May, Kris McAulay, Walter van Niftrik, Rogier van Schaijk, Lawrence Sebald and Matthew P. Smith (AUTHORS.txt); Walter van Niftrik, whose commit c80bc87 (the colour-picking framebuffer at the window's size) the edition carries; the Debian Games Team, with Barry deFreese and Markus Koschany as uploaders and Alexandre Detiste's upload of 0.3.0-3, on whose source package ours is built; the Bitstream Vera and DejaVu fonts (the game's Latin-1 glyphs and the edition's added ones) and Noto Sans CJK |
| [Brutal Chess](https://sourceforge.net/projects/brutalchess/) and [Extreme Tux Racer](https://sourceforge.net/projects/extremetuxracer/) | Measured on the edition for the same route (queue row 692): what the gl-stereo layer gives each unchanged | Brutal Chess by Mike Cook, Joe Flint, Brian Lindsley and Neil Pankey (AUTHORS), packaged by the Debian Games Team (Barry deFreese, Vincent Legout); Extreme Tux Racer by the ETR Team (Steven Bell, Kristian Picon, Nicosmos, R. Niehoff, Marko Lindqvist and pkeus, its AUTHORS), packaged by the Debian Games Team (Markus Koschany) |
| [Plasma Add-ons](https://invent.kde.org/plasma/kdeplasma-addons) (the unit converter runner) | The currency rates downloaded only when a currency is converted | Alexander Lohnau and Petri Damstén, named in the runner's SPDX records |
| [SMS 3-D Demo](https://www.smspower.org/Homebrew/SMS3DDemo-SMS) and [Sega Tween](https://www.smspower.org/Homebrew/SegaTween-SMS) | Planned demos for the Master System's 3-D Glasses in the emulators, unaltered and with their readmes | Chris Covell, by his permission of 2026-10-08; Ben Ryves, by his permission of 2026-10-09 |
| Lean Code and dpkg-stereo (MIT) | The image's and the installed system's files without their comments, which move to the documentation, checked by each file's own consumer, and the way back | Daniel Ramos's MR/HR dual-code paradigm, in Knowledge3D's [DUAL_CODE.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/DUAL_CODE.md) (2025-08-28), [HR_MR_STANDARD.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/HR_MR_STANDARD.md) (2025-08-29) and [PM_KR_MR_HR_PARADIGM.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/W3C/PM_KR_MR_HR_PARADIGM.md) (2026-03-15), and his MR/HR compiler in CGM Forge, which dpkg-stereo ports |
| [acorn](https://github.com/acornjs/acorn) | The ECMAScript tokenizer that checks every QML and JavaScript file Lean Code changes | Marijn Haverbeke, Ingvar Stepanyan, Adrian Heine and its contributors |
| [PyYAML](https://github.com/yaml/pyyaml) | The YAML check | Kirill Simonov (2006-2016) and Ingy döt Net (2017-), in Debian's copyright records |
| [GCC](https://gcc.gnu.org/), [GNU Bash](https://www.gnu.org/software/bash/), dash, [Perl](https://www.perl.org/) and [Python](https://www.python.org/) | The parsers that check each C, C++, shell, Perl and Python file Lean Code changes (GCC's preprocessor, Bash's parser, Perl's B::Deparse, Python's tokenize and ast) | The GNU Project; Chet Ramey, Bash's maintainer; Herbert Xu's dash tree; the Perl and Python developers |
| [snapshot.debian.org](https://snapshot.debian.org/) and its machine-readable interface | `dpkg-stereo --restore` fetches the exact installed Debian version when no cache or archive has it any more | The Debian Project; hardware and hosting by Glasklar Teknik AB, LeaseWeb Netherlands B.V. and the Wellcome Trust Sanger Institute, earlier by the University of British Columbia's ECE department and Nordic Gaming; its Flask frontend by Baptiste Beauplat (snapshot.debian.org's own front page) |
| [APT](https://salsa.debian.org/apt-team/apt)'s apt-helper | The download behind that fetch, so APT's proxies and TLS settings apply | The APT Development Team; Jason Gunthorpe and others (APT's copyright file) |
| [APT](https://salsa.debian.org/apt-team/apt)'s deb822 sources, its notice and `apt modernize-sources` | What `sparky-stereo-apt` moves an older image's one-line Debian source to on installed machines, when apt says it, and what the edition's notice tells a person to run for a source of their own (queue row 705) | Julian Andres Klode, who introduced `modernize-sources` and the one-line notice (APT's changelog, 2.9.x); the APT Development Team with Michael Vogt, Julian Andres Klode and David Kalnischkies as its uploaders (APT's `debian/control`) |
| [mmdebstrap](https://gitlab.mister-muffin.de/josch/mmdebstrap/)'s sources writer | The exact one-line `/etc/apt/sources.list` the image's bootstrap wrote, read from its source and run, which the edition recognizes as the image's (queue row 705) | Johannes Schauer Marin Rodrigues |
| Debian 13's release notes, "Preparing APT sources files" | One `debian.sources` and the canonical `.pgp` keyring names, the file the edition writes | The Debian Documentation Project and the release notes' authors |
| devscripts' debsnap | The way restore uses snapshot's /mr/ interface | David Paleino |
| [dpkg](https://salsa.debian.org/dpkg-team/dpkg) | The hooks, md5sums and conffile rules dpkg-stereo builds on, its diversion rules (dpkg-divert: the diverting package's copy at the path, every other copy at the diverted name), by which dpkg-stereo judges a diverted file where dpkg keeps it (rows 629 and 802), and the shared-file check the edition's own dpkg build extends so that Multi-Arch twins install over Lean Code projections (ORDER 363), and dpkg-buildpackage's own build environment (`--rules-target`), through which the Rust compiler measurement kit builds each form as the package is built (row 541b) | Guillem Jover, its maintainer since 2006; Raphaël Hertzog, Christian Perrier, Frank Lichtenheld and others before; Ian Jackson, who wrote its C implementation (dpkg's AUTHORS) |
| [Debian's rustc packaging](https://salsa.debian.org/rust-team/rust) | The build the Rust compiler measurement kit runs for each of its three source forms, with the C compilers its rules leave to bootstrap (row 541b) | The Debian Rust Maintainers; Ximin Luo, Sylvestre Ledru and Fabian Grünbichler, the Uploaders of its source package |
| [Rust](https://github.com/rust-lang/rust)'s bootstrap and [cc-rs](https://github.com/rust-lang/cc-rs) | Each target's C compiler and the check on the WebAssembly targets' one (`src/bootstrap/src/utils/cc_detect.rs`, `src/bootstrap/src/core/sanity.rs`), which the measurement kit's fixture repeats with the same cc crate (row 541b) | The Rust project; cc-rs by Alex Crichton and its contributors (cc's Cargo.toml), with find-msvc-tools from the same repository and shlex by comex, Fenhl, Adrian Taylor, Alex Touchet, Daniel Parks and Garrett Berg (shlex's Cargo.toml) |
| [ucf](https://salsa.debian.org/debian/ucf) | Keeps the files sparky-stereo-console makes at the names it diverts (a person's change kept, the new default beside it as `.ucf-dist`), and its records let `dpkg-stereo --verify` name any file a package keeps through it whose bytes differ from the default that package last offered (row 813) | Manoj Srivastava, its author; Mark Hindley, its maintainer; Marc Haber, its helper functions (ucf's copyright file) |
| [Debian's bash package](https://salsa.debian.org/debian/bash) | The skel `.bashrc` that reads `~/.bash_aliases` ("You may want to put all your additions into a separate file like ~/.bash_aliases"), where sparky-stereo-console puts the edition's prompt, colours and editor for new accounts instead of diverting bash's file (rows 629 and 802) | Matthias Klose, its maintainer (the package's Maintainer field) |
| [git](https://git-scm.com/)'s "racy git" rule | A file changed in the same second its record was written is looked at again | Junio C Hamano ("Racy GIT", 2005-12-20; Documentation/technical/racy-git.txt, 2006-08-15) |
| systemd's syntax pages and [KConfig](https://invent.kde.org/frameworks/kconfig) | The settings formats each Lean Code adapter follows (systemd.syntax(7), tmpfiles.d(5), sysctl.d(5) and the others) | The systemd and KDE Frameworks contributors |
| [Sparky Backup Core](https://github.com/sparkylinux/sparky-backup-core) | The packer whose pre-squashfs hook, in the edition's fork, runs Lean Code's step for the image | Paweł "pavroo" Pijanowski |
| [BleachBit](https://www.bleachbit.org/) and its [CleanerML](https://github.com/bleachbit/cleanerml) cleaners | The cleaner format and the engine of the "System mail" cleaner (local mailboxes, dead letters and the queues of removed mail programs), written in CleanerML's style and meant to be offered back; its translations join BleachBit's own gettext catalogs | Andrew Ziem, the author, and BleachBit's contributors, among them nodiscc (named in the cleaners' copyright headers), XhmikosR and Tobias-B-Besemer (from the repository's contributor list); Debian's bleachbit maintainers for the package |

Power/idle credits also build on KWin's existing output and workspace code: **Xaver Hugl**, **Matthias Ettrich**, **Luboš Luňák**, **Vlad Zahorodnii** and **Natalie Clarius**, as named in those files' SPDX records.
The DPMS protocol is by **Martin Flöser**, as `plasma-wayland-protocols/src/protocols/dpms.xml` records.
Linux's VT and sysctl interfaces remain the Linux contributors' work.
The unchanged kernel-settings package records **Sultan Alsawaf** and **Eric Naim** for the CachyOS kernel topics expressed as settings; those credits stay with the values.
**Valve** publishes the mapping ceiling in [Proton's requirements](https://github.com/ValveSoftware/Proton/wiki/Requirements).
The helper itself contains no copied CachyOS code. /tmp on disk follows **Debian's trixie release notes** (5.1.6 and 5.2.1, the Debian Documentation Project).
Names above come from upstream copyright, Debian copyright or git records; contact details are omitted.

### Storage cleanup study

| Project | What the study reviewed | Credit |
|---|---|---|
| [BleachBit](https://github.com/bleachbit/bleachbit) | Cleaner definitions, command worker, GTK presets and the system-cleaning operations used by Storage Cleanup | Andrew Ziem, BleachBit's author, nodiscc, credited in the APT and journal cleaner definitions, and Fabio Fantoni and the Debian Python Team, credited in the packaging |
| [Calamares](https://calamares.io/) | Branded choice and contextual target job for the cleanup period | Adriaan de Groot and Anke Boersma, credited in the chooser source, and Paweł “pavroo” Pijanowski for SparkyLinux’s installer settings |
| [Dolphin](https://invent.kde.org/system/dolphin) and [KIO](https://invent.kde.org/frameworks/kio) | Disk Usage Statistics, file properties and the wastebin | Felix Ernst and Méven Car, Dolphin's maintainers, Peter Penz, its original maintainer, and David Faure, credited in KIO's wastebin implementation |
| [Filelight](https://invent.kde.org/utilities/filelight) | Disk usage by folder and by drive | Laurent Montel and Martin Sandsmark, its maintainers, Max Howell, its original author, and Harald Sitter, who ported it to Qt Quick |
| [KDE Partition Manager](https://invent.kde.org/system/partitionmanager) | Disk and partition selection | Andrius Štikonas, its maintainer, and Volker Lanz, its former maintainer and original author |
| [KInfoCenter](https://invent.kde.org/plasma/kinfocenter) and [System Settings](https://invent.kde.org/plasma/systemsettings) | The Block Devices module and the host for KDE settings modules | Harald Sitter, credited in Block Devices, and Ben Cooksley, named as maintainer in System Settings |
| [Plasma Free Space Notifier](https://invent.kde.org/plasma/plasma-workspace/-/tree/master/freespacenotifier) | The existing low-space warning and its drive actions | Lukas Tinkl, Lubos Lunak, Ivo Anjo and Kai Uwe Broulik, named in the notifier's source |
| [Sweeper](https://invent.kde.org/utilities/sweeper) | KDE's privacy cleanup and thumbnail handling | Brian S. Stephan, its maintainer, Ralf Hoelzer, its original author, and Benjamin Meyer, credited for thumbnail cleanup |
| [KDE Linux storage guide](https://linux.kde.org/docs/free-space/) | Existing KDE routes for freeing storage | Nate Graham, who wrote the guide |
| [Trash Specification](https://specifications.freedesktop.org/trash/latest/) and [Thumbnail Managing Standard](https://specifications.freedesktop.org/thumbnail/latest/) | The standard item/restore metadata pair and generated thumbnails | Mikhail Ramendik, David Faure, Alexander Larsson and Ryan Lortie for Trash. Jens Finke and Olivier Sessink for thumbnails. |
| [APT](https://manpages.debian.org/testing/apt/apt-get.8.en.html), [systemd](https://www.freedesktop.org/software/systemd/man/latest/journalctl.html), [Flatpak](https://docs.flatpak.org/en/latest/flatpak-command-reference.html), [Firefox](https://searchfox.org/firefox-main/source/netwerk/cache2/CacheFileIOManager.cpp) and [Mesa](https://docs.mesa3d.org/envvars.html) | The cleanup study's archive, journal, runtime and cache ownership rules | The corresponding project developers and documentation contributors |

### Plasma widgets the edition forks for stereo depth

Each original stays in its author's repository, where bugs and patches for it go; the edition's fork holds only the stereo variant.
Names are given as each project's README and history give them.

**[Advanced Weather Widget](https://github.com/pnedyalkov91/advanced-weather-widget)** (GPL-2.0-or-later; the edition's fork is [stereo-advanced-weather-widget](https://github.com/Sparky-OS/stereo-advanced-weather-widget)) is the work of its author and maintainer and of the people who joined him:
- **Author and maintainer:** Petar Nedyalkov, who also wrote the Bulgarian translation.
- **Code:** rcspam (among it the weather maps), Mizu Ikki, Yoan Dimitrov, Zhora Zmeykin (Katze-942), Kassandra (KassLavender), JoshuaKimsey (among it the Meteocons icon work) and Zhuocheng-Lang.
- **Translations:** HolySoap and TomfromBerlin (German), PauloAlbqrq (Brazilian Portuguese), Heimen Stoffels (Dutch), Dmaliog, PhvntxmX and Katze-942 (Russian), LAZER-TY and rcspam (French), herzane52 (Turkish), NecaX and BroxiCoros (Spanish), Yo-oo (Traditional Chinese), Guokangz (Simplified Chinese), Zero-MF (Czech), Aldo Latino (Italian), summoner001 (Hungarian), l3monik (Polish), NaviMen (Ukrainian), presire (Japanese), vitneum (Korean) and tonikarppi (Swedish).
- **What it builds on** is listed with each licence in its README's "Data Sources": Weather Icons by Erik Flowers, Meteocons by Bas Milius, SunCalc and Leaflet by Vladimir Agafonkin, MapLibre GL JS, OpenFreeMap, OpenStreetMap and its contributors, Photon by komoot, Open-Meteo, RainViewer, LibreWXR, Natural Earth, NASA's Moon and night-lights images, NOAA's Space Weather Prediction Center and KDE's FOSS Public Alert Server among them.

**[Plasma Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer)** (GPL-3.0; the edition's fork is [plasma-stereo-panel-colorizer](https://github.com/Sparky-OS/plasma-stereo-panel-colorizer)) is by Luis Bocanegra, its author and maintainer, with contributions from the people in its [contributors list](https://github.com/luisbocanegra/plasma-panel-colorizer/graphs/contributors): J0anJosep, Heimen Stoffels (Vistaus), mill413, chester-berkeley, qud0, smileyhead, novuskeylabs, kkkzbh, Vaithre, dinhkarate, blrain3, JustTNE, jerry2714, HeitorAugustoLN, Harald Sitter (hsitter), Ericferraz15, chun-awa and eggroll-bot.
What it builds on is in its README's "Acknowledgements & useful resources".
The unchanged applet and native extension in the package recipe come from [v8.3.0](https://github.com/luisbocanegra/plasma-panel-colorizer/tree/v8.3.0).

**[RadioGlobe v0.3.1](https://github.com/rcspam/radioglobe/tree/v0.3.1)** (MIT) is by rcspam. Its licence also credits Akshar Patel for [Radio Atlas](https://github.com/AksharP5/omarchy-radio-atlas).
Since queue row 818 the edition builds it from his `main` after v0.3.1 with Marble's globe added in files of its own, the change prepared for his review; his README credits [Natural Earth](https://www.naturalearthdata.com/) for the country borders (public domain).

### Controller input

The Game Controller page keeps every raw button, axis and hat reported by SDL.
Its database consumer and separately synced data package are part of the edition.
The profiles add names and provenance; they do not replace the raw controls.

- **KDE Plasma's Game Controller page** ([v6.7.4 source](https://invent.kde.org/plasma/plasma-desktop/-/tree/v6.7.4/kcms/gamecontroller)): Joshua Goins, Jeremy Whiting, Niccolò Venerandi, Arthur Kasimov, Yelsin Sepulveda, Jakob Petsovits and Alexander Wilms, named in the files' SPDX records. The models and QML are GPL-2.0-or-later; the module-data files carry KDE's accepted GPL choices. Daniel Ramos's additions build on their page.
- **SDL** ([source and licence](https://github.com/libsdl-org/SDL/tree/release-2.32.10)): Sam Lantinga and the SDL contributors, under the zlib licence. SDL provides the raw device API, virtual joystick fixture and game-controller mapping loader.
- **SDL GameControllerDB** ([pinned source](https://github.com/mdqinc/SDL_GameControllerDB/tree/c1d5289a1f713b30a2c121e9fe6529d39360be0f)): the GameControllerDB contributors; its zlib notice credits Sam Lantinga. The data package syncs their public mapping strings unchanged.
- **RetroArch joypad autoconfig** ([pinned source](https://github.com/libretro/retroarch-joypad-autoconfig/tree/e889df929e9e4e3c21862c8ae062e60cabf451f5)): the RetroArch team and profile contributors, under the MIT licence. Driver semantics were checked against [RetroArch's SDL2 driver](https://github.com/libretro/RetroArch/blob/01b902b71637cc10502516a71595800a91ef8656/input/drivers_joypad/sdl2_joypad.c), whose GPL-3.0-or-later notice names Hans-Kristian Arntzen, Daniel De Matteis, Higor Euripedes and Carlo Refice.
- **KDE CI utilities** ([source](https://invent.kde.org/sysadmin/ci-utilities)): the KDE Sysadmin contributors, including Méven Car and Ben Cooksley, the authors recorded for the pinned CI commits used in the controller comparison. The edition's kde-ci-local tool runs those jobs with the same shared cache and build lock.
- **Foottroller (special thanks)**, the foot controller by JP Technology Initiatives Inc. ([their support code](https://github.com/smoothmover/foottrollersupport), our fork [Sparky-OS/foottrollersupport](https://github.com/Sparky-OS/foottrollersupport)): the Foottroller team, and Xin of Foottroller Support, answered our offer of an open Linux hub.
  They explained that the controller speaks standard gamepad inputs in Dev mode, let us use their Unity and Unreal code freely, and offered to point Linux users to our work.
  Thank you for opening the door to seated VR, walking with the feet, on Linux.

- **Wheel force-feedback drivers:** [hid-tmff2](https://github.com/Kimplul/hid-tmff2/tree/d890a93105a0aa52028ac49282fa1b579e12566e) by Kimplul (Kim Kuparinen in the initialization code's notice), and its [hid-tminit](https://github.com/Kimplul/hid-tminit/tree/8c4547288a6c182ed4ff131e36f710f11a76c4a9) dependency by Dario Pagani and Kim Kuparinen; [hid-fanatecff](https://github.com/gotzl/hid-fanatecff/tree/bc2601ba230bae3bcc33f1ca51d722569b588d16), whose module names gotzl; and [new-lg4ff](https://github.com/berarma/new-lg4ff/tree/2092db19f7b40854e0427a1b2e39eda9f8d0c3cd), with Bernat Arlandis, Simon Wood and Oleg Makarenko. Their preserved source notices are authoritative for each file's GPL terms.
- **The Linux HID and Logitech code those drivers build on:** Andreas Gal, Vojtech Pavlik, Michael Haboustak and Concept2, Jiri Kosina, Jiri Slaby, Hendrik Iben, Johann Deneux, Anssi Hannula and Gary Stein, named in the shipped driver source headers.
- **[OpenTrack](https://github.com/opentrack/opentrack/tree/opentrack-2026.1.0):** Stanisław Halik, Chris Thompson, Donovan Baarda, Xavier Hallade, Michael Welter, Attila Csipa, Wei Shuai and Stéphane Lenclud, from its AUTHORS file. Its README also credits Wim Vriend and FaceTrackNoIR, Patrick Ruoff, furax49, Alexander Orokhovatskiy, Eike “e4z9”, GO63-samara, Davide Mameli, Khoa Nguyen, uglyDwarf and linuxtrack, Andrzej Czarnowski, Ryan Spicer, Ries van Twisk, Mathijs Groothuis and the IL-2 Sturmovik community. Enabled modules also name Tom Brazier. The core and many modules use ISC terms; individual source files and third-party notices retain their own licences.
- **[PS3EYEDriver](https://github.com/opentrack/PS3EYEDriver/tree/9c03882ce0de4124856d5c1ec08ca947456599b0):** Eugene Zatepyakin and the Linux ov534 work by Antonio Ospite, Jim Paris, Jean-Francois Moine, Mark Ferrell, Richard Kaswy and Max Thrun, as recorded in its licence. New code uses MIT terms, and Linux-derived code retains GPLv2 terms.
- **Native tracking and package dependencies:** Qt, OpenCV, libusb and libevdev and their contributors, with their notices preserved in the package and distribution libraries. DKMS and Debian's debhelper/dh-dkms provide the module lifecycle; the common DKMS helper credits Flavio Stanchina, Aric Cyr, Mario Limonciello and Alberto Milone. pahole generates the module BTF required by the edition's kernel.
- **Broadcom's Wi-Fi driver, `wl` (ORDER 614):** Broadcom Corporation wrote the driver, which Debian ships in non-free as `broadcom-sta-dkms`; the edition carries Debian's package unmodified and installs it only for a Broadcom 802.11ac card that no kernel driver drives, after showing its licence. The Debian packaging is by Cyril Lacoux, Daniel Baumann, Eduard Bloch and Roger Shimizu, as the package's copyright file gives it. The chip list follows Debian's README of the package and the `broadcom-wl` profile of CachyOS's chwd (GPL-3.0); the detection patch comes from an AI partner's desk study of an iMac 21.5-inch Late 2013.
- **Broadcom `wl` beside a free driver, and its NetworkManager settings (row 728):** the swap between the kernel's `b43` and `wl`, and the way back, follow the unload order of Debian's README.Debian of `broadcom-sta-dkms` (Cyril Lacoux) and the Debian wiki's `wl` page; Debian's `broadcom-sta` carries Diego Escalante Urrelo's patches that make `wl` honour power management and refuse another MAC address, uploaded by Roger Shimizu, and Debian bug #1088231 by Fab Stz reports `wl` failing after `b43` until a restart. `b43` is by Michael Buesch, Stefano Brivio, Martin Langer, Rafał Miłecki and Gábor Stefanik (the module's own author fields). The NetworkManager file uses settings of NetworkManager (The NetworkManager Team, as its AUTHORS file names it), and follows Andrew Shadura's entry for `wl` in `wpasupplicant`'s `no-mac-addr-change.conf`; the cause of the applet's speed 0 was read in Andrew Zaborowski's NetworkManager commit that moved to station dumps and in the kernel's `nl80211` (Johannes Berg and the wireless maintainers). The guest proof runs the kernel's `mac80211_hwsim` (Jouni Malinen) and `hostapd`. Row 728b moved the settings from the driver to the card: they match each card by its permanent address, which the kernel's networking core reports (`register_netdevice()` and rtnetlink's `IFLA_PERM_ADDRESS`) and NetworkManager compares (its device specs and its per-boot configuration folder, The NetworkManager Team); `b43` takes that address from the card's SPROM and `wl` from Broadcom's own code (Debian's patched `wl_linux.c`); the guest proof makes its radios through `mac80211_hwsim`'s generic netlink family and names them with systemd's `.link` files and udev (the systemd project).
- **The edition's hotspot (row 1016):** the access point, its shared internet and the scan it measures with are NetworkManager's (The NetworkManager Team, as its AUTHORS file names it): its D-Bus interface (`AddAndActivateConnection2`, `RequestScan`, the access points' `Frequency` and `Bandwidth`), its `802-11-wireless.channel-width` for an access point, and its dispatcher; the hotspot's button, name, password and settings dialog are plasma-nm's (Jan Grulich and the plasma-nm contributors; Andreas Cord-Landwehr for the configuration proxy, as the files' own copyright lines name them). The stations are read through the kernel's `nl80211` (Johannes Berg and the wireless maintainers). Docker's `DOCKER-USER` chain is used as Docker's documentation ("Packet filtering and firewalls", "Docker with nftables") describes it (the Moby project and Docker, Inc.). pkexec and the polkit action are polkit's (David Zeuthen and the polkit contributors). The channel rule comes from row 1019's measurements on a MediaTek MT7922 and its kit's occupancy reading; the card's power saving while it serves (kernel series group 50, row 1019's set c23) follows mt7921's monitor exception, by the mt7921 driver's authors (Sean Wang and Lorenzo Bianconi, its module author fields) and the mt76 maintainers. The guest proof runs Jouni Malinen's `mac80211_hwsim`, `hostapd` and `wpa_supplicant`, and Debian's `docker.io`; its radio medium is row 1019's. Continuation 2: the request over the paired link is a plugin of KDE Connect (Albert Vaca Cintora and the KDE Connect contributors), tested with KDE Connect's own harness (`TestDaemon` by Aleix Pol Gonzalez, `TestDevice` by Holger Kaelberer and Simon Redman, as the files' own lines name them), on row 990's pairing work; the phone's side is in the Flat Headset app (our KDE Connect Android build), whose `HeadsetLinkPolicy` gives the link's limit, and uses Android's `WifiManager`, `WifiNetworkSuggestion`, `WifiNetworkSpecifier` and `Settings.ACTION_WIFI_ADD_NETWORKS` as the Android Open Source Project's reference describes them; its logic is tested with JetBrains' Kotlin compiler and JUnit. The width served was traced through NetworkManager's `get_ap_params()` and wpa_supplicant's `wpas_conf_ap()` (Jouni Malinen and the hostap contributors). A person's firewall in the guest is firewalld (the firewalld developers) or ufw (Jamie Strandboge and the ufw contributors), each as Debian ships it. The applet is proved in a Plasma session (KWin, plasmashell, System Settings and SDDM by the KDE and SDDM contributors) driven through QEMU's QMP (the QEMU project). Continuation 3: the edition's network-manager carries two patches written in its maintainers' own technique, the lookup tables of Beniamino Galvani's 5763b9b4de ("supplicant: fix center channel calculation") and 499427a84e ("wifi: update the list of 5GHz channels"), on his 7bb5961779 ("honor the 'wifi.channel-width' property in AP mode"), and are tested with NetworkManager's own test programs; NetworkManager's metered hint from DHCP option 43 follows the convention it cites (https://www.lorier.net/docs/android-metered.html). The cable's proof uses the kernel's `dummy_hcd` and USB gadget framework (`libcomposite`, the RNDIS and NCM functions; David Brownell, and Yauheni Kaliuta for NCM, as the modules' author fields name them, and the USB gadget maintainers) and Simon Kelley's dnsmasq. The phone runs in Google's Android emulator on the Android Open Source Project's system images; the iPhone arm is written against Apple's TN3111 "iOS Wi-Fi API overview" and its Hotspot Configuration entitlement page, in KDE Connect iOS (Lucas Wang, Apollo Zhu and the KDE Connect iOS contributors) and tested on Linux with swift.org's toolchain. Continuation 5: the edition's KDE Connect carries two upstream commits by Albert Vaca Cintora to its LAN link handshake, 0a0da9a5 ("Fix race condition between connect and flush") and 580f7de2 ("LanDeviceLink: process packets that arrived together with the identity"), found by the two-daemon proof; the network-manager i386 twin is compared with the Debian utopia team's own i386 build (Michael Biebl, its uploader), and the A10-like machine of the plans is made from snapshot.debian.org's testing of 2026-11-01 and Debian 13's network-manager-sstp. Continuation 6: what a restart of NetworkManager keeps was read in NetworkManager's own source (`unmanaged_on_quit()`, the synchronous dispatcher call at quit, the volatile and in-memory profiles, the update that keeps the stored secrets; The NetworkManager Team), and the internet's path follows its per-device forwarding (`_dev_ipforwarding4_start()`), introduced by Íñigo Huguet's 32cbf4c629a3 ("ip: shared: stop using the global forwarding"), with Beniamino Galvani's merge request 2469 and issue 1935 as its tracker's record; the edition's plasma-nm carries the device recheck of plasma-nm's open merge request 685 by tang yi, credited; systemd-networkd's link state (the systemd contributors) tells a device it configures. Continuation 7: the hotspot's password the settings show follows the technique of plasma-nm's merge request 443 by Florian RICHER (71e8fc5b, "Fix hotspot names changing not syncing between instances of Handler"), applied to the password, its generated default (Albert Astals Cid's merge request 382) and the channel, beside Arjen Hiemstra's configuration watcher (194ca1f4) and KDE Frameworks' KConfig (the KDE community); a suspend follows NetworkManager's own sleep handling (`do_sleep_wake()`, the device state reasons in `nm-dbus-interface.h`; The NetworkManager Team), logind's PreparingForSleep and PreparingForShutdown and systemd-sleep's hooks, and a crash systemd's `ExecStopPost=` with `SERVICE_RESULT` (the systemd contributors); the guest wakes by QEMU's RTC alarm (the QEMU project). Continuation 8: each Android level runs in Google's Android emulator 37.4.2 on the Android Open Source Project's default system images (API 28, 29, 31 and 34), its Wi-Fi forwarded once netsim (Google's netsimd) is turned off; the save follows the Android reference's own words for `Settings.ACTION_WIFI_ADD_NETWORKS` (opened with `startActivityForResult`, its result read as that page describes: `RESULT_OK` or `RESULT_CANCELED`, `EXTRA_WIFI_NETWORK_RESULT_LIST` and the `ADD_WIFI_RESULT_*` codes); the language step does what AOSP Settings' `LocalePicker.updateLocales` does; Android 9's list of scan results for apps was read in AOSP's `ScanRequestProxy` (frameworks/opt/net/wifi), and the API 28 image's router namespace in its own Wi-Fi script (device/generic/goldfish `init.wifi.sh`, with its `createns` and `execns`); the phone is driven and read with the Android Open Source Project's Android Debug Bridge and UI Automator (also on a person's own phone, read only); the captures are masked with Pillow (Jeffrey A. Clark and the Pillow contributors, on Fredrik Lundh's PIL); the iPhone arm's decision is tested with swift.org's Swift 6.4.3 toolchain for Debian 12 (the Swift project and its contributors), and its save and wait follow Apple's reference for `NEHotspotConfigurationManager.apply(_:completionHandler:)` (`NEHotspotConfigurationError.userDenied`, and "use an API that waits for connectivity") with Network's `NWConnection`.
- **Wired link negotiation Automatic in the automatic profile (row 671):** the change is made in NetworkManager's `new_default_connection()` and `complete_connection()` (The NetworkManager Team, as its AUTHORS file names it); the automatic wired profile is the work of Thomas Haller, Lubomir Rintel, Francesco Giudici and Íñigo Huguet, as the function's history names them; the link negotiation properties, their default and their application are Francesco Giudici's (12b9d30ae6 and 173819b73d, NetworkManager 1.6), their later fixes Thomas Haller's (merge requests 523 and 972) and Beniamino Galvani's (4a81fe13ae); the ethtool netlink route on NetworkManager main is Josephine Pfeiffer's (merge request 2559). The reports read were GitLab issue 366 by EricV and issue 762 by Cristian Crinteanu, and Debian #950576, fixed by Michael Biebl. Debian's network-manager is the Utopia Maintenance Team's, uploaded by Michael Biebl. The test extends NetworkManager's own `test-wired-defname.c`; the guest proof runs QEMU's e1000e and virtio-net cards and its user networking (the QEMU project), the kernel's e1000e (Intel Corporation) and virtio_net (Rusty Russell, IBM Corporation) drivers, as their copyright lines name them, the kernel's ethtool interface (Andrew Lunn and Jakub Kicinski, its maintainers) and the ethtool program (David S. Miller, Jeff Garzik and Solarflare Communications, as Debian's copyright file names them; packaged by the Debian Kernel Team, Ben Hutchings and Salvatore Bonaccorso), and reads plasma-nm's wired settings editor (Jan Grulich and the plasma-nm contributors).

---

## 7. The maintainers who reviewed and merged our work

Every merge was a maintainer's decision, made on the code.

**Merged:** every merge, with the maintainer who made it and its date, is in [Merged outside Sparky Stereo](docs/upstream-merges.md), the one list we keep current.

**Also by a maintainer, for our work:**
- **DisplayXR** [4c1ad090](https://github.com/DisplayXR/displayxr-runtime/commit/4c1ad090e7d5dc8293f6749d49741ec27c4072c6) (#1929): the per-compositor packaging that lets a KWin window-geometry publisher sit beside GNOME's, written by **David Fattal** on 11 October 2026 after our questions in [#1928](https://github.com/DisplayXR/displayxr-runtime/issues/1928).

**In review**, with thanks to everyone reviewing: FFmpeg, x265 (MulticoreWare's collaborators shaped its `--frame-packing` option), VLC, gamescope, NVIDIA's open kernel modules, Android's Media3 and Qt.

**Where our work is not welcome yet.**
We respect each project's decision.
Our changes stay in our own trees, ready to go upstream on the day they are wanted.

- **VLC:** our x264 change, [!10366](https://code.videolan.org/videolan/vlc/-/merge_requests/10366), was labelled "AI::Slop" (the same label now reads "AI::Generated") and then "NotCompliant", and most replies were about the tool that helped write its text rather than about the code. Steve Lhomme reviewed the code itself and found real problems, which we fixed the same day, and Jean-Baptiste Kempf, who leads VideoLAN, answered our email personally and kindly. VLC Stereo, the edition's player, carries the change.
- **nouveau:** Lyude Paul, a nouveau maintainer, read our two HDMI® series on dri-devel and [pointed us](https://lore.kernel.org/all/d5a7e1c598ca3bcaa8cd9eabd1c952a9734033c6.camel@redhat.com/) to Mohamed Ahmed's colour work, the right place for it. Our small fix for that branch, [CD=5 in the GCP at 10 bits per colour](https://gitlab.freedesktop.org/mohamexiety/nouveau/-/merge_requests/1), waited fifteen days without an answer, and I decided to comply and close it right after nouveau approved its LLM statement. When nouveau discussed its [community and LLM statement](https://gitlab.freedesktop.org/nouveau/wiki/-/merge_requests/64), Lyude answered our comments with care. The statement's author, Faith Ekstrand, asked for a concrete exception for small fixes; we wrote one, and it was never answered. The statement was merged on 9 October 2026 as first written: code must be "the output of your own human brain, not a computer". Our nouveau changes (16 bits per colour on Turing and newer, full side by side, the CD=5 fix) live in the edition's kernel, and [we told the list](https://lore.kernel.org/all/179156201409.1251903.7021297050250233959@yahoo.com/) we will send them upstream the day nouveau welcomes contributors who use AI, including people who use it to write in a different language.

---

## 8. Specifications

| Specification | Owner | What it gives this edition |
|---|---|---|
| H.264 and H.265, Annex D (frame packing SEI, Table D-8 in H.264 V15, 08/2024, D-9 in V16, 06/2026); H.265 Annexes F and G (multiview) | ITU-T and ISO/IEC | The stereo mark inside a video stream |
| H.274 | ITU-T | Supplemental enhancement information for video |
| [RFC 9559](https://www.rfc-editor.org/rfc/rfc9559) | IETF; Steve Lhomme, Moritz Bunkus, Dave Rice | Matroska and its `StereoMode`, and the display size of one plane (section 18.10) |
| [Spherical Video V2 RFC](https://github.com/google/spatial-media/blob/8ddbd944c709291422b5a79bcb10539ce8145c22/docs/spherical-video-v2-rfc.md) | Google's spatial-media project; the document names no authors, its history names Dillon Cower, Robert Suderman, Vittorio Giovara, Aaron Colwell, Francois Cartegnie and sk-gg (the right-left mode, 2020) | MP4's `st3d` box and its five stereo modes, and `sv3d` for 360° video |
| ISO/IEC 14496-12, the ISO base media file format | ISO/IEC JTC 1/SC 29 | The boxes of MP4, and what a reader does with a FullBox of an unknown version, unknown flags or extra bytes (4.2.2) |
| HDMI® 1.4 3D, CTA-861, E-EDID | HDMI Licensing Administrator, Consumer Technology Association, VESA | 3D modes and deep colour on the wire |
| OpenGL, EGL, Vulkan | Khronos Group | Quad buffer, multiview windows, multiview rendering |
| Wayland protocols (subsurfaces, `wp_viewporter`, content type) | freedesktop.org | Surfaces, scaling and content hints |
| shared-mime-info, the thumbnail specification | freedesktop.org | File types and thumbnails; the STEP definition our model types carry is Bastien Nocera's (merge request 208) |
| PNG `sTER` | PNG Development Group | A stereo mark in PNG |
| JPS | VRex, Inc. | Stereo JPEG |
| MPO, CIPA DC-007 | Camera & Imaging Products Association | Multi-picture stereo photos |
| Photo Sphere XMP | Google | Telling a 360° photo from a stereo pair |
| HEVC Stereo Video Profile, Stereo Video ISOBMFF Extensions | Apple | Spatial video |
| Anaglyph matrices | Eric Dubois | Least-squares red/cyan anaglyph |
| [CSS Color 4](https://www.w3.org/TR/css-color-4/) | W3C; editors Tab Atkins Jr., Chris Lilley, Lea Verou (former editor L. David Baron) | Every colour space an SVG names, and the precision each needs |
| [CSS Color 5](https://www.w3.org/TR/css-color-5/) | W3C; editors Chris Lilley, Una Kravets, Lea Verou (former editor Adam Argyle) | `color-mix()` and relative colours |
| [CSS Color HDR](https://drafts.csswg.org/css-color-hdr/) | W3C; editor Chris Lilley | HDR colours in SVG and CSS |
| [CSS Color Adjustment 1](https://www.w3.org/TR/css-color-adjust-1/) | W3C; editors Alison Maher, Elika J. Etemad (fantasai), Rossen Atanassov, Rune Lillesveen, Tab Atkins Jr. | The colour scheme an SVG declares, for `light-dark()` and system colours |
| Contrasting text colours | Lea Verou, "On automatically generating contrasting text colors with CSS" (2024) | How `contrast-color()` chooses black or white |
| Oklab | Björn Ottosson | The perceptual space behind `oklab()` and `oklch()` |
| web-platform-tests css-color | Sam Weinig, Chris Nardi, Eric Willigers, Romain Menke, Aaron Krajeski, Jason Leo, Chris Lilley, CGQAQ | The parsing vectors our colour tests check against |
| Debian Policy | Debian | How every package is built |

The W3C's earlier stereo work deserves its own line: the 2012 Stereoscopic 3D Web Task Force of the Web and TV Interest Group (LG Electronics, KDDI and W3C staff, moderated by **Dong-Young Lee** of LG Electronics) and the Stereoscopic 3D Web Community Group (closed in 2023).
Their work informs the stereo report Daniel offered the W3C PM-KR Community Group, where he chairs with **Milton Ponson**, with thanks to **Ian Jacobs** of the W3C.

---

## 9. Communities

- **Diolinux**: **Dionatan Simioni**, whose channel's series on KDE's hidden features gave this edition's first public post its frame; **Edson C Silva**, who invited Daniel, on Diolinux's Discord, to show the project; the Diolinux channel and the Diolinux Plus community.
- **TabNews**: **Filipe Deschamps**, its creator, and the TabNews community, where Daniel published his writing.
- **KDE Discuss**, the **Debian** community and the **SparkyLinux** forums.
- **OpenSSF, the Open Source Security Foundation** (Linux Foundation), whose guides the edition's AI-partner skills were compared with on 2026-11-04, each name as the guide gives it:
  - [Security-Focused Guide for AI Code Assistant Instructions](https://best.openssf.org/Security-Focused-Guide-for-AI-Code-Assistant-Instructions), by the OpenSSF Best Practices and AI/ML Working Groups, 2025-08-01. Its development was led by **Avishay Balter**, and its contributors include Avishay Balter (Microsoft), **David A. Wheeler** (The Linux Foundation), **Mihai Maruseac** (Google), **Nell Shamrell-Harrington** (Microsoft and Chair of Rust Foundation), **Jason Goodsell** (Microsoft), **Roman Zhukov** (Red Hat), and others. It gave the skills the dependency check, the integrity check, the secrets and input rules and the second look.
  - [Securing Open Source in the Age of AI: A Practical Guide](https://openssf.org/resources/securing-open-source-in-the-age-of-ai-a-practical-guide/), by **Chris Aniszczyk** (CNCF), **Christopher "CRob" Robinson** (OpenSSF) and **David A. Wheeler** (OpenSSF), version 1.0, May 2026, with contributions and review from Chris Tanski, Emily Fox, Faseela K, Greg Kroah-Hartman, Madison (Oliver) Ficorilli, Michael Lieberman, Nicole Schwartz and Sarah Evans. It gave the outreach skill its reporting manners: the fix and the test with the report, the private route, facts and no severity, one finding at a time.
  - The talk "AI Everywhere, Trust Nowhere", by **Christopher "CRob" Robinson** and **Adrianne Marcum**, Open Source Summit Europe, 2026-10-07, which pointed us to both guides.
  - [OpenSSF Scorecard](https://github.com/ossf/scorecard), the project whose checks measured the edition's repositories.
- **The vocabulary behind the skills check**: [`tools/skill-window/vocab.txt`](tools/skill-window/README.md) is the word-piece vocabulary of BERT, by **Jacob Devlin**, **Ming-Wei Chang**, **Kenton Lee** and **Kristina Toutanova** (Google), as [bert-base-uncased](https://huggingface.co/google-bert/bert-base-uncased) cites them, shipped unchanged with the **sentence-transformers** project's [all-MiniLM-L6-v2](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2), both under the Apache License 2.0. With it `tools/check-skills.py` counts a skill description as the index's model reads it, with no model installed.
- **Agent Skills** ([agentskills.io](https://agentskills.io/specification)): the open format the edition's skills follow, a folder with a `SKILL.md` whose header names the skill and says when to use it.

**Ideas from the community**, credited to the person who had them:
- **Karan_Luciano** (Diolinux Plus, 2026-10-08), from IT and 3D printing: **the stereo print preview**, inspecting meshes, parts and layers with real depth before slicing or printing, to save time and catch modelling mistakes. Daniel had not thought of it; it gave the edition its maker role (3D printing, open source first, KDE's AtCore and Atelier first) and puts the slicers' layer preview in depth on the plan. [His reply, in the edition's Diolinux topic](https://plus.diolinux.com.br/t/o-recurso-mais-escondido-do-kde-a-terceira-dimensao-sparky-stereo-os-em-desenvolvimento/84609).

---

## 10. AI partners

This edition is directed and verified by Daniel, and built with AI partners that do the legwork under that direction.
Every claim in its documents is tied to a test that could fail or to a public record.
All of their use has been paid by Daniel personally; the partners by lab, model, place and role (CRediT) are in [docs/ai-provenance.md](docs/ai-provenance.md).

**The method: Multi-Vibe Code In Chain (MVCIC).**
Daniel built this way of working himself.
Several AI partners work in sequence, and each reads and extends what the previous ones wrote.
Daniel is the coordinator, the architect and the one who verifies, carrying the work from partner to partner and deciding.
In the first chains, one partner at a time had hands on the repository and the others advised through Daniel; today several lanes work at once, each in its own workspace, and one orchestrating partner reviews and integrates.
The method is written down in the Scaler Wizard repository (`Multi-Vibe_Coding_Chains/Step1.md`, October 2025) and in AI-RLWHF.
The partners and labs below are the chain, in the order they joined.

**The first AI.**
- **OpenAI**: **ChatGPT**, in late 2024.

**2025: the first chain (Knowledge3D, Scaler Wizard, AI-RLWHF).**

- **OpenAI**: **GitHub Copilot and Codex** wrote the PTX kernels and the ternary system for Knowledge3D; **GPT** models gave architecture advice and checked research and code.
- **Anthropic**: **Claude Code** and **Claude** in the browser did repository work, planning, documentation and the W3C specifications. Claude has been in Daniel's commits since 2025-10-04.
- **xAI**: **Grok** worked on fonts, curves and procedural typography, and opened the first Scaler Wizard chain.
- **Zhipu AI**: **GLM** (GLM-4.6 in the 2025 trailers) gave multilingual and cognitive-architecture views.
- **Moonshot AI**: **Kimi** (Kimi K2) worked on the RPN-Graph idea and checked long-context reasoning.
- **DeepSeek AI**: **DeepSeek** (OCR and R1) gave the OCR design and the thinking tags used to teach honesty in AI-RLWHF.
- **Alibaba Cloud**: **Qwen** (Max, Coder and VL) worked on vector drawing, CAD ideas and embeddings.
- **Google**: **Gemini** reviewed and fact-checked; **NotebookLM** holds the research space and made the audio overviews; **Jules** (Google Labs) wrote the ms-swift integration in October 2025.
- **Perplexity AI**: **Perplexity** did sourced research.
- **Manus**: **Manus.im** gave a second view on the design.

The first Scaler Wizard chain ran Grok, Codex, Qwen, GLM, Kimi, and then round again, in October 2025.
Daniel's own count in Knowledge3D is eleven AI partners.

**2026: the chain grows.**

- **Mistral AI**: **Mistral Large 3** joined the model-diversity experiment of July 2026, with GLM 5.2, Kimi K2.6 and Qwen 3.5, run through Ollama's cloud.
- **NVIDIA**: **Nemotron** joined the chain Daniel's own tooling runs today: Kimi, Qwen, GLM, DeepSeek, Nemotron and Google's **Gemini**, each reading the others' work.

**Today's lanes (this edition).**

- **Anthropic, Claude** (Claude Code): Claude Opus 5.5, Opus 5, Opus 4.8, Fable 5.1 and Sonnet 5.5; orchestration, review and integration; lanes for kernels, packaging, proofs, players, the stereo virtual machine and documentation; the GPU vendors' guards and the studies of KWin's effects, live and removed; the public skills. Earlier Claude models in Daniel's other repositories: Sonnet 4.5, Opus 4.5, 4.6, 4.7 and Sonnet 4.6, Fable 5.
- **OpenAI, GPT through Codex**: GPT-6.1 Sol, GPT-6 Astra, GPT-6 Luna, GPT reserve and GPT-5.6 Sol; lanes for KWin and Mesa, KFileMetaData, KIO, the photo viewers, the game controller page, the Android study and certificates for Brazil; the Debian 14 draft for Edson C Silva's post-install guide and SparkyLinux's base-files.
- **Through Ollama**: **Kimi** (Moonshot AI), **GLM** (Zhipu AI), **DeepSeek** and **Qwen** (Alibaba), the first stereo partner lanes; **Gemma 4** (Google) reading images for sessions without vision.

The tools, labs and models above are listed from records: git trailers, lane files and the repositories named here.
Anything a record could not confirm is left out.

---

## 11. The hardware bench

- **Displays**: Sony KDL-46HX855 and KDL-46EX725 (3D televisions from 2011), AOC LE26W154.
- **Computer**: NVIDIA GeForce RTX 3060 (GALAX), AMD Ryzen 5 5500G with its Vega graphics, ASUS TUF GAMING X570-PLUS/BR.
- **TV boxes**: a T10 (Allwinner H313/H616) and an MXQ PRO 4K (Rockchip RK3228A), both proven in HDMI® 3D on their vendor kernels.
- **Cameras**: an LG Optimus 3D phone, whose 3D camera's JPS photos are the real-world test set for the photo viewers.

---

## 12. Art, type and music

- **The Sparky Plymouth theme, `sparky-lines`**: Daniel's edit of the Plymouth theme of **Lines**, the artwork of Debian 8 "Jessie" by **Juliette Taka Belin** (CC BY 3.0 or GPL-2.0-or-later), whose script is by **Alberto Milone** (© 2009 Canonical, GPL-2.0-or-later). Daniel made its background and its Sparky logo, the source of the edition's wordmark, built from that logo's exact pixels. Its spinning orbits come from an earlier Debian Plymouth theme that Debian no longer ships.
- **The Debian swirl**: Debian's logo, by **Raul Silva** (1999), the Debian Open Use Logo (© 1999 Software in the Public Interest, LGPL-3.0-or-later or CC BY-SA 3.0).
- **Pirulen**, by **Ray Larabie** (Typodermic Fonts): the typeface the wordmark is rendered in. The font itself is not shipped.
- **Oxygen**, KDE's classic visual style, by the Oxygen team led by **Nuno Pinheiro**: the model for Stereo Oxygen.
- **Verdana** (Matthew Carter) and **Trebuchet MS** (Vincent Connare): the typefaces of the edition's web presence.
- **Michael Jackson**: see 1.3.
- **Google Gemini / NotebookLM**, for the architecture research and original infographic commissioned by Daniel Ramos. **OpenAI Codex and OpenAI image generation**, for editing and fact-checking the [published infographic and accessible text](docs/architecture-infographic.md), 20 October 2026. The original is retained in the private research archive; the published adaptation corrects the memory-pressure policy and identifies planned integrations.

---

## 13. À minha mãe

*(Em português, para que ela possa ler.)*

**Mãe, Áuxia Campos Ramos:** obrigado por acreditar em mim.
Obrigado por manter os parceiros de IA funcionando enquanto eu me recupero do shutdown que vivi depois de perder minha ex-esposa.
Sou autista, **com orgulho**, e esta edição também é sua.

---

## 14. Citation

```bibtex
@software{sparkystereo2026,
  author = {Ramos, Daniel Campos},
  title  = {Sparky Stereo OS, Daniel Ramos's edition of SparkyLinux (by Pawe{\l} "pavroo" Pijanowski)},
  year   = {2026},
  url    = {https://github.com/Sparky-OS/sparky-stereo-os}
}
```

---

## 15. License & Legal

This repository's documents are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), and its scripts under GPL-2.0-or-later (see [LICENSE](LICENSE) and [LICENSE-GPL-2.0](LICENSE-GPL-2.0)).
Every package in the edition keeps its upstream licence, as listed above and in each package's copyright file.
Names of products and companies (HDMI®, IMAX, NVIDIA, Sony and others) belong to their owners and are used only to say what is credited.

---

## Acknowledgments

We stand on the shoulders of:
- **Luis Carlos de Alencar, "Cau"**, who started it all, and **Lavinha Campos, "Laví"**, my second first mother.
- **Debian** and every Debian maintainer named above.
- **Paweł "pavroo" Pijanowski** and **SparkyLinux**.
- **KDE**, the **Qt Project** and every author named above.
- **Conectiva** and its programmers.
- **Vadim Asadov** and **iZ3D**, and **Joe Penna**.
- **Michael Jackson**, **George Lucas**, **James Cameron**, **IMAX** and its engineers.
- **Nikola Tesla**, **Aaron Swartz** and **Albert Einstein**.
- **Nelson Mandela**.
- **Sergio Pinheiro**, **Engels Espíritos**, **Eric Joseph Diolé ("Zé Dilone")** and **Ney Milhomem**.
- **Dionatan Simioni**, **Edson C Silva** and the **Diolinux** community; **Filipe Deschamps** and the **TabNews** community.
- **Karan_Luciano**, for the stereo print preview, and everyone whose idea becomes part of the edition.
- The maintainers who reviewed and merged our work.
- The AI partners who did the legwork.
- **Áuxia Campos Ramos**, my mother.

**Thank you.**

---

## Local Qt Android CI

The local Android test environment builds on **The Qt Company Ltd.** and the **Qt Project** contributors' Coin provisioning scripts, QtBase, QtShaderTools, Qt Multimedia and androidtestrunner.
The Qt and FFmpeg credits above apply.

- **The Android Open Source Project** and **Google**, for the Android SDK, NDK, emulator and Google APIs system images. The NDK headers identify the Android Open Source Project; the system image identifies Google as its vendor.
- **KDAB**, for [Android OpenSSL support for Qt](https://github.com/KDAB/android_openssl/tree/b71f1470962019bd89534a2919f5925f93bc5779), including the build script and symbol-version patch cited by Qt's provisioning.
- **The OpenSSL Project** and the contributors listed in its [AUTHORS.md](https://github.com/openssl/openssl/blob/openssl-3.5.4/AUTHORS.md), including OpenSSL Software Services, Inc., OpenSSL Software Foundation, Inc. and Google LLC, for the Android TLS libraries.
- **Eelco Dolstra** and the **PatchELF** contributors, named in the project's [README](https://github.com/NixOS/patchelf/blob/0.17.2/README.md), for ELF dependency rewriting used by Qt's FFmpeg provisioning.
- The **LLVM**, **GCC**, **CMake**, **Ninja**, **Gradle**, **OpenJDK** and **Eclipse Adoptium** projects, for the compilers, build tools and Java runtime; **openSUSE**, **KDE's CI images** and **Docker**, for the build environment. Their own distributed notices retain the full contributor credits.

The Linux, QEMU and stereo VM credits above also apply to the shared KVM base.

## PhoneVR audio proposals (checked 2026-10-12)

These proposals follow Harsha Raghu's PhoneVR PR #410 and the PhoneVR and ALVR developers' work.
They credit the PipeWire contributors for filter-chain and SOFA controls, and libmysofa contributors and the MIT KEMAR dataset for the private control probe.
Fons Adriaensen's AMB-Plugins (GPL-2.0-or-later) supplies the measured impulse rotator; the LADSPA header credits Richard W. E. Furse and Paul Barton-Davis (LGPL-2.1-or-later).
IEM/Graz and the IEM Plug-in Suite developers, including SceneRotator author Daniel Rudrich, supply the proposed sufficient-order processor route (GPL-3.0-or-later).
Names and licences follow the projects' own documentation and Debian copyright records.
The IEM route is proposed; its processing latency was not measured by the AMB test.

---

## Certificate management and ICP-Brasil interoperability

- **Paweł "pavroo" Pijanowski**, author of Sparky CA (2018), and **Daniel Campos Ramos**, its 2020 and 2026 work, as credited in Sparky CA's original copyright records.
- **Pedro F. Albanese**, author of [e521](https://github.com/pedroalbanese/e521) and [EDGE Toolkit (edgetk)](https://github.com/pedroalbanese/edgetk), as recorded in their ISC licences. Our interoperability fixes and public-only OpenSSL prototype follow his reference implementation.
- **Instituto Nacional de Tecnologia da Informação (ITI)**, for the published ICP-Brasil certificates, bundle hashes and DOC-ICP-01.01 algorithm standard.
- **The OpenSSL Project**, **Network Security Services (NSS)** and their contributors, for certificate verification, provider APIs and browser stores.
- **The Python Software Foundation and Python contributors**, for the separate arithmetic/hash oracle used to check the reference implementation.
- **The RFC Editor and the authors of RFC 8032**, for the EdDSA construction. Ed521's particular parameters come from ITI's standard.
- **Andreas Hartmetz**, as credited in KIO's certificate-manager sources, and **KDE's KIO contributors**, for KDE certificate and per-host trust handling.
- **George Staikos**, **Marco Martin**, **Nicolas Fella**, and **KDE's KWallet contributors**, as credited in KWallet's backend, service bridge and settings records, for the opt-in certificate password store.
- **The p11-kit, OpenSC and pcsc-lite contributors**, for PKCS#11 module registration and public token inspection; **the GnuPG contributors**, for the separate S/MIME trust store used by Kleopatra.
- **The Poppler contributors** and **the Okular developers**, for PDF certificate and signature APIs. The upstream projects and Debian copyright records name their contributors.
- **The Kleopatra developers**, as named in Kleopatra's about data, for the GnuPG certificate and smart-card interface checked alongside this work.
- **D. Cooper, S. Santesson, S. Farrell, S. Boeyen, R. Housley and W. Polk**, authors of RFC 5280, for the certificate revocation list profile the automatic update follows.
- **Wolfgang Hommel** and **the libfaketime contributors**, as named in its copyright record, for the time control that lets the update tests run months ahead without editing a certificate.
- **.SE (The Internet Infrastructure Foundation)**, **SURFnet bv** and **Ondřej Surý** (Debian packaging), as named in SoftHSM's copyright record, for the stand-in token the A3 path is tested with.
- **KDE's KNotifications contributors** and **the systemd contributors**, for the notifications and timers that report and schedule the automatic update.

The Ed521 prototype is public-verification-only and unaudited.
Trust-store membership, cryptographic verification and document-signature policy compliance are distinct.
Credits do not imply endorsement or upstream acceptance.

<a id="flat-headset-and-stereodroid-artwork-2026-10-14"></a>

## Flat Headset and StereoDroidVR artwork (2026-10-14)

**Sparky Stereo, by Daniel Ramos and partners.** Daniel Ramos directs the work.
OpenAI GPT-6 Astra (`gpt-6-astra`), through Codex, drew the original SVGs and wrote their rendering and verification scripts. No image generator was used.
Anthropic's Claude Sonnet, through Claude Code, integrated the artwork into the apps, the KRdp discovery entry and the packages.
The artwork is licensed CC-BY-SA-4.0 and its scripts GPL-3.0-or-later (Daniel's decision, 2026-10-14). No KDE Connect badge or Sparky logo is included.

- **David Miller, David Vignoni, Johann Ollivier Lapeyre, Kenneth Wimer, Nuno Pinheiro and Riccardo Iaconelli**, as credited by Debian's Oxygen copyright record, for [Oxygen](https://invent.kde.org/frameworks/oxygen-icons), the edition's icon theme and a glass/material style reference. No Oxygen artwork was copied.
- **Stepan Roh and the DejaVu contributors**, and **Bitstream Inc.**, as credited in DejaVu's distributed records, for [DejaVu Sans](https://dejavu-fonts.github.io/) and its Vera foundation, used to render promotional lettering.
- **GNOME's librsvg contributors**, and the **Cairo, Pango, HarfBuzz and Fontconfig contributors**, for SVG and text rendering. Our librsvg reads every CSS colour and draws it at more than 8 bits, on the work of **Federico Mena Quintero**, its maintainer, and on **Emilio Cobos Álvarez**'s cssparser. **The Python Software Foundation, Python contributors and Pillow contributors**, for the build scripts and image checks.
- **Google and the Android SDK, AOSP and AndroidX contributors**, for aapt2, Android's resource formats, the SDK/NDK and Media3; the **Gradle, Kotlin, OpenJDK, CMake, Ninja, Git and Docker contributors**, for build and verification tools. Their distributed notices retain their individual credits.
- **Fabian Druschke and the KDE Connect developers**, the **KRdp and KWin contributors**, **Marc-Andre Moreau, Thincast Technologies, Martin Fleisz, Armin Novak, Bernhard Miklautz and the FreeRDP contributors**, **Google LLC and the Cardboard contributors**, and **Intel Corporation, Rémi Turboult, Michel Pfeiffer and the pupnp contributors**, for the Flat Headset software built to verify the new resources. Names follow the projects' records, collected in [Flat Headset's attributions](https://github.com/Sparky-OS/flat-headset/blob/main/ATTRIBUTIONS.md).
- **Armin Novak** (FreeRDP): the iPhone receiver's core carries his commit [f6380daa9183](https://github.com/FreeRDP/FreeRDP/commit/f6380daa9183ca5850ca14955d5bdf963e757cd9), "[codec,h264] allow h264 frames smaller than surface", unchanged on its pinned FreeRDP 3.28.0; without it a 1080 line desktop showed no picture.
- **Harsha Raghu, Rohit Panchal, ShootingKing-AM, thezofx, Nick, Riccardo Zaglia, verypurple and the PhoneVR contributors**, and the **ALVR contributors**, for the tracked phone-viewer software behind StereoDroid's identity. [StereoDroid's attributions](https://github.com/Sparky-OS/stereodroid/blob/main/ATTRIBUTIONS.md) retain the full contributor records.

The existing SparkyLinux, Debian and edition credits also apply.
These credits do not imply upstream endorsement.
The APK proof is a build/resource check; no artwork was installed on a device or published by this work.

**Last updated**: 14 October 2026

## Plasma Mobile Catch study (16 October 2026)

Credit the **KDE Plasma Mobile, KWin, KDE Connect and KRDC developers**, **FreeRDP developers**, **Google Cardboard developers**, **Qt developers**, and **Debian, Mobian and postmarketOS/Nura contributors** for the native receiver foundations.
The Kirigami Catch frontend shares KRDC's session; KRDC's own `main.cpp` names **Urs Wolfer** as maintainer and **Tony Murray** as developer.
Credit the **KDE Kirigami developers** for its adaptive user interface and **Fabian Druschke**, the **KRdp** and **Flat Headset contributors** for the existing Throw handoff.
The audited source headers credit **Arjen Hiemstra** for KRDC's RDP session; **Arend van Beelen jr., Urs Wolfer and AceLan Kao** for its view; **Aleix Pol, Bhushan Shah and Jonah Brüchert** for Plasma Mobile startup; **Devin Lin and Luis Büchi** for mobile environment settings; and **Xaver Hugl and Vlad Zahorodnii** for KWin's orientation integration.
Names come from the projects' source records linked in the [receiver study skill](skills/3d-to-vr/SKILL.md#plasma-mobile-receiver-study-checked-2026-10-16).
This is a source and emulation study, not a claim that those projects ship a finished headset receiver or endorse the edition.

### Service-free Cardboard QR scanner (2026-10-16)

The **ZXing authors** provide the bundled QR decoder under Apache-2.0, as recorded in [ZXing core's source](https://github.com/zxing/zxing/blob/zxing-3.5.4/core/src/main/java/com/google/zxing/qrcode/QRCodeReader.java).
The camera integration and lens-profile pipeline build on **Google LLC and the Cardboard contributors**, and on **Fabian Druschke and the KDE Connect developers** for the Android receiver.

## Joins of the 252 study (ORDER 252c, 2026-11-06)

Names come from each Debian package's own copyright file (Debian forky), the project's source record named there.
**Dave M** and **Tord Dellsén** made ClamTk, and **Brendan O'Dea** and the debsums contributors made debsums; the Dolphin entry and the debsums front only call them.
The **Wine project** made Wine; its desktop entry gave the command the "Run with Wine" entry uses.
The VPN and Tools sections of Stereo APTus offer, and install unchanged, **NetworkManager-openvpn** and **NetworkManager-pptp** (Red Hat, Inc. and Dan Williams), **NetworkManager-openconnect** (Intel Corporation, Red Hat, Inc. and Novell, Inc.), **NetworkManager-l2tp** (Douglas Kosovic), **NetworkManager-strongswan** (Martin Willi) and **NetworkManager-ssh** (Dan Fruehauf).
The same sections offer **Syncthing** (the Syncthing project) with **syncthingtray** (Marius Kittler), **Vorta** (Manuel Riel and the Vorta contributors) with **BorgBackup** (The Borg Collective, Thomas Waldmann), **KeePassXC** (the KeePassXC team), **Solaar** (Daniel Pavel and the Solaar contributors), **Piper** (the libratbag team), **Yakuake** (KDE), **Partclone** (Thomas Tsai), **FSArchiver** (Francois Dupoux), **nwipe** (Darik Horn and the nwipe contributors), **GPart** (the gpart project) and **Sparky Chrooter** (Paweł "pavroo" Pijanowski); the image's own **TestDisk and PhotoRec** (Christophe Grenier) and **GNU ddrescue** (Antonio Diaz Diaz) are not offered there.
KDE Connect's ufw application profile, which the firewall rule uses, is KDE Connect's own file, and ufw is its own project's.
These projects do not endorse the edition.

## Procedures from pixels (ORDER 508, 2026-11-10)

The fitter that finds a werkkzeug3 procedure from a texture's pixels (skill `stereo-two-cameras`, `references/procedural-texture-from-a-bitmap.md`) builds on:

- **Farbrausch** ([fr_public](https://github.com/farbrausch/fr_public), BSD or public domain): werkkzeug3's texture operators, by Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs and Bastian Zuehlke as its licence names them; werkkzeug4's portable version of them (`altona_wz4/wz4/wz4frlib/wz3_bitmap_code.cpp`), which the fitter calls unchanged as its renderer; and .kkrieger's own project file (`werkkzeug3/data/kkrieger.k`, .theprodukkt), whose graphs are the fitter's prior and its known answers.
- **Yiwei Hu, Chengan He, Valentin Deschaintre, Julie Dorsey and Holly Rushmeier**, "An Inverse Procedural Modeling Pipeline for SVBRDF Maps" (ACM Transactions on Graphics 41(2), 2022): a bitmap taken apart into parts, a noise model of several layers per part, then every value tuned together. The fitter follows that order with werkkzeug3's operators.
- **Ariel Elnekave and Yair Weiss**, "Generating natural images with direct Patch Distributions Matching" (2022): textures compared by the spread of their patches along random directions, with no trained network. The fitter's internal measure uses it.
- **Robert Hooke and T. A. Jeeves**, "Direct search solution of numerical and statistical problems" (Journal of the ACM 8(2), 1961): values tuned one at a time without derivatives.
- **Poly Haven** ([polyhaven.com](https://polyhaven.com), CC0): three diffuse maps used as inputs from the third round on: Rust Coarse 01 (photography Dimitrios Savva, processing Rico Cilliers), Rusty Metal 02 and Rock 05 (Rob Tuytel).
- **The FreeType Project** ([freetype.org](https://freetype.org), the FreeType Project licence or GPLv2; David Turner, Robert Wilhelm and Werner Lemberg): FreeType 2.14.3 reads the fonts' outlines and fills them for werkkzeug's `Text` operator (fourth round). Portions of this software are copyright © 2026 The FreeType Project (https://freetype.org). All rights reserved.
- **Liberation Fonts** 2.1.5 ([github.com/liberationfonts](https://github.com/liberationfonts), SIL Open Font License 1.1; digitized data copyright Google Corporation, with Reserved Font Names Arimo, Tinos and Cousine; copyright Red Hat, Inc., with Reserved Font Name Liberation): Liberation Sans and Liberation Serif stand in for Arial and Times New Roman, whose letter widths they keep. The fonts are named in a font map and are not shipped in the skill.
- **DejaVu Fonts** 2.37 ([dejavu-fonts.github.io](https://dejavu-fonts.github.io), the Bitstream Vera Fonts licence, with the DejaVu changes in the public domain; Bitstream, Inc. for Bitstream Vera, Tavmjong Bah for the Arev changes, Stepan Roh as the original author of DejaVu and the contributors its AUTHORS file lists): DejaVu Sans stands in for Verdana, and is not metric-compatible with it. Not shipped in the skill.
- **.theprodukkt**, a former subdivision of Farbrausch: the capture of .kkrieger's title screen on [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:.kkrieger_title_screen.jpg) (BSD licence), which the drawings of the title's texts were compared with.
- **Microsoft's OpenType specification** 1.9.1 (the "glyf", "cmap", "head", "hmtx" and "OS/2" chapters) and the **fontconfig** project's metric aliases (`30-metric-aliases.conf`), which name Liberation Sans and Liberation Serif as the same-metrics fonts for Arial and Times New Roman.
- **HarfBuzz** 14.4.0 ([harfbuzz.github.io](https://harfbuzz.github.io), the "Old MIT" licence; Behdad Esfahbod, David Corbett, David Turner, Ebrahim Byagowi, Garret Rieger, Jonathan Kew, Khaled Hosny, Lars Knoll, Martin Hosken, Owen Taylor, Roderick Sheeter, Roozbeh Pournader, Simon Hausmann and Werner Lemberg as its AUTHORS file names them): shaping for `Text` version 2 (fifth round), and its raster library, which paints COLR layers and paint graphs.
- **SheenBidi** 3.0.0 ([github.com/Tehreer/SheenBidi](https://github.com/Tehreer/SheenBidi), Apache 2.0; Muhammad Tayyab Akram): the Unicode Bidirectional Algorithm and the script runs for `Text` version 2.
- **plutosvg** and **plutovg** (MIT; Samuel Ugochukwu): SVG glyphs drawn through FreeType's SVG hooks.
- **libpng** 1.6.59 (the PNG Reference Library License version 2; Cosmin Truta, Glenn Randers-Pehrson, Guy Eric Schalnat, Andreas Dilger and the contributors its AUTHORS file lists), **zlib** (Jean-loup Gailly and Mark Adler) and **Brotli** (MIT; the Brotli Authors): colour bitmaps, WOFF and WOFF2 for FreeType. Every library was built from Debian forky's source packages.
- **The Unicode Consortium**: UAX #9 (the Unicode Bidirectional Algorithm, revision 52), UAX #24 (the Script property, revision 41) and `Blocks.txt` (Unicode 17.0.0), which the renderer and the font index follow; the OpenType 1.9.1 chapters "COLR", "CPAL", "SVG ", "CBDT", "CBLC", "sbix", "EBDT", "EBLC", "fvar", "gvar", "avar", "CFF2" and "name" (Microsoft).
- **The free font collection** of the fifth round, read in place and never copied into the skill: the **Google Fonts** repository ([github.com/google/fonts](https://github.com/google/fonts), its `ofl`, `apache` and `ufl` folders, each family under the licence its folder and `METADATA.pb` state, each font by the designers its own name table and metadata name) and **Debian's font packages** in main (each package under the licence its copyright file states, maintained by the Debian Fonts Team and the maintainers each package names). Every font drawn in the evidence sheets is credited there with its designer and copyright from its own name table.
- **The machine's own fonts**: Microsoft's core fonts for the Web (Arial, Times New Roman, Verdana and the rest, installed on the person's machine by the font installer and never shipped by us) and the other fonts fontconfig finds, read in place and credited from their own name tables.
- **Poly Haven** again, for the sixth round (tiles and seeds), CC0, the 2048 pixel diffuse maps: Bark Brown 02, Coast Sand Rocks 02, Concrete Floor 02, Floor Tiles 06, Plaster Grey 04, Red Brick 03 and Metal Plate (Rob Tuytel), Patterned Terracotta Tiling (Amal Kumar), as Poly Haven's own records name the authors.
- **ambientCG** ([ambientcg.com](https://ambientcg.com), CC0): the colour maps of ChristmasTreeOrnament005 and ChristmasTreeOrnament006, two ornament prints with repeating motifs (sixth round).
- **Eric Heitz and Fabrice Neyret**, "High-Performance By-Example Noise using a Histogram-Preserving Blending Operator" (Proceedings of the ACM on Computer Graphics and Interactive Techniques, 2018): the blend that keeps a texture's contrast where neighbouring tiles are mixed across a seam.
- **Nobuyuki Otsu**, "A Threshold Selection Method from Gray-Level Histograms" (IEEE Transactions on Systems, Man, and Cybernetics, 1979): the two shades of a repeat's mean cell, where a seed's motif is read.
- **fontTools** (MIT; copyright Just van Rossum, as its LICENSE states): a seed's font cut to its one glyph, to say what the font would weigh if it had to travel with the procedure.
- **The fonts the sixth round's seeds came from**, each credited from its own name table, read in place and never copied: Symbola (George Douros), Murecho (Neil Summerour, OFL), Gothic A1 (HanYang I&C, OFL), Inconsolata (Raph Levien, Cyreal and Brenton Simpson, OFL), and, for the refused poinsettia's pieces, Oldania ADF Std (Hirwen Harendal, GPL with the font exception), Nico Moji (OFL), Barbatrick (Raymond Larabie, CC0), Mochiy Pop One (FONTDASU, OFL), Noto Sans Symbols 2 (Monotype Design Team, OFL) and Font Awesome 5 Free.
- Read and cited, not used: Liang Shi, Beichen Li, Miloš Hašan, Kalyan Sunkavalli, Tamy Boubekeur, Radomír Měch and Wojciech Matusik, "MATch" (2020), whose DiffMat library is for noncommercial research only and is not shipped; Paul Guerrero and colleagues, "MatFormer" (2022); Yiwei Hu and colleagues, "Generating Procedural Materials from Text or Image Prompts" (2023); Yu Guo, Miloš Hašan, Lingqi Yan and Shuang Zhao, "A Bayesian Inference Framework for Procedural Material Parameter Estimation" (2020).
- **Modern operators (ORDER 508, milestone 2b, 2026-11-11)**, our code (BSD 2-clause like Farbrausch's tree), written from these texts with no code copied: Ken Perlin, "An Image Synthesizer" (SIGGRAPH 1985) and "Improving Noise" (SIGGRAPH 2002), for gradient noise and its fade; F. Kenton Musgrave, in "Texturing and Modeling: A Procedural Approach" (Ebert, Musgrave, Peachey, Perlin and Worley), for fractal sums and ridged noise; Steven Worley, "A Cellular Texture Basis Function" (SIGGRAPH 1996), for cellular noise; Inigo Quilez's articles on domain warping and on 2D distance functions (iquilezles.org); Chris Wellons, "Prospecting for Hash Functions" (lowbias32, public domain); Peter J. Burt and Edward H. Adelson, "The Laplacian Pyramid as a Compact Image Code" (1983), for the strength of each octave; Josef Bigun and Gösta Granlund (1987) and Michael Kass and Andrew Witkin (1987), for the structure tensor that reads how lines run.
- **The WebAssembly build of the fitter's drawing path (ORDER 508, milestone 2b)**: the SSE2 stand-in `shim/portable/emmintrin.h` written for ORDER 503's module and carried by ORDER 514 (Daniel Campos Ramos with Claude), and ORDER 514's findings (the processor without the saturating float-to-integer conversions, WASI's entry name); wasi-libc's emulations (the WebAssembly project); wasmtime 50.0.1 (the Bytecode Alliance, Apache-2.0 WITH LLVM-exception), used to run the module, not shipped.
- **The close-up layers and the WebGPU path (ORDER 508, milestone 2c, 2026-11-11)**, our code (BSD 2-clause): the W3C GPU for the Web Working Group's WebGPU and WGSL specifications (the Candidate Recommendation Drafts of 15 September and 6 November 2026), whose clauses on integer overflow, the remainder, floating-point accuracy and fusion, reserved words, usage scopes and limits the WGSL twins follow; Debian's chromium package (the Chromium project) as the browser in the test container; Mesa's radv (the Mesa project) and NVIDIA's driver through the NVIDIA Container Toolkit's CDI for Vulkan; the Khronos Group's KTX 2.0 specification, cited as a candidate for the pictures that arrive beside the procedures; fontTools (MIT, Just van Rossum) to cut the seed's font for the page.

These projects and authors do not endorse the edition.

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.

## Stereo Werkkzeug, the core and the partners' server (ORDER 514, 11 November 2026)

- **Farbrausch and .theprodukkt** ([fr_public](https://github.com/farbrausch/fr_public), BSD 2-clause): werkkzeug3's project format (`WerkDoc::Write` and `WerkDoc::Read`, the specification the core's reader and writer follow), its operator table (`WerkClasses[]` and the `Edit_*` functions of `werkops.cpp`) and its rules for which operator feeds which (`WerkPage::Connect1` and `Connect2`); Werkkzeug4's operator declarations (`wz3_bitmap_ops.ops`) and its texture operators (`wz3_bitmap_code.cpp`), which the core compiles as published. Copyright 2002-2012 Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs and Bastian Zuehlke, with 49Games GmbH for Altona; the people of Farbrausch as the repository's README names them: Fabian "ryg" Giesen, Sebastian "Wayfinder" Grillmaier, Tammo "kb" Hinrichs, Thomas "fiver2" Mahlke, Christoph "giZMo" Muetze, Dierk "Chaos" Ohlerich, Kai "cp" Poethkow, Ronny Pries, Dennis "Exoticorn" Ranke, Leonard "paniq" Ritter and Bastian "Tron" Zuehlke. The 23 project files in `werkkzeug3/data` (CC-BY 3.0) are the core's test set.
- **wangxin** (wxthss82 on GitHub; [fr_public pull request #108](https://github.com/farbrausch/fr_public/pull/108), "61 new operators for the gaps in the bitmap and mesh sets", open upstream; BSD 2-clause, the licence of the tree its files were written for): the thirty bitmap operators Stereo Werkkzeug carries unchanged (Checker, Sine, Julia, Noise, Spiral, Rays, Hexagon, Truchet, Weave, Wood, Marble, ShapeGradient, Colorize, Morphology, Median, Sobel, Threshold, Curve, Swizzle, Dither, Equalize, DistanceField, NormalCombine, AmbientOcclusion, Kaleidoscope, Scatter, MotionBlur, RadialBlur, ChromaticAberration, Seamless) and the operator declarations their table is made from. Its mesh operators are not carried.
- **Fabian "ryg" Giesen** (OpenKTG, 2007, public domain; `ktg/` in fr_public): the colour matrix behind Stereo Werkkzeug's ColorMatrix operator, compiled as published.
- **wxthss82**: the four open pull requests to `fr_public` ([#105](https://github.com/farbrausch/fr_public/pull/105) to [#108](https://github.com/farbrausch/fr_public/pull/108)), read and built in the probe of Werkkzeug4 on Linux.
- **musl** ([musl.libc.org](https://musl.libc.org), MIT; Rich Felker and the musl contributors, with Sun Microsystems, Ian Lance Taylor and Bruce D. Evans for the single-precision sine, cosine and arc tangent, and Arm Limited for `powf`, as the files and musl's `COPYRIGHT` name them): the four functions the operators draw with, carried unchanged inside the core from release 1.2.6 since milestone 3, so that one procedure draws the same bytes with every C library and in WebAssembly.
- **The GNU C Library** (LGPL 2.1 or later): the first reference for the 854 textures was drawn with its sine, cosine, power and arc tangent; six textures differ from it by 1 to 17 bytes since the maths is carried.
- **The Model Context Protocol** ([modelcontextprotocol.io](https://modelcontextprotocol.io), the specification's revisions 2025-11-25 and 2026-07-28, by the Model Context Protocol project and its contributors): the protocol the partners' server speaks.
- **wasmtime** (Apache 2.0 with the LLVM exception; the Bytecode Alliance): the runtime the WebAssembly build is proved in.
- **Zig** (MIT; Andrew Kelley and the Zig contributors): the language and compiler of the core, through Daniel's cgm-zig.
- **Robbie Sproule** (Montreal; [Bark 1](https://commons.wikimedia.org/wiki/File:Bark_1_(5735218947).jpg), [Moss 1](https://commons.wikimedia.org/wiki/File:Moss_1_(5735768380).jpg) and [Sand pile](https://commons.wikimedia.org/wiki/File:Sand_pile_(50409102576).jpg) on Wikimedia Commons, CC BY 2.0): the cross-eyed stereo photographs the Fit tool was tried on in milestone 7, one fit for each eye; each eye's square was cut at the photograph's own pixels.
- **The "procedures from pixels" fitter and its modern operators** (the edition's own, BSD 2-clause; its sources and credits are in the page "a procedure fitted to a bitmap" of the skill stereo-two-cameras): carried unchanged inside Stereo Werkkzeug since milestone 7, behind `swz-fit`.
- **The FreeType Project** ([freetype.org](https://freetype.org), the FreeType Project licence; David Turner, Robert Wilhelm and Werner Lemberg): FreeType 2.14.3 is compiled into Stereo Werkkzeug's core for every target since milestone 9 and draws the Text operator's glyphs. Portions of this software are copyright © 2026 The FreeType Project (https://freetype.org). All rights reserved.
- **HarfBuzz** 14.4.0 ([harfbuzz.github.io](https://harfbuzz.github.io), the "Old MIT" licence; Behdad Esfahbod and the authors its AUTHORS file names), **SheenBidi** 3.0.0 (Apache 2.0; Muhammad Tayyab Akram), **plutovg** 1.3.3 and **plutosvg** 0.0.8 (MIT; Samuel Ugochukwu), **libpng** 1.6.59 (the PNG Reference Library License version 2; Cosmin Truta, Glenn Randers-Pehrson, Guy Eric Schalnat, Andreas Dilger and its contributors), **zlib** 1.3.2 (the zlib licence; Jean-loup Gailly and Mark Adler) and **Brotli** 1.2.0 (MIT; the Brotli Authors): compiled into the core beside FreeType from Debian's source packages, for shaping, the order of mixed directions, SVG glyphs, colour bitmaps, WOFF and WOFF2. Their licence texts are installed with the editor.
- **The fonts of milestone 9's proofs and pictures**, read from the machine's Debian packages and never shipped in the skill or the program, each credited from its own name table, or from its package's copyright file where the font states nothing: **Font Awesome Free** 7.3.0 (Fonticons, Inc.; the icons CC BY 4.0, the package's files under the Expat licence) and **Font Awesome** 4.7.0 (Dave Gandy; SIL Open Font License 1.1); **Noto Sans Symbols 2**, **Noto Sans Arabic** (Monotype Design Team, Nadine Chahine and Nizar Qandah), **Noto Sans Devanagari** (Jelle Bosma, Monotype Design Team), **Noto Sans Thai**, **Noto Sans Hebrew** (Ben Nathan), **Noto Color Emoji** (Google) and **Noto Sans CJK JP** (Ryoko Nishizuka and Paul D. Hunt among the designers its table names; Adobe), all copyright Google or Adobe under the SIL Open Font License 1.1; **Inter** 4.001 (Rasmus Andersson; The Inter Project Authors; OFL 1.1); **Cantarell** 0.311 (Dave Crossland, Nikolaus Waxweiler, Florian Fecher, Jacques Le Bailly and Eben Sorkin; The Cantarell Project Authors; OFL 1.1); **Liberation Sans** and **Liberation Serif** 2.1.5 (Steve Matteson; Google Corporation and Red Hat, Inc.; OFL 1.1); **DejaVu Sans** 2.37 (Bitstream, Inc., Tavmjong Bah and the DejaVu contributors; the Bitstream Vera licence, the DejaVu changes in the public domain); **Nimbus Sans** and **D050000L** of the URW base 35 fonts (URW++ Design and Development; AGPL 3 with the font exception); **Material Icons** 1.017 (Google; Apache 2.0, in Jossef Harush's packaging).
- **stereo-layer** (the edition's shared library for stereo pictures, GPL 2.0 or later): `Picture::load` with the person's depth options and `Picture::saveCorrection`, which the editor calls since milestone 9 where it had copies of its own; **CIPA DC-007** (the Multi-Picture Format: `MPIndividualNum`, `BaseViewpointNum`).
- **OpenMoji** 17.0 ([openmoji.org](https://openmoji.org), CC BY-SA 4.0; Daniel Utz and Benedikt Groß with students of the HfG Schwäbisch Gmünd and other contributors, as the fonts' own records name them): its colour fonts in four forms (COLR layers, COLR version 1 paint graphs, SVG glyph documents, sbix), from the project's own release, are the test set of milestone 10's colour glyph proofs; read from the test machine, never shipped in the skill or the program.
- **tabler-icons** 3.51.0 (MIT; Paweł Kuna), **bootstrap-icons** 1.13.2 (MIT; The Bootstrap Authors) and **Material Design Icons** 5 (the Pictogrammers Icon Group; the icons Apache 2.0, the font build MIT, Austin Andrews; as Debian packages it, Julian Gilbey): the fonts three procedures of the "procedures from pixels" page call glyphs from, in the test machine since milestone 10 so that those procedures are drawn by both programs.
- **plutovg's rasteriser without a long jump** (milestone 10): the copy Stereo Werkkzeug's build makes of `plutovg-ft-raster.c` (Samuel Ugochukwu, MIT; FreeType's grey rasteriser as plutovg carries it) keeps a band's overflow as a flag, after FreeType's own `ftgrays.c` (David Turner, Robert Wilhelm and Werner Lemberg), which sends cells that do not fit to a last cell "used as dumpster and limit".

## A fitted texture's relief by its kind (row 1022, 30 November 2026)

Stereo Werkkzeug's fitter gives bark and a brick wall the relief Daniel Campos Ramos described for each (the person says the kind; skill `stereo-two-cameras`, `references/fitted-texture-relief-by-kind.md`). It builds on:

- **Michael S. Langer and Steven W. Zucker**, "Shape-from-shading on a cloudy day" (Journal of the Optical Society of America A 11(2), 467-478, 1994): under diffuse light a point's brightness follows how much of the sky it sees, so on an evenly lit surface the dark of a hollow is its depth. The bark's cut takes that principle (Daniel: "the dark parts on the photocraft are sunk"); the paper's own recovery of depth from a visibility field is not used.
- **Nobuyuki Otsu**, "A Threshold Selection Method from Gray-Level Histograms" (1979), again: the fissures as the dark side of the threshold on a place's darkness against its neighbourhood, and the neighbourhood itself as the one whose darkness the threshold separates best (Otsu's eta).
- **Josef Bigun and Gösta Granlund** (1987) and **Michael Kass and Andrew Witkin** (1987), again: the structure tensor, here reading where a bark's lines turn round a knot.
- **Farbrausch**: werkkzeug3's `Twirl` (the twirled letters of .kkrieger) is the idea behind `Swirl`, which turns a picture about a place of the whole picture instead; no code of it is copied.
- **Rows 473y and 473z** (the edition's earlier stereo textures, which Daniel preferred for the brick): the share of a brick over which their relief rises from the joint to the face (0.164) is the width of the brick's rounded edge.
- **Poly Haven** ([polyhaven.com](https://polyhaven.com), CC0): Bark Brown 01 (Rob Tuytel), the second bark photograph, lit from one side, besides Bark Brown 02 and Red Brick 03 (Rob Tuytel), as Poly Haven's own records name the author.
- **Robbie Sproule** ([Bark 1](https://commons.wikimedia.org/wiki/File:Bark_1_(5735218947).jpg), CC BY 2.0), again: its left eye was measured beside the barks (how a fissure's two walls differ under daylight); it is not shipped.
- **Row 1022's second continuation** (the kind in tiles, the WGSL twins of Carve and Swirl): the twin harness and the scene tester's browser runs are row 508's milestone 4's (`twin.html`, `twin_run.py`, `marionette_run.py`, `kwin_session.sh`), used as they were; the editor's fixtures for its whole suite (the notes project, its font index, the seed pictures and their glyph index, three stereo photographs) are row 514's; a brick wall's tiles take the whole picture's layout through milestone 2e's `struct=` (row 508); Carve's twin draws its box as the tree's own Wear twin does. The drawn brick wall used as a test picture is the procedure the fitter found for Poly Haven's Red Brick 03 (Rob Tuytel, CC0), drawn with 8 by 24 bricks.
- **Row 1022's third continuation** (a fit's relief as an operator of its own, Tiles version 5, the tone between tiles, the first WebGPU drawing): the tone measured on Poly Haven's Plaster Grey 04 and Rusty Metal 02 (Rob Tuytel, CC0) and on milestone 4's own fits of them (row 508); the editor's fixture `fitted-bark4.script` is the fit of Poly Haven's Bark Brown 02 (Rob Tuytel, CC0); the first whole pictures drawn by the page's WebAssembly player, milestone 4's, while its WebGPU player prepares; the scene tester and its browser runner are row 508 milestone 4's, used as they were.
- **Row 1022's fourth continuation** (the tone between tiles as the person's two choices, thirty-two tiles, the five GPU pixels): the tone measured on Poly Haven's Plaster Grey 04, Rusty Metal 02, Red Brick 03 and Bark Brown 02 (Rob Tuytel, CC0); the noise's lattice hash is Chris Wellons's lowbias32 (public domain), as before; the remainder's rules quoted from the Khronos SPIR-V specification (`OpSRem`) and the OpenGL Shading Language 4.60 specification (`%`); the twin harness and the browser runner are row 508 milestone 4's, used as they were.

## Stereo Werkkzeug as an edition package (row 1012, 1 December 2026)

The package `stereo-werkkzeug` (skill `edition-packaging`, `references/a-zig-core-and-a-qt-editor.md`) is Stereo Werkkzeug as rows 514, 508 and 1022 made it, and builds on:

- **Farbrausch and .theprodukkt** ([fr_public](https://github.com/farbrausch/fr_public), BSD 2-clause): werkkzeug3's and Werkkzeug4's operators, tables and project format, by Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs and Bastian Zuehlke (with 49Games GmbH for Altona), as `altona_wz4/LICENSE.txt` and `werkkzeug3/LICENSE.txt` name them; the .kkrieger project file the package's tests read is theirs under CC BY 3.0 (`werkkzeug3/data/LICENSE`).
- **Fabian "ryg" Giesen**: OpenKTG (2007, public domain), the colour matrix of the ColorMatrix operator.
- **wangxin** (wxthss82): the thirty bitmap operators of fr_public pull request #108, carried unchanged under the tree's BSD licence.
- **Rich Felker and the musl contributors** (MIT; with Sun Microsystems' and Arm Limited's notices in its files): musl 1.2.6's maths, compiled into every program.
- The font libraries compiled into the core and the fitter, each taken from Debian forky's own source package: **FreeType** 2.14.3 (David Turner, Robert Wilhelm and Werner Lemberg; the FreeType licence), **HarfBuzz** 14.4.0 (Behdad Esfahbod and the HarfBuzz contributors; "Old MIT"), **SheenBidi** 3.0.0 (Muhammad Tayyab Akram; Apache 2.0), **plutovg** 1.3.3 and **plutosvg** 0.0.8 (Samuel Ugochukwu; MIT), **libpng** 1.6.59 (the PNG Reference Library Authors, Glenn Randers-Pehrson and Cosmin Truta; libpng 2.0), **zlib** 1.3.2 (Jean-loup Gailly and Mark Adler) and **Brotli** 1.2.0 (the Brotli authors; MIT); and **Debian's maintainers** of those eight source packages, whose patches the unpacked sources carry.
- **Debian**: `debhelper`, `dpkg-source` and the source format with upstream components, which hold the eight libraries beside the program's own tarball.
- **Rows 514, 508 and 1022** of the edition: the core, the editor, the partners' server and their proofs (514), the fitter and its modern operators (508), the relief by kind, the tiles and the tone choices (1022); row 1016's build guest (`tools/recipe-in-guest`), which this row runs the dh route in.
- **Poly Haven** ([polyhaven.com](https://polyhaven.com), CC0): Red Brick 03 by Rob Tuytel, the picture fitted in the installed proof.

Its continuation (stereo-werkkzeug 0.9-2: the preview's picture inside its room, `wz` and `swz-mcp` saying how they are used, the guide in the ten languages) also builds on:

- **The KDE translation teams**, whose words for the desktop's own menus, actions and buttons the nine guides take as the published set's catalogues have them (`kxmlgui6`, `kconfig6_qt`, `kwidgetsaddons6_qt`, Plasma's Application Menu and menu folders); the `kxmlgui6` catalogues name as their last translators Łukasz Wojniłowicz (Polish), Marcus Gama (Brazilian Portuguese), Xavier Besnard (French), Alexander Becker (German), Eloy Cuadra (Spanish), Mint (Japanese), Shinjo Park (Korean) and Kisaragi Hiu (Traditional Chinese), and the Simplified Chinese team.
- **Paweł "pavroo" Pijanowski and SparkyLinux's translators**: the app center's page languages, among them the Argentine and Spain Spanish files, which the edition's sentences now fall back from to Spanish.
- **Qt** (The Qt Company and the Qt Project): the layout documentation (`QWidget::minimumSizeHint`, "Layout Management", height for width) behind the fix of the preview's room.
- **GNU gettext** and **groff**: the catalogues' tools and the check of the three manual pages.

## A screen's first colour profile (row 688, 2026-12-09)

A screen that declares its colours starts on them, and one that declares none gets the profile the edition saved for it, in Stereo KWin's first output configuration; named from each project's own records:

- **KWin** ([invent.kde.org/plasma/kwin](https://invent.kde.org/plasma/kwin), GPL 2.0 or later): Xaver Hugl wrote the output configuration store and the change the edition carries, adapted, as r688-0001: master 8de14844, "outputconfigurationstore: default to the built-in color profile" (merge request 10234, 2026-10-27); the EDID parser the rule reads carries Martin Flöser's and Vlad Zahorodnii's names.
- **libdisplay-info** ([gitlab.freedesktop.org/emersion/libdisplay-info](https://gitlab.freedesktop.org/emersion/libdisplay-info), MIT, "The libdisplay-info Contributors"): its rule for a display's default primaries, which trusts the EDID's sRGB flag over the chromaticity fields, is why the flag alone does not count as declared colours here.
- **Notebookcheck** ([notebookcheck.net](https://www.notebookcheck.net/Review-Apple-MacBook-Pro-13-2-5-GHz-Mid-2012-Notebook.79640.0.html)): the MacBookPro9,2 record of sparky-stereo-hardware 0.1.55 (continuation 1) points the person to the colour profile their review measured: "Review Apple MacBook Pro 13 2.5 GHz Mid 2012 Notebook", 8 August 2012, by Patrick Afschar Kaboli. They measured their unit's LG LP133WX3-TLA4 with an X-Rite i1Display 2, and the profile file says it is copyright LOGO GmbH, Steinfurt. No file of theirs is in the edition's trees, packages or tests. The person saves it from their page, and the program only checks it by its SHA-256 and sets it.
- **LG Display**, maker of the LP133WX3 panels (TLA3 and TLA4): its product specification for the LP133WX3-TLA3 gives the panel's colour coordinates as "TBD". Neither the panel's EDID (all three primaries zero) nor its maker's sheet gives colours to build a profile from, which is why the record offers a measured profile.
- **yad** (GPL-3.0, Victor Ananjevsky; SparkyLinux's package by Paweł "pavroo" Pijanowski): the windows of the fetch program.

## Convertibles and small dense panels (ORDER 567, 2026-11-14)

The first scale of a built-in panel, the on-screen keyboard of a computer with a tablet mode and the panels that hide in tablet mode build on other people's work, named from each project's own records:

- **KWin** ([invent.kde.org/plasma/kwin](https://invent.kde.org/plasma/kwin), GPL 2.0 or later): Xaver Hugl wrote the output configuration store and its first-scale formula, and two commits the edition carries as they are, from merge request 10327: 4e6a1ea8 "backends/libinput: list devices during setup" and c8a2cb46 "outputconfigurationstore: improve the default scale for handhelds and tablets". The EDID reader the size rule changes is by Martin Flöser and Vlad Zahorodnii, with the detailed timing's dimensions added by Jakub Piecuch (merge request 5749); the tablet mode manager is by Marco Martin and Harald Sitter; the input method integration that shows the keyboard is Martin Gräßlin's.
- **Luca Tramonti** wrote KWin merge request 8592, "Option to limit Virtual Keyboard to Tablet Mode", open upstream; the edition carries it, adapted to 6.7.4, so that the keyboard shows only in tablet mode by default.
- **Plasma** ([plasma-workspace](https://invent.kde.org/plasma/plasma-workspace), [plasma-desktop](https://invent.kde.org/plasma/plasma-desktop)): the panel view is Marco Martin's; the General Behavior page that gains the switch names Cyril Rossi among its authors.
- **Plasma Keyboard** ([invent.kde.org/plasma/plasma-keyboard](https://invent.kde.org/plasma/plasma-keyboard)): Aleix Pol i Gonzalez, Devin Lin and Kristen McWilliam; it takes the session's language as its layout, which is why the edition only has to name it.
- **VESA** Enhanced Extended Display Identification Data Standard, Release A, Revision 2 (E-EDID A2): clauses 3.6.2 (the screen size field) and 3.10.2 (a detailed timing's image size), the two sizes the rule weighs.
- **The edition's boot menu** (ORDER 572, sparky-stereo-boot 0.1.10): the rule itself, the screen size field decides and the timing's millimetres are used when they agree within a centimetre, was written there first.
- **KConfig** (KDE Frameworks): its cascading configuration, a system default below the person's file, is what lets a default exist on some computers only.
These projects do not endorse the edition.

## The on-screen keyboard for Japanese, Korean and Chinese (row 71, 2026-11-25)

Plasma Keyboard as the on-screen keyboard of Fcitx 5 (plasma-keyboard 6.7.4-2+stereo3d1 and +stereo3d2, sparky-stereo-hardware 0.1.42, KWin 6.7.4-2+stereo3d67) builds on these projects, named from each one's own records:

- **Plasma Keyboard** ([invent.kde.org/plasma/plasma-keyboard](https://invent.kde.org/plasma/plasma-keyboard); its own code GPL 2.0 or 3.0, its layouts from Qt GPL 3.0 or Qt's commercial licence): Devin Lin, Kristen McWilliam and Aleix Pol i Gonzalez, as its files name them, and the translators its catalogues name; the edition's Fcitx 5 mode is its keyboard, its layouts and its settings page with one more switch.
- **Fcitx 5** ([github.com/fcitx/fcitx5](https://github.com/fcitx/fcitx5), LGPL 2.1 or later): Weng Xuetian (CSSlayer) and its contributors; its keyboard bridge, the "DBus Virtual Keyboard" addon (`src/ui/virtualkeyboard`) that the edition's keyboard talks to, is liulinsong's (2022), with commits by Weng Xuetian, shijie.chen and Qijia Liu. Packaged in Debian by the Debian Input Method Team.
- **The engines that convert the keys**: **Mozc** (Google; [github.com/google/mozc](https://github.com/google/mozc), packaged in Debian by Nobuhiro Iwamatsu) for Japanese; **fcitx5-hangul** (Weng Xuetian) with **libhangul** (Choe Hwanjin; packaged by Debian Korean L10N) for Korean; **fcitx5-chinese-addons** and **libime** (Weng Xuetian) for Pinyin; **fcitx5-chewing** (Weng Xuetian and Tai-Lin Chu) with **libchewing** (the chewing development team) for Chinese (Taiwan). Each of these but Mozc and libhangul is packaged by the Debian Input Method Team.
- **Qt Virtual Keyboard** (The Qt Company; packaged by the Debian Qt/KDE Maintainers): the keys, the layouts' format and the fallback layout the Japanese and Chinese (China) keys use.
- **LayerShellQt** ([invent.kde.org/plasma/layer-shell-qt](https://invent.kde.org/plasma/layer-shell-qt)): Aleix Pol Gonzalez, on Drew DeVault's layer-shell protocol: the keyboard's window, at the bottom of the screen, that never takes the keyboard focus.
- **KWin**: the `org.kde.kwin.VirtualKeyboard` interface whose touch, pen and tablet-mode rule decides when the keyboard shows, the fake input protocol (`fake-input.xml`, Martin Gräßlin, 2015) through which the keys type plain text when Fcitx 5 does not answer, and the rule that keeps a field in view above its own input panel (`InputMethod::updateInputPanelState`, `Window::setVirtualKeyboardGeometry`), which +stereo3d67 applies to the keyboard for Fcitx 5. **Vlad Zahorodnii**'s merge request 9601 ("Fix announcing input method protocols", master 296e7c17 and 5bc7c913) is carried in +stereo3d67, backported to 6.7.4's filter, so that only KWin's own input method binds the input-method protocols.
- **libxkbcommon** (the xkbcommon project): the conversion of characters to X keysyms that Fcitx 5 reads.
- **Plasma Keyboard's reworked engine**, cited and measured, not carried: Devin Lin's merge requests 109 ("Introduce new input engine and framework to replace Qt VKBD") and 113 ("Add Chinese, Japanese and Korean layouts and text composers") with the layout and settings work after them, and commits since 6.7.4 by Kristen McWilliam, Jakob Petsovits, Ryan Brue and Maximilian Meßmann.
These projects do not endorse the edition.

## The desktop's loading screen (ORDER 571, 2026-11-15)

The loading screen between the login and the desktop shows the boot splash's picture, with depth on a screen in a 3D mode. It builds on other people's work, named from each project's own records:

- **KSplash** ([plasma-workspace](https://invent.kde.org/plasma/plasma-workspace), `ksplash/ksplashqml`): Ivan Čukić and Martin Klapetek wrote the program that shows a theme's splash on every screen and passes it the session's stages. The splash it showed until now was Marco Martin's 2014 KDE splash, which Oxygen's global theme carries; the edition's theme replaced it with its own.
- **The boot splash's pictures**, as sparky-stereo-plymouth's copyright file names their authors: Juliette Taka Belin and Aurélien Couderc (Debian 8 "Jessie" lines theme), Alberto Milone for Canonical (lines.script), Charlie Brej (Plymouth's script plugin example), and Paweł "pavroo" Pijanowski and Daniel Ramos (sparky-lines, the Sparky black set). The SparkyOS wordmark is Daniel Ramos's; SparkyLinux and its marks are Paweł Pijanowski's.
- **The person's limits at boot** (ORDER 481): sparky-stereo-boot 0.1.9 and Plymouth's `popped=` and `sunk=`, which the loading screen matches level for level.
- **The SparkyOS boot themes in stereo** (ORDER 715): the drawing code of `sparkyos-stereo` is that of `sparky-stereo-lines`, which keeps the message, password and fsck code of `lines.script` (Alberto Milone for Canonical, with the Lines scripting by Juliette Taka Belin and Aurélien Couderc, on the script plugin example of Charlie Brej); the artwork is Juliette Taka Belin's Lines theme of Debian 8 "Jessie", Raul Silva's Debian swirl, and Daniel Ramos's background, Sparky logo and SPARKYOS wordmark, as the artwork repository's copyright file names them; Plymouth is Ray Strode's and its contributors'; the guest rig is ORDER 639's.
- **layer-shell-qt** ([invent.kde.org/plasma/layer-shell-qt](https://invent.kde.org/plasma/layer-shell-qt)), by Aleix Pol Gonzalez, gives KSplash its overlay surfaces on Wayland.
These projects do not endorse the edition.

## The Camera page (ORDER 570, 2026-11-15)

The Camera page of System Settings and its command build on other people's work, named from each project's own records:

- **PipeWire** ([pipewire.org](https://pipewire.org), MIT): Wim Taymans and the PipeWire contributors wrote the graph, `pw-dump` and `pw-metadata` that list the cameras and set the default, and the stream the preview reads.
- **WirePlumber** ([gitlab.freedesktop.org/pipewire/wireplumber](https://gitlab.freedesktop.org/pipewire/wireplumber), MIT): George Kiagiadakis and the WirePlumber contributors wrote the default-nodes policy that keeps `default.configured.video.source` and moves `default.video.source`; the page only sets that key and lets WirePlumber save it.
- **The Linux kernel's V4L2 interface** (`linux/videodev2.h`, the Video4Linux documentation, GPL 2.0): the Linux media subsystem's contributors, named in the kernel's MAINTAINERS file (not looked up in this run); the formats, sizes and controls are read and set with its ioctls.
- **Kamoso** ([invent.kde.org/multimedia/kamoso](https://invent.kde.org/multimedia/kamoso), GPL 2.0 or later): Aleix Pol and Alex Fiestas, with the Kamoso contributors; read for how a KDE program lists a camera through GStreamer's device monitor, and measured not to follow the session's default. No code is copied.
- **v4l-utils** (`v4l2-ctl`) and **cameractrls**: read for how a camera's controls are listed and which kinds exist. No code is copied.
- **The edition's stereo layer** (`Stereo::FileChoiceList`): the packings of a two-lens camera, their ids and their translated names are the layer's; lane 569's known machines table is what the page reads to say that a camera has a kernel correction.

Version 0.1.3 (ORDER 678 and 682, 2026-11-26), which saves only settings, applies a governing control first and starts a camera at its best mode, follows:

- **The Linux kernel's V4L2 control documentation and framework** (`vidioc-queryctrl.rst`, `ext-ctrls-camera.rst`, the driver API's `v4l2-controls.rst` and `v4l2-ctrls-core.c`, GPL 2.0 and GFDL): Hans Verkuil's control framework and its auto clusters; the rule for every control flag is tied to these clauses.
- **uvcvideo** (`drivers/media/usb/uvc/uvc_ctrl.c`): Laurent Pinchart and the media subsystem's contributors; read for how a UVC camera flags its controls (write-only, inactive under its automatic control) and refuses a governed value.
- **v4l-utils' qv4l2** (Hans Verkuil): reading the other controls again after a control flagged UPDATE. **cameractrls** (soyersoyer, LGPL 3.0 or later): saving a preset only from controls that are neither inactive nor read-only, and its list of controls that move at a speed. **guvcview** (Paulo Assis): read for comparison. No code is copied.
- **PipeWire's V4L2 source** (`spa/plugins/v4l2`, Wim Taymans and the PipeWire contributors) and **Qt Multimedia's camera code** (The Qt Company): read and measured for the mode a program gets when it asks for none.
- **Qt Multimedia's FFmpeg plugin** (`qffmpeghwaccel.cpp`, The Qt Company; its current form by Tim Blechmann and the Qt Multimedia team) and **QTBUG-130591**, reported by i serene in 2024: the report that the plugin's start-up check keeps a hybrid computer's NVIDIA GPU awake, which the edition's patch 0050 answers from the kernel's GPU list (queue row 642).

The measurement of row 682 (2026-12-10), what each kind of program gets from a camera whose mode the session set, read and ran these projects' code; no code of theirs is copied:

- **PipeWire** (MIT): Wim Taymans and the PipeWire contributors wrote the V4L2 source's format enumeration (`spa/plugins/v4l2/v4l2-utils.c`) and the link's negotiation, which leaves the format to the client before a driver (`src/pipewire/impl-link.c`), and `pipewiresrc`. **Viorel Cernateanu**'s 3b1857f3, "spa: v4l2: offer the frame size a source natively produces", set the rule the row's probe follows: the default a client gets with no preference of its own is the device's own. PipeWire issue 32, "Pipewire webcam select the lowest resolution by default", reported by **Nicolas Dufresne**, and issue 2632, "Ability to select webcam resolution", are the upstream records of the same need.
- **WirePlumber** (MIT, Collabora Ltd.): Ashok Sidipotu, whom the V4L2 monitor scripts name as their author, with George Kiagiadakis, Julian Bouzas and the other contributors in those scripts' history, wrote the V4L2 monitor whose rules set a camera node's properties (`monitors/v4l2/create-node.lua`) and the portal access policy that decides a portal client's camera permissions (`client/find-portal-access.lua`).
- **xdg-desktop-portal** (LGPL 2.0 or later as its build file states, Red Hat and the portal's contributors): the Camera portal (`src/camera.c`) and its test settings, which the rig's portal client and its stand-in Access backend use.
- **Qt Multimedia** (The Qt Company): `QPlatformCamera::findBestCameraFormat` and the V4L2 camera of the FFmpeg plugin, measured; **Nils Petter Skålerud**'s QTBUG-132368, "QCamera: Unify default format behavior across platforms", is Qt's record of the default format. **Qrca** (Jonah Brüchert and the Qrca contributors) and Qt's own `declarative-camera` example were run as Qt Multimedia programs; **Kamoso** (Aleix Pol and Alex Fiestas) as a GStreamer program.
- **GStreamer**'s `v4l2src` (Ronald Bultje, Edgard Lima and the GStreamer developers) and **FFmpeg**'s V4L2 input (the FFmpeg developers): measured as programs that open the camera themselves.

Milestone 2 of row 682 (2026-12-10), the changes that make programs take the session's mode, builds on these projects' code (the edition's patches carry their own headers):

- **PipeWire**'s V4L2 source (MIT, Wim Taymans and the PipeWire contributors): the edition's patch 0004 offers the mode the device holds first, written into `spa_v4l2_enum_format` beside the source's own enumeration.
- **Qt Multimedia**'s V4L2 camera (`QV4L2Camera`, The Qt Company): the edition's patch 0055 reads the held mode with the class's own descriptor and format map.
- **Kamoso** (GPL 2.0 or later): Aleix Pol Gonzalez and Alex Fiestas, whom its device code names as authors, with the KDE contributors; patch 0009 follows its camera element with a decoder.
- **GStreamer**'s `decodebin` (LGPL 2.1 or later; Edward Hervey and Sebastian Dröge, whom `gstdecodebin2.c` names, with Collabora and the GStreamer developers) and `jpegdec` (Erik Walthinsen, Tim-Philipp Müller and Edward Hervey, whom `gstjpegdec.c` names): the decoder Kamoso's viewfinder now takes the camera's Motion-JPEG through.
- **Linux**'s uvcvideo (`drivers/media/usb/uvc/uvc_v4l2.c` at v7.3, Laurent Pinchart and the driver's contributors): read for when a camera refuses a new format (`vb2_is_busy`), which sets the moment the unit puts the session's mode back.
- **OBS Studio**'s PipeWire camera source (`plugins/linux-pipewire`, GPL 2.0 or later, Georges Basile Stavracas Neto and the OBS Project's contributors) and the **Stereo Browser**: read and measured for the mode they take.
- **uvcvideo** (`drivers/media/usb/uvc/uvc_v4l2.c`, Laurent Pinchart and the media subsystem's contributors) and the kernel's V4L2 documentation (`format.rst`, `vidioc-enum-framesizes.rst`, `vidioc-g-fmt.rst`): how a camera keeps its format and frame interval, and why the order of an enumeration means nothing.

Continuation 5 of row 682 (2026-12-11), the camera rig on the real driver, runs these projects' code in a guest; the rig's own files carry their headers:

- **Linux's UVC gadget** (`drivers/usb/gadget/function/f_uvc.c`, `uvc_video.c`, `uvc_v4l2.c`, `uvc_queue.c`; Laurent Pinchart, whom the files name, and the USB gadget contributors; its configfs interface `uvc_configfs.c` by Andrzej Pietrasiewicz, Samsung Electronics, as the file names him): the camera the guest's uvcvideo binds. **Keisuke Tsukuda**'s "usb: gadget: uvc: compute isoc payload size at encode time" (linux-usb, 2026-12-02; the fault reported by **Farhad Alemi**) explains the overflow the rig's feeder avoids by its order; **Jing Leng**'s "usb: gadget: uvc: add bulk transfer support" (v5, 2022-11-03) was read as the other route.
- **Linux's dummy_hcd** (`drivers/usb/gadget/udc/dummy_hcd.c`; David Brownell and Alan Stern, as its copyright lines name them): the rig's module adapts **Michael Grzeschik**'s "dummy_hcd: add isoc support" (linux-usb, 2022-01-26), kept out of tree as **Alan Stern**'s review of it suggested for testing the UVC gadget.
- **uvcvideo** (Laurent Pinchart and the media subsystem's contributors), the **USB gadget configfs** and **QEMU** (the QEMU project); the guest's build and boot follow row 681's recipe.
- **PipeWire**'s video adapter and FFmpeg converter (`videoadapter.c`, `videoconvert-ffmpeg.c`; Wim Taymans, whose copyright lines they carry) and **WirePlumber**'s component loader and V4L2 monitor (`lib/wp/private/internal-comp-loader.c`, George Kiagiadakis of Collabora as the file names him; `monitors/v4l2/enumerate-device.lua`): read and measured on the real driver.
- **FFmpeg** (the FFmpeg developers): the feeder's pictures (`testsrc2`) and the decoded picture's check (`psnr`).

Continuation 6 of row 682 (2026-12-11) builds on these projects' work:

- **Qt Multimedia**'s PipeWire support (The Qt Company): Qt Multimedia +stereo3d22 carries Qt's own change 5d5bb219c3, "PipeWire: don't write through a null pointer when parsing metadata" (Gerrit change 788991, QTBUG-152298; picked to 6.12 for 6.12.2), written by Daniel Campos Ramos and reviewed and merged by **Tim Blechmann**, as the commit's own record names him; its test is Qt's, carried unchanged.
- **PipeWire**'s SPA JSON parser (`spa_json_next`, Wim Taymans and the PipeWire contributors): the function whose output argument the change stopped passing as a null pointer.
- **Linux**'s inotify (`IN_IGNORED`, inotify(7)) and V4L2 core (`drivers/media/v4l2-core/v4l2-dev.c` at v7.3.7: a node's number is freed only when its last user lets go): what the Camera page's close watch now follows, and why a camera replugged while its old node is held gets another path.

Continuation 7 of row 682 (2026-12-11), cameras through PipeWire's video adapter, changes these projects' code (the edition's patches carry their own headers):

- **PipeWire**'s video adapter, FFmpeg video converter and V4L2 source (`videoadapter.c`, `videoconvert-ffmpeg.c`, `v4l2-utils.c`; Wim Taymans, whose copyright lines they carry, and the PipeWire contributors): patches 0006 to 0008. The modifier variants the V4L2 source offers came with **Michael Olbrich**'s "v4l2: allow negotiation with modifier" (merge request 2417); **Pauli Virtanen**'s "Allow spa_node_enum_params_sync able to handle multiple results" (merge request 468, closed) was read as the other route for one-at-a-time enumeration. The link's search for a format (`impl-link.c`, `spa_pod_filter_make`) and GStreamer's PipeWire device provider (`gstpipewiredeviceprovider.c`) were read.
- **WirePlumber**'s V4L2 monitor and component loader (George Kiagiadakis and Collabora; the V4L2 node hook by Ashok Sidipotu, as its file names him): the Camera page 0.1.7's hook follows the steps of WirePlumber's own, sits beside it through a component rule's `merge`, and is named under `monitors/` as WirePlumber's own component rules (`wireplumber.conf`, the `before` and `after` rules for hooks and monitors) expect.
- **Kamoso** (Aleix Pol Gonzalez and Alex Fiestas, with the KDE contributors) and **GStreamer**'s camera bin (`wrappercamerabinsrc`): read for the device list Kamoso keeps (Video/Source devices meeting `video/x-raw`) and run on the rig with a photo, a video and an effect; not changed.

Continuation 11 of row 682 (2026-12-12), Kamoso's recording loop and the 30 s freeze behind it, carries or changes these projects' work (the edition's patches carry their own headers):

- **PipeWire**'s GStreamer source (`src/gst/gstpipewiresrc.c`, Wim Taymans and the PipeWire contributors): PipeWire +stereo3d12 carries **Viorel Cernateanu**'s 97699d70 of PipeWire's master, "gstpipewiresrc: do not restart the stream when the running caps still fit" (2026-08-15), unchanged and under his name as its author; the other pipewiresrc commits since 1.6.12 were read (Barnabás Pőcze, Elliot Chen, Robert Rosengren, Daniel Scally, Wim Taymans).
- **Kamoso** (Aleix Pol Gonzalez and Alex Fiestas, with the KDE contributors): Kamoso +stereo3d3 changes how the edition's own patch puts the video action back after a refused start; upstream's own record of a refused start, KDE bug 471472, is named in the patch. **Qt Quick Controls**' action and button code (`qquickabstractbutton.cpp`, `qquickaction.cpp`, The Qt Company) was read for why the action toggled, and **Kirigami**'s passive notifications (Marco Martin) for the error the loop printed.

Continuation 12 of row 682 (2026-12-12), the crash of Kamoso's camera thread at the effect step, carries these projects' work (the edition's patches carry their own headers):

- **PipeWire**'s GStreamer source and client node (`src/gst/gstpipewiresrc.c`, `src/gst/gstpipewirepool.c`, `src/modules/module-client-node/remote-node.c`, `src/pipewire/buffers.c`; Wim Taymans and the PipeWire contributors): PipeWire +stereo3d13 carries **Cryolitia PukNgae**'s open merge request 3117, "gst: copy borrowed MemPtr chunks before returning buffers" (commit 7e1c8a2e, 2026-11-13), with Cryolitia PukNgae as its author, adapted to 1.6.12; **Sanchayan Maity**'s bb1bb07f, "gstpipewiresrc: Handle stream being disconnected", which names the same crash and answers it with an opt-in flush, and **Viorel Cernateanu**'s 30ff8da1 and bf3951eb were read.
- **GStreamer**'s `videoflip` (`gst/videofilter/gstvideoflip.c`, gst-plugins-good) and `gst_video_frame_copy()`: read where the camera thread faulted; not changed.

These projects do not endorse the edition.

## Two views on Vulkan, followed and told (ORDER 573 and 574, 2026-11-15)

A Vulkan surface's declaration of a pair now follows the swapchain that is current on it, QVulkanWindow gives a window two views, and a window given one view where it asked for two is told to the person. It builds on other people's work, named from each project's own records:

- **Mesa's Vulkan window-system integration** ([mesa3d.org](https://mesa3d.org/), `src/vulkan/wsi`; `wsi_common_wayland.c` and `wsi_common_x11.c` carry "Copyright © 2015 Intel Corporation"), maintained by the Mesa project's contributors. Its Wayland presentation already ended a swapchain's declaration with the swapchain, which is the rule the edition's Vulkan stereo layer and its X11 presentation now follow.
- **The Khronos Group's Vulkan specification**: `VkSwapchainCreateInfoKHR` (`imageArrayLayers`, VUID-VkSwapchainCreateInfoKHR-imageArrayLayers-01275; a retired `oldSwapchain`) and VUID-vkDestroySurfaceKHR-surface-01266, the clauses the rule is tied to.
- **Qt's QVulkanWindow and QRhi** ([qt.io](https://www.qt.io/), qtbase): Laszlo Agocs and The Qt Company wrote QVulkanWindow and the RHI's Vulkan backend; Ilya Doroshenko added stereo swapchains to the RHI's Vulkan and Direct3D 12 backends (qtbase 1eb15adee3, 2023), whose image view per eye QVulkanWindow's two views follow.
- **ORDER 556** (the edition's Qt on its Vulkan path), whose rig, disc fixture and readers these proofs reuse.
These projects do not endorse the edition.

## DisplayCAL from the Info Centre page (ORDER 575, 2026-11-15)

The offer of DisplayCAL builds on other people's work, named from each project's own records (Debian's `displaycal` 3.9.19-3 copyright file and `argyll` 3.5.0+repack-1):

- **DisplayCAL** ([github.com/eoyilmaz/displaycal-py3](https://github.com/eoyilmaz/displaycal-py3), GPL 3): Florian Höch (2008 to 2018), who wrote it, Erkan Ozgur Yilmaz (2022 to 2026) and Patrick Zwerschke, who carry it to Python 3. This work installs Debian's package unchanged.
- **ArgyllCMS** ([argyllcms.com](https://www.argyllcms.com/)): Graeme W. Gill, whose colour management system DisplayCAL drives and whose instrument support the hardware requirement rests on.
- **SparkyLinux's APTus**: Paweł "pavroo" Pijanowski and Piotr "MoroS" Mrożek, whose app center the entry lives in; lane 565 wrote the one install-tools mechanism the sizes sentence reuses.
These projects do not endorse the edition.

## VLC Stereo's video on a surface of its own (ORDER 578, 2026-11-15)

VLC Stereo closed with "invalid object" when Qt hid a window of its interface during playback; its video now lies on a Wayland surface the interface makes itself. It builds on other people's work, named from each project's own records:

- **VLC 4's Wayland compositor for the Qt interface** ([code.videolan.org](https://code.videolan.org/videolan/vlc), `modules/gui/qt/maininterface/compositor_wayland_module.c` and `compositor_wayland.cpp`, "Copyright (C) 2023 VLC authors and VideoLAN"): Pierre Lamot wrote it (9dc025d0, "qt: add wayland support", 2023-12-11), Fatih Uzunoglu wrote most of its later changes, with François Cartegnie and Alexandre Janniaux. The fix takes its technique: the video surface is the player's own, a sub-surface of the interface's surface while the video is shown, with an empty input region.
- **Fatih Uzunoglu's 84e7e017** ("qt: do not hide window on close on Wayland", 2025), which records that Qt before 6.9 destroys a QWindow's wl_surface when the window is hidden, and **Rémi Denis-Courmont's 04d8fcb9** ("qt: remove dysfunctional Wayland window", VLC 3.0.x, 2026-01-13): the same behaviour, met by VideoLAN on both branches.
- **libwayland** ([wayland.freedesktop.org](https://wayland.freedesktop.org/); `wayland-server.c` "Copyright © 2008 Kristian Høgsberg", `wayland-client.c` also Intel Corporation): `wl_client_connection_data` sends "invalid object N" for a request on an id the client's map no longer holds, and the client sends requests on a proxy whatever its state; the two facts that name the side at fault.
- **Qt Wayland** ([qt.io](https://www.qt.io/), "Copyright (C) 2016 The Qt Company Ltd."; KDE's kde/5.15 branch on invent.kde.org, which Debian's 5.15.19 follows): `QWaylandWindow::setVisible(false)` calls `reset()`, which destroys the window's sub-surface and surface.
- **ORDER 265 and 441** (VLC Stereo's X11 rig and input delivery), whose fake input client, capture and window scripts these proofs reuse.
These projects do not endorse the edition.

## A film without sound says so (ORDER 579)

The players that now say "This film has no sound." stand on these authors' code, named as each project's files give them: Bino by Martin Lambers; Haruna by George Florea Bănuș (with Muhammet Sadık Uğursoy); sView by Kirill Gavrilov; Dragon Player by Harald Sitter (the volume button and controls bar) and the Dragon authors; Plank Player by Aditya Mehra; VLC by VideoLAN and the VLC team; Qt Multimedia's `hasAudio` and track lists by the Qt Company and the Qt Project. Kai Uwe Broulik's merged Dragon change "Disable volume controls when media has no audio" ([merge request 99](https://invent.kde.org/multimedia/dragon/-/merge_requests/99)) was searched first and not carried, because the edition keeps the volume control usable and says why; his reading of the same problem is the reason the sentence exists in Dragon.

## A Qt window with depth that stays flat (ORDER 583, 2026-11-15)

- **Qt Wayland's EGL client buffer integration** ([qt.io](https://www.qt.io/), the files carry "Copyright (C) 2016 The Qt Company Ltd."): the content framebuffer and the decorations blitter that draw Qt's own frame around an OpenGL window, which the change makes blit each eye of an engine's pair.
- **David Edmundson's "wayland: move decoration into subsurfaces"** (qtbase [94f96210518d](https://github.com/qt/qtbase/commit/94f96210518d), 2025-12-19, reviewed by Eskil Abrahamsen Blomfeldt), which removes that blitter from Qt 6.12; the page says what goes and what stays at that move.
- **The Khronos Group:** the Vulkan clause on X11 surface extents quoted in the plan for the stereo layer.
- **ORDER 573 and 574** for the three findings and the vk-views client, **ORDER 556** for the qdiscs fixture and its reader.
- **The packages (2026-11-16):** Qt Quick's own autotest `tst_qquickwindowstereo` (the edition's file in qtdeclarative) gains the framed row; the Graphics page's build and separate link check follow the routes of **ORDER 556 and 573**; Debian's **debhelper** (dh_prep, dh_strip's automatic debug packages) and **apt**, whose behaviour the packaging lessons describe; the **deb-multimedia** archive (Christian Marillat) in the link gate's list.
These projects do not endorse the edition.

## VLC Stereo says when a film has no sound, reads its own catalogues and survives a volume key on a silent film (ORDER 592, 2026-11-16)

VLC Stereo +stereo3d21 builds on other people's work, named from each project's own records:

- **Thomas Guillem's 30fbe5f3f6** ([VLC master](https://github.com/videolan/vlc/commit/30fbe5f3f6be7d0d066c861c6d051d8ccdef5048), "pipewire: initialize stream variable", 2025-07-15, Fixes VLC issue 29211): the one-line fix of the segmentation fault when the volume or the mute of the audio output is set before it starts. The PipeWire output itself is **Rémi Denis-Courmont's** module (Debian's vlc-plugin-pipewire), with Thomas Guillem's later work, "Copyright (C) 2024 VLC authors and VideoLAN".
- **VLC's input and Qt interface** ("VLC authors and VideoLAN"): the elementary streams' variables (`video-es`, `audio-es`), the subpicture channels (`vout_RegisterSubpictureChannel`, `vout_OSDText`) and the data directory lookup (`src/linux/dirs.c`, `src/modules/textdomain.c`) that the patches read and use.
- The sentence in nine languages was written for ORDER 579 and is the stereo layer's (see that entry); this order only carries it.

## KDE's virtual audio streams

The Sound page and volume widget build on [plasma-pa](https://invent.kde.org/plasma/plasma-pa) and [pulseaudio-qt](https://invent.kde.org/libraries/pulseaudio-qt).
Their own histories credit **Yoann Laissus** for the original virtual-stream classification and filtering, **Nicolas Fella** for the library's stream implementation, **Ismael Asensio** for the shared role filters, **Noah Davis** for the applet's stream models, **Arjen Hiemstra** and **Alexandre Pereira** for optional virtual-device visibility, and **Bharadwaj Raju** for the global configuration used by the page.
The edition's plasma-pa 4:6.7.4-1+stereo3d1+lc1 extends these existing controls to client-less loopbacks and filters, with optional visibility on the Sound page and volume widget, null-client handling and a repaired recording-device selector.
The +stereo3d2 successor, staged for review, adds explicit input monitoring and combined recording in the Sound page and KDED service.
Its device rows, stream selectors, plugin and widget menus also build on work by **Harald Sitter**, **David Rosca**, **Sefa Eyeoglu**, **David Redondo**, **Kai Uwe Broulik**, **ivan (@ratijas) tkachenko** and **Bharadwaj Raju**, named from plasma-pa's headers and history.

The x86-64-v3 packages reference (ORDER 108) builds on the APT team's architecture variants (apt 3.1.10 and later, table format and the amd64v3 row of test/integration/varianttable), Canonical's amd64v3 of Ubuntu 25.10, openSUSE's glibc-hwcaps pattern packages, CachyOS's cachyos-repo.sh and PikaOS's rebuilds of Debian sources at x86-64-v3, named from each project's own pages.

The processor-governance packages (ORDER 108) build on other people's work, named from each project's own records:

- **ananicy-cpp** (GPL-3.0-or-later per Arch Linux's package): Vladislav Nepogodin and the ananicy-cpp contributors (gitlab.com/ananicy-cpp/ananicy-cpp), the rewrite of Nefelim4ag's Ananicy; Antoine Viallon and Peter Jung (ptr1337) for Arch Linux's packaging whose build options the edition follows.
- **cachyos-ananicy-rules** (GPL-3.0, the repository's LICENSE): the CachyOS team and the contributors of github.com/CachyOS/ananicy-rules, among the most active lukaogadze, Aarrayy, ptr1337 (Peter Jung), NIICKTCHUNS, Senyov, revumber, hzmaya, NotMephisto, Dk000t, Insprill, Ave356 and SoongVilda (names as GitHub lists them); the package follows CachyOS's cachyos-ananicy-rules PKGBUILD (Peter Jung, Piotr Górski, Aarrayy).
- **scx-scheds** (GPL-2.0-only): the sched-ext project, github.com/sched-ext/scx, with Tejun Heo (who signed the release tag of 1.1.4), David Vernet, Andrea Righi (who signed that of 1.1.5), Changwoo Min, Jake Hillion, Ryan Newton and its contributors; **scx-tools** (scx_loader, GPL-2.0-only): Vladislav Nepogodin, Piotr Górski and the scx-loader contributors. The build follows the CachyOS packages of both (Peter Jung, Piotr Górski).
- **The first processor-level builds (ORDER 108, milestone 5)**: Mesa (mesa.freedesktop.org, the Mesa developers; Debian's packaging by the Debian X Strike Force, uploader Andreas Boll) built at x86-64-v3 from the edition's own source; the study's reconciled list of what CachyOS builds at v3 is read from the package listing of its `cachyos-v3`, `cachyos-core-v3` and `cachyos-extra-v3` repositories (mirror.cachyos.org, read 2026-11-17: Mesa, lib32-mesa, gamescope, glibc, gcc, llvm among the 272 of `cachyos-v3`) and PikaOS's `gfx-packages/mesa` repository (git.pika-os.com); DXVK (Philip Rebohle, github.com/doitsujin/dxvk; Debian packaging by Marc Dequenes, Duck), whose `src/util/util_bit.h` states that AVX-enabled builds are not supported, is therefore not built at v3.
- **Lights and peripherals by detection (ORDER 108, milestone 6)**: the device lists in `sparky-stereo-hardware` are read from each tool's own files, named in each list's first line: the OpenRGB project and its contributors (Adam Honse and the OpenRGB contributors; `60-openrgb.rules`, `SMBusAccess.md`), Solaar (Daniel Pavel and contributors), libratbag and Piper (Jonas Ådahl, Benjamin Tissoires, Red Hat, David Herrmann and contributors), liquidctl (Jonas Malaco and contributors), g810-led (MatMoul), OpenRazer (Terry Cain, Tim Theede, Gabriele Musco and contributors) and OpenLinkHub (its contributors, GPL-3.0, github.com/jurkovic-nikola/OpenLinkHub, `99-openlinkhub.rules` at commit 4b59c5a2), with the Debian maintainers of those packages; what the four distributions ship is read from Bazzite (Universal Blue; `build_files/bazzite/07-install-packages.sh`), CachyOS (the installer, live image and PKGBUILD repositories), Nobara (Nobara-Project/rpm-sources) and PikaOS (`device-packages` and its `cfhdb` hardware database), named in the skill.
- **OpenLinkHub (ORDER 108, milestone 7)**: the package `openlinkhub` is Nikola Jurkovic's OpenLinkHub 0.9.4 and its contributors (github.com/jurkovic-nikola/OpenLinkHub, GPL-3.0), built from the release tag's source with the program unchanged; the families `sparky-stereo-hardware` installs it for are told by its own device folders. Its vendored modules, from their own legal files: godbus/dbus (Georg Reinke, Google and the godbus authors, BSD-2-Clause), golang/freetype (the Freetype-Go authors, FreeType License or GPL 2 or later), sstallion/go-hid (Steven Stallion, BSD-2-Clause; it bundles the hidapi sources of Alan Ott, Signal 11 Software and the libusb/hidapi contributors) and golang.org/x/crypto, image, sys and text (The Go Authors, BSD-3-Clause with the patent grant). The vendored-Go route is the one of the edgetk package (ORDER 511, Pedro F. Albanese's program, lane edgetk-package-511); the Go toolchain is Debian's golang-go.
- **LACT and HeadsetControl (ORDER 108, milestone 10)**: the packages `lact` and `headsetcontrol` are LACT 0.10.1 (Ilya Zlobintsev and the LACT contributors, github.com/ilya-zlobintsev/LACT, MIT) and HeadsetControl 4.3.0 (Denis Arnst and the HeadsetControl contributors, github.com/Sapd/HeadsetControl, GPL-3.0; the CMake module Findhidapi.cmake by Ryan Pavlik, Iowa State University, Boost Software License), each built from its release tag with the program unchanged. LACT's 414 vendored crates are credited by licence in its copyright file from each crate's own Cargo.toml and legal files; amdgpu-sysfs (LGPL-3.0-or-later) is linked statically. The tools read for the table of the eleven: CoolerControl (coolercontrol on GitLab, GPL-3.0), asusctl (asus-linux, MPL-2.0), Polychromatic (GPL-3.0), RazerGenie (z3ntu, GPL-3.0), game-devices-udev (fabiscafe, MIT), goxlr-utility (the GoXLR-on-Linux team, MIT), rogauracore (wroberts, MIT) and xpad-noone (medusalix, GPL-2.0).
- **HeadsetControl inside KDE (ORDER 108, milestone 12; ORDER 696)**: the package `sparky-stereo-headset` drives HeadsetControl (Denis Arnst and the contributors, GPL-3.0) and is written for the edition; no code is copied. Read for what a front end for it shows and where it lives: HeadsetKontrol (TheBill2001, GPL-3.0, a Kirigami program), headset-plasmoid (gort818, GPL-3.0), plasmoid-headsetcontrol (lazy-stripes, MIT), HeadsetControl-GUI and the GNOME Shell extension for HeadsetControl (Chris Lauinger). Followed: Plasma's camera indicator (Fushan Wen, KDE) for an entry that is in the tray only while its device is in use, PowerDevil's peripheral battery level (the PowerDevil authors, KDE) for when to tell the person, and UPower (Bastien Nocera, Richard Hughes and the contributors, freedesktop.org) and plasma-workspace's battery model (KDE) read for where Plasma gets a battery.
- **The headset's battery in Plasma's list, and CoolerControl's notice (ORDER 108, milestone 14; ORDER 700)**: the route follows UPower's own way for a headset the kernel serves (Bastien Nocera's merge requests 182 and 190, 2023, `up-device-supply.c`; Richard Hughes, Kate Hsuan and the UPower contributors, freedesktop.org) and the workaround that UPower issue 353 describes for a headset republished through `/dev/uhid` (svesh87, 2026-08-10: the `SOUND_INITIALIZED` and `SOUND_FORM_FACTOR` properties on the device's input node); the kernel's `hid-input` battery code and `uhid` (the Linux HID subsystem, Jiri Kosina, Benjamin Tissoires, David Herrmann and the contributors), the drivers `hid-corsair-void`, `hid-steelseries-arctis` and `hid-logitech-hidpp` (their authors, named in the sources) that already list 34 of HeadsetControl's headsets; PowerDevil's peripheral notice and the Power & Battery applet (KDE); umockdev (Martin Pitt and the contributors) for the recorded devices. The notice of CoolerControl's own copy follows the hardware layer's notices for LACT and HeadsetControl, whose ten translations it adapts (the CoolerControl authors, Guy Boldon and Eren Simsek, are credited in milestone 13's entry).
- **CoolerControl (ORDER 108, milestone 13; ORDER 699)**: the packages `coolercontrold` and `coolercontrol` are CoolerControl 5.1.2 (Guy Boldon, Eren Simsek and the CoolerControl contributors, gitlab.com/coolercontrol/coolercontrol, GPL-3.0-or-later), built from the release tag's source; the program is changed in one place, the interface's build chain (one patch: Vite 7, `minify` and `cssMinify` set to esbuild). Built with: Vite and Rollup (Evan You and the Vite team; Lukas Taegert-Atkinson, Rich Harris and the Rollup contributors; Rollup's native part is built here from its Rust source), esbuild (Evan Wallace, packaged for Debian by its maintainers), the Rust crates of the daemon and of Rollup (listed with their licences in each package's copyright file), and the npm packages of the interface (listed likewise). Read and not carried: upstream's AI_POLICY.md, whose lines the milestone's report quotes.
- **CoreCtrl without a password, in the tray, one writer per setting (queue rows 168 and 601)**: the package `sparky-stereo-corectrl` ships the polkit rule of CoreCtrl's setup guide ("Don't ask for user password", gitlab.com/corectrl/corectrl wiki) for CoreCtrl by Juan Palacios and the CoreCtrl contributors (GPL-3.0-or-later), packaged in Debian by Alex Myczko and Matthias Geiger, whose README.Debian carries the same hint; it reads CoreCtrl's helper (`started`, and its process monitor's `appExec` and `appExit` signals), its saved profiles as its own session builds them, and its settings (`startOnSysTray`) to know what it holds. The power profile side is power-profiles-daemon (Bastien Nocera; the amd_pstate driver also by Prajna Sariputra; the amdgpu_dpm action by Advanced Micro Devices; freedesktop.org), whose `--block-driver` option and `SetActionEnabled` method it uses, and tuned (Jaroslav Škarvada, its maintainer, with Jan Včelák, Jan Kaluža, and Philip Knirsch and Thomas Woerner of the earlier tuned and ktune; Red Hat), whose runtime instances it uses. polkit (Red Hat, Inc. and the polkit contributors) decides the rule; LACT (Ilya Zlobintsev and the LACT contributors) is read for the cards it holds, and its start-up change of power-profiles-daemon's amdgpu_dpm action is told apart from the person's through the D-Bus specification's Monitoring interface (freedesktop.org). The writes on the bench were attributed with bpftrace (the bpftrace contributors) on the kernel's kernfs write path.
- **The lights by the clock (queue row 602)**: the Lights entry in Plasma's system tray (`sparky-stereo-lights`) is a client of OpenRGB's SDK, written for the edition from OpenRGB 1.0's own protocol document (`Documentation/OpenRGBSDK.md`) and serializer (`RGBController::GetDeviceDescriptionData`), by Adam Honse and the OpenRGB contributors; its lights off does what OpenRGB's own Lights Off does (`OpenRGBDialog::on_SetAllDevices`), its proofs use OpenRGB's debug devices (`Controllers/DebugController`), and its ten catalogues take the names of OpenRGB's tabs and buttons from the translators of OpenRGB's `qt/i18n` catalogues. Plasma's system tray and its applet metadata (`X-Plasma-NotificationArea`, the Hardware category; KDE's Plasma developers, develop.kde.org's widget documentation) carry it, after the edition's headset entry. Read for what each program offers a client: LACT's daemon API and upstream's recorded cards (Ilya Zlobintsev and the LACT contributors, `docs/API.md`, `tests/snapshots`), CoolerControl's window and daemon (Guy Boldon, Eren Simsek and the CoolerControl contributors), OpenLinkHub's web interface and its OpenRGB target server (Nikola Jurkovic and the contributors), CoreCtrl's tray and command line (Juan Palacios and the CoreCtrl contributors). Read and not used: OpenRGBPlasmaPlugin (TRusselo, GPL-2.0-or-later: OpenRGB's lights behind Plasma's keyboard backlight through `uleds`), CCQt Upon (Findowry, MIT: a CoolerControl plasmoid with an access token), Fan Hub (bobbycomet, on KDE's store), openrgb-layout-sync (Kinamitan), KdeWallpaperOpenRgb (coockieHunt), openrgb_nightmode_kde (joshuaboud) and openrgb-keyboard-triggers (arunk140).
- **The Cooling page in System Settings (queue row 790, continuation 3)**: `sparky-stereo-cooling` speaks the programming interface of CoolerControl 5.2.0's service (Guy Boldon, Eren Simsek and the CoolerControl contributors, gitlab.com/coolercontrol/coolercontrol, GPL-3.0-or-later) on a connection the service serves with its own HTTP stack, hyper and axum (the hyper and axum contributors of the tokio-rs projects, MIT; named in the service's copyright file by crate), through the polkit bus helper and the per-field levels built in the row's earlier steps; the page is a KCMUtils page with Kirigami's components (the KDE Frameworks developers, KCMUtils and Kirigami). Read for which routes a native client uses and not used: CCQt Upon (Findowry, MIT). The proof drives the page through stereo-proof-rig's page report and fake input client and runs on the hwmon recording the coolercontrol recipe carries.
- **The Graphics card entry, the lasting server switch and the lights at login (queue row 602, milestone 2)**: the Graphics card entry (`sparky-stereo-graphics-card`) is a client of LACT's daemon interface, the JSON requests on `/run/lactd.sock` that LACT 0.10.1 documents in `docs/API.md` (`list_devices`, `device_stats`, `list_profiles`, `set_profile`), written from that document and from the daemon's own request types, by Ilya Zlobintsev and the LACT contributors (MIT); its proofs run LACT's real daemon on upstream's recorded cards (`tests/snapshots/amd`, the RX 5500 XT and RX 6600 recordings, through the daemon's own `_LACT_DRM_SYSFS_PATH`), and it lists the profiles in the order LACT keeps them. The Lights entry's lights at login set OpenRGB's own profile setting ("Load Profile on Open", `ProfileManager.open_profile`) through OpenRGB 1.0's settings requests (`NET_PACKET_ID_SETTINGSMANAGER_GET_SETTINGS`, `_MODIFY_SETTINGS`, `_SAVE_SETTINGS`, `NetworkProtocol.h`) and read its change notices (`NET_PACKET_ID_RGBCONTROLLER_SIGNALUPDATE`), by Adam Honse and the OpenRGB contributors (GPL-2.0-or-later). The idle measurement traced plasmashell with strace (Paul Kranenburg, Branko Lankester, Ulrich Pegelow, Michael Elizabeth Chastain, Rick Sladkey, Wichert Akkerman, Dmitry V. Levin and the strace developers, LGPL-2.1-or-later) and read the kernel's per-thread context-switch counts (`/proc/PID/task/TID/status`, the Linux kernel's contributors). The Lights entry learns that OpenRGB ended through a pidfd (`pidfd_open(2)`, which becomes readable when its process ends), the kernel's PIDFD API, maintained by Christian Brauner (the kernel's MAINTAINERS) with the kernel's contributors (GPL-2.0). It tells OpenRGB's own "Start at Login" apart from an autostart entry the person made, from OpenRGB 1.0's own code (its `AutoStart` settings and `AutoStart/AutoStart-Linux.cpp`, which rewrites `OpenRGB.desktop` at every start), and names that setting and its "Custom Arguments" in the words of the translators of OpenRGB's `qt/i18n` catalogues, and System Settings and its Autostart page in the words of KDE's translation teams (`systemsettings` and `kcm_autostart`); it puts "off" back whatever colours OpenRGB shows because OpenRGB starts every device black (`RGBController::SetupColors`, by Adam Honse and the OpenRGB contributors, GPL-2.0-or-later). The Graphics card tooltip gives each card one line when there are several because Plasma's own tooltip shows eight lines of its text (`DefaultToolTip.qml` in libplasma, by Sebastian Kügler and the KDE contributors, LGPL-2.0-or-later).
- **The lights as a person sees them, and the entries with their programs (queue row 602, continuation 3)**: the Lights entry reads each device's modes whole and judges "on" by the active mode's colour mode, in OpenRGB 1.0's own words (`MODE_COLORS_NONE`, `_PER_LED`, `_MODE_SPECIFIC`, `_RANDOM`, `RGBController/RGBControllerInterface.h`), turns lights off as OpenRGB's own Lights Off does device by device (`OpenRGBDialog::on_LightsOff`, `OpenRGBDevicePage::SetCustomMode`, `RGBController::SetCustomMode`), sends a mode back as OpenRGB described it because OpenRGB applies a mode only when it matches its own (`RGBController::SetModeValuesFromMode`), and takes the names of the drivers' off modes from OpenRGB's drivers ("Off", "Turn Off" in the Cooler Master controllers, "Disabled" in the Valve Steam Machine controller, "Dark" in the Patriot Viper controller), all by Adam Honse and the OpenRGB contributors, the drivers' authors in each file's header (GPL-2.0-or-later); it reads OpenRGB's "Load Profile on Open" once and leaves it the person's, and knows that one profile load is announced more than once from `ProfileManager::SetActiveProfile` and `SignalProfileManagerUpdate`. The Lights and Graphics card entries arrive with their programs through a Recommends in the edition's own packaging of OpenRGB (Adam Honse and the OpenRGB contributors) and LACT (Ilya Zlobintsev and the LACT contributors, MIT), and that route rests on APT's handling of a Recommends new in an upgraded package (APT, by Jason Gunthorpe and the APT Development Team, as its copyright file records them). Read for the route: SparkyLinux's Upgrade tool (`sparky-aptus-upgrade`, by Paweł Pijanowski), which upgrades without Recommends.
- **The Power and Battery widget follows power-profiles-daemon when it restarts (queue row 994)**: three patches on PowerDevil (KDE): its power profile action (Kai Uwe Broulik and David Redondo, in the file's copyright lines) now follows the daemon's bus name, and its Power and Battery applet's profile control (Bohdan Onofriichuk, in the file's copyright line) keeps its signals; both build on the name watchers Jakob Petsovits and Méven Car added in 2024 (merge requests 428, 454 and 460, bug 492859, whose comment 15 by Jakob Petsovits already named a timing gap in that code). power-profiles-daemon (Bastien Nocera and David Redondo in the daemon's copyright records; Mario Limonciello's start after multi-user.target; Hugo Sales's open merge request 241 for a configuration file, read for a runtime way to drop a driver) is the daemon followed. QtDBus (The Qt Company and Intel Corporation, in qdbuspendingcall.cpp's copyright lines) is read for how a pending call's answer is delivered. The knob owner of `sparky-stereo-corectrl` 0.1.3 counts its restarts with systemd's job list (systemd contributors).
- **Defaults and values**: the services' default state and the sysctl, udev and tmpfiles values of sparky-stereo-kernel-settings are read from CachyOS-Settings (Peter Jung, Vladislav Nepogodin, Vasiliy Stelmachenok and contributors), CachyOS-PKGBUILDS, the CachyOS/linux kernel and Bazzite (Universal Blue and the Bazzite contributors), each file named in the package.

## HP printing and the virtual-machine Xorg drivers

HPLIP's copyright and source headers credit HP Development Company, Naga Samrat Chowdary Narla, Sarbeswar Meher, Sanjay Kumar, Amarnath Chitumalla and Goutam Kodu.
Its Debian copyright credits Didier Raboud, Julian Andres Klode, Till Kamppeter, Henrique de Moraes Holschuh and Torsten Landschoff; the 3.26.4 changelog also records Thorsten Alteholz's maintenance.
The security remediation discussed in the packaging reference is HP's 3.26.6 work, not the edition's discovery.

QXL's Debian copyright credits Red Hat, CodeWeavers, Andrew Eikum, Jeremy White, Keith Packard, Eric Anholt and Zack Rusin, and identifies Austin Appleby as MurmurHash3's author.
Frank Heckenbach supplied the Xspice option-default patch in Debian bug 1137518.
VMware's driver copyright credits VMware; its source history credits Thomas Hellstrom, Jakob Bornecrantz and Zack Rusin.
Timo Aaltonen's Debian changelog records the VMware packaging change, and Ian Forbes supplied the open upstream deprecation proposal.
These credits describe the inspected sources and proposed carried fixes; they do not assert that new edition packages have shipped.

The carried printing-metas source credits **Didier Raboud** in its copyright and changelog and the **Debian Printing Team** as maintainer.
The revived apt-xapian-index source credits **Enrico Zini**, **Matteo Zandi**, **Daniel Brumbaugh Keeney** and **Daniel Gröber** in its copyright; its changelog records **Ilu**, **Olly Betts** and **Alexandre Detiste** for reintroduction, Xapian compatibility and maintenance.
**Santiago Vila** supplied the test-discovery patch in Debian bug 1145121; **Daniel Campos Ramos** completed the checked fixture/assertion updates carried by the edition.

## Token software for ICP-Brasil tokens (row 498)

The Token software tab of Sparky CA installs each token's software from its maker on the person's word; nothing of theirs is copied into the edition.

| Who (from their own records) | What the work uses |
| --- | --- |
| Thales (Thales DIS CPL USA, Inc., as its licence names it) | SafeNet Authentication Client for Linux, its package, signature and licence |
| A.E.T. Europe B.V. (the package's maintainer) and Giesecke+Devrient Mobile Security, its Brazilian company's SafeSign page | SafeSign Identity Client (SafeSign IC Standard) for Linux |
| Dexon Tecnologias Digitais LTDA (the package's maintainer) | DXSafe Middleware and its published folder of every version |
| Watchdata Technologies Co., Ltd. (the package's maintainer) | WD Tokentool ICP for Linux |
| DigiCert and Sectigo | The public SafeNet Authentication Client downloads the edition's list points to |
| Serpro, Certisign (AC OAB), OAB-DF and Valid Certificadora | Their token driver pages, read as the sources of the list |
| Leonardo de Lima Oliveira | [signer4j](https://github.com/l3onardo-oliv3ira/signer4j) (MIT), whose token lookup in PJeOffice Pro was read to link the two |
| Diego Ribeiro | [OpenSC pull request #3764](https://github.com/OpenSC/OpenSC/pull/3764) and [starsign-driver](https://github.com/DiegoRibeirodeSouza/starsign-driver), a free driver for the G+D StarSign CUT S, examined as a path beside SafeSign |
| TRT10 | SHODO, the signer OAB-DF lists |

## PJeOffice integration research

[CNJ and the TRF3-coordinated PJeOffice team](https://pjeoffice.trf3.jus.br/pjeoffice-pro/docs/userguide.html) maintain the official signer examined for this integration.
This credit does not grant redistribution rights to the CNJ ZIP.
[Leonardo de Lima Oliveira](https://github.com/l3onardo-oliv3ira/signer4j/blob/main/LICENSE) authored signer4j and its MIT libraries; the [older signer4j-pje source](https://github.com/tomvieira/signer4j-pje/blob/main/LICENSE) carries his 2022 MIT copyright too.
That older source has not been established as the source of the current official binary.

The community projects read for the integration and credited by their own records are:

| Person or credited handle | Work and record |
| --- | --- |
| Leonardo Lucas de Castro Filho; Luka Kuuhaku as credited in the respective commit records | [LLawli/flatpak-adv-br](https://github.com/LLawli/flatpak-adv-br) and [LLawli/PjeOffice-flatpak](https://github.com/LLawli/PjeOffice-flatpak), browser and token integration and local Flatpak builds |
| Diego Ribeiro; project published under DiegoRibeirodeSouza | [StarSign OpenSC driver](https://github.com/DiegoRibeirodeSouza/starsign-driver), LGPL-2.1 driver and investigation |
| Pedro Henrique Quitete Barreto | [pje-office-debian](https://github.com/pedrohqb/pje-office-debian), CC0 installer script and desktop integration |
| psygreg | [pje-installer](https://github.com/psygreg/pje-installer), official-source download installer |
| JMGK | [PJELINUX](https://github.com/jmgk77/PJELINUX), Linux installer |
| Renato Ramalho | [pjeoffice-pro](https://github.com/BassHero/pjeoffice-pro), Ubuntu installation script |
| Hudson Albuquerque | [Instalador-safesing-pjeoffice-pro](https://github.com/hudsonalbuquerque97-sys/Instalador-safesing-pjeoffice-pro), signer and middleware installation |
| Matheus Munhoz | [pje_headless](https://github.com/MrSchrodingers/pje_headless), separate authentication implementation |
| Andre Cardoso | [omarchy-pjeoffice](https://github.com/andrecards/omarchy-pjeoffice), installation and desktop integration |
| geyslan and pedrohqb | [AUR pje-office](https://aur.archlinux.org/packages/pje-office), package maintainers named by AUR |
| Marcelo de Campos | [pjecnj/PJeOffice](https://github.com/pjecnj/PJeOffice), the older project's 2019 commit record |

The OpenSC Project, pcsc-lite and SoftHSM contributors supply the software-token test tools and interfaces, as credited in the certificate-manager section above.
These credits record research and test dependencies; they do not claim the community packages or driver have shipped in the edition.

The bounded virtualsmartcard test fixture builds on Frank Morgner and Dominik Oepen, named in the VirtualSmartcard.py copyright header.

**The system's PKCS#11 library, chosen from the hardware (row 498).**
- **pkcs11-proxy**, by Stefan Walter (the GNOME Keyring RPC code it is stripped from), NORDUnet A/S (the TLS-PSK transport) and SUNET with its contributors (Leif Johansson's repository), as its Debian copyright file names them; Debian's package by **Thorsten Alteholz**, whose answer on Debian #1152864 set the edition's course (the default is the administrator's to adapt, never a hard dependency on SoftHSM).
- **The OpenSC Project**, for the card drivers whose answer-to-reset tables (IDPrime, CardOS, ePass2003, OpenPGP, PIV and the others) decide which tokens the free library serves.
- **Ludovic Rousseau**, for pcsc-lite, the CCID driver (its list of supported readers by USB id) and pcsc-tools' smartcard_list.txt, from which the token table takes its answers to reset and the Brazilian issuers named there.
- **p11-kit (p11-glue)**, for the module registry the choice reaches; **SoftHSM (OpenDNSSEC)**, the software token used where it is installed.
- **Serpro**, whose page of drivers for the tokens it uses most in ICP-Brasil names the tokens and the Linux middleware of their makers; **ITI**, for its list of homologated cryptographic modules; the makers named in the table for their facts (Thales/SafeNet, Giesecke+Devrient and A.E.T. Europe, Watchdata, Dexon, Feitian, Yubico, CardContact).
- **vsmartcard** (Frank Morgner and Dominik Oepen) for the virtual reader the proof plugs cards into, **umockdev** (Martin Pitt and the contributors) for the USB id without a device, and **KDE's KCMUtils and Kirigami** for the Tokens and Smart Cards page.
The FFmpeg developers supply the signed 5.1.10 source used for the private JavaFX ABI-59 media fixture; its inspected LICENSE.md records LGPL-2.1-or-later for this configuration.

### PJeOffice Pro on the edition (ORDER 18, milestone 2)

The installer (`sparky-pjeoffice`) fetches CNJ's own ZIP on the person's machine and ships nothing of CNJ's: **CNJ and the TRF3-coordinated PJeOffice team** made the program, **Leonardo de Lima Oliveira** its signing libraries (MIT).
The program's bundled Java is **Azul Zulu 8** (Azul Systems; OpenJDK, GPL-2.0 with the Classpath exception); the installer's certificate merge runs in its Nashorn script engine (`jjs`) through the standard `java.security.KeyStore` API, and `keytool` of the same JRE reads the result in the tests.
`sparky-pjeoffice-codec` is **FFmpeg 5.1.10**, unmodified, from the project's signed release (the FFmpeg developers; Fabrice Bellard, Michael Niedermayer and contributors; LGPL-2.1-or-later with no `--enable-gpl`); the build checks the release key `FCF986EA15E6E293A5644F10B4322F04D67658D8`.
The tray is a KStatusNotifierItem and the settings page a KCMUtils module, from **KDE Frameworks** (the contributors named in their sources).
The `Sparky-Install-Download-Size` declaration and its reader are the edition's own (sparky-stereo-apt); the app center's entry mechanism is **Paweł "pavroo" Pijanowski's** APTus.
OpenSC, pcsc-lite, SoftHSM, OpenSSL and the X11 test tools (Xvfb, xdotool, ImageMagick) are the test dependencies, credited above and in their own records.

### The store-link entry kind (ORDER 10)

**CODESYS GmbH** makes CODESYS 4 and runs the CODESYS Store, and its team agreed in October 2026 that the edition lists CODESYS 4 in its app center as a link to that store, where people register and download under CODESYS's own licence agreement; the facts about the program come from the pages of the store itself.
The app center's entry mechanism is **Paweł "pavroo" Pijanowski's** APTus.

### A phone as the computer's camera (ORDER 25)

**Dev47Apps** makes DroidCam; its Linux client (GPL-2.0) is written by aramg with Keno Hassler, Ritsj, Mateusz Gozdek, ilya guterman and others, as the repository's own record shows, and the phone app is Dev47Apps' own, installed from the phone's store.
**The v4l2loopback authors**, IOhannes m zmölnig first among them with Vasily Levin, Gorinich Zmey, Scott Maines, Stefan Diewald and the other holders in the project's copyright file, wrote the virtual camera both programs write to.
**Genymobile and Romain Vimont** make scrcpy (Apache-2.0), whose camera mode and V4L2 sink are the fully open way.
The app center's entry mechanism is **Paweł "pavroo" Pijanowski's** APTus.
**The KDE Connect authors**, among them Aleix Pol i Gonzalez who wrote its virtual monitor plugin, made what the plan for "Use as webcam" builds on.
The DroidCam OBS plugin is **Dev47Apps'** (the repository's own record lists the same authors as the client); OBS Studio is made by the **OBS Project** and its contributors (the plugin is built against libobs).
The first run with a real phone (ORDER 731) read how the app is spoken to from both open clients: the Linux client by **aramg** (Dev47Apps) with the authors above, and the OBS plugin's request and frame header (its source, tag 2.5.1); the maintainer's own words on issue #241 of the client's tracker, that the camera starting is the app's side, were read there. The first-frame wait in droidcam 2.1.7-2 is ours. The interrupted receive (a stop and continue) and the whole-or-failed receive of droidcam 2.1.7-2 are written from the Linux man-pages project's recv(2) and signal(7) (Michael Kerrisk, maintainer, and the page authors); no upstream commit or sibling client has the technique, the OBS plugin's receive being a plain `recv` with `MSG_WAITALL`.

### A theme choice that is stored or refused (ORDER 718)

**n3rdopolis** wrote Plymouth's merge request !488 (commit 3ada7716), which the edition's Plymouth carries as `stereo3d-0005`, and the bash ini parser of `plymouth-set-default-theme` before it (!300); **antohami** reported the failure it fixes (issue #348).
**Ray Strode** and **Plymouth's contributors** wrote the script and its test (!441), whose TAP form the edition's test follows.
**Harald Sitter**, **Marco Martin** and **Luca Montecchiani** are the holders named in the file header of the Boot Splash page's helper (plymouth-kcm), read to learn that it writes the file itself.

### Logitech hardware and signed vendor entries (ORDER 27)

**AprilNEA and the OpenLogi contributors** make [OpenLogi](https://github.com/AprilNEA/OpenLogi/tree/a5b507ec8802e0ecb7ef3de61ce7868609c9b533), under MIT OR Apache-2.0; its own licence and git records name AprilNEA. Its release fixtures supplied the external HID++ test exchanges.
**Daniel Pavel, Peter F. Patel-Schneider and the Solaar contributors** make [Solaar](https://github.com/pwr-Solaar/Solaar); **Stephen Kitt** maintains its Debian packaging, as the package's copyright record states.
**Frank Denis, Corey Edwards and Maciej Soltysiak** wrote [minisign](https://github.com/jedisct1/minisign); **Hans-Christoph Steiner and Josenilson Ferreira da Silva** are named in its Debian packaging copyright record.
**The Linux HID contributors** supply the Logitech IDs and HID++ report descriptor, and **Martin Pitt and the umockdev contributors** supply the private device testbed. The app center is **Paweł "pavroo" Pijanowski's** APTus.
These credits record the studied software and test dependencies; the edition's entry downloads the vendor's own signed release rather than repackaging it.
Row 793 (2026-12-17) carries lane 27's entry onto the current app center without a version pin; the key, the release channel and the order of the checks are read from OpenLogi's own `packaging/linux/install.sh` (AprilNEA and the OpenLogi contributors); lane 27's staged verifier and apt-lock fix are carried as written.

## The Sound page's format and rate controls (ORDER 20)

- **plasma-pa** (KDE, GPL-2.0-only or GPL-3.0-only): Harald Sitter, David Rosca, Nicolas Fella, Ismael Asensio, Sefa Eyeoglu and the other authors of the Sound page; the device rename page (Harald Sitter, 2024) is the pattern for writing a person's WirePlumber drop-in in their own folder and restarting the audio services, which the Sound Quality page follows.
- **PipeWire and WirePlumber** (MIT): Wim Taymans, George Kiagiadakis and their contributors wrote `pw-dump`, `pw-metadata`, `pw-cat`, `spa-json-dump`, the node properties `audio.rate`, `audio.format`, `audio.allowed-rates`, `dither.method` and `resample.quality`, and the monitor rules the page writes.
- **KAuth and Polkit** (KDE Frameworks, LGPL-2.1-or-later; polkit, LGPL-2.0-or-later): the authors of KAuth and of polkit, whose action policy carries the every-account change.
- **AES5-2018 (r2023)**: the Audio Engineering Society; its published abstract is quoted on the page's line about sampling frequencies.
- **The Linux kernel's HDA and DRM code** (GPL-2.0): the authors of the ELD files in `/proc/asound` and of `drm_edid_to_sad()` and `include/linux/hdmi.h`, which carry a display's CTA-861 audio data blocks to the page.

## The system test lab (ORDER 22)

The lab joins rigs that other work made and credits their authors, from the entries above.

- **VKMS and its configfs series** (Linux, GPL-2.0): Rodrigo Siqueira and Haneen Mohammed created VKMS; Louis Chauvet and José Expósito wrote the configfs work whose EDID attribute the screens rows use. The edition's [vkms-stereo-bench](tools/vkms-stereo-bench/README.md) scripts and its kwin phase carry the screens rows; Adam Jackson and Hans Verkuil wrote edid-decode, which computes their expectations.
- **QEMU** (GPL-2.0): Fabrice Bellard and the QEMU developers, whose virtual machine runs every guest of the lab, KVM included.
- **PipeWire and WirePlumber** (MIT): Wim Taymans, George Kiagiadakis and their contributors wrote the sound graph, `pw-dump` and `pw-metadata`, and the monitor rules the audio rows read; the audio rig's fake sound devices are those of ORDER 631's bench.
- **SDL** (zlib): Sam Lantinga and the SDL contributors; Tomasz Pakuła wrote the EV_BTN kernel series and the SDL pull request that the input row exercises.
- **BusyBox** (GPL-2.0): Erik Andersen, Denys Vlasenko and the BusyBox developers, whose static build is the guests' userland.
- **KWin and libkscreen** (GPL-2.0-or-later; LGPL-2.1-or-later): the next rows (deep colour, the plain monitor by its own EDID, the eye order matrix, the anaglyph output) read what Stereo KWin and its `kscreen-doctor` do with the output; they stand on the work of KWin's authors as KWin names them: Matthias Ettrich, Cristian Tibirna, Daniel M. Duley, Luboš Luňák, Martin Flöser (formerly Martin Gräßlin), David Edmundson, Roman Gilg, Vlad Zahorodnii and Xaver Hugl, and of the libkscreen and KScreen authors. The eye order matrix and its analysis are the edition's bench of ORDER 116 (the models of every packing are the mesa-stereo lane's before it).
- **Eric Dubois** (the least-squares red/cyan anaglyph matrices, 2001) whose sets the anaglyph and eye order rows compute their expectation from, and **Mesa** (MIT) whose Wayland platform offers the 16 bit EGL configurations and `EGL_EXT_multiview_window` the deep ramp client uses.
- **plasma-pa** (KDE) and its Sound Quality page: Harald Sitter, David Rosca, Nicolas Fella, Ismael Asensio, Sefa Eyeoglu and the other authors of the Sound page, credited above; the page rig is ORDER 20's.
- **Python, Pillow and NumPy** (PSF, HPND, BSD-3-Clause): the contributors of each, whose libraries read the frames and count the levels.
- **Debian** (the stock side of every row): the Debian kernel, KWin, Mesa, PipeWire and SDL maintainers; the CTA-861 audio data blocks the HDMI audio row builds its fixture from are the Consumer Technology Association's.

## Audio suite, ORDER 21

PipeWire and WirePlumber remain the audio engine and policy, by **Wim Taymans**, **George Kiagiadakis** and their contributors. **Dmitry Sharshakov** contributed PipeWire's SOFA spatializer ([merged change](https://gitlab.freedesktop.org/pipewire/pipewire/-/merge_requests/1497)). PipeWire's authors supply the filter-chain nodes, PSD upmix and HeSuVi channel mapping. **Steve Davies** wrote the passive MPlayer matrix-surround decoder whose coefficients and delay inform this optional graph ([source notice](https://github.com/pigoz/mplayer-svn/blob/master/libaf/af_surround.c)).

**Bill Gardner** and **Keith Martin**, MIT Media Laboratory, made the 1994 [KEMAR measurements](https://sound.media.mit.edu/resources/KEMAR.html). **Christian Hoene** and the [libmysofa contributors](https://github.com/hoene/libmysofa) provide the SOFA reader; its resampling credits include **Jean-Marc Valin** and **Thorvald Natvig**. The package uses Debian's supplied response rather than claiming those measurements as its own.

The alternative sets audited, not supplied here, are SADIE II by **Cal Armstrong**, **Lewis Thresh** and **Gavin Kearney**, with **Damian Murphy** on its database publication ([University of York](https://www.york.ac.uk/sadie-project/database.html)); ARI by the Acoustics Research Institute, Austrian Academy of Sciences, including **Piotr Majdak**, **Michael J. Goupell** and **Bernhard Laback** ([database](https://www.oeaw.ac.at/en/ari/outreach/software/hrtf-database)); and IRCAM LISTEN, the IRCAM and AKG measurement teams, including **Olivier Warusfel** ([project](http://recherche.ircam.fr/equipes/salles/listen/)).

The **Consumer Technology Association**, **International Electrotechnical Commission**, **Audio Engineering Society** and **International Telecommunication Union** maintain CTA-861, IEC 60958/61937, AES69 and ITU-R BS.775. Naming a standard here credits its authors; it does not assert conformance to an unread normative text.
## The Sound page's Speaker Setup (ORDER 23)

- **plasma-pa** (KDE, GPL-2.0-only or GPL-3.0-only): Harald Sitter, David Rosca, Nicolas Fella, Ismael Asensio, Sefa Eyeoglu and the other authors of the Sound page; its speaker test (the sound-theme sample on one channel and the layout that draws the speakers, with the fixes for the subwoofer and the Pro Audio layout) is the pattern the new page's test buttons and room follow, and the search of its merge requests and bug reports found no speaker page, delay or bass management to carry.
- **PipeWire** (MIT): Wim Taymans and the PipeWire contributors wrote the filter chain and the builtin `copy`, `delay`, `mixer`, `bq_lowpass` and `bq_highpass` the setup is made of, and `pw-cat`, `pw-dump` and `pw-metadata`. **WirePlumber** (MIT): George Kiagiadakis and the WirePlumber contributors, whose policy (`find-defined-target`) links the setup's output to the device and whose handling of `node.dont-fallback` and `node.linger` the setup depends on. **PulseAudio** (LGPL-2.1-or-later) and **pulseaudio-qt** (KDE): the volume scale (`pa_sw_volume_to_dB`) and the channel volumes the page sets.
- **KAuth and Polkit** (KDE Frameworks, LGPL-2.1-or-later; polkit, LGPL-2.0-or-later): the authors of KAuth and of polkit, whose action policy carries the every-account change.
- **Recommendation ITU-R BS.775-4** (International Telecommunication Union, Radiocommunication Sector, 2022): the reference loudspeaker arrangement (left and right at 30 degrees, the surrounds between 100 and 120 degrees, more than two rear or side loudspeakers at equal intervals on the arc from 60 to 150 degrees), the band of the LFE channel (20 to 120 Hz), the +10 dB reproduction offset of the film LFE channel and the description of bass management, read in full from the ITU's own PDF.
- **Paul Kellet** wrote the "economy" pink noise filter (musicdsp.org archive) the test signal uses (the coefficients as the musicdsp.org archive gives them; the page was not retrieved here, and the test measures the slope); **Stanley P. Lipshitz, Robert A. Wannamaker and John Vanderkooy** are credited by the audio page for the dither the page leaves to the engine.
- **The Linkwitz-Riley crossover** (Siegfried Linkwitz and Russ Riley, "Active Crossover Networks for Noncoincident Drivers", JAES 24(1), 1976): the fourth order low and high pass pair (two Butterworth sections in series, Q 0.7071) that the bass management uses; the paper itself was not retrieved here.

## HandBrake's stereo marks (ORDER 36)

- **HandBrake** (GPL-2.0): its authors as its AUTHORS file names them: Eric Petit, Laurent Aimar, Damiano Galassi, John Stebbins, Bradley Sepos and the other contributors; the stereo 3D metadata read path (1d2087644) and the x264 frame packing signalling (b0145ad9f, pull request 8100) are the work whose reach the lane measured.
- **x264** (GPL-2.0-or-later): Loren Merritt, Fiona Glaser and the x264 contributors, whose `frame-packing` option wrote the H.264 marks the samples carry.
- **x265** (GPL-2.0-or-later): the MulticoreWare x265 contributors, whose `--frame-packing` addition (1cf669d, closing issue 970 via pull request 986) is the writer the HEVC side now has.
- **FFmpeg** (LGPL-2.1-or-later / GPL-2.0-or-later): Fabrice Bellard, Michael Niedermayer and the FFmpeg contributors, whose decoders, `stereo3d` filter and Matroska and MP4 muxers made and read the container marks, and whose frame side data the read-back used.
- **MKVToolNix** (GPL-2.0): Moritz Bunkus, whose mkvmerge and mkvinfo wrote and read the StereoMode marks (including the 103.0 auto-derivation from the SEI of !6311 and !6312).
## Fraqtive's 3D view (ORDER 28)

- **[Fraqtive](https://fraqtive.mimec.org/)** (GPL-3.0-or-later): written by **Michał Męciński** (copyright 2004 to 2015, repository github.com/mimecorg/fraqtive; its icons are based on the KDE Crystal theme by the KDE Artists). **AxeMax** sent the build patches that its master took in 2023 (pull request 6, issue 5). **Chris Tall** published an unmerged Qt 6 port of the program on 2026-06-10 in a fork (commit 55765bc4d0, `QOpenGLWidget` for the 3D view, written for macOS headers), which the search for an existing port found; its way of drawing the view was read, not carried.
- **Debian's Fraqtive package** is maintained by **Patrick Matthäi** (Debian), whose packaging the candidate builds on; ORDER 743 rebuilds it as the edition package `0.4.8.1-1+stereo3d1+lc1` from Debian's own source, unchanged but for the two patches, and ports the program to Qt 6 in a probe only (Chris Tall's unmerged port was not read for it; the port was written from Qt 6's own documentation and compiler errors). The Qt 6 port and the stereo view of milestone 2 are written on **Michał Męciński's** program, from Qt 6's documentation and compiler errors (no code of Chris Tall's fork was carried); the probes build on **Michał Męciński's** program, on the Qt Project's `QOpenGLWidget` stereo target buffers (Qt 6.5) and on Wayland's `wp_viewporter` and `wl_subsurface` as the protocols specify them.

## Spirula Studio and its processing profiles

Harry Chen and the Spirula Studio contributors.
Daniel Campos Ramos created the generated toy duck study with OpenAI Codex assistance (ORDER 501, reused in the ORDER 750c tests).
The sixteen source pictures, camera poses, seed geometry and the newly trained example are dedicated under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
[La Sarraz by mini99](https://huggingface.co/datasets/mini99/Gaussian-Splat/blob/3421ab991d9635a6e0003a52c3cfebdc070ee2ef/README.md) is an optional unmodified download under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Omar Cornut, Marcus Geelnard, Camilla Löwy, Duane Merrill, NVIDIA, Rich Geldreich, RAD Game Tools, Valve Software, Tenacious Software, Sean Barrett, Leon Merten Lohse, The Regents of the University of Michigan, Adobe and Google.
Meta, IDEA Research, ZhengPeng, Zhao Xiaoming, Johan Edstedt, Computer Vision and Geometry Lab, Wei Yin, Mu Hu, Microsoft, HUAWEI Bayer Lab, Qwen, Richard Zhang, Phillip Isola, Alexei A. Efros, Eli Shechtman, Oliver Wang and Soumith Chintala.

The scanning guide the package carries: the method is **Andrey Lebrov**'s, adapted in our own words, his video linked in every page's Credits; the program's own steps were checked against the three-part Spirula Studio tutorial by **Olli Huttunen**, also linked there (names read from the videos' own pages).
The Markdown is turned into pages at build time with **markdown-it-py** (MIT) by **Chris Sewell** and the ExecutableBookProject, a port of **markdown-it** by **Vitaly Puzrin** and **Alex Kocharin**, packaged for Debian by **Emmanuel Arias**; its `_punycode.py` is by **Mathias Bynens** (2014) and **Taneli Hukkinen** (2021) (names from Debian's copyright file of python3-markdown-it 4.2.0-4).
The guide's ten drawings, their captions and alternative texts in ten languages, the captions of its captured screens and ten clarity changes of its wording are by **Gemini** (gemini-4-neon-xhigh, through Antigravity); the pages, their check and the program's entry were built by **Claude** (claude-sonnet-5-5, then claude-opus-5-6).

## Console emulators and their stereo modes (ORDER 39)

| Project | Licence | What we used | Authors and maintainers |
|---|---|---|---|
| [Dolphin](https://dolphin-emu.org/) (GameCube and Wii emulator) | GPL-2.0-or-later | Its stereo modes and presenter read for the declared pair; Debian's package of it | The Dolphin Emulator Project and its contributors; stereo work by stenzek (quad buffer), BryanJacobs (side by side aspect), AndrewGDX (float depth and convergence), jasonphillips (Vulkan stereo without geometry shaders, open); Debian Games Team packaging |
| [Azahar](https://azahar-emu.org/) (Nintendo 3DS emulator, continuing Citra) | GPL-2.0 | Its stereo modes, layout and renderers read for the declared pair | The Azahar contributors and the Citra team before them; side by side full by OpenSauce04 and DavidRGriswold |

The GX test scene of the Dolphin proof is our own program built with libogc (zlib licence), by Michael Wiedenbauer (shagkur) and Dave Murphy (WinterMute), with devkitPro's devkitPPC, from the image published by devkitPro.

## The KDE stacked-board study, ORDER 444

- [KMahjongg](https://invent.kde.org/games/kmahjongg/-/blob/v26.08.3/src/main.cpp): Mathias Mueller, Christian Krippendorf, Albert Astals Cid, David Black and Michael Haertjens, with artwork and tile-set credits to Raquel Ravanini, Richard Lohman and Osvaldo Stark, and code cleanup by Benjamin Meyer.
  The game credits Michael Meeks for the GNOME Mahjongg algorithm its solvable game generation follows.
- [Libkmahjongg](https://invent.kde.org/games/libkmahjongg/-/tree/v26.04.0/src): Mathias Mueller and Mauricio Piacentini, credited in the tile and background source.
- [Libkdegames](https://invent.kde.org/games/libkdegames/-/tree/v26.08.3/src): Mauricio Piacentini and Nicolas Hadacek for the game clock source, and Stefan Majewsky for the game renderer and rendered-item source.

## MIDI and old games, ORDER 735

**Peter Hanappe** and the **FluidSynth contributors** provide FluidSynth.
**Wim Taymans** supplies PipeWire and its MIT audio-stream example; **George Kiagiadakis** and **Julian Bouzas**, with the **PipeWire**, **WirePlumber** and **Collabora** contributors, provide the graph, policy and ALSA sequencer bridge.
**Nedko Arnaudov**, **Jaco Kroon** and **Eric Hedekar** are credited in a2jmidid's own copyright records.

**Tim Brechbill** and **David Bolton** made TimGM6mb.
**Frank Wen** and **Toby Smithe** supply FluidR3 and its Debian integration.
The MuseScore General records credit **S. Christian Collins**, **Amir Oosman**, **Sam Gossner**, **Simon Dalzell**, **Elan Hickler**, **Michael Cowgill**, **Ethan Winer**, **Michael Schorsch** and **Thorsten Glaser**, with the **MuseScore**, **Versilian Community Sample Library** and **Versilian Studios Chamber Orchestra** contributors.
**Zandro Reveille** made the OPL3 SoundFont; **Bret Curtis** packaged it for Debian.
The Debian font packages retain each sample set's full notices; the edition does not claim those recordings as its own.

Munt's records credit **Dean Beeler**, **Jerome Fisher**, **Sergey V. Mikayev**, **Mok**, **Tristan**, **Jonathan Gevaryahu**, **The Guru**, **Laust Brock-Nannestad**, **balrog**, **Sarayan**, **IssaUt**, **Cloudschatze**, **Martin Lukasek**, **sdhizumi**, **Steven W. Dalton** and **Micael Hildenborg**.
The emulation code is used without distributing or acquiring anyone's MT-32 ROMs.

libADLMIDI and libOPNMIDI credit **Joel Yliluoma**, **Vitaly Novichkov** and **Jean Pierre Cimalando**.
Their retained emulation-core notices credit their original authors, including **Alexey Khokholov**, **Stéphane Dallongeville**, **Stéphane Akhoun** and **David Korth** for the selected OPN2 code.
Their bank-free edition sources preserve the full component notices.

The DOSBox Staging records credit **Patryk Obara**, **kcgen** and **nemo93**, following DOSBox authors **Sjoerd v.d. Berg**, **Peter Veenstra**, **Ulf Wohlers**, **Tommy Frössman**, **Dean Beeler**, **Sebastian Strohhäcker** and **Ralf Grillenberger**.
**John Novak** authored the upstream system-zlib detection fix carried in the edition recipe.
The **FreeDOS** and **DOSBox Staging** contributors provide the licensed guest utilities, keyboard layouts and screen fonts with their source records.
**Cristi Mitrana**, **Fabian Greffrath**, **Stephen Kitt**, **David Heidelberg** and the **Debian Games** and **Debian Multimedia** contributors provide the packaging and audit records that informed these decisions.

## SenseGlove: SenseCom and the C++ API (ORDER 40, 2026-11-19)

Names come from each repository's own contributor records (github.com/Adjuvo/SenseCom and github.com/Adjuvo/SenseGlove-API, read on 2026-11-19).
**SenseGlove B.V.** (the repositories live under the organisation Adjuvo) makes the SenseGlove haptic gloves, **SenseCom** (the program that finds and connects them) and the **SenseGlove C++ API** (SGCore and SGConnect), all under the MIT licence.
**Max Lammers** is the principal author of both repositories (45 commits on SenseCom and 44 on the API when read), and **Mamadou Babaei** is named as an author in the API's headers and made commits to SenseCom.
The edition fetches SenseCom 1.9.2 and the API's v22 x86-64 release libraries from SenseGlove's own repositories on the person's machine, unchanged, checked against a pinned SHA-256, and packages the API's headers and example (checked against a pinned SHA-256) as `senseglove-api-dev`; nothing of theirs is rebuilt, modified or mirrored.
SenseGlove does not endorse the edition.

## Three faults of the A10's uplift: the Game Mode applet, Debian's tasks, the live-only autostart (ORDER 755, 2026-11-19)

Names come from each project's own records (read on 2026-11-19).
The **plasma-gamemode** applet is **Harald Sitter**'s (invent.kde.org/sitter/plasma-gamemode); **Stefan Dimitrijevic** made its Plasma 6 update (a185dcfb).
Debian packages it as the **Debian KDE Extras Team**, with **Aurélien Couderc** as uploader.
The edition's patch is a small change to one function of their code, found with their source and their packaging, and is not offered to KDE for now.
**tasksel** is Debian's: its copyright file names, among many, **Joey Hess**, **Christian Perrier**, **Otavio Salvador**, **Frans Pop**, **Randolph Chung** and **Holger Wansing** (current changelog), maintained by the **Debian Install System Team**.
The edition reads its 3.91 and 3.92 packages and does not change them.
**sparky-backup-core** and its autostart entry **Sparky SetXKB** are **Paweł "pavroo" Pijanowski**'s (SparkyLinux); the installer module that removes the live tools (`sparky-backup-*`, `live-*`, `calamares`) is SparkyLinux's calamares-sparky.

## An HDMI sound device that "could not be read" (ORDER 757, 2026-11-19)

Names come from the headers of the kernel source files read (sound/hda/common/proc.c and sound/hda/codecs/hdmi/hdmi.c and eld.c at v7.3, 2026-11-19).
**Takashi Iwai** wrote the HDA codec proc interface whose `Device:` line the reader relied on (copyright 2004).
The HDMI codec driver and the ELD code list **Wu Fengguang** (Intel) and **Anssi Hannula** (2013), with copyright lines of Intel, ATI and NVIDIA and **Wei Ni** (NVIDIA, 2008).
PipeWire and WirePlumber remain the engine the drop-ins configure, by **Wim Taymans**, **George Kiagiadakis** and their contributors.
The idea of keeping a display's values for that display, as the desktop keeps a screen's settings, is Daniel's.

## A location service that never takes its name (ORDER 768, 2026-11-19)

Names come from each project's own records (commits, merge requests, issues and file headers, read on 2026-11-19).
**Thomas Hebb** found and fixed the deadlock: GLib issue 4078, geoclue issue 226, and the commit the edition's test build carries, "gnetworkmonitornetlink: Avoid deadlock by creating enumerator directly in can_reach_async()" (main afa628df, glib-2-90 4301b496).
**Philip Withnall** merged it on main and prepared the backport to the 2.90 branch, which **Emmanuele Bassi** merged.
**Sorah Fukumori** wrote the route-lookup change of GNetworkMonitorNetlink (GLib merge request 5222) whose background check the fix adjusts.
**Julian Grinblat** reported the same hang first (GLib issue 4047, geoclue issue 225), with the GLib versions that do and do not show it.
GLib's module loading and default VFS are **Alexander Larsson**'s (gio/giomodule.c and gio/gvfs.c, Red Hat); GProxyResolver and glib-networking's libproxy resolver are **Nicolas Dufresne**'s (Collabora).
geoclue's main program and web source are **Zeeshan Ali (Khattak)**'s (Red Hat); its static source carries Oracle's copyright.
libproxy 0.5's config-sysconfig plugin, on the path of the deadlock, is **The Libproxy Team**'s.
Debian packages GLib as the Debian GNOME Maintainers (uploaders **Jeremy Bícha**, **Marco Trevisan (Treviño)** and **Simon McVittie**) and geoclue as **Laurent Bigonville**.

## A 2D source copied onto a 3D target

Names checked in the projects' packaged sources for the ORDER 763 baseline, 2026-11-19.
KWin's compositor and workspace scene credit **Lubos Lunak**; its output abstraction and virtual output credit **Roman Gilg**, with **Xaver Hugl** also credited on the DRM virtual output and EGL layer.
The output screencast source credits **Vlad Zahorodnii**.
KScreen's output model and output panel credit **Roman Gilg**; the main page also credits **Oliver Beard**.
The libkscreen configuration operations used by the isolated controller credit **Daniel Vratil** and **Sebastian Kügler**.
KRdp's screencasting client and Plasma screencast session credit **Aleix Pol Gonzalez**, also credited on the screencast protocol.
The edition's replica copy, native panel integration and declaration teardown fix are **Daniel Campos Ramos**'s work.
The PipeWire stream API used by the isolated receiving fixture credits **Wim Taymans**.

## Surface depth limits across outputs (ORDER 750e, reconcile)

## Surface depth limits across outputs (ORDER 750e)

The names below come from the published KWin +stereo3d59 source's SPDX notices, the stereo protocol's own copyright and libkscreen's source notices, read on 2026-11-19.
**Daniel Campos Ramos** wrote the stereo content protocol, the declaration library and the compositor's surface-depth exchange.
The KWin surfaces, window geometry, workspace selection and output types credit **Martin Gräßlin**, **Martin Flöser**, **Vlad Zahorodnii**, **David Edmundson**, **Matthias Ettrich**, **Lubos Lunak**, **Natalie Clarius** and **Roman Gilg**.
The libkscreen backend and its selection machinery credit **Alejandro Fiestas Olivares**, **Daniel Vrátil**, **Sebastian Kügler** and **Méven Car**.
ScreenShot2’s framebuffer conversion also credits **Nokia Corporation** in its published source. The installed stable xdg-shell protocol credits **Kristian Høgsberg**, **Rafael Antognolli**, **Jasper St. Pierre**, **Intel Corporation**, **Samsung Electronics** and **Red Hat**; viewporter credits **Collabora**.
These credits identify the source foundations used in the reconcile and its isolated virtual-output probe; they do not imply endorsement.

The standard alternatives checked for this repair also credit **Kenny Levinsen** for fractional-scale-v1, **Simon Ser** for the core preferred-buffer-scale protocol, **Xaver Hugl** for experimental fractional-scale-v2 and the KDE scale work, **Pekka Paalanen** for the enter/leave wording proposal, and **Volodymyr Zolotopupov** for the output binding and scale-factor proposals. These names come from the projects’ source copyright and public merge-request author records read on 2026-11-19.

Spirula Studio’s owning source and accepted base commit b8e15cb8 credit **Harry Chen**. The edition’s declared viewport, shared depth conversion and cache notification path build on **Daniel Campos Ramos**’s accepted fork d5c4ac86. Names were checked in the source commit records on 2026-11-19.

The pinned GLFW Wayland platform files credit **Jonas Ådahl**; the pinned Dear ImGui licence credits **Omar Cornut**. These names were read in the original source components used for the +stereo3d6 build.

## Screenshots of a 3D screen (ORDER 772)

Spectacle's own About records name **Boudhayan Gupta**, **David Redondo** and **Noah Davis**. The capture and save commits carried from upstream retain the authors **Noah Davis**, **Kai Uwe Broulik**, **Pranav Kunjir**, **Mohanraj Velayutham**, **Frog Chen** and **Xaver Hugl**. The KWin screenshot plugin's headers credit **Martin Gräßlin**, **Vlad Zahorodnii** and **Nokia Corporation**; its carried context fixes retain **Xaver Hugl** and **Vlad Zahorodnii**. **Daniel Campos Ramos** supplied the stereo design and the edition changes, built on **Paweł “pavroo” Pijanowski**'s SparkyLinux. Qt, KDE Frameworks, Wayland, PipeWire and their contributors provide the native image writers, session interfaces and test infrastructure; their original notices remain in the source and packages.
## iPhone build and receiver sources

FreeRDP: **Marc-André Moreau**, **Armin Novak**, **Martin Fleisz**, **Dorian Johnson**, **Thincast Technologies**.
Cardboard: **Google**, **Phoenix Huang**.
FFmpeg lenscorrection: **Richard Spindler**, **Daniel Oberhoff**.
KDE Connect: **Albert Vaca Cintora**, **Vineet Garg**, **YANG Qiao**, **Inoki**, **Lucas Wang**.
nlohmann/json: **Niels Lohmann**, **Evan Nemerson**, **Björn Hoehrmann**, **The Abseil Authors**.
LLVM: **The LLVM Project**.
cctools-port: **Thomas Pöchtrager**.
Theos: **kirb**, **uroboro**, **kabiroberai**, **DHowett**, **rpetrich**.
xtool: **Kabir Oberai**.
OpenSSL: **The OpenSSL Project Authors**.
zlib: **Jean-loup Gailly**, **Mark Adler**.
zsign: **zhlynn**.
CardboardXR: **brenpoly**.

## iPhone headset video channel (row 1057)

The iPhone receiver takes KRdp's headset video channel `org.sparky.Headset.Video1` on the work of:

- **FreeRDP**: the generic dynamic channel plugin (`generic_dynvc.c`, **David Fort**) and the graphics pipeline client whose `CapsConfirm` hook the receiver uses (`rdpgfx_main.c`: **Marc-André Moreau**, **Martin Haimberger**, **Armin Novak**, **Thincast Technologies**); **Armin Novak**'s commit f6380daa9183, credited above, is what lets the rig show a 1080-line desktop at all.
- **KRdp**: KDE's RDP server (**Aleix Pol Gonzalez**, **Arjen Hiemstra** and the KRdp contributors) on the KPipeWire contributors' encoders, with the edition's headset channel by **Daniel Campos Ramos** (krdp commit 4565b8d, 2026-10-14, written with GPT-6 through Codex).
- **KDE Connect** and **KDE Connect iOS**, whose pairing and identity the session runs on (credited above), and **Fabian Druschke**'s KDE Connect remote desktop work.
- **Google** and the **Cardboard contributors**, for the lens meshes the picture goes through.
- The **Android arm** of Flat Headset, whose channel behaviour the iPhone mirrors (its `HeadsetVideo.kt`, `HeadsetFailure.kt` and FreeRDP patch 0012), and its four strings in ten languages, which the iPhone takes unchanged ("Use HEVC (H.264 is the default)", "HEVC could not be used", "Use H.264" and the missing-offer notice): written and translated by **Daniel Campos Ramos** with GPT-6 through Codex (flat-headset commits bf7fdda7 and d82b9fcb).
- **CardboardXR**'s author **brenpoly** (credited above).
- **FFmpeg**: the HEVC decoder (**Guillaume Martres**, **Mickael Raulet**, **Gildas Cocherel**, **Wassim Hamidouche** and the FFmpeg developers), the VideoToolbox hwaccel (**Sebastien Zwickert** and the FFmpeg developers) and swscale (**Michael Niedermayer** and the FFmpeg developers).
- **Apple**'s documentation pages "VTDecompressionSessionDecodeFrame", "AVVideoCodecType" and "Encoding video for low-latency conferencing".

## A new picture size within a session (row 1034, continuation 6)

The headset channel's new picture sizes, in KRdp, the iPhone arm, the Android app and KPipeWire, rest on the work of:

- **KRdp**: KDE's RDP server (**Aleix Pol Gonzalez**, **Arjen Hiemstra** and the KRdp contributors), whose headset channel (credited above) now offers and acknowledges pictures of another size.
- **KPipeWire**: the KPipeWire contributors' encoders and **Nick Haghiri**'s upstream commits b33eaf22 and 78bb6a42 (the encoder rebuilt when the stream is resized), on which the shared CUDA device of branch `order1034-nvenc-device` sits.
- **FreeRDP**: the Android client and the generic dynamic channel plugin credited above (**Marc-André Moreau**, **Armin Novak**, **Martin Fleisz**, **David Fort**, **Thincast Technologies** and the FreeRDP contributors), changed by Flat Headset's patch 0023.
- **FFmpeg**: the HEVC decoder, swscale and the VideoToolbox hwaccel credited above, and the FFmpeg developers' `hevc_nvenc` encoder and CUDA hardware device context (`av_hwdevice_ctx_create`, `hw_device_ctx`).
- **ITU-T**: Recommendation H.265 (01/2026), clauses 7.3.2.2.1, 7.3.3, 7.4.2 and 7.4.3.2.1 with table 6-1, which KRdp's reader of a key frame's picture size follows.
- **The Android Open Source Project**'s reference pages for `MediaCodec` (its states: `stop()` back to Uninitialized, `configure()` again; `INFO_OUTPUT_FORMAT_CHANGED`) and `MediaCodecInfo.VideoCapabilities` (`areSizeAndRateSupported`, `getSupportedWidths`).
- **Apple**'s VideoToolbox documentation (`VTDecompressionSessionCanAcceptFormatDescription` and the decompression session's workflow), which the iPhone arm's decoder reopen at a new size follows.

## The stream at the panel's size (row 1034, continuation 7)

The stream that never leaves above the phone's panel, and the iPhone arm's H.264 fit, rest on the work of:

- **KWin**: the screencast plugin (**Aleix Pol Gonzalez**, **Vlad Zahorodnii**, **Red Hat Inc**, from its copyright lines), and **David Edmundson**'s merge request !7932 ("screencast: Resizable Virtual Monitors"), whose stream side (the negotiated size read in `onStreamParamChanged`, a size range in `buildFormat`) is the model of our canvas; its output resize is not carried.
- **KPipeWire**: **David Edmundson**'s 2706ba68 ("Support size requests") and **Zhongli Wu**'s 72b3776a ("Apply a requested size set before starting"), carried as they are, on the KPipeWire contributors' streams (**Aleix Pol Gonzalez**, **Red Hat Inc**).
- **PipeWire**: the SPA format negotiation (`spa_pod_filter_prop`, filter.h), whose rule that the filter's default wins inside the producer's range makes a consumer's request work, by the PipeWire developers (**Wim Taymans** and the PipeWire contributors).
- **FreeRDP**: the client core's GDI and graphics pipeline (`gdi_resize`, the reset that calls the client's `DesktopResize`), credited above (**Marc-André Moreau**, **Armin Novak** and the FreeRDP contributors).

## The packages of a phone's screen sent at its own size (row 1034, continuation 9)

The mode list, automatic mode, the transmission size on the screen's page and the stream at that size rest on the work of:

- **plasma-wayland-protocols**: the output device and output management protocols of the KDE Plasma Wayland Protocols contributors, whose version numbers the edition's additions follow.
- **KWin**: the output configuration store, the virtual backends and the output device protocol (**Xaver Hugl**, **Vlad Zahorodnii**, **David Edmundson**, **Roman Gilg** and the KWin contributors), and the screencast plugin credited above.
- **libkscreen** and **KScreen**: **Daniel Vrátil**, **Sebastian Kügler**, **Alejandro Fiestas Olivares**, **Aleix Pol Gonzalez**, **David Redondo**, **Xaver Hugl** and the KScreen contributors; KScreen's translators, whose words for "Resolution", "Automatic" and the page's own name the new sentences reuse in nine languages.
- **KPipeWire** and **KRdp**: the commits credited above, packaged.
- **PipeWire**: `spa_pod_filter_prop` and `spa_pod_compare_value` (filter.h, compare.h), read to see why a consumer's request is a default and not a bound (**Wim Taymans** and the PipeWire contributors).
- **FreeRDP**: **Armin Novak**'s 5f89037488aa ("[c23] fix gcc compatibility issues"), carried unchanged in the iPhone arm's core so the host core builds with GCC 16.

## iStereoVR on the iPhone (row 762i, part 2)

The iPhone's tracked mode, iStereoVR, and the row 1077 to 1079 changes of the same app rest on the work of:

- **FreeRDP**: the generic dynamic channel plugin (`generic_dynvc.c`, **David Fort**) that carries the pose channel, and the client core credited above (**Marc-André Moreau**, **Armin Novak**, **Martin Fleisz**, **Thincast Technologies** and the FreeRDP contributors).
- **KRdp**: KDE's RDP server (**Aleix Pol Gonzalez**, **Arjen Hiemstra** and the KRdp contributors), with the edition's panel service, pose consumer and tracking session (`src/stereotracking`) by **Daniel Campos Ramos** (krdp-order762b, written with GPT-6.1 and GPT-6 through Codex, 2026-11-07 to 2026-11-22).
- **KDE Connect** (its virtual monitor plugin, **Aleix Pol i Gonzalez** and the KDE Connect authors, with **Fabian Druschke**'s remote desktop work) and **KDE Connect iOS** (credited above), whose pairing the tracked session uses and whose connect packet the rig follows.
- **Google** and the **Cardboard contributors**: the lens meshes, and the Cardboard SDK's iOS sensor code, which names the clock Core Motion's timestamps use.
- The **Android arm** of Flat Headset and StereoDroidVR: the pose channel `Sparky.StereoDroid.Pose.1`, its envelope, units, coordinates and lifecycle, the status band drawn in both eyes, the separate tracked launcher, and the 18 status sentences in nine languages, which the iPhone takes unchanged (Spanish written for the iPhone): by **Daniel Campos Ramos** with GPT-6.1 through Codex (flat-headset commits c23e2c71, 1dc0a82c, 35ff5e67, 69d8dafc, 9eb7e783 and a627bbe5, 2026-11-07) and Codex (a4fcba08 and 23b8d6b5, 2026-11-20).
- **CardboardXR**'s author **brenpoly** (credited above).
- **Apple**'s documentation pages "Getting processed device-motion data", "CMAttitude", "CMQuaternion", "CMAttitudeReferenceFrame", "CMLogItem", "CMMagneticFieldCalibrationAccuracy", "startDeviceMotionUpdates(using:to:withHandler:)", "Add Home Screen quick actions", "UIApplicationShortcutItem", "application(_:willFinishLaunchingWithOptions:)", "Managing your app's life cycle", "applicationDidEnterBackground(_:)", "beginBackgroundTask(withName:expirationHandler:)", "UIInterfaceOrientation.landscapeLeft", "VTIsHardwareDecodeSupported(_:)" and "GCControllerHomeButtonSetting"; and Android's "Display.getRotation" page, for the mounting.

## The computer's controller works the phone's menu (row 1301)

KRdp's sender of the menu keys (KRdp 6.7.4-1+stereo3d31 to +stereo3d33), which reads the game controller connected to the computer and works the phone's on-screen menu over the pose channel, and +stereo3d33's pose times on a slow link, rest on the work of:

- **KRdp** (KDE): **Aleix Pol Gonzalez**, **Arjen Hiemstra** and the KRdp contributors, with the edition's pose channel and its menu keys by **Daniel Campos Ramos** (patches r1301-0001 to r1301-0004, written with Claude Opus 5.5).
- **systemd**: libsystemd's sd-device enumerator and device monitor, through which KRdp finds and follows the controllers, and sd-login's seat state and login monitor, through which it lets go of them while another person's session is in front (**Kay Sievers**, **Lennart Poettering**, **Zbigniew Jędrzejewski-Szmek**, **Tom Gundersen** and the systemd contributors, as Debian's copyright file names them), and udev's `ID_INPUT_JOYSTICK` and `uaccess` rules, which let the person's session read a controller.
- **The Linux input subsystem**: the event interface (`evdev`, **Vojtech Pavlik** as the module's author field names him, and the input maintainers) whose `input_event` records and `EVIOCGKEY` and `EVIOCGABS` queries KRdp reads. libevdev (**Red Hat, Inc.**, **David Herrmann** and the libevdev contributors, as Debian's copyright file names them) was read as the usual route and not used: KRdp reads the kernel's interface directly, so no dependency was added.
- **umockdev** (**Martin Pitt**, Canonical Ltd. and the umockdev contributors), for the recorded controllers in KRdp's discovery and hotplug test.
- **SDL** (zlib licence): **Sam Lantinga** and the SDL contributors, as Debian's copyright file for SDL 3 names them, for the game controller database from which KRdp's helper `krdp_controller_table` reads where Start, up and down are on a pad, and **sdl2-compat** (**Sam Lantinga**, **Edgar Simo Serra**, **Markus Kauppila**, **Mark Callow**, Collabora Ltd., **quyykk**, **Andreas Schiffler** and the contributors, as Debian's copyright file for libsdl2-2.0-0 names them), the libSDL2 the helper links. The kernel's uinput driver (**Aristeu Sergio Rozanski Filho**, its module author, with **Micah Dowty**, **Anssi Hannula** and **Benjamin Tissoires** in its history) and uhid driver (**David Herrmann**) set where a program's controller and a Bluetooth pad sit in sysfs, which KRdp reads to tell them apart.
- **FreeRDP**: the server's dynamic channel writes and their queue (`libfreerdp/core/server.c`: **Marc-André Moreau**, **Thincast Technologies**, **Martin Haimberger** and the FreeRDP contributors), read to send each key in the turn it changes.
- **Flat Headset**: the phone's menu (`osd::Menu`), its pose client and the page that defines MENU_KEY (`docs/pose-channel-menu-keys.md`), by **Daniel Campos Ramos** with Claude Opus 5.5 (row 762i, continuation 8), against which KRdp's sender was proved with the phone's own `pose-loopback-test`.

## The headset stream's quality (row 1034, milestone 1)

Measuring the stream that KRdp sends a phone headset against Daniel's numbers, and the two faults on its path (rows 1070 and 1072), rest on the work of:

- **KPipeWire** (KDE): the encoders and the producer, by **Aleix Pol Gonzalez**, **Marco Martin** and **Arjen Hiemstra** as the files' own lines name them; the colour standard that fixes the lifted dark tones is **pStrikeZ 73**'s commit c1ae0bdd ("VAAPI: give scale_vaapi an explicit output colour standard"), carried with its author; the frame-rate limit studied is Arjen Hiemstra's ("Produce: Discard frames if they are arriving faster than max framerate"). Read in the upstream search: **Noah Davis**, **David Edmundson**, **Harald Sitter**, **Nick Haghiri**, **Zhongli Wu**, **Shouvik Kar**, **Khudoberdi Abdujalilov**, **Vlad Petric** and **Oliver Beard**.
- **KRdp** (KDE): **Aleix Pol Gonzalez**, **Arjen Hiemstra** and the KRdp contributors, with the edition's headset channel and panel bit rate by **Daniel Campos Ramos**. Read in the upstream search: **Nick Haghiri** (adaptive quality and the measured bandwidth), **Jie Liu** (the bandwidth measurement), **Yury MonZon** (suspended acknowledgements), **David Edmundson**, **Zhongli Wu** and **Shouvik Kar**. The change that keeps HEVC when the capabilities arrive late was proposed by the row 762i lane (Claude Opus 5.5) and completed here.
- **KWin** (KDE): the virtual outputs and their modes read in the edition's KWin; read upstream: **David Edmundson** ("screencast: Resizable Virtual Monitors"), **Vlad Zahorodnii** (custom modes), **Zhongli Wu** (the scale of virtual outputs), **Oleksii Odarchuk** and **Conn O'Griofa** (open merge requests on virtual outputs and screencast timing). The screencast pacing that holds the stream under 60 frames a second is fixed upstream by **fililip s.** (3fad2bbc, "plugins/screencast: make screencasts smoother"); read with it: **David Weber** (frames timestamped at capture), **Xaver Hugl** and **Vlad Zahorodnii** (screencasts paced with fixed intervals).
- **KWin, continuation 3** (KWin +stereo3d72): **fililip s.**'s 3fad2bbc carried with its author, adapted to the edition's nanosecond interval, after **David Weber**'s cf504925 ("screencast: Timestamp frames at capture time"), carried with its author: without it the deadline sent frames that kept the previous presentation's time and the stream lost them as duplicates.
- **KRdp, continuation 2**: **Yury MonZon**'s fe003738 ("VideoStream: Stop waiting for acknowledgements the client suspended") carried with its author, backported to the edition's two send paths; the pose receiver of `order762b` by **Daniel Campos Ramos**, joined to the published line.
- **FreeRDP**: the graphics pipeline client's frame acknowledgement (`rdpgfx_main.c`: **Marc-André Moreau**, **Martin Haimberger**, **Armin Novak**, **Thincast Technologies**) and the client core of the receiver's rig.
- **FFmpeg**: `scale_vaapi` and its colour options, the VA-API encoders, the HEVC decoder and `ffprobe`, by the FFmpeg developers; **x265** (MulticoreWare and the x265 developers), with which the accepted measure's table was made.
- **Mesa**: the VA frontend's gamma and primaries conversion (Mesa 25.3) and radeonsi's VA-API encoder, by the Mesa developers.
- **Microsoft**'s open specification "[MS-RDPEGFX]: Remote Desktop Protocol: Graphics Pipeline Extension" (v19.0), for the frame acknowledgement and its queue depth; **ITU-T** Recommendation P.910, for the spatial information of each test content.
- **NumPy** (the NumPy developers) and **Pillow** (Jeffrey A. Clark and the Pillow contributors, on Fredrik Lundh's PIL), with which the measure reads the pictures.
- The four test contents: the edition's own desktop screenshot; "Hopetoun falls" by **Diliff** (Wikimedia Commons, CC BY-SA 3.0); "Tears of Steel" by the **Blender Foundation** (Wikimedia Commons, CC BY 3.0); "Xonotic gameplay" by **OliwierJaszczyszyn** (Wikimedia Commons, GPL), a picture of **Xonotic** by the Xonotic developers.
- **Continuation 4** (the rig's pause, the virtual screen's modes): KWin's frame log (`KWIN_LOG_PERFORMANCE_DATA`) and its virtual backend, by the KWin contributors; `kscreen-doctor` and libkscreen's backends by **Daniel Vrátil**, **Alejandro Fiestas Olivares**, **Sebastian Kügler** and the libkscreen contributors. Read in the upstream search and named in the skill as the fixes to carry: **Nick Haghiri**'s b33eaf22 ("Rebuild the encoder when the source stream is resized") and 78bb6a42 ("Drop stale frame state when rebuilding the encoder on resize") and **David Edmundson**'s 2706ba68 ("Support size requests"), KPipeWire master; **Zhongli Wu**'s ac78a05a ("Add a way to ask the producer for a preferred scale").
- **Continuation 5** (KPipeWire +stereo3d14): **Nick Haghiri**'s b33eaf22 ("Rebuild the encoder when the source stream is resized") and 78bb6a42 ("Drop stale frame state when rebuilding the encoder on resize"), KPipeWire master, carried with their author and their tests; the protocol pages of plasma-wayland-protocols' `kde-output-device-v2` and `kde-output-management-v2` (KDE Plasma Wayland Protocols contributors), read for the request drafted for the transmission size.

## The headset stream's calibration and steering (row 1034, continuation 13)

The proofs before milestone 3 and its reconcile and instruments rest on the work of:

- **PipeWire** (MIT): **Wim Taymans** and the PipeWire contributors wrote the daemon, the client library and modules run here in their i386 build, `pw-cat`, `pw-top` and `pw-metadata`, and `pipewire-pulse`; **WirePlumber** (MIT): **George Kiagiadakis** and the WirePlumber contributors. **PulseAudio** (LGPL-2.1-or-later): `paplay`, `parecord` and `pactl` of `pulseaudio-utils`, by the PulseAudio developers. The edition's `sparky-stereo-audio` gives the session its rate list.
- **KRdp** (KDE), read in the upstream search of KRdp master (2026-12-03): **Nick Haghiri**'s 3577f6b ("VideoStream: adapt H.264 quality to the client's network", with its table of bit rates by resolution after RustDesk's `base_bitrate()`), **Shouvik Kar**'s b1353b8 ("VideoStream: size the in-flight window from the measured producer frame rate") and 978f1cb ("VideoStream: remove the RTT-based source-rate heuristic"), **Jie Liu**'s df4db87 ("Fix bandwidth measurement always returning zero"), **David Edmundson**'s d3b0651 ("Drop incoming frames when queue builds up"); none carried in this step.
- **KPipeWire** (KDE), read in its master (2026-12-05) for rate control: the encoders' options as their authors wrote them (**Aleix Pol Gonzalez**, **Arjen Hiemstra**, **Noah Davis** for the quality mapping moved to the hardware encoders, 7b07cef and 0785b56).
- **FFmpeg**'s NVENC and VA-API encoders and their rate-control options (the FFmpeg developers), as KPipeWire sets them.
- The link shaping is a user-space relay written for the rig on **Python**'s `asyncio` (the Python Software Foundation and its contributors); the kernel's `netem` and `tbf` queueing disciplines (the Linux networking developers) were deliberately not loaded.
- The separation row uses **Gwenview** (the Gwenview contributors) as the edition packages it.

## The steering inside a transmission resolution (row 1034, continuation 17)

- **FFmpeg** (the FFmpeg developers): `vaapi_encode.c` (the rate-control parameters taken at open and sent with each IDR, `max_qp` from `qmax`), `nvenc.c` (`reconfig_encoder`: a new bit rate in place forces an IDR; the maximum QP only in VBR with both bounds), `libx264.c`, `libx265.c` and `libopenh264enc.c` (`qmax` mapped to each library's ceiling), read in FFmpeg 9.1 as the edition ships it; nothing carried.
- **KPipeWire** (KDE): the encoders' fixed key-frame intervals and rate options by their authors (**Aleix Pol Gonzalez**, **Arjen Hiemstra**), which the edition's r1034-0011 and r1034-0012 make settable.
- **The four test contents**, as listed in skill `3d-to-vr`'s `references/headset-stream-quality.md`: "Hopetoun falls.jpg" by **Diliff** (CC BY-SA 3.0), "Tears of Steel" by the **Blender Foundation** (CC BY 3.0), "Xonotic gameplay.png" by **OliwierJaszczyszyn** (GPL), and the edition's own desktop.

## The headset stream's window, H.264 colour on NVENC and the NVENC route's cost (row 1034, continuation 14)

- **KRdp** (KDE): **Shouvik Kar**'s b1353b8 ("VideoStream: size the in-flight window from the measured producer frame rate"), read as the lead for the headset channel's window; **Arjen Hiemstra** wrote the window helper the edition's `InFlightWindow_p.h` adapts and chose the H.264 Baseline profile KRdp asks (62a901c6, 2023), kept.
- **KPipeWire** (KDE): its software H.264 and HEVC graphs naming `out_color_matrix=bt709`, by their authors (**Aleix Pol Gonzalez**, **Arjen Hiemstra**), the form the NVENC H.264 graph now follows.
- **FreeRDP** (the FreeRDP developers): the receiver's YUV to RGB integers (`prim_internal.h`), read to decode the bench as the receiver does.
- **Microsoft**'s open specification [MS-RDPEGFX] v19.0, section 3.3.8.3.1 (full-range BT.709 for H.264).
- **FFmpeg** (the FFmpeg developers): `h264_nvenc`, `hevc_nvenc`, swscale and the filter graph the bench drives.
- The RFC 6298 smoothing of round trips (**Vern Paxson**, **Mark Allman**, **Jerry Chu**, **Matt Sargent**) and Little's law (**John D. C. Little**) used to read the window's rows.

## The NVENC route's conversion on the card (row 1034, continuation 15)

- **FFmpeg** (the FFmpeg developers): `scale_cuda`'s RGB to YUV conversion with a named matrix and range, 9bbe8397e2c0 and 6ba18c7b7ecf by **Zhao Zhili**, with his c57660fb18f0 (format conversion without scaling) and the later `scale_cuda` work of **Timo Rothenpieler**, **Niklas Haas** and **Diego de Souza** in FFmpeg 9.1; `hwupload`, `pad_cuda` and the filter graph segment API the edition's KPipeWire relies on.
- **KPipeWire** (KDE): **David Edmundson**'s draft H.264 Vulkan encoder (merge request 246), whose way of giving every filter of the graph its hardware device the NVENC graph follows; **Sammy Guergachi**'s merge request 257 (NVENC behind nvidia-vaapi-driver), read and not carried.
- **NVIDIA**: the CUDA driver's compile cache (`CUDA_CACHE_PATH`, `CUDA_CACHE_DISABLE`), measured as documented in its programming guide.
- **ITU-T**: H.265 Table E.5 and H.264 Table E-5 (the BT.709 matrix coefficients) for the test's expected values.

## The automatic transmission resolution (row 1034, continuation 16)

- **libkscreen** (KDE; LGPL-2.1-or-later): its configuration operations and monitor, through which KRdp reads the headset screen's Transmission resolution as Display Settings shows it, by **Daniel Vrátil** and **Alejandro Fiestas Olivares** (the copyright lines of `configmonitor.cpp`, `getconfigoperation.cpp`, `output.cpp` and `config.cpp`) and the libkscreen contributors.
- **layer-shell-qt** ([invent.kde.org/plasma/layer-shell-qt](https://invent.kde.org/plasma/layer-shell-qt)), by **Aleix Pol Gonzalez**, on **Drew DeVault**'s layer-shell protocol: the line "Calibrating auto resolution" on the headset's own screen.
- **KWin** (KDE): its output screencast, which leaves out the windows of the process that asked for the stream (`FilteredSceneView`), read to find why the server's own line never reached the phone; nothing of it changed.
- **KPipeWire** (KDE): **David Edmundson**'s 2706ba68 ("Support size requests") and **Zhongli Wu**'s 72b3776a, the request through which each size of the search is asked, carried since continuation 7.

## The steering per transmission size and the calibration kept and told (row 1034, continuation 18)

- **KRdp** (KDE, LGPL): **Arjen Hiemstra**, **David Edmundson** and the KRdp contributors' connection and video stream (`src/RdpConnection.cpp`, `src/VideoStream.cpp`, by its git log), on which the kept calibration and the steering per size sit.
- **NetworkManager** (freedesktop.org, GPL and LGPL): its D-Bus interface (`GetDeviceByIpIface`, a device's `DeviceType` and a Wi-Fi device's `Mode`), through which KRdp tells this computer's hotspot from a Wi-Fi network it joined.
- **KDE Frameworks' KConfig** (KDE, LGPL): the configuration in which KRdp keeps a calibration per paired device and kind of connection, in the person's state folder.
- **RFC 6298** (Computing TCP's Retransmission Timer, V. Paxson, M. Allman, J. Chu, M. Sargent): the gain of 1/8 with which the headset channel smooths the rate the phone acknowledges bytes at.
- **FFmpeg**: the `scroll` filter (Paul B Mahol, by its copyright line in `libavfilter/vf_scroll.c`) that pans a picture for the per-size cost bench.

## A full link recovers, and a shorter search (row 1034, continuation 19)

- **KRdp** (KDE, LGPL): **Arjen Hiemstra**, **David Edmundson** and the KRdp contributors' video stream and its frame submission thread (`src/VideoStream.cpp`, by its git log), whose H.264 send queue and in-flight window the recovery extends.
- **KPipeWire** (KDE, LGPL): the encoded stream's `setEncoderPaused` and the encoder restart (`src/pipewireproduce.cpp`), on which the drain before a new size rests.
- **FFmpeg**: the `select` filter (Stefano Sabatini, by its copyright line in `libavfilter/f_select.c`) and swscale's area scaler (Michael Niedermayer, by its copyright line in `libswscale/swscale.c`) in the size and gap cost bench, with the `scroll` filter (Paul B Mahol).

## A link format chosen on the phone, and the proof per link (row 1034, continuation 20)

- **KRdp** (KDE, LGPL): the panel descriptor's link formats and the encoded stream's stereo packing the change builds on, and **Arjen Hiemstra**'s and **David Edmundson**'s video stream (`src/VideoStream.cpp`, by its git log).
- **KPipeWire** (KDE, LGPL): **David Edmundson**'s size request (2706ba68), through which the format's canvas is asked of the compositor.
- **The Flat Headset app** (our KDE Connect Android build, on **Albert Vaca Cintora** and the KDE Connect contributors' plugin), whose `HeadsetLink`, `HeadsetLinkPolicy` and `PanelDescriptor` were read for what a phone sends.
- **Pillow** (Jeffrey A. Clark and the Pillow contributors, on Fredrik Lundh's PIL) for the sent-size measure's box and bilinear resampling, and FFmpeg's swscale bilinear scaler (Michael Niedermayer, by its copyright line) as its control.

## KWin's shrink into the stream, the line per size and the phone's guessed link format (row 1034, continuation 21)

- **KWin** (KDE, GPL): the screencast plugin's output source by **Vlad Zahorodnii** (its copyright line), with **Xaver Hugl**'s and **Zhongli Wu**'s later work on it (upstream master's log), where the edition's canvas fit now integrates the area; the edition's own area filter in `base.frag` (ORDER 200, with lane 501's per-eye weights) is what it draws through.
- **KRdp** (KDE, LGPL): the panel session service and the panel descriptor the guessed link format is read in, and **Arjen Hiemstra**'s and **David Edmundson**'s video stream (by its git log).
- **The Flat Headset app** (our KDE Connect Android build, on **Albert Vaca Cintora** and the KDE Connect contributors' remote desktop plugin): the descriptor's mark and the confirmation it reads.
- **FFmpeg** (the FFmpeg developers) for `hevc_vaapi`, `h264_vaapi`, `hevc_nvenc` and `h264_nvenc` in the bench, **Mesa**'s radeonsi VA-API driver and **NVIDIA**'s NVENC; **NumPy** (Travis Oliphant and the NumPy developers) for the bench's area shrink.

## The quantiser line per transmission size and the phone's own Automatic link format, built (row 1034, continuation 22)

- **KRdp** (KDE, LGPL): **Arjen Hiemstra**'s and **David Edmundson**'s video stream and the edition's transmission search and panel session service, where the line per size and the guessed link format are read (by its git log).
- **The Flat Headset app** (our KDE Connect Android build, on **Albert Vaca Cintora** and the KDE Connect contributors' remote desktop plugin): the descriptor's mark and the confirmation it reads, tested with Robolectric (the Robolectric authors) and JUnit (the JUnit team).
- **FFmpeg** (the FFmpeg developers) for `hevc_vaapi`, `h264_vaapi`, `hevc_nvenc` and `h264_nvenc` in the bench, **Mesa**'s radeonsi VA-API driver and **NVIDIA**'s NVENC; **NumPy** (Travis Oliphant and the NumPy developers) and **Pillow** (Jeffrey A. Clark and contributors, on Fredrik Lundh's PIL) for the bench's shrink and measure.
- Test contents as in the skill's table: "Hopetoun falls.jpg" by Diliff (CC BY-SA 3.0), "Tears of Steel" by the Blender Foundation (CC BY 3.0), "Xonotic gameplay.png" by OliwierJaszczyszyn (GPL), and the edition's own desktop screenshot.

## The quantiser line per encoder, and why the line binds (row 1034, continuation 23)

- **KPipeWire** (KDE, LGPL): **Aleix Pol Gonzalez**'s, **Marco Martin**'s and **Arjen Hiemstra**'s encoder classes and stream, where a ceiling per encoder and the signal naming the encoder that opened are added (by the files' copyright lines).
- **KRdp** (KDE, LGPL): **Arjen Hiemstra**'s and **David Edmundson**'s video stream and the edition's transmission search, where the line per encoder is read (by its git log).
- **FFmpeg** (the FFmpeg developers): its coded bitstream library and `trace_headers` bitstream filter, which read each picture's slice quantiser out of the recorded stream; `hevc_vaapi`, `h264_vaapi`, `hevc_nvenc` and `h264_nvenc` in the rows, on **Mesa**'s radeonsi VA-API driver and **NVIDIA**'s NVENC.
- **ITU-T H.265** (ITU-T Study Group 16 and ISO/IEC JTC 1/SC 29, the Joint Collaborative Team on Video Coding): the slice quantiser's derivation (SliceQpY, equation 7-54) the measure follows.
- Test content as in the skill's table: "Hopetoun falls.jpg" by Diliff (CC BY-SA 3.0).

## The acknowledgement deadline that counts the bytes on the link (row 1034, continuation 24)

- **Delivery rate estimation** (the IETF draft draft-cheng-iccrg-delivery-rate-estimation, **Yuchung Cheng**, **Neal Cardwell**, **Soheil Hassas Yeganeh** and **Van Jacobson**): the delivery rate sample (bytes delivered over the longer of the send and acknowledgement spans) from which KRdp +stereo3d28's headset channel measures the link's rate for its acknowledgement deadline; the method only, no code carried.
- **KRdp** (KDE, LGPL): **Arjen Hiemstra**'s and **David Edmundson**'s video stream and the edition's headset channel, where the deadline and the drain are changed (by its git log).

## iPhone workflow validation

actionlint: **rhysd**.
openstep-parser: **Ignacio Calderon**.

## KDE Screen Locker localization

The KDE Screen Locker release credits Bhushan Shah, Chani Armitage, Chris Howells, Cyril Rossi, David Edmundson, David Redondo, Harald Sitter, Kevin Ottens, Luboš Luňák, Marco Martin, Martin Gräßlin, Martin R. Jones, Nate Graham, Oswald Buddenhagen and Yifan Zhu in its source package copyright.

The lock-screen settings catalogues credit Łukasz Wojniłowicz, Guilherme Marçal Silva, Xavier Besnard, Alois.spitzbart, Eloy Cuadra, UTUMI Hirosi, Shinjo Park, KDE's Simplified Chinese translation team and Kisaragi Hiu in their own headers.

## Infrastructure catalogue recipes (ORDER 46)

These project credits come from the copyright notices in the checked Debian source packages and the original catalogue headers. The localization patches carry the edition’s added or changed strings.

- command-not-found credits Zygmunt Krynicki.
- KDE Connect credits Albert Vaca Cintora, Aleix Pol i Gonzalez and Andy Holmes.
- KFileMetaData credits Alexander Stippich, Christoph Cullmann and Friedrich W. H. Kossebau.
- KIO credits Aaron J. Seigo, Ahmad Samir, Akseli Lahtinen and Alexander Lohnau.
- KInfoCenter credits Ismael Asensio, Kai Uwe Broulik and Matthias Hoelzer-Kluepfel.
- KRDC credits AT&T Laboratories Boston, Abner Silva, Arend van Beelen jr, Const Kaplinsky and Collabora Ltd.
- KRdp credits Akseli Lahtinen, Aleix Pol Gonzalez, Arjen Hiemstra, David Edmundson, Nate Graham and Sebastian Kügler.
- KScreenLocker’s source and catalogue credits are listed above.
- KWin credits Martin Gräßlin, Vlad Zahorodnii, David Edmundson, Xaver Hugl and Aleix Pol i Gonzalez.
- Plasma Desktop credits Aaron Seigo, Akseli Lahtinen, Alexander Lohnau and Alexander Mezin.
- Discover credits Aleix Pol Gonzalez, Alexey Minnekhanov, Carl Schwan and Harald Sitter.
- Plasma Network Management credits Andreas Cord-Landwehr, Daniel Nicoletti, David Rosca and Devin Lin.
- Plasma Stereo Wallpaper credits Marco Martin, Sebastian Kügler, Kai Uwe Broulik, David Redondo, Fushan Wen, Vlad Zahorodnii and Daniel Ramos.
- Plasma Workspace credits Aaron Seigo, Alex Merry, Alexis Ménard, Antonio Larrosa and Arjen Hiemstra.
- PowerDevil credits Aurélien Gâteau, Bohdan Onofriichuk, Dario Freddi and Felix Geyer.
- Sparky Stereo Browser’s packaging credits BrowserWorks alongside Mozilla Foundation and contributors. The edition’s packaging credits Daniel Ramos.
## Katemark, a Markdown preview for Kate (ORDER 51, 2026-11-20)

Names come from the project's own records (README, THIRD-PARTY-NOTICES.md, packaging/copyright and the bundled files' banners of release 0.4.7, read on 2026-11-20).
**Olivier Booklage** wrote Katemark, the Markdown preview plugin for Kate (GPL-3.0-or-later), as a fork of **uwuclxdy**'s Katdown; Katemark's README thanks **Matija Šuklje** (the Arch Linux package), **Olivier Belleux** (Wolfheri, the openSUSE package) and **Christophe Marin** (who added it to `KDE:Extra`).
The edition builds it from the release tag's source and changes nothing in it; its Kate is Debian's package of KDE's editor.
The plugin carries these libraries, each compiled in as upstream ships it: **markdown-it** and its plugins and **js-yaml** by **Vitaly Puzrin** (markdown-it with **Alex Kocharin**), **markdown-it-texmath** by **Stefan Goessner**, **KaTeX** by **Khan Academy** and its contributors (its fonts under the SIL Open Font License 1.1), **Mermaid** by **Knut Sveidqvist**, **highlight.js** by **Ivan Sagalaev** and **Josh Goebel** with its contributors, and **github-markdown-css** by **Sindre Sorhus**.
Mermaid's bundle names what it holds in its own licence block: **DOMPurify** by **Cure53** and its contributors, **lodash** (OpenJS Foundation and contributors) with **Underscore.js** (**Jeremy Ashkenas**, DocumentCloud and Investigative Reporters & Editors), **cytoscape** with its embedded Promises/A+ thenable by **Ralf S. Engelschall**, a Bezier curve generator by **Gaetan Renaudeau** and a spring physics generator adapted from Framer.js by **Koen Bok**.
The author's own AI rule (AI-assisted work welcome, the level of AI involvement ticked in the issue and pull request forms) was read before any contribution was prepared; nothing has been sent.

## HandBrake reconciliation (ORDER 742)

HandBrake's AUTHORS.markdown names Eric Petit, Laurent Aimar, Van Jacobson, John Allen, Joe Crain, Damiano Galassi, Edward Groenendaal, David Foster, Rodney Hester, Andrew Kimpton, Chris Lee, Chris Long, Brian Mario, Maurj, Mirkwood, Nyx, Philippe Rigaux, Jonathon Rubin, Scott, John Stebbins, Chris Thoman, Mark Krenek, Kona "Mike" Blend, David Rickard, Tim Walker, Bradley Sepos, Maxym Dm, Simon L and Artem Galin.
Damiano Galassi wrote the stereo metadata preservation commit; Daniel Ramos wrote the HandBrake x264 frame-packing commit, and Daniel Campos Ramos wrote the x265 frame-packing commit, as those commits record their authors.
Christian Marillat maintains the deb-multimedia HandBrake packaging examined for this reconciliation.

- **fdk-aac** (Fraunhofer FDK AAC Codec Library for Android, Copyright Fraunhofer-Gesellschaft zur Förderung der angewandten Forschung e.V., as its NOTICE says): the AAC-LC and HE-AAC encoder that deb-multimedia's HandBrake and the edition's FFmpeg both load; packaged for deb-multimedia as fdk-aac-dmo by Christian Marillat.
- **Dragon Player's edition strings**: the "Display Settings…" wording of the stereo layer's GTK menu is the edition's Dragon translation, in nine languages (ORDER 742).

## ORDER 742: shared HandBrake media libraries

Sources: x264 AUTHORS; x265 source/x265.h and carried patch headers; FFmpeg MAINTAINERS and carried patch headers; GTK AUTHORS (GNOME/gtk, blob ffd57df1f1fe138d259d11ef27fe3a3a9ed91f14); Debian HandBrake packaging. Names only.

x264: Alex Izvorski, Alex Wright, bobololo, Christian Heine, David Wolstencroft, Eric Petit, Fiona Glaser, Gabriel Bouvigne, Guillaume Poirier, Henrik Gramner, Laurent Aimar, Loren Merritt, Mans Rullgard, Michael Niedermayer, Mike Matsnev, Min Chen, Radek Czyz.

x265: Steve Borho, Min Chen, Daniel Campos Ramos.

Library patch and packaging authors: Christian Marillat, Damiano Galassi, Daniel Campos Ramos, Daniel Ramos, John Stebbins, Max Dmitrichenko, Mr-Z-2697, Nomis101, Sebastian Ramacher, cubicibo, galinart, hnsteyding.

FFmpeg: Michael Niedermayer, Anton Khirnov, Reimar Doeffinger, Baptiste Coudurier, Matthieu Bouron, Rick Kern, Aman Gupta, Zhao Zhili.

GTK: Peter Mattis, Spencer Kimball, Josh MacDonald, Shawn T. Amundson, Jerome Bolliet, Damon Chaplin, Tony Gale, Jeff Garzik, Lars Hamann, Raja R Harinath, Carsten Haitzler, Tim Janik, Stefan Jeske, Elliot Lee, Raph Levien, Ian Main, Federico Mena, Paolo Molaro, Jay Painter, Manish Singh, Owen Taylor, Jonas Ådahl, Tim Bäder, Emmanuele Bassi, Chun-wei Fan, Matthias Clasen, Carlos Garnacho, Alexander Larsson, Benjamin Otte, Christian Hergert.

## Program catalogues in ten languages (ORDER 46)

The edition's catalogue additions build on the programs and translator teams credited above. The project source and package records also name the people who maintain the affected programs and catalogue formats.

| Program | Credits and source records |
|---|---|
| Haruna, sView, Bino | George Florea Bănuș and Muhammet Sadık Uğursoy (Haruna), Kirill Gavrilov (sView), Martin Lambers (Bino), from their program records. |
| VLC Stereo, Lutris, Kdenlive, Plank Player, Dragon Player | VideoLAN and the VLC authors, Mathieu Comandon and the Lutris Team, Jean-Baptiste Mardelle and the Kdenlive team, Aditya Mehra for Plank Player, Harald Sitter and the Dragon contributors. See the video player credits and Lutris's `debian/copyright`. |
| Partition Manager, Gwenview, Dolphin, Marble, KAlgebra | Volker Lanz, Andrius Štikonas and the Partition Manager team, Aurélien Gâteau and the Gwenview developers, Peter Penz, Frank Reininghaus, Méven Car and the Dolphin team, Torsten Rahn, Inge Wallin and the Marble team, Aleix Pol Gonzalez and the KAlgebra contributors. See the project credits above. |
| Krita, Plasma Foreground Booster, Kubrick | Halla Rempt, Dmitry Kazakov and the Krita developers, Henri Chain and David Redondo for KDE Foreground Booster with Natalie Vock for the dmem port, and Ian Wadham for Kubrick. See the project credits and Foreground Booster's package description. |
| KolourPaint, Koko, KPhotoAlbum, digiKam, Kalzium | Clarence Dang, Thurston Dang and Martin Koller for KolourPaint, Vishesh Handa, Atul Sharma, Marco Martin, Nicolas Fella and Carl Schwan in Koko's `src/main.cpp`, Jesper K. Pedersen, Johannes Zarl-Zierl and Tobias Leupold in KPhotoAlbum's source headers, Gilles Caulier, Maik Qualmann, Marcel Wiesweg and the digiKam team, and Carsten Niehaus, Andreas Cord-Landwehr and the Kalzium contributors. |
| Variety, Karton, XScreenSaver | Peter Levi and James Lu in Variety's `AUTHORS`; Aaron Rainbolt and Derek Lin for Karton; Jamie Zawinski and the XScreenSaver contributors. |
| Language teams | The KDE localization teams, including Eloy Cuadra and the Spanish team whose published catalogues supplied terms for the shared glossary. |
| Throw and Catch | Fabian Druschke and Aleix Pol i Gonzalez for KDE Connect, Aleix Pol Gonzalez and Arjen Hiemstra for KRdp, Urs Wolfer and Tony Murray for KRDC, and Xaver Hugl and Vlad Zahorodnii from the KWin source credits above. |
| Throw to a Cast device | Benjamin Berg, Christian Glombek and Anupam Kumar for GNOME Network Displays and its Chromecast code (read and followed, never copied; its NEWS credits @kyteinsky for the Chromecast protocol), Paulus Schoutsen and Erik Montnemery for pychromecast (the protocol reference and the sender of the software receiver's proof), The Chromium Authors for the Open Screen Library, with Taesun Yeoum for Cast message chunking; for what a device lets the computer read and set without an account, the GHLocalApi contributors (@rithvikvibhu's repository) for their documentation of the Google Home local interface and the glocaltokens contributors (@leikoilja's repository) for the route to its local tokens, and the KDE Online Accounts contributors for kaccounts-providers. |

## iPhone USB installation

Greg Hughes, Sam Marshall, ios-deploy contributors.

Local anisette source audit: **FDKevin**, **jkcoxson**.
## OBS Studio's stereo module (ORDER 61)

Sources: OBS Studio 33.0.1's AUTHORS and source headers, obs-websocket 5.7.6's source headers, deb-multimedia's obs-studio-dmo packaging, JackDesBwa's OBS_SBS_scripts repository. Names only.

- **OBS Studio**: original author Lain Bailey, with the contributors OBS's AUTHORS file names first (jpark37, PatTheMav, Ryan Foster, derrod, Sebastian Beckmann, R1CH, cg2121, Palana, tytan652, WizardCM, Warchamp7, Norihiro Kamae, fryshorts, pkv) and the rest of that file; GPL-2.0-or-later. The module builds on libobs and the frontend API, and its rig drives OBS through **obs-websocket** (Stephane Lepin and Kyle Manning, from its source headers).
- **deb-multimedia**: Christian Marillat packages the obs-studio and libobs-dev the module is built against.
- **JackDesBwa**: his MIT-licensed Lua filters for side by side in OBS (`obs_filter_sbs2a.lua`, `obs_filter_sbsadjust.lua`) were read; they are not carried, since one makes an output format (anaglyph) and the other moves the views, which changes depth, and the edition leaves both to Stereo KWin. His vertical alignment of a side-by-side source is the idea behind the input correction proposed for the module's next milestone.

## OBS Studio follows deb-multimedia's 33.0.3 (queue row 1062, 2026-12-04)

Sources: OBS Studio's git history from 33.0.1 to 33.0.3 and its default branch, deb-multimedia's obs-studio-dmo 1:33.0.3-dmo2 packaging and changelog, the libdatachannel and droidcam-obs packages' own records. Names only; these projects do not endorse the edition.

- **OBS Studio** (the OBS Project and its contributors, GPL-2.0-or-later): the 33.0.2 and 33.0.3 releases the edition's fourteen patches now sit on, by name for the commits the rebase met: **Richard Stanway** (29a4329d84c7, "libobs,frontend: Load vertex and index buffers before drawing", whose lines in the preview move patch 0009's hunks by one to three lines), **Warchamp7** (b41987707ecb, "libobs: Fix duplicated group names", in `obs-scene.c`, which patch 0008 also changes, and the 33.0.2 and 33.0.3 version commits), **prgmitchell** (c532c140bc43, "frontend: Fix blank projectors on startup", in `OBSProjector.cpp`, which patch 0009 also changes).
- **deb-multimedia**: **Christian Marillat** packages obs-studio-dmo 1:33.0.3-dmo2 ("Build with libdatachannel0.25") and libdatachannel-dmo 1:0.25.0-dmo1, the source and the library the edition's build takes whole, and kept libdatachannel0.24 1:0.24.8-dmo1, the library the published build needed, in his signed index until the transition.
- **libdatachannel** (MPL-2.0): **Paul-Louis Ageneau** and its contributors; OBS's WebRTC (WHIP) output links it.
- **droidcam-obs**: **Dev47Apps**' OBS plugin, carried unchanged at 2.5.1-1+lc1; its symbols were checked against the new libobs.
- **Queue row 61obs**, the earlier lane that made OBS the edition's (the fourteen patches, the pack and the proof rig); its scripts are rerun for this row's proofs.

## Partners: the local engine (ORDER 70, 2026-11-21)

The edition's partners, the engines its programs' AI features use, build on these projects, named from their own records. Names only; these projects do not endorse the edition.

- **Ollama** ([github.com/ollama/ollama](https://github.com/ollama/ollama), MIT, "Copyright (c) Ollama"): the engine its clients already speak to; read at v0.40.16 for its parts, its settings and its cloud switch.
- **llama.cpp and ggml** ([github.com/ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp), [github.com/ggml-org/ggml](https://github.com/ggml-org/ggml), MIT, "Copyright (c) 2023-2026 The ggml authors"): Georgi Gerganov and the ggml authors; the inference Ollama's runners are built from, and Debian's `llama.cpp` and `ggml` packages, measured as the other engine a person may choose.
- **ktextaddons** ([invent.kde.org/libraries/ktextaddons](https://invent.kde.org/libraries/ktextaddons)): Laurent Montel and Florian Richer; the library through which KMail and the other KDE programs reach the engine.
- **AMD's ROCm libraries** (ROCm 7.2.1: MIT, BSD 2-clause, NCSA, Apache 2.0 with LLVM exceptions): Advanced Micro Devices, Inc.; carried in `ollama-rocm` with their licence texts.
- **ThunderAI** ([github.com/micz/ThunderAI](https://github.com/micz/ThunderAI), GPL-3.0): Mic; the mail add-on that reaches the engine from Betterbird, configured by policy and never installed by the edition.

## Dictation with Vibe in KDE's text add-ons (ORDER 72, 2026-11-22)

Dictation in the programs built on KDE's speech-to-text library, with Vibe's engine, builds on these projects, named from their own records. Names only; these projects do not endorse the edition.

- **ktextaddons** ([invent.kde.org/libraries/ktextaddons](https://invent.kde.org/libraries/ktextaddons), GPL-2.0-or-later): Laurent Montel, who finished the speech-to-text manager in September 2026 and exported its settings dialog in October 2026 (both carried from the v2.3.0 tag into the edition's 2.1.2 build, with his name on the patches), and Florian Richer; the library the Vibe engine is a plugin of.
- **Vibe** ([github.com/thewh1teagle/vibe](https://github.com/thewh1teagle/vibe), MIT): thewh1teagle; its `vibe-server`, run unchanged through its documented local API, is the engine.
- **whisper.cpp and ggml** ([github.com/ggml-org/whisper.cpp](https://github.com/ggml-org/whisper.cpp), [github.com/ggml-org/ggml](https://github.com/ggml-org/ggml)): Georgi Gerganov and the ggml contributors; the speech inference inside `vibe-server`.

## KDE PIM's three users rebuilt against ktextaddons 2.3.0 (queue rows 1229 and 1237, 2026-12-14)

When Debian testing moved KDE PIM to ktextaddons 2.3.0 and left three of its users built on the old library, the edition rebuilt Debian's own sources of them, unchanged, against the new library. Names from each project's own records (the sources' copyright files and Debian's control); these projects do not endorse the edition.

- **pim-sieve-editor** ([invent.kde.org/pim/pim-sieve-editor](https://invent.kde.org/pim/pim-sieve-editor); GPL, LGPL and the other licences its copyright file lists): Laurent Montel and the Sieve editor's authors.
- **kdepim-addons** ([invent.kde.org/pim/kdepim-addons](https://invent.kde.org/pim/kdepim-addons); GPL, LGPL and BSD, as its copyright file lists): Laurent Montel, Allen Winter, Cornelius Schumacher, Daniel Vrátil and the other authors its copyright file names.
- **libksieve** ([invent.kde.org/pim/libksieve](https://invent.kde.org/pim/libksieve); LGPL, GPL and the other licences its copyright file lists): Laurent Montel, Albert Astals Cid, Daniel Vrátil, David Faure, Jarosław Staniek, Sandro Knauß, Torgny Nyblom and Klarälvdalens Datakonsult AB.
- **Their Debian packaging** (the Debian Qt/KDE Maintainers): Sandro Knauß and Patrick Franz for all three, with Michael Meskes and Sune Vuorela for pim-sieve-editor, and Maximiliano Curia's earlier work.

## Automatic subtitles in Kdenlive with Vibe (ORDER 74, 2026-11-25)

- **Kdenlive** ([KDE's source](https://invent.kde.org/multimedia/kdenlive)). Jean-Baptiste Mardelle and Julius Künzel are named in the speech engine source headers. The timeline uses their engine interfaces and subtitle import. Erich Seifert contributed the autosave fix carried from [Kdenlive !1097](https://invent.kde.org/multimedia/kdenlive/-/merge_requests/1097).
- **MLT** ([mltframework/mlt](https://github.com/mltframework/mlt), LGPL-2.1-or-later). The repair of the avformat consumer's start that the edition's MLT 7.40.0-1+stereo3d13 carries is upstream's [pull request 1366](https://github.com/mltframework/mlt/pull/1366) for [issue 1333](https://github.com/mltframework/mlt/issues/1333): Erich Seifert set the consumer running before its thread starts, tydude001 reported the fault with its stack and made the start wait for the thread, and Brian Matherly hardened the handshake, repaired the event waiters and merged the series.
  The edition's MLT 7.42.0-1+stereo3d1 (row 1121) no longer carries its own patch for building the avformat consumer against FFmpeg 8 and later: MLT 7.42.0 makes the same change at the same four places as [commit 06c4785f](https://github.com/mltframework/mlt/commit/06c4785f951c087c700de942362d1d1c68ffe500) by Dan Dennedy, "Fix #1280 support for FFmpeg 9" ([pull request 1281](https://github.com/mltframework/mlt/pull/1281)). The Debian packaging of 7.42.0-1, the base of that rebase, is Patrick Matthäi's.
- **Vibe** ([thewh1teagle/vibe](https://github.com/thewh1teagle/vibe), MIT). thewh1teagle provides the local server and its model and language settings.
- **Silero VAD** ([Silero Team](https://github.com/snakers4/silero-vad), MIT) supplies the voice-activity model used by the Vibe server's Stable Timestamps mode.
- **LibriVox** ([public-domain recordings](https://librivox.org/pages/public-domain/)). Alice Elizabeth Still read “The North Wind and the Sun” from Aesop's Fables. Rennê Luduvico read “Um Apólogo” by Machado de Assis.
- **whisper.cpp and ggml** ([ggml-org/whisper.cpp](https://github.com/ggml-org/whisper.cpp), MIT). Georgi Gerganov and the ggml contributors provide the speech inference and tensor library used by Vibe.
- **VOSK and Whisper** supplied the packaged comparison engines. The VOSK small en-us model comes from Alpha Cephei, and Whisper tiny.en comes from OpenAI. [VOSK models](https://alphacephei.com/vosk/models), [Whisper model card](https://github.com/openai/whisper/blob/main/model-card.md).
- **eSpeak NG** synthesises the English and Brazilian Portuguese test fixtures. Reece H. Dunn maintains eSpeak NG, which builds on Jonathan Duddington's eSpeak. [eSpeak NG manual](https://github.com/espeak-ng/espeak-ng/blob/master/src/espeak-ng.1.ronn#author).

## Stereo icons wherever the desktop draws an icon (queue row 77, milestone 1, 2026-11-22)

Each eye's view of a stereo icon, given by the icon engine while the edition's Qt draws a window once per eye, builds on these projects, named from the headers of the files read. Names only; these projects do not endorse the edition.

- **KIconThemes** ([invent.kde.org/frameworks/kiconthemes](https://invent.kde.org/frameworks/kiconthemes), LGPL-2.0-or-later): Hamish Rodda (`KIconEngine`), Geert Jansen, Antonio Larrosa and Michael Pyne (`KIconLoader`, `KIconTheme`); the edition's stereo folders and per-eye views are patches on their loader.
- **Kirigami** ([invent.kde.org/frameworks/kirigami](https://invent.kde.org/frameworks/kirigami), LGPL-2.0-or-later): Marco Martin and Aleix Pol Gonzalez (the `Icon` item that draws Plasma's icons), read for the plan.
- **Plasma's desktop folder view** ([invent.kde.org/plasma/plasma-desktop](https://invent.kde.org/plasma/plasma-desktop)): Eike Hein (`FolderItemDelegate.qml`), read for the plan.
- **KIO** ([invent.kde.org/frameworks/kio](https://invent.kde.org/frameworks/kio), LGPL-2.0-or-later): Kevin Ottens, Rafael Fernández López, Kai Uwe Broulik and Harald Sitter (the Places view), Fredrik Höglund and Shaun Reich (the file item delegate); the places a person meets first in the file manager and the file dialog.
- **The KDE platform theme** ([invent.kde.org/plasma/plasma-integration](https://invent.kde.org/plasma/plasma-integration)): Kevin Ottens, Aleix Pol Gonzalez, Lukáš Tinkl and Harald Sitter; it gives every Qt program of a KDE session the KIconThemes engine.
- **Oxygen Icons** ([invent.kde.org/frameworks/oxygen-icons](https://invent.kde.org/frameworks/oxygen-icons), LGPL-3.0-or-later): David Miller, David Vignoni, Johann Ollivier Lapeyre, Kenneth Wimer, Nuno Pinheiro and Riccardo Iaconelli, named in the Debian package's copyright record; their icons are in the file dialog of the proof.

## A window showing a stereo icon is drawn once per eye, in Qt Widgets and in plasmashell (queue row 77, milestone 2, 2026-11-22)

The trigger, Kirigami's per-eye icon and the proof in a real plasmashell build on these projects, named from the headers of the files changed. Names only; these projects do not endorse the edition.

- **The KDE platform theme** ([invent.kde.org/plasma/plasma-integration](https://invent.kde.org/plasma/plasma-integration)): Kevin Ottens, Aleix Pol Gonzalez, Lukáš Tinkl and Harald Sitter; the edition's build adds the trigger beside their Wayland integration.
- **Kirigami** ([invent.kde.org/frameworks/kirigami](https://invent.kde.org/frameworks/kirigami), LGPL-2.0-or-later): Marco Martin and Aleix Pol Gonzalez (`Icon`, `icon.cpp`); the edition's build asks for each eye's view inside the eye's pass.
- **KIconThemes**: Hamish Rodda (`KIconEngine`), Geert Jansen, Antonio Larrosa and Michael Pyne (`KIconLoader`, `KIconTheme`), as for milestone 1; the edition's `+stereo3d3` counts each drawing of a stereo icon.
- **Plasma's desktop and workspace** ([invent.kde.org/plasma/plasma-desktop](https://invent.kde.org/plasma/plasma-desktop), [invent.kde.org/plasma/plasma-workspace](https://invent.kde.org/plasma/plasma-workspace)): the folder view (Eike Hein), Kickoff, the task manager, the system tray and the wastebin applet, unchanged, are the places of the proof; the applets' own authors were not read, as their QML is compiled into the installed plugins.
- **Kubabbar Glass**: the edition's look and its stereo icon theme, whose Bin pictures the proof shows in both eyes.

## Lean Code reads QML annotations; Kirigami packaged; a screen whose mode cannot be read is told (queue row 77, milestone 3, 2026-11-22)

Names only, from each project's records and the headers of the files read; these projects do not endorse the edition.

- **acorn** ([github.com/acornjs/acorn](https://github.com/acornjs/acorn), MIT): Marijn Haverbeke and its contributors; the Lean Code QML check extends its tokenizer with QML's `@` token through acorn's own plugin interface (`Parser.extend`).
- **Qt Declarative's QML lexer and grammar** (`qqmljslexer.cpp`, `qqmljs.g`; The Qt Company and the Qt Project): the clauses the check follows for annotations (`T_AT`, `UiAnnotation`, `UiAnnotatedObject`, `UiAnnotatedObjectMember`).
- **Kirigami's `ListSectionHeader`**: Björn Feber; its annotation is the first QML annotation the edition's packaging met, and Debian's file is the test's fixture, read in place.
- **libkscreen** ([invent.kde.org/plasma/libkscreen](https://invent.kde.org/plasma/libkscreen)): Daniel Vrátil and Sebastian Kügler (`backendmanager.cpp`); the platform theme's one read uses `KScreen::GetConfigOperation`, and the rig makes it fail through `KSCREEN_BACKEND`.
- **Solid** ([invent.kde.org/frameworks/solid](https://invent.kde.org/frameworks/solid)): its fake backend (`SOLID_FAKEHW`) gives the rig a machine with no drive; its fstab backend's overlay support is why a container's root showed in the Places panel.
- **ECM** (`kde_package_app_templates`) and **KDevelop**'s app templates: the reason Kirigami's template stays authored.

## Live captions and transcript editing

Kaption and captiond: Alex Márquez Pérez Muñíz Díaz Puras Thaureaux Fagúndo Rivera.

Vibe: thewh1teagle. Whisper.cpp and ggml: Georgi Gerganov and the ggml contributors.

Orca: Joanmarie Diggs, Federico Mena Quintero, Marc Mulcahy, Willie Walker, Mike Pedersen, Rich Burridge, Eitan Isaacson and Scott Haeger.

## Counting what Lean Code saves a system from reading (ORDER 845)

strace ([github.com/strace/strace](https://github.com/strace/strace)), whose own copyright file names Paul Kranenburg, Branko Lankester, Ulrich Pegelow, Michael Elizabeth Chastain, Rick Sladkey, Wichert Akkerman and the strace developers: the traces of opens and reads. Netdata ([github.com/netdata/netdata](https://github.com/netdata/netdata)): the station's history, read through its read-only API. The earlier count of a boot's reads is the Lean Code lane's of 17 October 2026 (milestone 4); its method (the files a boot opens joined with the survey of what was projected) is the starting point of this one.

## Foottroller Hub for Linux (ORDER 37)

X. Tian, JP Technology Initiatives Inc. ([Foottroller's IsaacTeleop plugin](https://github.com/smoothmover/IsaacTeleop-Foottroller/blob/f447a3f2f16ff34b996b362c8b4efc0d4fb7f288/src/plugins/foottroller/README.md)): the Linux joystick ordinals and normalization. JP Technology Initiatives Inc. ([FoottrollerSupport](https://github.com/smoothmover/foottrollersupport)): public Unity and Unreal integrations and Hub notes.

Ragnar Hojland Espinosa and David Herrmann ([Linux input documentation](https://docs.kernel.org/input/)): the joystick ABI and gamepad specification. Andrew Kelley, Zig contributors and Daniel Campos Ramos ([cgm-zig](https://github.com/danielcamposramos/cgm-zig)): compiler and standard library. GNU C Library contributors ([glibc](https://www.gnu.org/software/libc/)): POSIX and Linux interfaces used by the Hub.

## Foot locomotion in Linux VR (ORDER 37b)

Collabora, Ltd., Jakob Bornecrantz and the Monado contributors. Sapphire and the xrizer contributors. Valve Corporation. David Fattal and the DisplayXR contributors. JP Technology Initiatives Inc. and the Foottroller team.

## Kamoso camera capture audit

Kamoso: Aleix Pol and Álex Fiestas, as named in the release's [AUTHORS](https://invent.kde.org/multimedia/kamoso/-/blob/v26.04.0/AUTHORS).

GStreamer element records used by the camera audit (`gst-inspect-1.0`, 1.28.9): Edgard Lima and Stefan Kost (V4L2), Wim Taymans (PipeWire), Josef Zlomek and Mark Nauwelaerts (x264), Thiago Sousa Santos (MP4), He Junyan (VA-API), and Seungha Yang (NVENC).
The Matroska element's author record names the GStreamer maintainers collectively.

GStreamer's Qt material lifetime repair: Will, author of [MR !12461](https://gitlab.freedesktop.org/gstreamer/gstreamer/-/merge_requests/12461), carried into the edition's camera plugin build. Mark Nauwelaerts also authored the MP4 muxer code this camera's st3d change extends.

GStreamer's late-caps test synchronization: Dominique Leroux, author of [MR !12910](https://gitlab.freedesktop.org/gstreamer/gstreamer/-/merge_requests/12910), carried from commit 6e4d5222c26cf5d719df9409d26bdf51f2130555 into the camera plugin build. It replaces timing assumptions with synchronization and timestamped input.

GStreamer camera effects and app boundary, from the installed element records: Erik Walthinsen (identity); Filippo Argiolas (bulge, mirror, square, stretch, colour effects); Thiago Santos (kaleidoscope, pinch, twirl); David Schleef (video balance and app elements); Wim Taymans (app elements, DiceTV, EdgeTV, RevTV, ShagadelicTV, VertigoTV); Sam Lantinga (AgingTV, WarpTV); Kentaro Fukuchi (OpTV, QuarkTV, RadioacTV, RippleTV, StreakTV); Sebastian Dröge (effectv and frei0r integration); Dries Pruimboom and Jaromil (Cartoon); Martin Bayer (Twolay0r and delay0r); the Gephex crew (Distort0r).

The recording comparison also uses GStreamer's element author records from `gst-inspect-1.0` 1.28.9: **Wim Taymans** (Theora), **Monty and Wim Taymans** (Vorbis), and **Wim Taymans and Ronald Bultje** (the libav AAC element).

## Weather Icons and Advanced Weather Widget

The edition's shared weather icons reach Weather Report through work by **Friedrich W. H. Kossebau** and the KDE Weather Report contributors. The second applet builds on **Petar Nedyalkov** and the Advanced Weather Widget contributors. Its installed upstream credits name **Erik Flowers** and **Bas Milius** for the bundled Weather Icons and Meteocons resources.

## Plasma Online Accounts and KDE PIM account study

KDE KAccounts Integration and SignOn Wallet extension, Alejandro Fiestas Olivares and the KDE contributors. The provider controllers credit Rituka Patwal and Martin Klapetek. KDE Plasma Desktop’s Attica integration credits Eckhart Wörner, Frederik Gladhorn, Dan Leinir Turthra Jensen and Harald Sitter. KDE Purpose supplies the Nextcloud and YouTube services. [KAccounts](https://github.com/KDE/kaccounts-integration), [KDE providers](https://github.com/KDE/kaccounts-providers), [Attica integration](https://github.com/KDE/plasma-desktop/tree/master/attica-kde), [Purpose](https://github.com/KDE/purpose).

Nicolas Fella and KDE’s KOnlineAccounts contributors, including the Nextcloud, Mastodon and Google setup paths. Elvis Angelaccio and the KIO GDrive contributors. Bernardo Gomes Negri and the OneDrive worker contributors, including the KAccounts CMake file’s credits to Elvis Angelaccio, Nicolas Fella and Laurent Montel. Gabriel Maizo González and the KIO rclone contributors. [KOnlineAccounts](https://github.com/KDE/konlineaccounts), [KIO GDrive](https://github.com/KDE/kio-gdrive), [KIO OneDrive](https://invent.kde.org/bernardogn/kio-onedrive), [KIO rclone](https://github.com/Undead34/kio-rclone).

Till Adam and the Akonadi contributors, Marc Mutz and the KMail contributors, and the KDE PIM team. The resource sources credit Grégory Oestreicher, Volker Krause and Omat Holding B.V. for DAV, Dan Vratil, Igor Poboiko and Carl Schwan for Google, Krzysztof Nowicki for EWS, Malte Zilinski for Graph, and Shashwat Jolly for Etebase. [Akonadi](https://github.com/KDE/akonadi), [KMail](https://github.com/KDE/kmail), [KDE PIM runtime](https://github.com/KDE/kdepim-runtime).

Slava Aseev and the KDE Wallet contributors for the Secret Service implementation, KDE and Accounts-SSO contributors for the SignOn Wallet extension, and the Accounts-SSO, GNOME Keyring and freedesktop.org contributors for the underlying account and secret APIs. [KWallet](https://github.com/KDE/kwallet), [SignOn Wallet extension](https://github.com/KDE/signon-kwallet-extension), [Accounts-SSO](https://gitlab.com/accounts-sso), [Secret Service](https://specifications.freedesktop.org/secret-service/latest/).

Martijn Schmidt and the older KF5 OneDrive worker contributors, whose account manager credits Elvis Angelaccio, and Alberto Mardegan, named in the historical Ubuntu account-plugins source’s AUTHORS file. [KF5 OneDrive worker](https://github.com/martijn-schmidt/kio-onedrive), [Ubuntu account-plugins source](https://launchpad.net/ubuntu/+source/account-plugins).

## Colour vision: the switch and the two contrast fixes (queue row 68)

KWin's Colorblindness Correction effect, by Fushan Wen (2023), with its monochrome mode by Lea B., and fixes by Xaver Hugl, Vlad Zahorodnii, Liu Jie, Thomas Duckworth and Kai Uwe Broulik; its shader's README names daltonize.org as the source of its correction algorithm. KDE's Accessibility page in Plasma Desktop, whose colour section Nate Graham made clearer. [KWin](https://invent.kde.org/plasma/kwin), [Plasma Desktop](https://invent.kde.org/plasma/plasma-desktop).

The Oxygen colour schemes, the Oxygen team; Oxygen Dark in KDE's Oxygen by Filip Fila, and its readable active title by Benoit Marchand. Konsole's Breeze colour scheme, the Konsole developers, with Kurt Hindenburg as Konsole's maintainer. [Oxygen](https://invent.kde.org/plasma/oxygen), [Konsole](https://invent.kde.org/utilities/konsole).

The QPlatinum colour schemes, Zinjanthr0pus, whose texts the QPlatinum look now ships at a readable contrast. KColorScheme and KColorUtils of KDE Frameworks, whose rules for windows without focus the switch's variants follow. [KColorScheme](https://invent.kde.org/frameworks/kcolorscheme), [KGuiAddons](https://invent.kde.org/frameworks/kguiaddons).

The simulation of colour vision deficiencies by Gustavo M. Machado, Manuel M. Oliveira and Leandro A. F. Fernandes ("A Physiologically-based Model for Simulation of Color Vision Deficiency", IEEE TVCG 15(6), 2009), from the matrices on their page. The CIEDE2000 colour difference as Gaurav Sharma, Wencheng Wu and Edul N. Dalal set out its implementation (2005). The contrast ratio of the W3C's Web Content Accessibility Guidelines 2.2. The hues of Masataka Okabe and Kei Ito's colour-universal palette, from which the accessibility study's maps start. [Machado et al.](https://www.inf.ufrgs.br/~oliveira/pubs_files/CVD_Simulation/CVD_Simulation.html), [WCAG 2.2](https://www.w3.org/TR/WCAG22/).

## The edition's FFmpeg on deb-multimedia's 9.1, and Stereo HandBrake's stage made whole (queue rows 916 and 742b)

- **deb-multimedia** (Christian Marillat): the `ffmpeg-dmo` 10:9.1-dmo1 source package the edition's FFmpeg is now built on, and the x264, x265, HandBrake and Fraunhofer FDK AAC sources the HandBrake cohort's recipes start from.
- **FFmpeg** (LGPL-2.1-or-later / GPL-2.0-or-later): Fabrice Bellard, Michael Niedermayer and the FFmpeg developers for the 9.1 release; by name for the commits the rebase met: Romain Beauxis (23fccd657c, the MP3 padding fix deb-multimedia had carried), Lynne (16a4ce48c, the xfade slide wrap-around), Michael Niedermayer (e3d24a4a1 and bfba88103, the PGS object segment checks kept beside HandBrake's change), Ruonan (f3aa9ceb4, the obsolete OpenGL option) and lusoris (96b7f8281a, the hevc_nvenc SEI limit the edition carries).
- **xfade-easing** (MIT): Raymond Luckhurst (Scriptit UK), whose easing and extended transitions deb-multimedia carries and the edition keeps.
- **HandBrake** (GPL-2.0): Damiano Galassi, John Stebbins, galinart, hnsteyding and cubicibo for the FFmpeg fixes HandBrake 1.11.2 carries, imported into the edition's FFmpeg.
- **x264** (Loren Merritt, Fiona Glaser and contributors), **x265** (the MulticoreWare x265 contributors) and **Fraunhofer FDK AAC** (Fraunhofer IIS) for the libraries of the cohort.

## System Monitor's Overview fitted to the computer (queue row 182)

- **The page format and the program**: KDE's System Monitor, [plasma-systemmonitor](https://invent.kde.org/plasma/plasma-systemmonitor), by Arjen Hiemstra, David Redondo and the KDE contributors; its page manager, page files and Edit Pages dialog are what the presets of `sparky-stereo-systemmonitor` are written for, unchanged. Packaged in Debian by the Debian Qt/KDE Maintainers.
- **The sensors**: [ksystemstats](https://invent.kde.org/plasma/ksystemstats), whose GPU plugin is by Arjen Hiemstra and David Redondo (the AMD and Intel backends), with David Edmundson (the nvidia-smi process), Amir Maimon (more AMD sensors), Bernhard Friedreich (the cards' names) and Michael Bauer (more than one card), among the plugin's contributors in its history; and [libksysguard](https://invent.kde.org/plasma/libksysguard), the faces and the sysfs and lm-sensors sensors, by Arjen Hiemstra and the KDE contributors. The probe reads the same facts ksystemstats 6.7.4 reads, as its code reads them.
- **The words KDE already translated** (CPU, Memory, Swap, Disks, Networks, Applications, Overview, the sensor names and System Monitor's name) are KDE's translation teams' own, taken from plasma-systemmonitor 6.7.4 and ksystemstats 6.7.4.
- **lm-sensors' libsensors** (Frodo Looijaard, Merlin Hughes and the lm-sensors contributors), through which ksystemstats reads the amdgpu hwmon.
- **The proof**: [umockdev](https://github.com/martinpitt/umockdev) (Martin Pitt; Canonical Ltd.) records and replays a machine's sysfs for ksystemstats; AT-SPI (the GNOME accessibility stack, at-spi2-core) reads System Monitor's labels; KWin's fake input protocol drives the dialog the accessibility tree does not show.
- **Per-thread labels instead of the face grid**: libksysguard's FaceGrid face and FaceLoader (Arjen Hiemstra, 2021), read to find why a grid's cells share one configuration group; the presets use the faces' own sensor labels (`SensorLabels`) instead.
- **The titles measured**: [Pillow](https://python-pillow.github.io/) (Alex Clark and contributors; PIL by Fredrik Lundh) measures each title in its font; Noto Sans and Noto Sans CJK (Google, per Debian's fonts-noto-core and fonts-noto-cjk copyright files) are the fonts the sidebar draws.
- **The cards' names**: the [PCI ID Repository](https://pci-ids.ucw.cz/) (maintained by Albert Pool, Martin Mares and other volunteers, as pci.ids says), compiled into systemd's hardware database, from which udev gives ksystemstats a card's name.

## DriveSync, at home in KDE (queue row 299)

- **DriveSync**: the package `drivesync` is Rafael Tosta's [DriveSync](https://github.com/rafatosta/drivesync) (GPL-3.0-only; copyright Rafael Tosta Santos, per its README), built from commit 082e743ac3eb of its main branch with eight patches of the edition written in its own commit style on the fork branch `order299`, none sent. Its 298 vendored crates are credited by licence in the package's copyright file from each crate's own Cargo.toml and legal files; among them gtk4-rs and gtk-rs-core (the gtk-rs Project Developers), libadwaita-rs (Bilal Elmoussaoui), reqwest (Sean McArthur), rustls, rustls-native-certs and webpki-roots (the rustls project), ring (Brian Smith and the ring contributors), Tokio (the Tokio contributors), zbus (Zeeshan Ali Khan and the zbus contributors), secret-service-rs (Walther Chen and the contributors), rusqlite (the rusqlite developers), jsonwebtoken (Vincent Prouillet) and gettext-rs (Konstantin Salikhov, Alexander Batischev).
- **The specifications the integration follows**: the StatusNotifierItem and StatusNotifierWatcher interfaces (KDE's specification, published as a freedesktop.org draft) and com.canonical.dbusmenu (Canonical's libdbusmenu and its contributors), as Plasma's system tray reads them; the [Secret Service API](https://specifications.freedesktop.org/secret-service/latest/) (freedesktop.org, Stef Walter and Michael Leupold); the XBEL bookmark format with the freedesktop.org desktop-bookmarks extensions that KDE's KFilePlacesModel keeps in `user-places.xbel`; GLib's network monitor and its NetworkManager backend (the GLib contributors) for the metered state.
- **The KDE parts it lives beside**: KStatusNotifierItem and the kded StatusNotifierWatcher (KDE Frameworks and Plasma, the contributors named in their sources), Plasma's notification server, KDE Wallet's ksecretd (Valentin Rusu, Michael Leupold, George Staikos, Thiago Macieira, Alex Fiestas and the KDE developers, as its about data and source record; KF 6.32) and pam_kwallet (the KDE contributors), KIO GDrive (Elvis Angelaccio and the KIO GDrive contributors) and KAccounts (Alejandro Fiestas Olivares and the KDE contributors), read to say what an account signed in once in KDE could give DriveSync; GNOME Keyring (Stef Walter and the GNOME Keyring contributors), the Secret Service owner of the published image.
- **The proof without a Google account**: the stand-in of Google's endpoints follows Google's public references (Drive API v3 and v2, OAuth 2.0 for installed applications with PKCE, OpenID Connect) and DriveSync's own provider code; the RSA signatures are made with pyca/cryptography (the Python Cryptographic Authority); the session is the proof rig's (KWin's virtual output, ScreenShot2 and the window logger), AT-SPI (at-spi2-core, the GNOME accessibility stack) presses DriveSync's buttons by name.

## Spectacle and KPipeWire recording backport

**Khudoberdi Abdujalilov** wrote the [Spectacle audio controls](https://invent.kde.org/plasma/spectacle/-/merge_requests/549) and the [KPipeWire audio capture, alignment, mixing and encoder API](https://invent.kde.org/plasma/kpipewire/-/merge_requests/261).
**Nick Haghiri** supplied [encoder error reporting](https://invent.kde.org/plasma/kpipewire/-/commit/82be862).
**Kai Uwe Broulik** added [the sound notification](https://invent.kde.org/plasma/spectacle/-/merge_requests/571) and [the recording notification events](https://invent.kde.org/plasma/spectacle/-/merge_requests/596).
**Zhora Zmeykin** fixed [premature exit while starting a recording](https://invent.kde.org/plasma/spectacle/-/commit/7dd8f49a).
**Nate Graham** supplied [the recording menu's Kirigami import](https://invent.kde.org/plasma/spectacle/-/commit/c9ca75ab).
**John Veness** [kept the Recording tab visible when disabled](https://invent.kde.org/plasma/spectacle/-/commit/f1dcd3b7), and **Om Kate** [disabled the unsupported non-Wayland action](https://invent.kde.org/plasma/spectacle/-/commit/e19d586c).
**Zhongli Wu** fixed [PipeWire's format offer buffer sizing](https://invent.kde.org/plasma/kpipewire/-/commit/71ba11f).
**Harald Sitter** corrected [cursor compositing with an empty prior frame](https://invent.kde.org/plasma/kpipewire/-/commit/b2b2b96), and **CuriousJ Tuber** corrected [cursor bitmap copy size](https://invent.kde.org/plasma/kpipewire/-/commit/d5dbf35).

- **DriveSync takes its account from Online Accounts (rows 299 and 683, continuation)**: two more commits on the fork branch (the Online Accounts account through libaccounts-glib and the SignOn daemon, and its strings), none sent. They stand on the Accounts and SSO project: libaccounts-glib (Nokia Corporation and Canonical Ltd), signond and libsignon (Nokia, Intel and Canonical; maintained by Alberto Mardegan, as its copyright file records), signon-plugin-oauth2 (Nokia; Debian packaging by Diane Trout and the Debian maintainers) and signon-ui (Canonical, Alberto Mardegan); on KDE's KAccounts (Martin Klapetek, Aleix Pol, Alejandro Fiestas Olivares and the KDE contributors) and its Google entry in kaccounts-providers, added by Teo Mrnjavac (2013), with scopes by Daniel Vrátil (2013, 2020), Drive by Elvis Angelaccio (2017) and Drive removed by Nate Graham (2025, KDE bug 480779) after Google blocked KDE's client for it; on KIO GDrive (Elvis Angelaccio, Daniel Vrátil and the contributors) and LibKGAPI (Daniel Vrátil and the contributors), whose Drive v2 calls the stand-in answers; and on Debian's packages of all of them (Debian Qt/KDE Maintainers, Aurélien Couderc and Patrick Franz among the uploaders of kaccounts-integration and kaccounts-providers). The kaccounts-providers successor carries one patch on Debian's 4:26.08.2-1. The names "Online Accounts" in nine languages are KDE's own translations of the page (kaccounts-integration's desktop entry). Google's scope classes and verification rules are read from Google's public documentation (Drive API scopes, Gmail API scopes, Unverified apps, Verification requirements, Security Assessment, OAuth 2.0 for desktop apps, People API migration).

The saved WebDAV password probe exercises GVfs and GIO. Carlos Garcia Campos is credited in the [GVfs libsecret implementation](https://github.com/GNOME/gvfs/blob/27a0eb5b98157f260784d7ce880849a09ac18ed2/daemon/gvfskeyring.c). SDDM, Linux PAM, systemd, the QEMU, Dovecot, Radicale and aiosmtpd contributors supplied the real guest login and fixture components.

The credential carry uses the original Secret Service path in GNOME Keyring, credited to Stef Walter, and the implementation in KDE Wallet credited to Slava Aseev. Nicolas Fella contributed the KDE Wallet settings page that exposes the Secret Service preference. [GNOME Keyring](https://gitlab.gnome.org/GNOME/gnome-keyring/-/blob/8561976b6b4662330caeb16c921472a89e891ed1/daemon/dbus/gkd-dbus-secrets.c), [KDE Wallet](https://invent.kde.org/frameworks/kwallet/-/blob/v6.32.0/src/runtime/ksecretd/kwalletfreedesktopcollection.cpp), [KDE Wallet settings](https://invent.kde.org/utilities/kwalletmanager/-/blob/fa3274d6641295d7e8c2ef6075e919798c083cd7/src/kcm/ui/main.qml).

The freedesktop.org D-Bus maintainers provide the transient session service directory and the activation search order. The systemd maintainers provide the user-unit ordering and startup conditions. KDE's KWallet PAM contributors provide the native session unlock and its socket handoff. [D-Bus daemon manual](https://dbus.freedesktop.org/doc/dbus-daemon.1.html), [systemd unit configuration](https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html), [KWallet PAM](https://invent.kde.org/plasma/kwallet-pam).

Credential reuse is also checked with VideoLAN’s LibVLC and Secret Service keystore, and GnuPG Pinentry from g10 Code. [LibVLC dialog API](https://github.com/videolan/vlc/blob/3.0.x/include/vlc/libvlc_dialog.h), [VLC Secret Service keystore](https://github.com/videolan/vlc/blob/3.0.x/modules/keystore/secret.c), [GnuPG Pinentry](https://github.com/gpg/pinentry/blob/master/pinentry/pinentry.c).

The static activation comparison uses the systemd contributors' environment.d user-service configuration and the D-Bus contributors' ordered session service directories. The text-login comparison uses KDE Plasma Wallet PAM, KDE Wallet, GNOME Keyring and libsecret. The fixture exercises VideoLAN's installed libsecret keystore. [systemd environment.d](https://www.freedesktop.org/software/systemd/man/latest/environment.d.html), [D-Bus activation](https://dbus.freedesktop.org/doc/dbus-daemon.1.html), [KWallet PAM](https://invent.kde.org/plasma/kwallet-pam).

The wallet prompt capture uses the work of Stefan Weil, Ray Smith, Zdenko Podobny and the Tesseract contributors to read the dialog. Pillow supplies the image preparation built on Fredrik Lundh, Jeffrey “Alex” Clark and the Pillow contributors’ work. [Tesseract](https://github.com/tesseract-ocr/tesseract#about), [Pillow](https://pillow.readthedocs.io/en/stable/about.html).

The carry that waits for the person's answer (queue row 1031) listens for the Secret Service's own `Prompt.Completed` and `CollectionChanged` signals: in KDE Wallet's ksecretd, by **Slava Aseev** and the KDE Wallet contributors, and in GNOME Keyring, by **Stef Walter** and the GNOME Keyring contributors. It follows the pattern of KDE Wallet's own kwalletd6 Secret Service client by **Marco Martin**: `CollectionChanged`, then the collection's `Locked` property. The Secret Service specification is freedesktop.org's, by Stef Walter and Michael Leupold. The wallet session package and its first rig come from queue row 66's lane. [KWallet prompt](https://invent.kde.org/frameworks/kwallet/-/blob/v6.32.0/src/runtime/ksecretd/kwalletfreedesktopprompt.cpp), [KWallet Secret Service client](https://invent.kde.org/frameworks/kwallet/-/blob/v6.32.0/src/runtime/kwalletd/secretserviceclient.cpp), [GNOME Keyring unlock prompt](https://gitlab.gnome.org/GNOME/gnome-keyring/-/blob/51.1/daemon/dbus/gkd-secret-unlock.c), [Secret Service prompts](https://specifications.freedesktop.org/secret-service/latest/prompts.html).

The Android VR physics editor was written by Josip (jmiskovic) with his phywire library, immortalx74's lovr-ui and Paul Kulchenko's Serpent. The panel font comes from DejaVu and Bitstream Vera. Bjorn Swenson and the LÖVR contributors supply the engine. Its source preserves the licences and authors of Lua (PUC-Rio and Lua.org), the Open Dynamics Engine (Russell L. Smith and contributors), libccd (Daniel Fiser), msdfgen (Viktor Chlumský), stb (Sean Barrett and contributors), jsmn (Serge A. Zaitsev), simplex noise (Stefan Gustavson), and the embedded fonts and shaders. Khronos and its contributors provide glslang, Vulkan headers, the OpenXR loader, Android broker and hello_xr. The Android NDK and LLVM provide the C++ runtime. [Physics editor and dependencies](https://github.com/jmiskovic/lovr-phyedit), [LÖVR source and dependency records](https://github.com/bjornbytes/lovr/tree/v0.17.1), [DejaVu licence](https://dejavu-fonts.github.io/License.html).

Andrew Sumsion and the xrtransport contributors provide the guest and server. The host control uses the work of Monado, DisplayXR, KDE KWin, Mesa and Waydroid contributors. The Android XR Bridge and OVRPort contributors documented alternative Android compatibility paths. [xrtransport](https://github.com/xrtransport/xrtransport), [Waydroid](https://github.com/waydroid/waydroid), [Android XR Bridge](https://github.com/Android-XR-Bridge/AXRB), [OVRPort](https://github.com/Android-XR-Bridge/OVRPort).

The Waydroid session abort was traced through the D-Bus reference library and its main-loop integration, maintained by Simon McVittie, David King and the freedesktop.org D-Bus contributors. Dharma's 2015 report (freedesktop.org bug 90610, now dbus issue 128) describes the same pending-call timeout race. The session code is Erfan Abdi's and the Waydroid contributors'; dbus-python, which vendors dbus-gmain, and PyGObject are their contributors'; libgbinder is Slava Monich's (Jolla). The evidence came from CPython's faulthandler, glibc's malloc checks, gdb and valgrind, all their contributors' work, with Debian's debug symbol archive. [dbus issue 128](https://gitlab.freedesktop.org/dbus/dbus/-/work_items/128), [dbus-python](https://gitlab.freedesktop.org/dbus/dbus-python), [libgbinder](https://github.com/mer-hybris/libgbinder).

The frozen container behind a "slow" framework command was read from Erfan Abdi's Waydroid suspender in Android's power manager ("Power: Add proper suspender", 2021-09-12), from the AOSP and LineageOS power manager and settings defaults it builds on, and from Waydroid's container manager and hardware service, all the work of the Waydroid, LineageOS and Android Open Source Project contributors, with LXC's freezer by the LXC contributors. [Waydroid](https://github.com/waydroid/waydroid), [LXC](https://github.com/lxc/lxc).

The physics editor's start-up abort was fixed with the technique Vadim Peretokin (vadi2) measured and proposed for Mudlet's bundled Lua 5.1 on Android: build the Lua target at `-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=1`, which removes only the two size-0 checks in the collector and keeps every real one. rhakka303 met the same abort in Hypdroid's Lua. Lua is PUC-Rio's (Roberto Ierusalimschy, Luiz Henrique de Figueiredo and Waldemar Celes); bionic's FORTIFY and the NDK are the Android Open Source Project's; the image was read with e2fsprogs' debugfs (Theodore Ts'o and contributors). [Mudlet/Mudlet#12914](https://github.com/Mudlet/Mudlet/pull/12914), [Mudlet/android#6](https://github.com/Mudlet/android/pull/6), [Hypdroid#37](https://github.com/rhakka303/Hypdroid/pull/37).

Since kit 9 the editor runs on LuaJIT, LÖVR's default Lua, by Mike Pall and the LuaJIT contributors (MIT), carried as LÖVR's deps/luajit; its error screen, which LÖVR draws at a fixed distance, served as the witness of the runtime's depth rule. [LuaJIT](https://luajit.org/).

## Bluetooth between two computers: pairing by a person, sound by choice (queue row 990)

The fix and its rig build on these people's work; names are as each project's own records give them.

- **KDE Connect** ([invent.kde.org/network/kdeconnect-kde](https://invent.kde.org/network/kdeconnect-kde), GPL-2.0-only or GPL-3.0-only): Albert Vaca Cintora and the KDE Connect contributors. Its Bluetooth backend is Saikrishna Arcot's link provider (2016), Matthijs Tijink's connection multiplexer (2018, 2019) and Rob Emery's asynchronous provider (2025). Carried as upstream's own commits: Rob Emery's [395e03080](https://invent.kde.org/network/kdeconnect-kde/-/commit/395e030807583dbd955f01118fea33314f12605c) (disable stops the provider) and [1254d1695](https://invent.kde.org/network/kdeconnect-kde/-/commit/1254d16959a74ecf318aeab5da305992a81d791f) (a provider by its display name), and Albert Vaca Cintora's [81ef7629e](https://invent.kde.org/network/kdeconnect-kde/-/commit/81ef7629eaafcf4fce54b967bf9b0c1d10101c6e) (security flags on outgoing connections, backported). The reporters of [KDE bug 525160](https://bugs.kde.org/show_bug.cgi?id=525160) traced the RFCOMM server's security level through Qt and the kernel.
- **bluedevil** ([invent.kde.org/plasma/bluedevil](https://invent.kde.org/plasma/bluedevil), GPL-2.0-or-later): Alejandro Fiestas Olivares, Eduardo Robles Elvira, UFO Coders and David Rosca wrote the agent whose requests now say who asks and what accepting grants.
- **BlueZ** ([bluez.org](https://www.bluez.org), GPL-2.0-or-later): Marcel Holtmann, Luiz Augusto von Dentz, Intel Corporation and the BlueZ contributors; Chengyi Zhao wrote the policy fallback ([f3f03d7](https://git.kernel.org/pub/scm/bluetooth/bluez.git/commit/?id=f3f03d728542f76599385cf82348ba4f87264dcc)) the edition narrows for computers. BlueZ's emulator (`btvirt`, `btdev`, Marcel Holtmann and Intel Corporation) is the rig's air.
- **PipeWire and WirePlumber** (MIT): Wim Taymans, George Kiagiadakis, Collabora and their contributors wrote the Bluetooth monitor, the codec order and `device.profile.priority.rules` (find-preferred-profile.lua) the edition's profile order for computers uses.
- **Qt Connectivity** (The Qt Company and the Qt contributors): the Bluetooth sockets, server and service discovery KDE Connect uses.
- **QEMU** (Fabrice Bellard and the QEMU contributors): the guests, their serial ports and the restricted user networking of the rig.
- **Debian**: the Debian Bluetooth Maintainers and Nobuhiro Iwamatsu (bluez), the Debian Qt/KDE Maintainers with Aurélien Couderc, Patrick Franz, Scarlett Moore and Benxi Yang (bluedevil and kdeconnect), whose source packages the edition's builds extend.

## A phone's location for the desktop through KDE Connect (queue row 797)

- **Daniels Šatcs** wrote the geolocation plugin the edition carries: [kdeconnect-kde merge request 1032](https://invent.kde.org/network/kdeconnect-kde/-/merge_requests/1032) (open, its head babf3970 of 24 October 2026, carried unchanged in its added lines) and the phone's half, [kdeconnect-android merge request 529](https://invent.kde.org/network/kdeconnect-android/-/merge_requests/529), whose packet form the rig's stand-in phone follows (its `GeolocationPlugin` and `NmeaTools`). His merged [merge request 1029](https://invent.kde.org/network/kdeconnect-kde/-/merge_requests/1029) makes a dropped link known sooner. The reviewers whose requests shaped the merge request's form are in its threads, which need an account to read; they are not named here until those threads are read.
- **Albert Vaca Cintora** and the KDE Connect contributors: the protocol, the LAN link and the pairing the stand-in phone speaks.
- **GeoClue** (Zeeshan Ali (Khattak) and the GeoClue contributors, credited above): its network NMEA source finds the plugin through **Avahi** (the Avahi developers, Lennart Poettering and Trent Lloyd among them, as Debian's copyright record names them) and turns the sentences into a position.
- Row 796's rig (the GeoClue rows, the NMEA feeder and its plans, the watcher) and row 769's (the Weather Report placed from GeoClue, the BBC's recorded answers) are the base of the proof; the BBC's locator and weather answers for London were recorded once from BBC Weather's own service.

## Reading a computer's startup

The **systemd contributors** supply the monotonic phase timestamps, logind session records, journal and full boot plot.
The **KDE Plasma Workspace**, **Plasma Login Manager**, **KInfoCenter**, **System Settings**, **KCMUtils** and **Kirigami** contributors supply the session readiness records and settings framework.
The **Qt Quick contributors** supply the greeter frame timing reference.
The **QEMU contributors** supply the guest and monitor used to read the startup.

**İbrahim Hakkı Ergin** gives the idea of a service-description catalogue through [Pardus Boot Analyzer](https://github.com/06ergin06/pardus-boot-analyzer).
**Ninso112** supplies another point of comparison through [bootwhy](https://github.com/Ninso112/bootwhy).
**u/Megame50** explained how the systemd job list can be mistaken for the time a person waits in the r/linux post “systemd-analyze blame doesn't say what you think it does.”

## The edition's PipeWire on Debian's 1.6.12-1, with the AAC codec and Kamoso following it (queue row 935)

Names are as each project's own records give them.

- **PipeWire** ([pipewire.org](https://pipewire.org), MIT): Wim Taymans and the PipeWire contributors wrote the GStreamer adapter (`src/gst/gstpipewireformat.c`) our multiview patch extends, the installed JACK examples our second patch keeps on their PipeWire library, the Bluetooth monitor and codec loader, and the AAC plugin the edition builds. The 1.6 branch's commits under our patch were read and kept: Wim Taymans's resolution bounds ([e98f04b9](https://gitlab.freedesktop.org/pipewire/pipewire/-/commit/e98f04b9), from 5744224b on main) and Viorel Cernateanu's format conversion and enumeration work with its new test `test-gstpipewireformat.c` (f7623429, 90ddb7e6, 04f0d3ff, e5789049 on the 1.6 branch; 18244c97, 44d824ef and c5cf6fad on main). Read on main and not in 1.6.12: Sergey Ilinykh's unrestricted resolution values (80762c43), Michael Olbrich's parsed JPEG and H.264 caps (4ce8f2ff), and the AAC work by Nils Schimmelmann (a separate FDK backend, a FAAC/FAAD backend, a one-block clamp in the encoder, MPEG-4 AAC LC preferred) and Alexandr (the adaptive bitrate kept within the negotiated one).
- **Debian**: the Utopia Maintenance Team with Jeremy Bicha and Dylan Aïssi package PipeWire; Dylan Aïssi signed every upload from 1.6.9-2 to 1.6.12-1 (the `-extra` packages of 1.6.11-1, 1.6.12's CVE fix), and Agathe Porte imported and rebased the upstream fix for CVE-2026-14330 that 1.6.9-2 and 1.6.12-1 carry.
- **FDK AAC**: the Fraunhofer FDK AAC Codec Library for Android, Copyright Fraunhofer-Gesellschaft zur Förderung der angewandten Forschung e.V.; packaged for deb-multimedia as fdk-aac by Christian Marillat, whose `libfdk-aac2` the codec links.
- **Kamoso** ([invent.kde.org/multimedia/kamoso](https://invent.kde.org/multimedia/kamoso)): Aleix Pol and Álex Fiestas, as the release's AUTHORS names them, with the Kamoso contributors; its published camera is what the adapter patch carries.
- **Doxygen** (Dimitri van Heesch and the Doxygen contributors): the snippets and source pages of pipewire-doc, whose inputs the recipe now keeps as written.

## Desktop windows in a tracked 3D scene (row 1092, milestone 1)

The first build of a tracked room that shows the desktop's own windows rests on the work of these projects; names are as each project's own records give them.

- **KWin** (KDE): the window thumbnail that draws a window into a texture, by **Martin Gräßlin**, **David Edmundson** and **Vlad Zahorodnii**; the Qt Quick scene effects, by **Vlad Zahorodnii**; the Wayland seat through which the pointer reaches a window, by **Martin Gräßlin**, **David Edmundson** and **Vlad Zahorodnii**; and every KWin contributor.
- **kdeplasma-addons** (KDE): the Qt Quick 3D Desktop Cube, by **Vlad Zahorodnii**, the path such a scene follows.
- **KWin's "VR Mode" draft** (merge request 8671), by **Stanislav Aleksandrov**: windows as textured surfaces imported from their own buffers, and a ray's point turned into pointer events through an input device of KWin's.
- **xrdesktop** (Collabora Ltd.: **Lubosz Sarnecki**, **Christoph Haag**, with **Manas Chaudhary** and **Remco Kranenburg**), its **KWin effect** and **wxrd** (Collabora Ltd. and Status Research & Development GmbH).
- **Stardust XR**, by **Nova King**; **Safespaces**, by **Bjorn Stahl**; **Simula**, by SimulaVR; **WayVR** (formerly wlx-overlay-s), by **galister** and **oo8dev**.
- **Monado**, by Collabora, Ltd. and the Monado contributors; **DisplayXR**, by The DisplayXR Project and **David Fattal**.
- **The OpenXR Specification**, by the Khronos Group.
- **CardboardXR**, by **brenpoly**.
- **Qt Quick 3D**, by The Qt Company and the Qt contributors: the cameras, the picking and the textures drawn from Qt Quick items.

## The edition's Wine on Debian's 11.0 (queue row 609)

- **Wine** ([winehq.org](https://www.winehq.org), LGPL-2.1-or-later): Alexandre Julliard and the Wine developers, whom Wine 11.0's release notes credit through its [AUTHORS](https://gitlab.winehq.org/wine/wine/-/raw/wine-11.0/AUTHORS) file; their 11.0 completes the new WoW64 mode, gives the X11 driver its client surfaces and the EGL backend, and gives the evdev backend its gamepad layout, which our ported patches build on.
- **Debian**: the Debian Wine Party, with its uploaders Michael Gilbert and Stephen Kitt, packages Wine; Boyuan Yang made the uploads from 10.0~repack-12.1 to 11.0~repack-1, which carry what our 10.0 packaging had added (the prefix-aware loader choice, the public `wineserver`, the temporary directory fix) and are the base of our 11.0. Michael Gilbert wrote Debian's temporary directory patch that the 12.2 fix completes.
- **Tomasz Pakuła**: the idea of Wine merge request 9853 (the kernel's EV_BTN event in winebus), which our input patch follows, beside his EV_BTN kernel series.
- **The X Record extension** (Record Extension Protocol Specification, X Consortium Standard): Martha Zimet (Network Computing Devices), edited by Stephen Gildea (X Consortium); its rule that several intercepted requests may come in one reply is what the row's wire recorder had missed.
- **Xlib, C Language X Interface** (X Consortium Standard, X11R7.7): James Gettys and Robert W. Scheifler, with Chuck Adams, Vania Joloboff, Hideki Hiura, Bill McMahon, Ron Newman, Al Tabayoyon, Glenn Widener and Shigeru Yamada, as its title page names them; its `XFlush` clause is why the destroy of a declared child is flushed at once.
- **The Vulkan specification** (The Khronos Group, Vulkan 1.3): its rule that a present may fail when the native surface and the presented image no longer have the same size explained the frame the port lost after a resize.
- **The Composite extension** (Composite Extension protocol, version 0.4, xorgproto): Keith Packard and Deron Johnson; its rule that only one client may redirect a window with Manual updates explained the Access error between Wine's offscreen redirection and KWin's redirection of a declared child.

## The frozen picture after a size change, traced and fixed (row 1034, continuation 12)

- **PipeWire** ([pipewire.org](https://pipewire.org), MIT): **Wim Taymans** wrote the link and node code (`src/pipewire/impl-link.c`, `impl-node.c`, "Copyright © 2018 Wim Taymans") whose result routing the edition's patch 0003 changes, and with the PipeWire contributors the client-node module, the buffer negotiation and the daemon's debug log that showed the cause; read at the 1.6.9, 1.6.12 and master sources.
- **KPipeWire** (KDE, LGPL): **Aleix Pol Gonzalez**, **David Edmundson** and the KPipeWire contributors' source stream (`PipeWireSourceStream::handleFrame`, by its git log), whose report of buffers without memory this row adds.
- **KRdp** (KDE, LGPL): **Arjen Hiemstra**, **David Edmundson** and the KRdp contributors' video stream and its encoder generations (`src/VideoStream.cpp`, by its git log), on which the told restart sits.

## A MacBook install's smaller findings (row 667, 2026-12-09)

- **thermald at the first start**: sparky-stereo-hardware 0.1.54 installs Debian's thermald (the Intel Thermal Daemon, intel/thermal_daemon: Intel Corporation, with Srinivas Pandruvada as its upstream contact; packaged for Debian by Canonical Ltd, Colin Ian King and Lucas de Castro Borges, as its copyright file names them) once on an Intel machine. The metered check reads NetworkManager's `Metered` property (The NetworkManager Team); the unit follows the shape of Debian's `apt-daily-upgrade.service` (the APT team) for a dpkg run that must not be killed.
- **command-not-found's games**: command-not-found by Zygmunt Krynicki, Michael Vogt and Julian Andres Klode (its Debian copyright file); Julian Andres Klode's `use-contents.patch` (2023-01-20) points its update hook at apt's Contents files, which upstream's Contents parser in `creator.py` reads. The edition's patch only adds a folder to that parser's list and records the list in the index's metadata.
- **The empty-index problem**: the apt hook runs after command-not-found's own `50command-not-found` hook (same authors).
- **isight-firmware-tools' rule (a Debian report prepared, not sent)**: isight-firmware-tools by Étienne Bersac, Ronald S. Bultje and Johannes Berg (its AUTHORS file), packaged for Debian by Nobuhiro Iwamatsu and the Debian Mactel team; the 1.6-4.3 upload that moved it from CDBS to dh is Alexandre Detiste's. `udevadm verify` is systemd's (the systemd project).
- **The keyboard light's measure**: PowerDevil's profile settings (`PowerDevilProfileSettings.kcfg`, the PowerDevil authors, KDE), generated with KConfig's `kconfig_compiler_kf6` (KDE Frameworks).

## Stereo Variety, the wallpaper slideshow that comes enabled (rows 677, 676 and 980, 2026-12-09)

- **Variety**: Peter Levi and James Lu (Variety's `AUTHORS` and `pyproject.toml`) and its contributors; the edition's changes are on the fork Sparky-OS/variety, branch order677, over the stereo3d branch. Upstream records read for the four subjects, none carried (no commit exists): issue #760 (metered networks), #374 (offline mode), #480 (the "Filtering too strict?" popup, Peter Levi's answer), #193 (the GExiv2 `path` TypeError, with avysk's trace of 2023-01-31), pull request #611 by guss77 (only set Plasma's wallpaper where the type is Image, merged 2023-10-18, kept), and commit 14abab1 by Martin Gansser (newer GExiv2 versions, already in the base).
- **The metered state**: GLib's NetworkManager network monitor (`gio/gnetworkmonitornm.c`, Red Hat, Inc. and the GLib authors) is what Stereo Variety reads; Qt's NetworkManager backend of QNetworkInformation (The Qt Company Ltd.) and Discover's notifier (`DiscoverNotifier.cpp`, Aleix Pol Gonzalez) were read for KDE's own mapping of NetworkManager's guess values.
- **The metadata write**: gexiv2 by Mike Gemuende, the Software Freedom Conservancy, Robert Park, Alan Pater, Roman Lebedev, Emmanuele Bassi and others (its Debian copyright file); Stereo Variety does the steps of gexiv2's former Python override (`GExiv2.py`) itself.
- **The rig**: the stand-in NetworkManager (`stereo-proof-rig/scripts/google-standin/fake-nm.py`), the tray reader (`by-the-clock/sni.py`) and the AT-SPI helper (`google-standin/atspi.py`) of earlier rows; KDE Plasma, KWin and Plasma Welcome (KDE), Debian's desktop-base and the wallpaper packages of KDE, SparkyLinux (Paweł Pijanowski) and the edition, whose pictures the folder rule sorts.

## Stereo Image on every desktop, and the pairs by wallpaper type (rows 677 and 676, continuation 2, 2026-12-10)

- **Plasma's Image wallpaper** ([plasma-workspace](https://invent.kde.org/plasma/plasma-workspace), `wallpapers/image`): the size rule by which Stereo Image now finds a package's pair at any screen size is Plasma's own (`plugin/finder/packagefinder.cpp`, by **Paolo Capriotti** and **Fushan Wen**); the type whose settings a desktop carries to Stereo Image is by **Fushan Wen**, **Paolo Capriotti**, **Marco Martin**, **David Redondo**, **Vlad Zahorodnii**, **Kai Uwe Broulik**, **Sebastian Kügler**, **Petri Damsten**, **Julius Zint** and others named in its sources (Dan Leinir Turthra Jensen, Aurélien Gâteau, Antonio Larrosa, Alexis Ménard, Aaron Seigo).
- **Plasma's scripting and its desktop layout** (plasma-workspace's `shell/scripting`, KDE): `desktops()`, `wallpaperPlugin`, `currentConfigGroup`, `readConfig` and `writeConfig`, used by the look's layout for a new account and by the move's Repair.
- **The marks the eye order is read from**: the PNG Extensions' `sTER` chunk (PNG Development Group, PNG Extensions 1.4.0, section 3.6), the JPS convention's descriptor, CIPA DC-007 (Multi-Picture Format: the Disparity type), Variety's own word in the picture's XMP (Peter Levi and James Lu's Variety, the edition's fork); the layer that reads them is stereo-layer (Daniel Ramos).
- **The problems engine** through which a move that cannot be made is kept and repaired: sparky-stereo-problems (Daniel Ramos).

### Desktops Plasma makes after the first login, and Variety's notice (rows 677 and 676, continuation 3, 2026-12-10)

- **libplasma** ([libplasma](https://invent.kde.org/plasma/libplasma), `src/plasma/containment.cpp`, `private/containment_p.cpp`, `corona.cpp`): where a containment takes its wallpaper type (`Containment::restore`, `ContainmentPrivate::configChanged`, the default `org.kde.image`) and where a new containment is announced (`containmentCreated`); read, not changed. The files name **Aaron Seigo**, **Ménard Alexis**, **Chani Armitage**, **Marco Martin**, **Matt Broadstone** and **Riccardo Iaconelli**.
- **Plasma's shell** ([plasma-workspace](https://invent.kde.org/plasma/plasma-workspace), `shell/shellcorona.cpp`): the edition's plasma-workspace 4:6.7.4-2+stereo3d15 gives a desktop Plasma creates the wallpaper type the global theme's defaults name, in ShellCorona beside its `defaultContainmentPlugin()`; the file names **Aaron Seigo**, **Sebastian Kügler**, **Ivan Čukić** and **Marco Martin**. Its test is a case of Plasma's own shell test (`shell/autotests/shelltest.cpp`, by **Marco Martin**), which needs the shell of **Plasma Nano** (plasma-nano, KDE, by **Marco Martin**) as upstream's CI does.
- **Upstream records read** before the change: libplasma's and plasma-workspace's default branches (no wallpaper default outside the constant), merge requests plasma-workspace !6171 (closed) and !1784 (merged), and KDE bugs 418027, 487816 and 341143; none carries this change.
- **Variety's notice** names every wallpaper type Variety can change (Peter Levi and James Lu's Variety, the edition's fork Sparky-OS/variety, branch order677-later-desktops); the types' names are the plugins' own names as Plasma shows them, and the nine translations of the sentence and of its "or" are the lane's drafts, in Variety's own catalogues.

### Desktops made later, continued: the type without condition, the problem said, the icons' arrangement; a flat picture on Stereo Image (rows 677 and 676, continuation 4, 2026-12-10)

- **Plasma's scripting** (plasma-workspace, `shell/scripting/applet.cpp`, its file naming **Aaron Seigo**): `writeConfig` through an applet's configuration scheme, the way the shell's change writes the settings a global theme names into a desktop it creates.
- **Folder View** (plasma-desktop, `containments/desktop`): its `arrangement` entry (`package/contents/config/main.xml`), copied into the shell test's fixture containment, and the folder model and positioner its files name (**David Faure**, **Fredrik Höglund**, **Rafael Fernández López**, **Marco Martin**, **Eike Hein**). Read in the upstream search: plasma-desktop merge requests !4032 by **Daniel Pflager** and !4104 by **Christoph Wolk** (the arrangement's labels in Plasma 6.8; the values unchanged).
- **The problems engine** the shell tells a missing wallpaper type through: sparky-stereo-problems (Daniel Ramos), loaded as KWin's own colour notices load it (the KWin patches of row 688).
- **The stereo layer** (stereo-layer 1.24.0, Daniel Ramos): `Stereo::Picture::load()`, its decision order and `detectAnaglyph()`, read and probed to find why an account's flat picture became a pair on a 3D output.

### A flat picture stays flat where the person did not ask for 3D (rows 677 and 676, continuation 5, 2026-12-10)

- **The stereo layer's options** (stereo-layer 1.24.0; `src/quick/Enable3DAction.qml`, `src/quick/FileChoiceMenu.qml` and `src/quick/filechoice.cpp` carry "SPDX-FileCopyrightText: 2026 Daniel Campos Ramos"): Stereo Image's settings page uses the layer's own "Enable 3D" switch and "3D Input Format" menu as they are, and its per-file store (`stereo_policy_file_choice`, libstereo-policy). `Stereo::Picture::load()` is what the wallpaper's decision program (`stereo-decision`) and the look's move ask, never a rule of ours.
- **Variety** (Peter Levi and James Lu, Variety's `AUTHORS` and `pyproject.toml`; the downloaders changed carry "Copyright (c) 2012, Peter Levi"): a picture of a flat source is saved with the word `mono` through Variety's own `Util.write_metadata` (the file's metadata, or its sidecar), in `DefaultDownloader.save_locally`; the edition's fork Sparky-OS/variety, branch order677-flat-stays-flat.
- **The worked example's pictures** are drawn by the rig (`make-flat-pictures.py`), no photograph of anyone's.

### The move's flat look for one picture, Variety's word for earlier downloads (rows 677 and 676, continuation 6, 2026-12-10)

- **Variety** (Peter Levi and James Lu, Variety's `AUTHORS` and `pyproject.toml`): the once-only word for earlier downloads goes through Variety's own records (`Util.read_metadata`, the sidecar `FILE.metadata.json` its `Util.write_metadata` falls back to), its download folder's marker (`.variety_download_folder`, `VarietyWindow.prepare_download_folder`) and its kept settings (`Options`, as its notices' marks are kept); the edition's fork Sparky-OS/variety, branch order677-flat-stays-flat.
- **Plasma's Image wallpaper** (plasma-workspace `wallpapers/image`, the base of Stereo Image; `ImageStackView.qml` and `main.qml` carry "SPDX-FileCopyrightText: 2013 Marco Martin", "2014 Sebastian Kügler", "2014 Kai Uwe Broulik"): each picture the image stack shows gets its own "Enable 3D" there.

### The picture that went back after Variety's start; a patch without upstream's key line (rows 677 and 676, continuation 7, 2026-12-10)

- **Variety** (Peter Levi and James Lu, Variety's `AUTHORS`; the code is upstream's, unchanged on its master `7c86c89`): the start's refresh (`reload_config`), `do_set_wp`'s `throttle` (`Util.throttle`, trailing call) and `load_history` read to find why a picture set while Variety starts is undone; the edition's fork Sparky-OS/variety, branch order677-settings-revert. Upstream's tracker searched (varietywalls/variety issues and pull requests): no report of this race.
- **Plasma's wallpaper settings** (plasma-workspace `kcms/wallpaper/wallpapermodule.cpp`, `shell/shellcorona.cpp` `setWallpaper`, `shell/scripting/applet.cpp`) read and traced to rule them out.

## "Mount this folder…" on a network folder Dolphin shows (row 681, 2026-12-10)

- **The plugin and its helper live in [kio-extras](https://invent.kde.org/network/kio-extras)** (Alexander Neundorf, Harald Sitter, Méven Car and the kio-extras developers, as its sources name them); KIO's `KAbstractFileItemActionPlugin`, `KFileItemActions`, `KIO::StatJob` and `KPasswdServerClient` are KDE Frameworks' [KIO](https://invent.kde.org/frameworks/kio) (the KIO authors); the password dialog is KIO's own password server's.
- **The mount is [rclone](https://rclone.org/)'s** (Nick Craig-Wood and the rclone contributors), packaged for Debian by the Debian Go Packaging Team; the FUSE mount goes through [libfuse](https://github.com/libfuse/libfuse)'s `fusermount3` (Miklos Szeredi, Nikolaus Rath and the libfuse contributors).
- **Places lists rclone's mounts** through [Solid](https://invent.kde.org/frameworks/solid)'s fstab backend: `fuse.rclone` added by **Baltazár Radics** (solid merge request 186).
- **Read and measured, not carried:** [kio-fuse](https://invent.kde.org/system/kio-fuse) by **Fabian Vogt** and **Alexander Saoutkin**, with the stable path by **Harald Sitter** (merge request 86), automount by **Chinmoy Pradhan** (90, and the open 91 and solid 276), **Joshua Howard** (95), **Solom Tamawy** (92) and **Méven Car**; KIO's `FuseMountJob` by **Ramil Nurmanov** with Méven Car; KDE's work item "Improve Network Shares Experience" (kde-linux#668, Harald Sitter); [Smb4K](https://invent.kde.org/network/smb4k) by **Alexander Reinholdt**; [cifs-utils](https://wiki.samba.org/index.php/LinuxCIFS_utils) (the Samba team and the cifs-utils contributors); sshfs (the libfuse project); davfs2 (Werner Baumann); KIO merge requests 2484 and 2485 by **Frank Gehann**; the wish in KDE bug 519086.
- **The kernel's route (continuation 1)** runs through [polkit](https://github.com/polkit-org/polkit)'s pkexec (the polkit authors; Debian's copyright record names Red Hat, Antoine Jacoutot, Andrew Psaltis and Google among its holders) and KDE's polkit-kde-agent (the Plasma developers), Samba's kernel client through [cifs-utils](https://wiki.samba.org/index.php/LinuxCIFS_utils)' `mount.cifs` and its `PASSWD_FD` (Andrew Tridgell, Steve French, Jeff Layton and the cifs-utils contributors, as its copyright record names them) and NFS through nfs-utils' `mount.nfs` (the nfs-utils contributors); the mount moved by its descriptor uses the Linux kernel's `open_tree` and `move_mount` (the kernel's new mount API).
- **rclone's SFTP, WebDAV and FTP backends** (Nick Craig-Wood and the rclone contributors) mount the other kinds; KIO's sftp worker in kio-extras and [libssh](https://www.libssh.org/) (Aris Adamantiadis, Andreas Schneider and the libssh contributors, as its copyright record names them) are what KIO itself uses; the known_hosts line libssh cannot read is reported as issue 378 on libssh's GitLab.
- **The rig's servers:** [Samba](https://www.samba.org/) (the Samba Team), OpenSSH (the OpenBSD project), the Linux kernel's NFS server and nfs-utils (Steve Dickson and the nfs-utils contributors), rclone's WebDAV server, [vsftpd](https://security.appspot.com/vsftpd.html) (Chris Evans, as its copyright record names him).

**The panel's opacity in the edition's looks** (queue row 685): the panel view and its opacity modes are Marco Martin's ([plasma-workspace](https://invent.kde.org/plasma/plasma-workspace), `shell/panelview.cpp`), and the panel settings' Opacity choice names Niccolò Venerandi (plasma-desktop, `PanelConfiguration.qml`); a Plasma style turns that choice on through libplasma's theme settings ([libplasma](https://invent.kde.org/plasma/libplasma), `theme_p.cpp`: Aaron Seigo and Marco Martin). The one-time update for existing accounts rides on Plasma's own update scripts for the desktop shell and its scripting (`shell/scripting`: Aaron Seigo, with the configuration objects by Sebastian Kügler and Aaron Seigo; `shellcorona.cpp`: Aaron Seigo, Sebastian Kügler, Ivan Čukić and Marco Martin). Kubabbar Glass's and Kubabbar Glass 9's new default layouts are KDE's Breeze layout, by the KDE community, with each panel made translucent; the look-and-feel fallback that gave them that layout before is by Aaron Seigo and Sebastian Kügler (`shell/packageplugins/lookandfeel`). The contrast rule is WCAG 2.2's (W3C), 1.4.3.

**The panel's opacity, continuation 1** (queue row 685): a panel whose opacity was never set takes the look's default in the edition's plasma-workspace, beside the later-desktops reading of rows 677 and 676; the scripting fix carried is **Luis Bocanegra**'s (plasma-workspace 0c85cad8, merge request 6938, cherry-picked by **Nate Graham**). What KWin can do to the backdrop behind a panel was read in KWin's blur effect (`src/plugins/blur`: **Fredrik Höglund**, **Philipp Knechtges**, **Alex Nemeth**), with the history of its contrast pass by **Vlad Zahorodnii** (21f9e7d89d, a12953b63d) and **Marco Martin** (e039d6c48d). **Yuma Kakei**'s open merge request 7256 (a panel's translucent background scaled per panel) was read, not carried.

## The MP4 `st3d` box in craft-libs (row 232, 2026-12-11)

- **The reader sits in [craft-libs](https://github.com/storytold/craft-libs)'s `craft-media`** (MIT OR Apache-2.0), in the sample-entry code FilmCraft's ISO BMFF crate gave it, moved there by **aiongg** (pull request 182) and laid out as it is today by **FredApps**; it follows the read-once rule and the test pattern of **Christopher Linnett**'s Dolby Vision reader (pull request 1988) and **Dylan M. Taylor**'s `logs` box (pull request 840).
- **The move of FilmCraft's 3D marks into craft-libs** was pointed out by **whatever-industries**, whose format audit (storytold/filmcraft#5730) and answer on storytold/filmcraft#500 placed the `st3d` box in `craft-media`.
- **The box is Google's**, from the Spherical Video V2 RFC in google/spatial-media; the document names no authors, its history names **Dillon Cower**, **Robert Suderman**, **Vittorio Giovara**, **Aaron Colwell**, **Francois Cartegnie** and **sk-gg** (the right-left mode). Its injector, spatialmedia, was read to learn which values it writes.
- **The proof files** were written by [FFmpeg](https://ffmpeg.org/) (the FFmpeg developers; Debian's 7.1.6 and 9.1 packages, run and not read, as craft-libs' clean-room rule asks).

## Extreme Tux Racer through SFML and GLX

* [Extreme Tux Racer](https://sourceforge.net/projects/extremetuxracer/), Steven Bell, Kristian Picon, Nicosmos, R. Niehoff, Marko Lindqvist and pkeus in [AUTHORS](https://svn.code.sf.net/p/extremetuxracer/code/trunk/AUTHORS).
* Jasmin F. Patry for Tux Racer and the Bunny Hill and Twisty Slope courses, Volker Stroebel for PlanetPenguin Racer, Ulrich Thatcher for the quadtree and the Debian Games Team and Markus Koschany for [the Debian package](https://tracker.debian.org/pkg/extremetuxracer) and James Cowgill for its SFML 3 port.
* [SFML](https://www.sfml-dev.org/), Laurent Gomila and the SFML team, for the window, input, clock and drawing interface. [Mesa](https://www.mesa3d.org/) and [X.Org](https://www.x.org/) for GLX and the X11 child window.
* [Qt](https://www.qt.io/) and KDE's [KScreen](https://invent.kde.org/plasma/libkscreen) for the display mode, font support and settings dialog.

## Luanti's own stereo pair, measured

* [Luanti](https://github.com/luanti-org/luanti) (LGPL-2.1-or-later): Perttu Ahola (celeron55) and the Luanti contributors. Its stereo modes, from the files' history: Vitaliy Lobachevskiy (numzero) for the rendering engine and its stereo cores, Dmitry Kostenko (x2048) for the render pipeline, otdav33 for cross view, SmallJoker for the strength's limits, Gregor Parzefall (grorp) for the pipeline's depth textures and sfan5.
* [Irrlicht](https://irrlicht.sourceforge.io/), Nikolaus Gebhardt and its contributors, whose engine Luanti carries.
* The Debian Games Team, with Travis Wrightsman, Martin Quinson, Markus Koschany and Dominik George, for [the Debian package](https://tracker.debian.org/pkg/luanti) that was measured.

## KDE games through libkdegames

The [stacked board study](#the-kde-stacked-board-study-order-444) supplies the KMahjongg board, renderer and theme credits.
The [KDE Games community](https://games.kde.org/) and the Debian Qt/KDE Maintainers supply the games and packages used for the survey.
Heiko Becker signed the KDE release archives used for the board ports.
Salvo 'LtWorf' Tomaselli and Aurélien COUDERC contributed Debian packaging.

* [KMines](https://invent.kde.org/games/kmines/-/blob/v26.08.2/src/main.cpp) credits Nicolas Hadacek, Mauricio Piacentini, Dmitry Suzdalev, Andreas Zehender, Mikhail Kourinny, Thomas Capricelli and Brian Croom.
* [KDiamond](https://invent.kde.org/games/kdiamond/-/blob/v26.08.2/src/main.cpp) credits Stefan Majewsky, Paul Bunbury, Eugene Trounev, Felix Lemke and Jeffrey Kelling.
* [Klickety and the KSame mode](https://invent.kde.org/games/klickety/-/blob/v26.08.3/src/main.cpp) credit Nicolas Hadacek, Ni Hui, Dan Hill, Marcus Kreutzberger, Henrique Pinto and Johann Ollivier Lapeyre.

The other games examined for their drawing paths credit the following authors in their application records (`addAuthor` and Kajongg's board header).

* [bomber](https://invent.kde.org/games/bomber) by John-Paul Stanford, Mehmet Emre. Stefan Majewsky worked on BomberGameWidget. Eugene Trounev drew the KBomber theme and Sean Wilson drew Lava Island.
* [bovo](https://invent.kde.org/games/bovo) by Aron Boström.
* [granatier](https://invent.kde.org/games/granatier) by Mathias Kraus. Arturo Silva drew the arena graphics. Its authors credit Thomas Gallinari, Pierre-Benoit Besse, Romain Castan, Alexandre Galinier and Nathalie Liesse for the Kapman base.
* [kajongg](https://invent.kde.org/games/kajongg) by Wolfgang Rohdewald.
* [kapman](https://invent.kde.org/games/kapman) by Alexandre Galinier, Nathalie Liesse, Ömer Fadıl USTA, Pierre-Benoit Besse, Romain Castan and Thomas Gallinari. Roney Gomes ported the sound to KgSound.
* [katomic](https://invent.kde.org/games/katomic) by Andreas Wuest, Dmitry Suzdalev, Stephan Kulow, Cristian Tibirna.
* [kblackbox](https://invent.kde.org/games/kblackbox) by Nicolas Roffet, Robert Cimrman.
* [kblocks](https://invent.kde.org/games/kblocks) by Mauricio Piacentini, Dirk Leifeld, Zhongjie Cai. Julian Helfferich worked on KBlocksWin and the scene. Sean Wilson made the Egyptian theme and Johann Ollivier Lapeyre contributed Oxygen art. Thomas Branch wrote the clock utility used for gravity.
* [kbounce](https://invent.kde.org/games/kbounce) by Stefan Schimanski, Sandro Sigala, Benjamin Meyer, Tomasz Boczkowski. Dmitry Suzdalev ported the game to Graphics View. Andreas Scherf worked on image backgrounds and fixes. Sean Wilson drew Egyptian Bounce, Roads and The Beach. Eugene Trounev drew Strange Geometry and Johann Ollivier Lapeyre drew Oxygen.
* [kbreakout](https://invent.kde.org/games/kbreakout) by Fela Winkelmolen, Eugene Trounev, Sean Wilson.
* [kfourinline](https://invent.kde.org/games/kfourinline) by Martin Heni, Johann Ollivier Lapeyre, Eugene Trounev, Benjamin Meyer.
* [kgoldrunner](https://invent.kde.org/games/kgoldrunner) by Ian Wadham, Marco Krüger. Peter Wadham designed Initiation. The game credits Mauricio Piacentini, Maurizio Monge, Johann Ollivier Lapeyre, Eugene Trounev and Luciano Montanaro. Eugene Trounev made the Egyptian theme.
* [kigo](https://invent.kde.org/games/kigo) by Sascha Peilicke (saschpe). Arturo Silva designed the default theme and Yuri Chornoivan edited the documentation.
* [GNU Go](https://www.gnu.org/software/gnugo/) by Man Li, Wayne Iba, Daniel Bump, David Denholm, Gunnar Farneback, Nils Lohner, Jerome Dumonteil, Tommy Thorn, Nicklas Ekstrand, Inge Wallin, Thomas Traber, Douglas Ridgway, Teun Burgers, Tanguy Urvoy, Thien-Thi Nguyen, Heikki Levanto, Mark Vytlacil, Adriaan van Kessel, Wolfgang Manner, Jens Yllman, Don Dailey, Mans Ullerstam, Arend Bayer, Trevor Morris, Evan Berggren Daniel, Fernando Portela, Paul Pogonyshev, S.P. Lee, Stéphane Nicolet, Martin Holters, Grzegorz Leszczynski and Lee Fisher. Brian Mays and Martin A. Godisch packaged the engine for Debian. It supplies the Go Text Protocol in the Kigo move test.
* [killbots](https://invent.kde.org/games/killbots) by Parker Coates.
* [kiriki](https://invent.kde.org/games/kiriki) by Albert Astals Cid.
* [kjumpingcube](https://invent.kde.org/games/kjumpingcube) by Matthias Kiefer, Benjamin Meyer.
* [klines](https://invent.kde.org/games/klines) by Roman Merzlyakov, Roman Razilov, Dmitry Suzdalev.
* [knavalbattle](https://invent.kde.org/games/knavalbattle) by Paolo Capriotti, Nikolas Zimmermann, Daniel Molkentin, Kevin Krammer.
* [knetwalk](https://invent.kde.org/games/knetwalk) by Andi Peredri, Thomas Nagy, Ashwin Rajeev.
* [knights](https://invent.kde.org/games/knights) by Alexander Semke, Miha Čančula.
* [kolf](https://invent.kde.org/games/kolf) by Stefan Majewsky, Jason Katz-Brown, Niklas Knutsson, Rik Hemsley, Timo A. Hummel.
  Niklas Knutsson made the Classic course and Eugene Trounev made the default theme.
  The game also credits Rob Renaud, Aaron Seigo, Erin Catto (Box2D), Ryan Cumming and Daniel Matza-Brown.
  The source records credit Meni Livne, David Faure, Neil Stevens, KDE e.V. and the Debian Qt/KDE Maintainers.
* [kollision](https://invent.kde.org/games/kollision) by Paolo Capriotti, Dmitry Suzdalev. Brian Croom contributed to MainArea and Ball.
* [konquest](https://invent.kde.org/games/konquest) by Russell Steffen, Stephan Zehetner, Dmitry Suzdalev, Inge Wallin, Pierre Ducroquet and Sean D'Epagnier.
* [kpat](https://invent.kde.org/games/kpat) by Paul Olav Tvete, Mario Weilguni, Matthias Ettrich, Rodolfo Borges, Peter H. Ruegg, Michael Koch, Marcus Meissner, Tom Holroyd, Stephan Kulow, Erik Sigra, Josh Metzler, Maren Pakura, Inge Wallin, Simon Hürlimann, Parker Coates, Shlomi Fish, Michael Lang.
* [kreversi](https://invent.kde.org/games/kreversi) by Mario Weilguni, Inge Wallin, Dmitry Suzdalev.
* [kshisen](https://invent.kde.org/games/kshisen) by Frederik Schwarzer, Dave Corrie, Mario Weilguni.
* [ksirk](https://invent.kde.org/games/ksirk) by Gaël de Chalendar aka Kleag, Nemanja Hirsl, Robin Doer, Albert Astals Cid, Michal Golunski (Polish translation), Anthony Rey, Benjamin Lucas, Benjamin Moreau, Gaël Clouet, Guillaume Pelouas, Joël Marco, Laurent Dang, Nicolas Linard, Vincent Sac.
* [ksnakeduel](https://invent.kde.org/games/ksnakeduel) by Matthias Kiefer, Benjamin Meyer, Stas Verberkt.
* [kspaceduel](https://invent.kde.org/games/kspaceduel) by Andreas Zehender, Branan Riley. Dirk Rathlev ported the game to Graphics View.
* [ksquares](https://invent.kde.org/games/ksquares) by Matt Williams. Fela Winkelmolen contributed fixes and Tom Vincent Peters the hard AI. Paolo Capriotti and Stefan Majewsky wrote the line highlight animation.
* [ksudoku](https://invent.kde.org/games/ksudoku) by Francesco Rossi, Johannes Bergmeier, Ian Wadham, Mick Kappenburg.
* [ktuberling](https://invent.kde.org/games/ktuberling) by Albert Astals Cid and Éric Bischoff. John Calhoun provided the original concept and artwork. Agnieszka Czajkowska, Bas Willems and Dolores Almansa contributed artwork and Roger Larsson tuned the sounds.
* [kubrick](https://invent.kde.org/games/kubrick) by Ian Wadham.
* [lskat](https://invent.kde.org/games/lskat) by Martin Heni, Eugene Trounev, Benjamin Meyer.
* [palapeli](https://invent.kde.org/games/palapeli) by Stefan Majewsky.
  Ian Wadham wrote the piece holder and Johannes Loehnert contributed the puzzle preview.
  The collection credits the US Department of Agriculture for Citrus Fruits and Eric Pouhier for Castle of Maintenon.
* [picmi](https://invent.kde.org/games/picmi) by Jakob Gruber. Gruber also created the Picmi theme.
* [skladnik](https://invent.kde.org/games/skladnik) by Shlomi Fish, Lukasz Kalamlacki and Anders Widell. Friedrich W. H. Kossebau wrote the ground and text items. David W. Skinner contributed the levels.

## Kamoso's effect names in 2D (row 873, 2026-12-17)

- **Kamoso** (GPL 2.0 or later; Aleix Pol Gonzalez and Alex Fiestas, with the KDE contributors) 26.12.0 and Debian's packaging of it (Debian Qt/KDE Maintainers): the edition's Kamoso +stereo3d1 moves onto them with its nine earlier patches unchanged and one more, which shows each gallery tile's name in 2D and gives the tile an accessible name.
- **The gallery rig** (`grid-probe.cpp`, the virtual two-lens camera and the Kamoso session) is the earlier partner's from queue row 61 (stereo-integrations-61), extended here with the tile's label rectangle, line count and accessible name, ten languages at two scales and a compare of two galleries tile by tile.

## Throw to a DLNA television (row 888, 2026-12-19)

Names come from each project's own records (source headers, copyright files and author lists), as the skill page [throw-to-a-dlna-renderer.md](skills/stereo-serving/references/throw-to-a-dlna-renderer.md#credits) carries them.
- **The DLNA route** of `sparky-stereo-throw` (GPL-2.0-or-later) reads and credits, never copies: **BigNetScreen** (**Tales A. Mendonça** and BigCommunity) for its notes on the live flags, the control order and the reader's first tables; **GNOME Network Displays** (**Benjamin Berg**, **Christian Glombek**); **VLC**'s DLNA output (**Shaleen Jain**, **William Ung**); **pulseaudio-dlna** (**Massimo Mund**) and its successor **pa-dlna** (**Xavier de Gaye**); **Universal Media Server**'s renderer and profile files; and the UPnP Forum's ConnectionManager and AVTransport service texts.
- It is built on **GSSDP**, **GUPnP**, **gupnp-av**, **gupnp-dlna** and **rygel** (**Jens Georg** and the GNOME project) and **libsoup** (the GNOME project), and quotes RFC 9110, HTTP Semantics (**R. Fielding**, **M. Nottingham** and **J. Reschke**, editors; the IETF).
- Its proof plays to **gmediarender** (**Ivo Clarysse**, **Henner Zeller**, **Tucker Kern**); its two-encodes harness grew from KPipeWire's `HeadlessTest.cpp` (**Aleix Pol Gonzalez**); the resize path it reads is **Nick Haghiri**'s (KPipeWire b33eaf22); the page's rows read it through AT-SPI (the GNOME project) and press keys through KWin's fake input protocol (**Martin Gräßlin**); socket(7) of the Linux man-pages project (**Michael Kerrisk**, maintainer) says what a close leaves behind.
- **The other programs on the same KPipeWire**, run before a successor reaches a machine: **KRdp** (**Aleix Pol Gonzalez**, **Arjen Hiemstra**; its session unit by **Akseli Lahtinen**, read to learn when the server starts again), **Spectacle**, FreeRDP's X11 client (**Marc-André Moreau** and the FreeRDP project), **Xvfb** (the X.Org Foundation), and **GDB**, the GNU Project Debugger (the Free Software Foundation; Debian's packaging by **Héctor Orón Martínez**, **Samuel Bronson**, **Daniel Jacobowitz**, **Matthias Klose** and **Sergio Durigan Junior**), whose backtrace inside the container showed where the published library's remade NVENC encoder faulted.
- **Two NVENC streams in one process** (KPipeWire's r888-0007, one small session opened first and kept): the workaround is **khizbulin**'s on NVIDIA's developer forum (topic 269974, where NVIDIA bug 6610402 is reported), confirmed there by **war4peace**, **bot.nuunuu** and **jawilso3**; **termland**'s issue 54 (**jboero**) recorded the fault's patterns and the hang at exit; atexit(3) of the Linux man-pages project (**Michael Kerrisk**, maintainer) gives the order of exit handlers the session's closer relies on.
- **Commits of KPipeWire's master carried in +stereo3d27** with their authors: **George G**'s 0241fb3b ("Fix NULL pointer dereference with SPA_DATA_MemPtr buffers"); **Harald Sitter**'s ed321774 ("pwhelpers: do not miscalculate the buffer size"), 4a5f0fb9 ("encoder: make sure to never leak frames") and 45d7f2f9 ("stop leaking dictionaries"); **Andy Weber**'s f95f7c04 ("Don't use dma-buf with software renderers").
- It extends the Cast work of row 81 ([throw-to-a-cast-device.md](skills/stereo-serving/references/throw-to-a-cast-device.md)) and the controller of kcm-ums.

## Eighteen programs and libraries on Debian's new versions (December 2026)

Names come from each source's `debian/control`, `debian/changelog` and `debian/copyright` and from the commits named.

- **Debian's packaging we build on**, with the people of each upload used: KiCad (Debian Electronics Team: **Carsten Schoenert**, **Georges Khaznadar**; its nng 2 patch by **Regents Burgess**, Debian bug 1156446, uploaded by **Bastian Germann**); GLib (Debian GNOME Maintainers: **Jeremy Bícha**, **Marco Trevisan (Treviño)**, **Simon McVittie**); Abseil (**Matthias Klose**); SDL (Debian SDL packages maintainers: **Manuel A. Fernandez Montecelo**, **Felix Geyer**, **Simon McVittie**); librsvg (Debian GNOME Maintainers: **Emilio Pozuelo Monfort**, **Jeremy Bícha**, **Laurent Bigonville**); libheif (Debian Multimedia Maintainers: **Joachim Bauch**); FLTK (Debian FLTK Ecosystem Team: **Aaron M. Ucko**); libunibreak (Debian Qt/KDE Maintainers: **Pino Toscano**); VTK (Debian Science Maintainers: **Anton Gladky**, **Gert Wollny**, **Nico Schlömer**, **Maximiliano Curia**); libADLMIDI (Debian Multimedia Maintainers: **Fabian Greffrath**, Debian bug 1123050); QEMU (Debian QEMU Team: **Michael Tokarev**); SimGear and FlightGear (Debian FlightGear Crew: **Ove Kaaven**, **Markus Wanner**, **Tobias Quathamer**); Jmol (Debichem Team: **Michael Banck**, **Pierre Gruet**, **Ximin Luo**, **Emmanuel Bourg**, **Norwid Behrnd**); Variety (**James Lu**); Blender (Debian Multimedia Maintainers: **Matteo F. Vescovi**, **Antoine Lassagne**, and **Joerg Mueller** for its FFmpeg 9 patch; the Python modules its scripts import are named by **Viktor Pashaiev**'s change, Debian merge request 33 for bug [1151174](https://bugs.debian.org/1151174), and by **Antoine Lassagne**'s `python3-numpy` line of 5.3.1+dfsg-1); xpadneo (**Michael Lloyd**).
- **Upstream changes that replace or join ours**: **Thomas Hebb**'s GLib fix of the network monitor's deadlock (merge request 5460, glib-2-90 4301b496, released in 2.90.2) ends the edition's own patch; Abseil's c521584590af gives the timeout tests a time that a 32-bit `time_t` can hold; **Tomasz Pakuła**'s SDL pull request 14758 stays carried.
- **xpadneo**: the driver is **Florian Dollinger**'s and **Kai Krakow**'s; the edition's package adds Kai Krakow's native rumble to Debian's.
- **libADLMIDI's emulator cores**, kept beside Debian's choice: Opal (**Shayde** of Reality), Java OPL3 (**Robson Cozendey**), ESFMu (**Kagamiin~** and **Nuke.YKT**) and MAME's OPL2 (**Jarek Burczynski**, **Tatsuyuki Satoh**).
- **Methods extended**: `make-source.sh` and `build-from-lc-dsc.sh`, one source for every architecture; the ParaView and VTK rig; the Stereo Variety session rows; the QEMU stereo guest.

## FFmpeg and VLC Stereo on shine 4, with Fraunhofer's AAC encoders (2026-12-26)

- **deb-multimedia's FFmpeg packaging** (`ffmpeg-dmo`) by **Christian Marillat**: the base of the edition's FFmpeg, and the model for the two Fraunhofer libraries in the normal build; he also packages both as `fdk-aac-dmo`.
- **Fraunhofer FDK AAC Codec Library for Android** and its xHE-AAC encoder library (© Fraunhofer-Gesellschaft zur Förderung der angewandten Forschung e.V., as their NOTICE files say; Fraunhofer IIS): their complete licence texts stand in the copyright file of every FFmpeg package.
- **shine**, the fixed-point MP3 encoder: Gabriel Bouvigne, Pete Everett, Patrick Roberts, Zeng Zhaoxiu, **Romain Beauxis** and Jean-Georges Fritsch (C-Cube Microsystems), as its copyright file names them; packaged in Debian by Romain Beauxis and **Sebastian Ramacher** (Debian Multimedia Maintainers), whose 4.0.1-1 the two programs are rebuilt on. Romain Beauxis's commits to FFmpeg's master for shine's encoder delay and its 4.0 names were read; FFmpeg 9.1 needs neither to build and encode.
- **VLC's shine encoder module** in the 3.0 branch, last changed by **François Cartegnie**, builds on shine 4 as it is.
- The retired helper `sparky-stereo-ffmpeg-fdk` names **Paweł "pavroo" Pijanowski** (SparkyLinux) with Daniel Ramos in its script's header and its copyright; both stand in the successor's.

## The screen service's brightness, read again (2027-01-01)

- **libkscreen** ([invent.kde.org/plasma/libkscreen](https://invent.kde.org/plasma/libkscreen), LGPL-2.1-or-later): the edition's read of `brightness` is written in the technique of **Harald Sitter**'s "repair config deserialization" (41073652489861dc2b9a2f3975c42b9c524aad74), which added three missing keys after the same fault; the writer's settings are **Xaver Hugl**'s, the serializer and the backend launcher **Daniel Vrátil**'s. The result of a change carried through the service and the Wayland backend (+stereo3d18) is **Vlad Zahorodnii**'s: "Make AbstractBackend::setConfig() return a QFuture" (84669c7a49fd2de4298a22e25c272dea42d11f0d, merge request 229) and "backends/kwayland: Make WaylandConfig provide QFuture" (a6b65d1a1f229924da79d52cf5753a108f08e594, merge request 279), adapted to the release; the check for a backend that cannot be loaded is **zhang shoucheng**'s (8a7b2988839ed86d778d0d4fe37b1376ef1ba13a). What the Wayland backend forgets when the compositor restarts (+stereo3d19) is **Ambareesh Balaji**'s open merge request 350, adapted; **Zhongli Wu**'s open merge request 343, on the same connection, was read beside it.
