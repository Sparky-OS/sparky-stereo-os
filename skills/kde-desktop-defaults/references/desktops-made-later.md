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

`ShellCorona::setDefaultWallpaperPlugin`, connected to `containmentCreated` in `init()`, reads `WallpaperPlugin`
from the global theme's defaults (`[Desktop][org.kde.plasma.desktop]`), then from the shell package's `[Desktop]`,
and gives it to a new desktop (`Plasma::Containment::Desktop` only: a panel is left):

- only while every other desktop of the account is on that type: a person who chose another type for any desktop
  keeps Plasma's own type on a new one, as today (the lane's rule, marked as its own; dropping the loop would make it
  unconditional);
- a type that is not installed (no valid `Plasma/Wallpaper` package) leaves Plasma's type and logs one warning in
  `PLASMASHELL` (`The wallpaper type ... named for a new desktop is not installed; the desktop keeps org.kde.image`);
  the look Depends on the plugin's package, so a person cannot reach it through apt.

Measured as plasma-workspace 4:6.7.4-2+stereo3d15 with sparky-stereo-look 20261210.677.2; those two version numbers belong to lane 679's generation, so the patch and the look's change ship as the generations after it (+stereo3d16 and a look above the merged one).

The type is named in one place, the look: the look ships
`[Desktop][org.kde.plasma.desktop] WallpaperPlugin=org.sparky.stereoimage` in its `contents/defaults`, its layout
script no longer sets `wallpaperPlugin`, and the once-per-account move of a desktop still on Image reads its target
from the same line (`edition_type()`). The look Depends on the plasma-workspace that carries the patch.

The test is a case of Plasma's own shell test (`shell/autotests/shelltest.cpp`), with a fixture desktop containment,
global theme and wallpaper in `shell/autotests/data`: a desktop for each of two screens gets the theme's type; with
the first desktop set to Slideshow the second gets Image and the first stays Slideshow; a type that is not installed
leaves Image and logs the warning. On +stereo3d14 with the new cases 18 pass and 2 fail (the theme's type is not
given, the warning is not logged; the Slideshow case passes there, since Plasma gives Image anyway); on the new code
all 20 pass; Plasma's own 17 pass on both.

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
