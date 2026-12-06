# Studying a new upstream series before a rebase

Before our patches move to a new upstream release (Plasma 6.7 to 6.8 and the 6.9 line, measured 2026-12-06), a study says what the person gets, what leaves, what each patch of ours meets, where the cost sits and in which order the sources move.
Nothing is built: the study reads git, the release records and Debian's packaging, and counts.
A rebase that follows it starts from its tables instead of from the first conflict.

## The sources to read, in this order

1. The release schedule: for Plasma, `community.kde.org/Schedules/Plasma_6` (dates of the soft freeze, betas, the .0 and every bugfix release, and the last one of a series; the LTS line).
2. The release announcement of the .0 (`kde.org/announcements/plasma/6/6.N.0/`) for what a person gets, and the weekly development notes (This Week in Plasma on `blogs.kde.org`) for the next line, each item with its person and merge request.
3. The tarball lists of the old and new release (`download.kde.org/stable/plasma/VERSION/`): `comm -23` of the two lists is the set of sources that left, `comm -13` the ones that joined.
4. Upstream git: tags with their dates (`git log -1 --format=%cI vX.Y.Z`), the branch point of the stable branch (`git merge-base vX.Y.Z master`), commit counts (`git rev-list --count A..B`), and the minimum versions in the top `CMakeLists.txt` at each revision.
5. Debian: versions in each suite (`qa.debian.org/madison.php?package=A B C&text=on&s=unstable,experimental`, several names in one request), and the packaging on salsa (`git clone --bare --filter=blob:none https://salsa.debian.org/qt-kde-team/kde/NAME.git`; read `debian/experimental` and the newest tags: `git diff 'debian/4%6.7.4-3' 'debian/4%6.8.3-1' -- debian/control`).
6. Our published round: each source's `debian/patches/series` from the published `debian.tar.xz`, and `Depends` lines from the round's `Packages` to see who names a package that leaves.

## The per-patch map

[`scripts/patch-map.py`](../scripts/patch-map.py) (run with `python3 -I`) applies our series in order on the upstream tag the package was made from, one commit per patch, and replays each commit onto every target revision with git's three-way merge:

```
python3 -I patch-map.py --package kwin --repo up/kwin --debian ours/kwin/debian \
  --own-origin 'OUR-FORK-NAMES' --debian-series debian-series/kwin.series \
  --base v6.7.4 --target v6.8.4=v6.8.4 --target master=FULL-SHA \
  --work work/kwin --out tables/map-kwin
```

Verdicts per patch and target: clean (exact context), fuzz (the merge is clean, the context moved), conflicts (files and zdiff3 regions counted, each file with its kind: content, deleted-upstream or renamed-upstream), upstream (the merge adds nothing, or the header names an upstream commit the target holds by ancestry or by the same subject), obsolete (every touched file deleted without a rename), translations (po/ only).
After a conflict the patch is replayed with our side kept and the next patch builds on that, so one early conflict does not hide the rows after it.
`--debian-series` marks Debian's own patches so they are counted apart; `--own-origin` names our forks so their commit ids in an `Origin:` line are not taken for upstream's.
Pin every moving target by its full hash and write the hash and its date down: the development line moves every hour.
Run the control first: the series replayed onto its own base must come out all clean (KWin +72 on 6.7.4: 255 clean and 5 translations), or the method is wrong before any number means something.

Counts that answer "where does the cost sit": per subsystem, the patches touching it, the patches and regions in conflict, the files gone or moved, and upstream's own churn on the files we touch (`git diff --numstat BASE TARGET -- FILE`, `git log --format=%h BASE..TARGET -- FILE | wc -l`).
Name the single largest patch's share: on KWin the folded first generations hold about a third of all regions, which says "split it first".

## How a protocol number collision is found

[`scripts/protocol-versions.py`](../scripts/protocol-versions.py) compares a protocol's XML in our tree with upstream's at the target:

```
git -C up/plasma-wayland-protocols archive v1.23.0 src/protocols | tar -x -C proto/v1.23.0
python3 -I protocol-versions.py ours-tree proto/v1.23.0 kde-output-device-v2.xml > versions.tsv
python3 -I protocol-versions.py --opcodes ours-tree proto/v1.23.0 kde-output-device-v2.xml > opcodes.tsv
```

