# A program that needs a protocol of the compositor names the compositor's version

For a program of ours that reads something Stereo KWin says over Wayland (the stereo browser's WebXR sessions read the kind of display from `kde_stereo_depth_v1`), when that something came with a certain version of KWin.

## Symptom

The program is upgraded alone, for instance with `apt-get install PROGRAM`, or by a front end that takes one package at a time.
The desktop beside it stays the older one, every 3D scene of the program is flat, and apt saw nothing wrong: both packages are installed and configured.

## Cause

A Wayland protocol is not a library.
`dpkg-shlibdeps` finds no symbol, so no relation is made, and nothing in the build says that the program needs the other side to be new.

## The relation

`Breaks: kwin-wayland (<< VERSION~)`, where VERSION is the first version of the desktop whose interface the program needs, published or not.
A version that never reached the archive counts too: the relation orders versions, and the next published one sorts above it.

| Relation | What it does | Why it is or is not the one |
| --- | --- | --- |
| `Depends: kwin-wayland (>= VERSION)` | installs KWin wherever the program goes | the program also runs on other desktops, which would each get a second compositor |
| `Recommends: kwin-wayland (>= VERSION)` | installs it by default, and lets an older one stay | the older one staying is the fault itself |
| `Breaks: kwin-wayland (<< VERSION~)` | says nothing where KWin is not installed; where an older one is, apt brings the newer one along | right: Debian Policy 7.3 gives `Breaks` with "earlier than" a version as the usual form |

The tilde at the end lets a build named `VERSION~something` (a test build, a backport) count as new enough: dpkg sorts `VERSION~` below it.
Name the version that first says it, not the one built today: a later one satisfies it without a change.

`Breaks` acts on packages, not on what runs.
After the upgrade the session still runs the older KWin until the person logs in again, so the program reads the version its interface was bound at and names what ends the state ([a cause that names nothing to do](../../stereo-two-cameras/references/browser-immersive-session-on-a-3d-screen.md#traps-each-with-symptom-cause-fix-and-how-it-was-found)).

## Recipe: the upgrade row

[`scripts/upgrade-one-package.sh`](../scripts/upgrade-one-package.sh), in a container that holds a machine on the published round (its packages upgraded to today's Debian):

1. The published round alone: `apt-get -s dist-upgrade` gives no `Inst` line. If it does, the machine is not the one you think it is.
2. The stage as a second archive with the edition's own `Origin`, so that the edition's pin holds for it.
3. `apt-get -s install PROGRAM`, nothing else named: the `Inst` lines hold the program **and** `kwin-wayland` at the stage's version, `Remv` is 0, nothing is "kept back".
4. The same with `upgrade` and with `dist-upgrade`.
5. The upgrade of step 3 for real, then the rest, `dpkg --audit` and `apt-get check`.
6. The red: steps 1 to 4 with the stage of before, whose program has no relation. There the program comes alone.

Read the `Inst` lines and never only the count at the end: "0 to remove" also stands under a plan that did nothing.
