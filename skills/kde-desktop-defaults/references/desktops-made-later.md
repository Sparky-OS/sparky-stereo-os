# A desktop Plasma makes after the first login: where its wallpaper type comes from

**For whoever sets a default for a Plasma desktop** (its wallpaper type first) and must make it hold for every desktop
Plasma makes, not only for a new account's first one: a screen connected after the first login, a new activity, a new
account's second screen.
Written on 2026-12-10 from queue rows 677 and 676 (continuation 3): the edition's wallpaper type, Stereo Image
(`org.sparky.stereoimage`), reached a new account's first desktop through the look's layout script, and every desktop
Plasma made later was on Plasma's Image.

## Where Plasma takes the type

Read in libplasma (b1e34673, August 2026; the same lines on its default branch on 2026-12-10) and in the edition's
plasma-workspace 6.7.4 (+stereo3d14, the published source):

- `libplasma/src/plasma/containment.cpp:153`, `Containment::restore()`:
  `setWallpaperPlugin(group.readEntry("wallpaperplugin", ContainmentPrivate::defaultWallpaperPlugin))`, and the same
  in `ContainmentPrivate::configChanged()` (`private/containment_p.cpp:87`). The default is a constant compiled into
  the library: `const char ContainmentPrivate::defaultWallpaperPlugin[] = "org.kde.image"`
  (`private/containment_p.cpp:26`). A desktop Plasma makes has no `wallpaperplugin` key yet, so it gets Image.
- `libplasma/src/plasma/corona.cpp:613`, `CoronaPrivate::addContainment()`: `containmentCreated(containment)` is
  emitted only for a containment that is new (one restored from the account's file is not announced). Every later
  desktop passes here: ShellCorona's `addOutput` (a screen connected), `createContainmentForActivity` (a new activity,
  a screen with no desktop in the current activity) and the layout script's own desktops.
- `plasma-workspace/shell/shellcorona.cpp`: the global theme's `contents/defaults`, group `[Desktop][SHELL]`, is read
  into `m_lnfDefaultsConfig` (lines 157 to 159 in `init()`, the shell fixed as `org.kde.plasma.desktop`; lines 362
  to 364 in `setShell()`), the shell package's own `[Desktop]` into `m_desktopDefaultsConfig`.
  `defaultContainmentPlugin()` (line 2997) reads their `Containment` key: that is the only desktop default stock
  Plasma takes from them. Line 133 connects `containmentCreated` to the setup scripts of applets
  (`executeSetupPlasmoidScript`), which run for applets, not for a desktop's wallpaper.