The first form lists every request, event and enum entry with its `since`, side by side, and marks COLLISION where one enum value carries two names.
The second lists each opcode (a message's place in its interface) where the two trees name different messages: a client and a compositor that disagree there decode each other's arguments wrongly.
Then read who sends the colliding value (`git grep capability_disable vTAG -- src/wayland`) and at which version each client binds (`QWaylandClientExtensionTemplate<...>(N)`).
Found on 2026-12-06: our `capability.virtual_stereo` and upstream's `capability.disable` are both 0x20000, and KWin 6.8 sets it for every output that can be disabled.
The cure is a rule set before the next addition: our requests, events and bits go after upstream's highest, renumbered at every upstream release that grows the interface, and every package speaking the file moves together.

## How a removal is measured

A source or a file that leaves is measured, never taken on the commit message's word:
- what it installed or did (its README, its CMake targets, `git show --stat` of the deleting commit);
- whether its code even runs on our session (kgamma's page used XF86VidMode only; wacomtablet's README says "This project only works on X11");
- who names it (`Depends`, `Recommends` of our round's `Packages`; `grep -rl` in our own patches);
- where its function lives now (the moving commit, `git show -M --name-status`, and the file at the new place);
- what a person loses if nothing is done: that is the line for Daniel (the X11 session's entry on the login screen).
A patch whose file moved goes with it to the new file or package (the logout screen moved from plasma-workspace to plasma-desktop: three of our patches move package); a patch whose file was rewritten in another language is ported, not dropped (a C++ settings page rewritten in Qt Quick).

## Traps

- Symptom: `git am --3way` refuses every Debian patch with "could not build fake ancestor". Cause: quilt patches carry no `index` lines, so git has no blob ids to merge from. How found: `grep -c '^index ' patch` is 0. Fix: apply each patch on the base it was made for (`git apply --index`, then `filterdiff` and `patch -F0` for odd ones), commit, and cherry-pick the commits.
- Symptom: translation patches fail on every KDE revision. Cause: KDE's git holds no `po/`; translations live in KDE's translation system. Fix: exclude `po/*` and `poqm/*` when applying and count those patches apart.
- Symptom: a run stops on "unknown revision" for a master pin. Cause: an abbreviated hash typed by hand (`cd6573491c` for `cd65734ccc`). Fix: pin full hashes copied from `git rev-parse`, and do not let one failed source end the whole run (`set -u`, not `set -e`, in the loop).
- Symptom: several patches come out "obsolete" on the development line although their code is still needed. Cause: the files were renamed and merged in one commit (46844092b3, the DRM output layers) with similarity too low for git's rename detection on the diff between tags. How found: the deleting commit, read with `git show -M --name-status`, shows the rename. Fix: classify a deleted file by its deleting commit; a rename is a conflict of kind renamed-upstream, never obsolete.
- Symptom: a patch whose header names an upstream commit shows as "conflicts". Cause: our patch is upstream's commit plus our own adaptation, or upstream cherry-picked it to the stable branch under another id. Fix: read the header's commit ids, test ancestry and then the same subject on the target line, mark the row upstream and keep the raw merge result in its own column.
- Symptom: `sources.debian.org` answers HTTP 302 to a proof-of-work page. Cause: a bot wall. Fix: report it and do not route around it; salsa's git (the packaging repository) and madison hold what the study needs.
- Symptom: a background job's PID file is missing and later commands run in another folder. Cause: `cd DIR && nohup CMD &` puts the whole list in the background, `cd` included. Fix: `( cd DIR && exec nohup CMD > LOG 2>&1 ) & echo $! > PIDFILE` from an absolute path, and stop jobs by that PID.
- Symptom: a 6.8 binary cannot be installed beside the 6.7 set. Cause: Debian's `dh-sequence-plasma` adds a common base-version dependency (`plasma-version-base-6.7`) to every Plasma binary. Fix: plan the whole Plasma set as one move; only Frameworks, Qt and the system libraries can stay if their versions meet the new minimums.

## What the study leaves

A first page a person reads in two minutes (what is new, what it costs in counts, what must be decided and by whom), the measured removals, the defaults of ours checked against upstream's at each revision, the map's counts per package and verdict, the cost per subsystem, the order of the move from the build dependencies, and the tables with the commands that remake them.
