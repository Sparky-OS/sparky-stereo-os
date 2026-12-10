# A panel's opacity in a real login (queue row 685)

Rows that show what a person sees of a Plasma panel's opacity: a new account per look, an account made on the previous packages and upgraded, a person's own choice kept, the one-time update shown to be the cause, and the panel's two eyes on a 3D output.
What the panel's opacity is and where Plasma keeps it: [a look's translucency](../../../stereo-artwork/references/look-translucency.md#the-panels-opacity-mode-beside-its-level).

Each row is one fresh container running the skill's [login rig](../../references/login-splash.md) (`login-splash/login.sh`, a real `startplasma-wayland` on virtual outputs) with `panel-probe.sh` as its desktop probe.
KWin draws on the NVIDIA card through CDI and the session's programs use Mesa's software renderer, so a card that drives the person's own screens is left alone; each row is bounded by `timeout` and writes its UTC start and end.

## The scripts

| Script | What it does |
|---|---|
| `mkrig.sh TAG REPO APTCONF [EXTRA_DEBS]` | the rig image: Debian testing pinned by digest, the edition's signed tree as the only edition source, the published pins, the session, the looks, PyQt6 with QtSvg; the `.deb` files of EXTRA_DEBS installed over it with apt (plan kept); every container's ID recorded |
| `run685.sh IMAGE OUTDIR VAR=VALUE...` | one login; OUTDIR must be new; the account's home stays in `OUTDIR/home` as the seed of a later upgrade row (`CONFIG_SEED`); it removes nothing |
| `user-setup685.sh` | before the login: `LOOK=ID` applied as the ISO applies it; `CHOSEN=0/1/2` writes a person's choice into every panel of a seeded account where Plasma's panel settings write it; `UNSET=1` removes it |
| `panel-probe.sh` | inside the session: Plasma's own state of every panel (`state-*.json`: scripting's `panels()` and the in-memory `plasmashellrc` keys, `[Updates] performed`), the panel over a black and a white wallpaper with no window (`free-*.png`) and with a plain window maximized (`max-*.png`), then `PICS` over Stereo Image (`pic-NAME.png`) |
| `probe685.py`, `maxwin.py` | the probe's steps (D-Bus to plasmashell and KWin, captures through ScreenShot2) and its window |
| `analyze685.py CASE [COLORS]` | each panel's alpha (median of its glass, `1 - (white - black)/255`), on a 3D output per eye with the glass pixels that differ between the eyes and the panel's whole shift; with the style's `colors`, each text colour over black, white and any wallpaper |
| `readability685.py CASE COLORS WALLPAPERS [PICTURE...]` | each text colour's worst contrast over every wallpaper of the image, from the row's measured blend; checked against the `pic-*` captures |
| `table685.py ROWS` | one Markdown line per row and panel |
| `pictures685.py OUT CASE...` | from each 3D row's `pic-*.png`, the taskbar's band (and a top bar's) as a marked pair `.pns` (PNG `sTER` mode 1, written before the first IDAT and read back) and the left eye's plain `.png` |
| `rows685.sh red|green|final OUT` | the rows of row 685 on three images: `pt685-rig:red` (the packages before), `pt685-rig:green` (the first change) and `pt685-rig:final` (continuation 1: plasma-workspace +stereo3d17 and every look at 20261210.685.2); the upgrade rows take their accounts from red's homes, so red runs first |
| `rows-backdrop.sh OUT STYLES` | what KWin does to the backdrop when the style asks for blur and contrast (`backdrop/*.plasmarc` mounted over the installed style's) with KWin's blur on, against the look without, on 2D and 3D; a control asks for contrast alone (`IMG` names the image) |
| `simulate685.py CASE COLORS OUT` | SIMULATED pictures of the choices left for text over any wallpaper: from a 2D row's captures with a window maximized, each panel's glass and the picture behind it per pixel, redrawn with what shows through transformed as KWin's removed contrast pass did, or with the panel less transparent; each planned per pixel at the percentile the contrast is judged on, and checked |

## The rows and what each shows

- `oxy-new`, `kg-new`, `kgm-new`, `kg9-new`, `kg9m-new`: a new account on each look's default layout: the opacity Plasma reports, the key the layout wrote, the alpha with and without a maximized window.
- `oxy-chosen-opaque` (both sets) and `oxy-chosen-adaptive` (green): an account made on the earlier set, with the person's choice written in; on a style that turns the choice off, Opaque still shows the translucent level.
- `*-upgrade` (green): an account made on the earlier set, then logged in on the new one: the key written once, `[Updates] performed` holds the script, the panel translucent.
- `oxy-upgrade-control-no-update` (green): the same with the update script masked by an empty file: the panel is Adaptive and turns opaque beside the maximized window, so the update is what keeps it translucent.
- `oxy-3d`, `kgm-3d`, `oxy-upgrade-3d`: a 3D output: the panel at the screen's level (shift 0), and the pictures over the look's own wallpaper and a flat wide one.
- `oxy-addpanel`, `kg-addpanel`, `breeze-addpanel` (`ADDPANEL=org.kde.plasma.desktop.emptyPanel`): a panel added in the session as the Add Panel menu adds it (`ShellCorona::addPanel` runs the template through a script engine, as D-Bus `evaluateScript` does): the look's default (translucent) on the edition's looks, Plasma's Adaptive under Breeze, which names none.
- `oxy-set-opaque`, `sb-set-opaque` (`SETOPACITY=opaque`): every panel's opacity set through scripting in the session; before upstream's 0c85cad8 the mode stayed as it was.
- `sb-new`, `qp-new`: Sparky black and QPlatinum, whose styles now offer the choice.
- `state-*.json` also lists each desktop's wallpaper type and icon arrangement, read from Plasma (the Kubabbar looks' desktops on Stereo Image).

## Traps

- The panel added in a row has no window when the row's `free-*` captures start unless the probe waits for it: `waitdocks added N` before capturing, and `analyze685.py` takes the places from `win-added.json`.

- A runner that clears its output folder (`rm -rf "$OUT"/*`) or removes the account's home by variable is refused where removals must name literal paths: make each case folder new (`mkdir` fails on an old one) and leave the home in it.
- A capture's first percentile on a floating panel reads its soft shadow (alpha down to 15 of 255): measure on the panel's glass, the pixels within 16 levels of its own alpha whose colour over black matches the glass's.
- A top bar at a low level (44 of 255) falls under any "alpha of 0.3 or more" cut: define the panel's own pixels by its level, not by a fixed alpha.
- Kubabbar Glass's dock carries the family's 3D icons, drawn per eye with depth of their own: compare the eyes on the glass and give the panel's whole shift, never count its icons.
