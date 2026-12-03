# A program by the clock: the rig (queue row 602)

A Plasma login of the published edition in a throwaway container, to read what a hardware program shows by the clock and to drive a tray entry as a person does.
The recipe and the traps are in skill kde-desktop-defaults, [a program by the clock](../../../kde-desktop-defaults/references/a-program-by-the-clock.md).

| File | What it does |
| --- | --- |
| `mkrig.sh TAG REPO APTCONF [EXTRA]` | The image: Debian testing by digest, the published tree as a `file:` source (give its real path: the lane's Docker socket refuses a symbolic link), SparkyLinux's core and tiamat, deb-multimedia, the edition's pins; Plasma, the hardware programs (CoolerControl from EXTRA while it is staged) and the tools that build an applet against the same Qt and Plasma |
| `run-case.sh NAME VAR=VALUE...` | One case in its own container: no network, the render node only (KWin's ScreenShot2 needs it), no added capability, `--ulimit core=1` |
| `case.sh` | As root in the container: the piece under test copied in (`LIGHTS=1`), the hardware layer's mark (`OPENRGB=session`), OpenRGB taken away (`OPENRGB=absent`), an empty OpenRGB settings file (`NO_DEVICES=1`), another `openrgb-session` (`SESSION_SCRIPT=`), LACT's daemon on upstream's recorded card (`LACT=1`), KWin's binary copied without its file capability under its own name |
| `session.sh` | As the person: one fresh `startplasma-wayland` login on a 1920x1080 virtual output (so the session's autostart entries run), then the case's steps: `shot:` `sni:` `windows:` `sdk:` `click:` `rclick:` `mclick:` `key:` `kill:openrgb` `run:` `until-sdk:` and the rest listed in its header |
| `sni.py list` | Every StatusNotifierItem registered: Id, Title, Category, Status and its menu's labels; `activate ID`, `menu ID LABEL` |
| `cases-reconcile.sh` | What a person has today: OpenRGB's own icon, menu, left click, window and closing it, in English and Portuguese, not running; LACT, CoolerControl and CoreCtrl |
| `cases-lights-states.sh` | The Lights entry in each state: ready, not running, without its server, OpenRGB absent, no lights found (`NO_DEVICES=1`) |
| `cases-lights-act.sh` | The Lights entry driven: a profile, off, on, another profile, a middle click, the menu, OpenRGB stopped and started from the pop-up, Open OpenRGB; the lights read back after each act |

The instrument that reads the lights back is the package's own `tests/openrgb-sdk.py` (build tree, `sparky-os/packages/sparky-stereo-lights`), mounted as `SDK_DIR`.
Places on the screen are read from the cases' captures and written in each `cases-*.sh`; they differ by language (the tray orders entries by their translated names).