What a distribution can set in stock Plasma 6.7: the global theme's layout script
(`contents/layouts/org.kde.plasma.desktop-layout.js`, run once, only for an account with no layout yet: the first
desktops of a new account), the containment plugin of every desktop (`[Desktop][org.kde.plasma.desktop]
Containment=`), and a desktop's wallpaper settings once it exists. What it cannot set: the type of any desktop Plasma
makes later, which is libplasma's constant. A script that rewrites the account's file after Plasma made the desktop
is not the route while the engine can do it (rows 677 and 676; the main session's reading of "fix the engine, not per
program", Daniel 2026-10-24).

## The engine change (`later-desktops-wallpaper-type.patch`)

`ShellCorona::applyCreatedDesktopDefaults`, connected to `containmentCreated` in `init()` before the theme's setup
scripts, acts on a new `Plasma::Containment::Desktop` only (a panel, and a desktop loaded from the account's file, are
left as they are):

- **Its settings:** the keys of the global theme's `[Desktop][org.kde.plasma.desktop][General]` (else the shell
  package's `[Desktop][General]`) are written into the desktop's own `[General]` group, each through the containment's
  configuration scheme where it has the key (`KConfigLoader::findItemByName`, `setProperty`, `save`, `read`,
  `configChanged`: what Plasma's scripting `writeConfig` does), so a desktop already shown takes them at once. The
  edition's look names `arrangement=1` there: every desktop's icons down the left edge, the first ones included.
- **Its wallpaper type:** `WallpaperPlugin` of the same group (else the shell package's `[Desktop]`), whatever the
  account's other desktops are on (REVIEW-c3, decision 1: one default, named once; the person changes any desktop as
  always). Continuation 3's first form gave it only while every other desktop was on that type, so a Slideshow
  account's second screen got Plasma's Image.
- **A type that is not installed** (no valid `Plasma/Wallpaper` package): Plasma's type stays, the log says so
  (`PLASMASHELL`: "The wallpaper type ... named for a new desktop is not installed; the desktop keeps org.kde.image"),
  and the person is told through the problems engine: `ssp_keep` of the engine's library (loaded with `QLibrary` from
  `PLASMA_SPARKY_STEREO_PROBLEMS_LIBRARY`, a CMake path that defaults to the edition's, so plasma-workspace has no
  build or run dependency on it), in the person's store, package `sparky-stereo-look`, key
  `wallpaper-type-not-installed`, message LOCAL3 of the look's `problems-lang` with the type's id and the theme's name,
  severity `degraded`. A desktop created with the type installed, and the shell's start with it installed, clear it
  (`ssp_clear`; without the engine there is nothing to clear and nothing is logged).

The type and the settings are named in one place, the look's `contents/defaults`; its layout script sets neither, and
the once-per-account move of a desktop still on Image reads its target from the same `WallpaperPlugin` line.

Plasma's own shell test (`shell/autotests/shelltest.cpp`) has four cases, with a fixture desktop containment (its
`contents/config/main.xml` has Folder View's `arrangement` entry), global theme and wallpaper in
`shell/autotests/data`: the theme's type on two new screens (and the told problem cleared); the theme's type on a new
screen beside a desktop set to Slideshow, which stays Slideshow; a type that is not installed (Image kept, the warning,
the problem told with the type and the theme's name, through a reporter the test replaces); the theme's `[General]`
settings in the config and in the scheme, and none when the theme names none. All 21 pass; the reporter is a member
the earlier code lacks, so the new cases cannot be built against it, and their red is the rows'.

Measured builds: continuation 3's first form as plasma-workspace 4:6.7.4-2+stereo3d15 with the look 20261210.677.2,
continuation 4's as 4:6.7.4-2+stereo3d16~measured1 with the look 20261210.677.3; the shipping generations follow lane
679's (+stereo3d16 on its +stereo3d15, and a look above its merged one).

## The rows

`rows-later.sh OUT IMAGE...` (skill stereo-proof-rig, `scripts/variety-defaults/`) runs `later.sh` per image, one
fresh container per row on the AMD card's render node, each bounded at 60 s by `timeout`, with `OUTPUTS=2
STEREO_OUTPUT=1` (both outputs in their 3D twin, so each capture holds both eyes) and Stereo Variety quiet:

- **new**: a new account on one output; the second output added while the session runs; then a new activity made and
  switched to (row (a) and (b));
- **image-own**: an account set on Plasma's Image with a picture of its own, a red background and "Scaled, keep
  proportions" (moved to Stereo Image at its login by the look), then the second output (row (c));
- **slideshow**: an account whose desktop the person set to Slideshow, then the second output (row (d)).

Each step writes every desktop with its activity, screen, type, the type's settings and Folder View's arrangement
(`desktops-*.txt`), and a capture of each output; `analyse-later.py ROWS OXYGEN` maps Plasma's screens to outputs and
measures each eye against the default picture and its pair.

Measured on 2026-12-10 (1920x1080, both outputs in their 3D twin, the AMD card's render node, every row under 60 s
and exit 0), red on continuation 2's set (plasma-workspace +stereo3d14, sparky-stereo-look 20261210.677.1, Stereo
Image 0.1.1-3, variety +stereo3d4) and on the published one, green with plasma-workspace +stereo3d15 (the measured build), the
look 20261210.677.2 and variety +stereo3d5:

| Row | Desktop | Red (+stereo3d14) | Green (+stereo3d15) |
|---|---|---|---|
| (a) new account | its first desktop, at login | Stereo Image (the layout script) | Stereo Image (the engine; the layout names no type) |
| (a) | the second output, added live | Image: the flat copy in both eyes, +10 px (the plane) | Stereo Image: each eye its own view of the default pair (0.8 from it), +1 px |
| (b) new activity | its two desktops | Image, both | Stereo Image, both; each eye its own view |
| (c) account on Image, moved at login | the second output | Image | Stereo Image; its first desktop keeps its picture, fill mode and colour |
| (d) account on Slideshow | the second output | Image | Image, as Plasma has it; the first desktop stays Slideshow with its folder and interval |

Panels keep `wallpaperplugin=org.kde.image` in every row. A desktop made later has no Folder View `arrangement` key
(Plasma's 0) in red and green alike: only the layout script sets `arrangement=1`, for the first desktops of a new
account.

The final set (continuation 4, 2026-12-10, 15:50 to 16:02 UTC): plasma-workspace 4:6.7.4-2+stereo3d16 (lane 679's
+stereo3d15 with this patch), sparky-stereo-look 20261210.679.2, variety +stereo3d5, against continuation 2's accepted
set (+stereo3d14, look 20261210.677.1) and the published one; `rows-final.sh`, every row exit 0 inside 60 s:

| Row | Desktop | Accepted set | Final set |
|---|---|---|---|
| a new account | its first desktop, at login | Stereo Image (the layout script), arrangement 1 | Stereo Image, arrangement 1 (the engine; the layout names neither) |
| (a) | the second output, added live | Image, no arrangement key (0) | Stereo Image, arrangement 1; each eye its own view of the default pair |
| (b) new activity | its two desktops | Image, arrangement 0: the icons along the first line | Stereo Image, arrangement 1: the icons down the left edge (`arrangement-red-green.png`) |
| (c) account moved from Image, 3D output | the second output | Image | Stereo Image, arrangement 1 |
| (c) on a 2D output | its own desktop | flat on its red background | the same: flat on its red background |
| (d) account on Slideshow | the second output | Image | Stereo Image, arrangement 1; the first desktop stays Slideshow with its folder and interval |
| a type not installed (the plugin's package removed) | every desktop | the first form: Image, a log line only, "No problem is kept." | Image, the log line, and a kept problem said in the person's language (English, Brazilian Portuguese) |

On a 3D output the moved account's own striped picture still shows black borders and a different colouring per eye:
the stereo layer takes it for an amber-blue anaglyph (skill stereo-pictures, [wallpaper pairs](../../stereo-pictures/references/wallpaper-pairs.md)).
The second output's desktop shows no icons in either set (Folder View keeps every item on the first screen), so the
arrangement there is shown by its key; a new activity's first screen shows the icons. Lane 679's check of a new
account's web and torrent defaults (`tests/internet-defaults/check.py`) passes 15 of 15 in the same login as this row's
desktops (`internet.sh`), once the rig image has `xdg-utils` (without it `xdg-mime` and `xdg-settings` answer nothing:
8 of 15 fail on the rig, not on the image).

## How the rig adds an output to a running session

`outputs-setup.sh` runs before the login in its own D-Bus session: KWin's virtual backend with `--output-count 2`,
each output put in its 3D twin mode, the second at x = width, then the second disabled with `kscreen-doctor`, and the
saved `kwinoutputconfig.json` marked as Display Settings marks a 3D twin. At the login KWin restores it, so the session
starts on one screen. `later.sh` then enables the second one as Display Settings does:
`kscreen-doctor output.NAME.enable output.NAME.position.W,0 output.NAME.priority.2`, which plasmashell takes as a
screen connected (`ShellCorona::addOutput`) and gives a desktop. Plasma's screen N is the output of priority N + 1
(`outputs-*.json` keep the priorities). A new activity is made as System Settings' Activities page makes one
(`org.kde.ActivityManager.Activities.AddActivity`) and switched to as the switcher does (`SetCurrentActivity`).

## Plasma's shell test in a container

Debian builds plasma-workspace with `-DBUILD_TESTING=OFF`, so its build dependencies are not enough for the tests:
the rig's image (`mkwsdev.sh`) adds `wayland-protocols`, and `plasma-nano` unpacked with `dpkg-deb -x` (its shell,
`org.kde.plasma.nano`, is what the test loads, as upstream's `.kde-ci.yml` lists it; `apt install` would pull in a
second plasma-workspace). `wsdev-run.sh` runs a script in it as uid 1000 with a passwd and group file mounted,
`--network none`, 4 processors; `shelltest-build.sh` configures with `-DBUILD_TESTING=ON`, builds the `shelltest`
target, and runs `dbus-run-session -- bin/shelltest FUNCTIONS` with a fresh home every time.

## Traps

| Symptom | Cause | Fix, and how it was found |
|---|---|---|
| `env: ‘-u’: No such file or directory` in the setup log, and the session starts with one output | GNU `env` takes its options before the assignments; `env VAR=1 -u X cmd` runs `-u` as the command | `env -u X VAR=1 cmd`; read from the setup log |
| The text read back from Plasma's scripting compares unequal to the activity's id | `gdbus` prints `evaluateScript`'s reply as a GVariant tuple, `('TEXT',)` | strip it (`sed -n "s/^('\(.*\)',)$/\1/p"`) before comparing |
| After the second output is enabled, the first desktop and the panel jump to it | KWin makes an enabled output without a priority the primary one, and Plasma's screen 0 is the primary | enable it with `output.NAME.priority.2`, as a monitor plugged in beside the screen in use; found from `outputs-after-enable.json` |
| CMake stops at `Could NOT find WaylandProtocols` with `-DBUILD_TESTING=ON` | Debian's build has tests off, so its Build-Depends lack it | add `wayland-protocols` to the test image |
| `dbus-run-session` fails: "Could not get password database information" | the container has no passwd entry for uid 1000 | mount a passwd and group file naming it |
| Every shell test fails at `uiReadySpy` | the test's shell is `org.kde.plasma.nano`, from plasma-nano | unpack plasma-nano into the image; found in upstream's `.kde-ci.yml` |
| The fixture's global theme is invalid: "Package type Plasma/LookAndFeel not found" | the `Plasma/LookAndFeel` package structure plugin (`plasma_lookandfeel`, under `kf6/packagestructure`) is built by plasma-workspace itself, and the test target does not depend on it | `add_dependencies(${_testname} plasma_lookandfeel)` in `shell/autotests/CMakeLists.txt`; found with `kpackagetool6` against the build tree's plugin path |
| A test reads an old layout, not the fixture's | `~/.qttest` keeps the previous run's `plasma-org.kde.plasma.desktop-appletsrc` | a fresh home for every run |
| With the fixture theme naming a containment for every test, the panel tests fail on Image | the theme's `Containment` reached the cases that expect Plasma's own | write the key in the three new cases only, restored by `qScopeGuard` |
| On a 3D output the image-own desktop on Stereo Image shows black borders and each eye a different colouring of the account's picture, where Image shows it flat on the red background | the rig's own picture (vertical stripes, its halves alike) is taken by the stereo layer's content check as a pair; seen on continuation 2's set and the new one alike, so not this change | a picture whose halves differ for a flat-picture row on a 3D output; whether the layer should take such a picture as a pair is the layer's rule, not this row's |
| `no matching function for call to 'KConfigGroup::KConfigGroup(KConfigGroup, QString)'` | a subgroup is made from a pointer to its parent (`KConfigGroup(&parent, name)`); `Applet::config()` returns a value | `containment->config().group(u"General"_s)` |
| A test of the told problem would need the problems engine in the test container | the shell loads the engine's library where it is installed | the reporter is a `std::function` member the shell test replaces (`friend class ShellTest`); the library route is proved by the rows |
| A look test meant to prove "the layout sets no arrangement" fails on the layout's own comment | the test looked for the word | look for the write (`writeConfig("arrangement"`) |
| The skill's `media-probe` build finds no `qt6-base-dev` in a rig image of the edition | its `build-probe.sh` drops the edition's apt source, and the edition's pins then leave Debian's Qt development packages without a candidate | build it with the image's own sources and the published tree at `/repo` (`build-media-probe.sh`) |
| Lane 679's check fails 8 of 15 on the rig image though KDE answers right for every type | the rig image is a subset of the published image without `xdg-utils`, so `xdg-mime` and `xdg-settings` print nothing | add `xdg-utils` to the rig image (`mkadd.sh IMAGE TAG xdg-utils`); found by `command -v xdg-mime` in the image |
