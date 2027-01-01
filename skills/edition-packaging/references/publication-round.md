# A publication round: frozen tree, pre-round checks, upgrade proof, reading a failure

A core limit of exactly 1 suppresses the piped core helper; a zero limit does not, as the [crash trap](../../stereo-proof-rig/SKILL.md#traps-that-fooled-us) explains.

**For the maintainer who turns accepted packages into one signed repository state.**
The round's scripts take a build-repository commit, check it, build the new tree from the accepted packages, prove that an installed edition upgrades to it, and stop on the first failure.
Written on 2026-11-06 from the rehearsal described under "Rehearse before the real round"; the machinery is the round folder's `official-part1.sh`, `pre-round-checks.sh`, `round-worktree.sh` and `run-proofs.sh` with its `proof-scripts/`.

## Before a round: what the merged tree holds that no stage carries

Start with a fetched, clean build-repository commit and the current cohort stage list.
A merged recipe can be newer than every stage even when the publication gate is green: that gate checks the selected packages, not recipes that nobody selected.
Keep one reconciliation table with package or source, published version, newest selected stage and its path, recipe version and source line, the change a person gets, and the action needed.

1. Read the published `Packages` and `Sources` indexes, and every binary and descriptor in every stage the cohort names.
   Read a Python cohort list with `ast.parse` and `ast.literal_eval` of its `STAGES` assignment; importing the module can write the shared cohort files.
   Match the source through each binary's `Source` field, including an explicit source version, as Debian Policy 5.6.1 specifies; a recipe folder name is not necessarily its source name.
2. Inventory the tracked producers, then read their version expressions without running them:

   ```sh
   git fetch origin +refs/heads/main:refs/remotes/origin/main
   git status --porcelain
   git ls-files sparky-os/packages sparky-os/upstream > recipe-files.txt
   rg -n 'VERSION=|NEW_VERSION=|NEXT=|--next |--newversion|edition_version' \
       sparky-os/packages sparky-os/upstream
   ```

   Check `CHANGELOG`, `debian/changelog`, version environment files, JSON suite manifests and the folders the producers name too.
   Resolve a successor to its current source; an older producer retained in the tree is not the shipped recipe.
   Parameterized producers need a row for each version that must be kept, including a compiler used to seed its successor.
   Inspect missing or uninitialized source checkouts explicitly; an empty folder is not evidence that no recipe exists.
3. Compare versions with dpkg, not string ordering or a version guessed from a filename:

   ```sh
   dpkg-deb -f "$DEB" Package Source Version Architecture
   dpkg --compare-versions "$RECIPE_VERSION" gt "$PUBLISHED_VERSION"
   dpkg --compare-versions "$RECIPE_VERSION" gt "$NEWEST_STAGE_VERSION"
   find "$BUILD_SCRATCH" "$LANE_STORAGE" -maxdepth 5 -type f \
       \( -name 'PACKAGE_*.dsc' -o -name 'PACKAGE_*.deb' \) -print
   ```

   A missing published package or stage is written as absent, not version zero.
   Keep full epochs and Debian revisions; distinguish the pipeline's terminal `+lc1` packaging mark from a source recipe that has not added it yet.
   A stage elsewhere is an **unlisted stage**, not an unbuilt package.
   Verify its descriptor, exact binaries, source components, build record, checksums and acceptance before proposing it for the cohort.
   A descriptor alone, or an unsealed candidate of the same upstream version, is not a publication stage.
   Name unreadable directories and the depth bound; do not turn a bounded search into a claim about every disk.
4. Build missing small packages from the merged commit with their own recipes and provenance init.
   Give each recipe its own source date; unset an earlier recipe's `SOURCE_DATE_EPOCH` before the next init.
   Retain the complete source package and rebuild its binaries from that descriptor so `.buildinfo` and `.changes` describe the staged files.
   Compare payload, controls, permissions, ownership and links with the recipe output; describe archive timestamp differences separately.
   Require complete clean build records, Lean Code and HR checks, lintian compared with the published lines, the zram gate with its notes read, and the archive link gate where applicable.
   Supply unchanged edition dependencies on both the candidate and previous sides of that gate.
   Prove the exact upgrade with apt's `Inst` lines and the actual installed version; no removals alone does not prove an upgrade happened.
5. Hand back the stages, checksums and table, plus the larger builds and missing dependencies that remain.
   Keep the round's current frozen inputs read only; copy, never hard-link, a stage or published archive.
   Do not edit the coordinator's cohort list from a worker lane.

Trap found while preparing a round:

- **Symptom:** a package selected for a round was older than the accepted recipe, and other merged recipes had no selected stage at all.
- **Cause:** the cohort was assembled from known stage folders; nobody compared all current recipe versions against both the published indexes and every selected stage.
  An exact newer stage outside that list was missed too.
- **Fix:** build this table before freezing the round, locate unlisted stages with a bounded search, build the missing small packages, and name the large work explicitly.
- **How found:** the recipe's `VERSION` and changelog were read against the published control and the staged descriptor, then every listed stage was inventoried by binary/source identity.

The pre-round checks also run `python3 iso-build/tests/test-zram-check.py`, in the same isolated container form as the other checks.
Prove a new check twice on immutable copies: green on the merged tree, red after disabling one gate refusal deliberately.
The red summary must name the failed check, end with the round-stop message, and return 1.
A summary pipeline runs in a subshell; update the aggregate failure variable outside it, or a printed FAIL can still return success.

### A stage taken only in part

Inventory the binaries before choosing folders:

```sh
dpkg-deb -f PACKAGE.deb Package Source Version Architecture Sparky-Lean-Code
dpkg --compare-versions OLD_SOURCE_VERSION lt NEW_SOURCE_VERSION
```

Keep a take list and a leave-out list with each stage, exact relative filename, source, source version, binary name and architecture.
Choose one authoritative source generation, including its HR and debug companions, then keep its descriptor, checksum-bound source components, buildinfo, changes and build record together.
A parent stage can contain a superseded installer, hardware helper or compositor alongside packages still needed by the round.
An input retained for another recipe is not a second candidate to publish.
Never copy that parent wholesale into the cohort.
Where a selected binary has the same version and architecture as a published binary, compare their SHA-256 too: equal bytes need no replacement, and different bytes at one published identity stop selection.

Traps found by archive and source inspection in ORDER 587:

- **Symptom:** the advertised supersession list leaves older packages beside their successors.
  **Cause:** the review named the obvious shared library but missed another source in a partial stage.
  **Fix:** compare every binary's source identity and version, then emit exact leave-out filenames for all older generations, not just the sources named in the brief.
  **How found:** reading the controls exposed an older hardware helper, installer settings and compositor in otherwise useful stages; dpkg's version comparison selected their accepted successors.
- **Symptom:** a working staged program has no publishable Lean Code source.
  **Cause:** its application build is staged as one unqualified binary; the descriptor, HR companion and release build record were never made.
  **Fix:** record a successor-build gap and keep that binary out of the take list until the tree's source preparation and release gates finish.
  Do not infer qualification from a version suffix alone: inspect `Sparky-Lean-Code` and the source closure; some qualified packages have no `+lc1` in their version.
  **How found:** Kamoso's staged control had no mark and its stage had no matching descriptor, unlike the qualified Camera page beside it.
- **Symptom:** a large compiler or suite is reported unbuilt although exact accepted outputs exist.
  **Cause:** the known stage list omitted outputs under another scratch root; the recipe keeps its result under `out`.
  **Fix:** search for manifests and descriptors too, then check the binaries, source closure, clean complete records and acceptance before proposing the discovered output.
  Keep an older compiler needed as the build seed separately from its successor's publication set; duplicate binary names cannot both be authoritative.
  **How found:** the version environment files and suite manifest matched retained outputs whose SHA256SUMS and records verified.
- **Symptom:** checksums and the lc1 control mark pass, but the build record says `unrecorded: ["buildinfo"]`.
  **Cause:** the staged build has its source and binaries without the binary build's metadata.
  **Fix:** retain this as a qualification gap; rebuild the small package through its recipe and source-build route before selecting it.
  Never edit the old record to make it look complete.
  **How found:** reading every selected source's record found this in the look package; its stage had no `.buildinfo` or `.changes`.
- **Symptom:** a complete clean record names a descriptor hash different from the staged descriptor, although the stage's SHA256SUMS passes.
  **Cause:** the manifest and record certify different descriptor bytes; checking each file against only one of them misses the disagreement.
  **Fix:** compare every recorded binary and metadata hash with the actual staged file, and hold the affected source until its source and build evidence agree.
  **How found:** the graphics helper's record bound another `.dsc` hash in three successive stages; the source-component manifests themselves verified.

A source-closure take list is an exact set of paths, not just source/version pairs.
Cross-check the ancillary expansion against the successfully qualified artifacts and the copied pool manifest in both directions.
A shared orig tar may be referenced by both excluded and selected descriptors; a duplicate recipe build may have the same version with different receipts.
Only the exact qualified closure decides which of those paths is taken.

- **Symptom:** the expanded take list had the expected file count but selected three receipts of a discarded duplicate build and omitted a relocated record and two shared source components.
  **Cause:** ancillary ownership was inferred from source/version and the first descriptor encountered, without comparing the complete path sets.
  **Fix:** bind selection to the exact successfully qualified artifact manifest, retain all other paths with their leave-out reasons, and assert set equality with the copied pool, rather than comparing counts.
  **How found:** a two-way path-set comparison exposed three extras and three omissions despite equal totals; after correction all paths matched, with the discarded receipts still explicit in the leave-out list.

### Repair a receipt gap without choosing a different accepted binary

A missing or disagreeing build receipt is repaired by rebuilding the exact retained descriptor in the lane's own builder.
Compare every payload and control member, including modes, ownership and links, with the accepted archives before admitting genuine rebuilt receipts.
Keep both the initial failure and the member comparison.
A matching HR companion alone does not establish equality of the primary archive.
When a member differs, hold the source and its required companions; continue the remaining freeze if its dependencies permit, following the coordinator's cohort ruling.
Do not substitute the rebuilt binary or attach its receipts to the accepted archive without equality.
If the build record names another descriptor, search only the authorized bounded inputs and say which descriptor was actually rebuilt; an unavailable recorded descriptor leaves the original source identity unproved.

- **Symptom:** the replacement freeze stopped twice for receipt-only gaps, then a Graphics rebuild produced seven different payload/control members although its HR archive matched.
- **Cause:** the accepted cohort contained missing binary receipts and a descriptor hash disagreement; neither the manifest nor matching companion bytes certified the primary binary's relationship to the available descriptor.
- **Fix:** rebuild the retained descriptor, admit complete genuine receipts only after all-member equality, and hold a differing source with its required family. For this cohort the coordinator required Graphics and both Qt sources to travel together, so all three stayed out while the remaining cohort continued.
- **How found:** Calamares branding's two archives matched and its repaired receipts passed the source audit; Graphics' streamed payload/control maps exposed five differing installed files and two control members. The original recorded descriptor was absent from the bounded search, so its origin was not inferred.

### Compare generated kernel-meta versions with the published controls

A round suffix is a Debian version input, not merely a unique label.
Before staging generated metas, read each published kernel-meta Version and require `dpkg --compare-versions "$new" gt "$published"` for a replacement.
Perform that comparison for every generated binary, including kernel metas whose version is independent of the ordinary round version.
After generation, repeat it on `dpkg-deb -f "$deb" Version`, and retain the installed-target check in the upgrade proof.

- **Symptom:** apt's simulation offers many upgrades, no removals and nothing kept back, but does not offer two selected kernel metas.
- **Cause:** a generated `7.3.4+stereo3d18+round20261121.794` sorts below published `7.3.4+stereo3d18.703+lc1`; the added plus suffix is less than the existing dot suffix in Debian version ordering.
  The round preparer supplied that suffix without comparing the resulting version to the published control.
- **Fix:** reject that generated version before freezing and generate a monotonic version through the recipe's supported input; an already frozen failing pool stays blocked, with its target mismatch preserved.
  The correction still needs source receipts, qualification and the actual installed upgrade proof.
- **How found:** ORDER 794's installed-target assertion compared 61 selected upgrades against the full apt Inst log and named both missing metas, despite a simulation with 78 Inst and zero Remv.
  No real upgrade had run when the check stopped.

### Check the whole output set before repairing receipts

Before comparing members, compare the exact binary filename sets from the accepted descriptor, existing receipts and retained stage with the rebuild's outputs.
Require every primary, debug and HR archive named by the source to have an accepted reference.
An equality check over only the files found in both folders cannot certify a missing companion.
Keep the set comparison beside the member comparison and the repaired receipts.

- **Symptom:** a receipt repair appears possible because the main binary and descriptor are present, but an existing receipt names a debug archive absent from the stage.
- **Cause:** comparing only retained files would leave part of the source build without an accepted reference.
- **Fix:** hold that source when the missing reference cannot be recovered within its authorized stage; do not manufacture an accepted debug archive from the rebuild.
  For complete sources, require equal output sets before checking every payload and control member.
- **How found:** the receipt filenames exposed two incomplete source families during ORDER 794; eleven other repairs passed both exact output-set equality and all-member comparison.

### Carry a held generation through dependency selection

A newer accepted binary without its own source closure remains held under the coordinator's ruling.
Select the newest earlier accepted generation whose complete closure is available; if it is already published, retain the published bytes.
Read every candidate's actual dependency constraint against that version before freezing the pool.
Hold any dependent source whose version requirement cannot be met, and stop the round when a required meta cannot survive that hold.

- **Symptom:** retaining an earlier complete library appears to solve a binary-only stage, but a separately staged integration pack still cannot install.
- **Cause:** the pack requires the held library's newer version explicitly; acceptance of the pack does not relax that constraint.
- **Fix:** keep both the newer library and that pack out, name the retained published version and each unsatisfied relation, and qualify the remaining metas against the actual supplied universe.
- **How found:** ORDER 794's source inventory found no complete intermediate layer, and reading the integration pack's Depends exposed its minimum version; the required edition meta passed its archive check with the earlier published layer retained.

### A clean successor when the accepted descriptor cannot reproduce its binary

An exact receipt repair and a new source-built successor are different operations.
When the available descriptor does not reproduce the accepted binary and the recorded descriptor is unavailable, keep that failed repair and obtain an explicit successor ruling.
Build the new version from the authorized recipe, retain its real source-build receipts, and compare the result with the accepted installed package.
Compare every member's path, type, mode, owner and link; restore script/data files through their verified HR blobs before comparing authored bytes.
For compiled files retain exported dynamic symbols, NEEDED entries and complete string-table dumps, with only the authorized version/build-identifier differences normalized.
Report compiler and Lean toolkit versions independently; projected bytes from different toolkit versions need not be identical when the authored bytes are.
Keep short binary-section fragments separately from actual strings, rather than silently removing them from the evidence.

- **Symptom:** the Graphics receipt repair changed installed files even though its HR companion matched; the recorded descriptor was no longer available.
- **Cause:** the retained descriptor was not sufficient evidence for the accepted compiled archive, and a later Lean renderer also changed projected script bytes.
- **Fix:** preserve the failed repair, build an explicitly authorized version-only successor with genuine receipts, then compare restored authored files and compiled interfaces against the accepted archive. Keep its exactly pinned Qt family together. Never weaken the all-member equality required for an ordinary receipt repair.
- **How found:** streamed member comparisons separated the source mismatch from projection differences; verified HR restoration matched authored files, while ELF exports, NEEDED libraries and string dumps established the successor comparison. Its actual source build and all 14 package tests were retained separately.

### Discovery depth and processor variants

State the directory-discovery bound separately from the depth used to inventory a discovered stage.
Inspect a brief's named subfolders explicitly, retaining the same read-only rules and recording unreadable paths.
A file search bounded from the storage root can omit an accepted generation inside `stage/superseded/SOURCE-VERSION/` even though it found the stage itself.
Record which files were inspected; directory discovery alone is not source-closure verification.

Read `Architecture-Variant` beside `Architecture` when inventorying processor-specific archives ([processor-level packages](cpu-level-packages.md)).
An archive named with `amd64v3` can still say `Architecture: amd64`; keep its variant in the identity used to compare it with published binaries.
A shared native architecture and version does not make a variant an in-place replacement for the baseline.
Neither its filename nor its control field establishes publication acceptance.

Traps found during bounded discovery in ORDER 701:

- **Symptom:** the requested hardware helper generation was missing from the initial file inventory, while newer held generations were present.
  **Cause:** the four-level file search from the build-storage root stopped above the accepted files inside the named superseded subfolder.
  **Fix:** keep directory discovery bounded, then inventory the discovered stages and explicitly named subfolders with a separately stated depth.
  **How found:** a direct read-only search of the brief's named superseded folder located the exact descriptor and both binary companions.
- **Symptom:** baseline and processor-specific binaries appeared to share the same package/version/native-architecture identity.
  **Cause:** the first inventory kept `Architecture` but omitted `Architecture-Variant`.
  **Fix:** retain both fields and keep variants outside the candidate set until their own acceptance is recorded.
  **How found:** controls of staged stereo-library variants said `Architecture: amd64` while their filenames named `amd64v3`; reading the additional control field distinguished them.

### Check source closure before copying an accepted binary cohort

An accepted application test and a complete binary `SHA256SUMS` do not establish that its source archives and receipts survived cleanup.
Before the large copy, group the accepted binaries by their control `Source` and source version, then require a matching descriptor and its named components for every group.
Search the explicitly named outputs as well as bounded discovered stages; a result directory need not be named `stage` or `out`.
Keep missing paths and unreadable directories in the search evidence, and distinguish "absent from the allowed search" from "absent everywhere".
A receipt-only repair requires the retained descriptor and binaries; it cannot manufacture a missing descriptor or certify regenerated source archives.
Report that source gap and keep the affected generation out until its source recovery or successor build is authorized and qualified.

Traps found in ORDER 794:

- **Symptom:** a fully accepted multimedia cohort has 101 checksum-correct binaries but no matching source descriptor or build receipt for any of its six source generations in the allowed search.
  **Cause:** the retained stage contains only binaries, its checksum manifest and its retention note; neither acceptance nor binary checksum verification checks source retention.
  **Fix:** perform the per-source completeness check before freezing a pool, report the exact missing generations, and stop their selection without substituting an older descriptor or inventing receipts.
  Recovery was not performed in this preparation; a search outside the authorized scope or reconstruction needs its own instruction.
  **How found:** binary controls identified the six source/version pairs; a bounded metadata search and an independent stage-directory listing found no matching descriptors, buildinfo, changes or build records.
- **Symptom:** a no-follow directory walk still reads an archive through a symlink, or a missing explicitly named output silently disappears from the inventory.
  **Cause:** `os.walk(..., followlinks=False)` only prevents recursion into linked directories; file opens and a linked root can still follow links.
  **Fix:** reject symlink files and directories, check each explicit root's ancestors, record skipped links and missing directories, and retain separate directory-discovery and stage-file depth bounds.
  **How found:** inspection of the inventory's file-open path exposed the gap; temporary-directory fixtures cover a linked file, linked directory, linked root ancestor, missing root, depth limit and explicitly named output.

### Compare installed paths as well as archive listing lines

Keep the complete `dpkg-deb -c` diff, then map every removed line to the archive member it describes.
Normalize only the presentation of directory paths (`./usr/` and tar's `./usr` name the same directory); retain file names, modes, ownership, links, sizes and content hashes separately.
A timestamp change is a changed listing line, not a removed installed file.
Keep reviewed explanations keyed by binary and installed path beside the raw comparisons, and refuse an unreadable listing line.
For an HR blob, follow the old manifest to its installed file and verify the replacement blob against the successor manifest after decompression.
A content-addressed blob's name changing alone does not show loss of the authored file.

Traps found while qualifying a round:

- **Symptom:** the comparison reported thousands of unresolved directory listing lines although their contents remained.
  **Cause:** `dpkg-deb -c` prints trailing directory slashes that the tar member names can omit; the archive root may be `.` rather than an empty path.
  **Fix:** normalize those directory presentations before matching, keep all metadata changes visible, and test root, ordinary directory, symlink, hardlink, names containing spaces and malformed input separately.
  **How found:** the unresolved lines were compared with the independently streamed tar member map; rerunning against the same immutable inputs resolved the false entries without dropping a diff line.
- **Symptom:** fresh generated kernel metas would stay at the published version while the other task metas upgraded.
  **Cause:** their versions derive from the kernel recipe independently of the meta source version, and a version without the published terminal `+lc1` sorts below that published version.
  **Fix:** use the generator's supported kernel-meta suffix for the round, including the terminal mark, compare every generated binary version with dpkg, and retain the actual source-built generation. Do not repair the control files after building.
  **How found:** a per-binary generated-versus-published control table exposed the ordering before the pool froze; `dpkg --compare-versions` confirmed it and the regenerated versions sorted above every published kernel meta.

### A stage accepted after the proof froze

A passing transaction and link check qualify their recorded archive identities, not every package that later enters a stage folder.
If a stage is accepted during that check, follow the coordinator's written instruction: rerun against the extended pool unless that instruction explicitly permits a separate hand-off for the round.
With that permission, finish the frozen check, retain its pool hash, and supply a separate per-source reconciliation and exact add/leave-out filenames for the late stages.
Name both scopes in the report; the person publishing still qualifies and rehearses the extended pool.
A later successor replaces the old source family, including its companions and metadata; it is not added beside it.

Trap:

- **Symptom:** a green installed proof is cited for a cohort whose FFmpeg, player, stereo library or thumbnailer arrived after its inputs froze.
- **Cause:** the accepted stage list advanced while the test was running, but the report treated that list and the frozen archive pool as the same thing.
- **Fix:** retain the exact proved pool and, only with explicit permission, a separate late-stage add/leave-out list; otherwise repeat the proof with the new pool. Check each late descriptor, component hash, binary Source field and listed build-record hash in place. A descriptor stored in the source subfolder may be checksum-covered separately from an architecture's binary build record; state which record actually names it.
- **How found:** compare the frozen index hash and transaction targets with the late binaries' Source versions and the time of the coordinator's exception. Resolve relocated source metadata only inside that stage's known source folder and require the exact recorded hash.

#### Qualify the pool after late acceptances

1. Verify the late stage's SHA256SUMS, then cross-check its descriptor, source components, .buildinfo, .changes and build record. Compare the source version with both the published and prepared versions using dpkg. Compare binary names, architectures, exact dependency relations and installed members against the generation the stage would displace. Record the function of every removed member. An unchanged orig archive can serve the replacement once its hash agrees with both descriptors.
2. Regenerate the metas from the merged build commit and the revised package catalog. Compare each meta's payload members and control relations with the prepared binary. Account for changes to Depends, Recommends and architecture coverage as well as version and receipt changes.
3. Update the take list, leave-out list and manifest from the same selection. Retain each displaced archive with its checksum. Regenerate the pool sums, APT indexes and candidate tree. Run `make-only-ours.py` on the resulting candidate and compare its outputs with the files in the selected APT policy package. A difference requires a qualified policy successor and another index refresh.
4. Verify installability against live Debian. If the scan is focused, record the changed package identities and their reverse-dependency coverage. Attribute residual failures on the same signed archive inputs. Run case e from the recorded published base, check the exact Inst versions and zero kept back, and measure each Remv. Bind both checks to the final pool hash.

Trap:

- **Symptom:** a later acceptance passes its receipt checks but makes an accepted settings page uninstallable when selected for the prepared pool.
- **Cause:** the fix was built on the published branch. The prepared pool already held a newer version of the same source with a different feature and an exact-version companion. The settings page required the prepared generation and explicitly broke older companions.
- **Fix:** qualify a source successor containing both accepted changes before selecting it. Compare the settings page's dependency and the old and new installed paths, then repeat the checks on the combined candidate.
- **How found:** dpkg version comparison and binary control fields exposed the impossible dependency. The payload comparison showed the older package removed the new feature's helper and took back the launcher the settings page now owned. The newer package's launcher still lacked the late fix.

### Reused source components keep the selected generation's identity

An upstream orig archive can be shared by an old held descriptor and its accepted successor.
The archive's basename and first inventory owner do not decide which source generation takes it.
When admitting an exact metadata-qualified path, copy its source name and source version from that qualified closure as well as its hash and size.
Audit the independently copied pool again so a stale table label cannot create a descriptorless source group.

Trap:

- **Symptom:** auditing the copied pool creates a source group without a descriptor, although every copied hash agrees.
- **Cause:** Plasma PA's reused orig archive and detached signature inherited the first descriptor's +stereo3d1 label while the qualified closure was +stereo3d2.
- **Fix:** the qualified closure's identity overrides the initial inventory owner; correct the two report rows without changing any archive or pool manifest.
- **How found:** a copied-pool metadata audit grouped those two paths separately; a fixture with held and accepted descriptors sharing one orig archive failed before the correction and passed after it.

### Resume an unchanged pool after a capacity ruling

A written increase in scratch allowance changes the resource envelope, not the frozen cohort.
Remove the incomplete roots and data no completed check needs before restarting the whole failed target scope.
Verify the pool manifest and every listed checksum, and keep annotations unchanged too when the ruling says no pool file changes.
Apply the new free-space floors to both the outer monitor and archive qualifier.
Retain sampled usage, maximum observed allocation, sampling interval and disk free-space values; a sampled maximum is not a continuous high-water mark.
Worker count can change within the measured paired-root budget while the validator files and target set stay unchanged.

Trap:

- **Symptom:** the installed proof and native archive checks pass, but the required meta source remains unqualified after a capacity stop.
- **Cause:** the previous allocation cannot hold the paired dependency roots, verified cache and stop margin together.
- **Fix:** obtain the coordinator's written resource ruling, clear incomplete scratch, verify the unchanged pool and rerun the complete failed scope with explicit limits and retained peak samples.
  Late accepted work still follows its own cohort ruling; a capacity increase does not admit it.
- **How found:** the old 9.6 GiB guard stopped with one complete top-meta root and an incomplete predecessor; Continuation4 authorized16 GiB and a12 GiB root free-space floor, so the same60 targets could be retried without regenerating packages or lists.

### Public indexes between bounded invocations

One copied pool can need separate complete native and meta invocations to stay inside its scratch allocation.
By default, each invocation compares old and new against one frozen signed public snapshot.
The checked archive-transition exception described below may qualify a predecessor in a dated or mixed view; it never changes the candidate view.
Record every invocation's metadata hashes; do not infer that a later invocation read identical public indexes.
If an external index refreshed, retain the record diff and check every selected resolution identity on both sides.
A changed selected input needs fresh qualification under the intended snapshot; an unused index record is reported without pretending that its program was tested.

Trap:

- **Symptom:** native and meta qualification metadata name different public index hashes although the pool manifest did not change.
- **Cause:** Sparky's tiamat archive refreshed five upstream programs between two bounded invocations.
- **Fix:** require parent and private worker metadata to agree inside each invocation, retain both signed snapshots, diff the changed records and audit all selected identities against those changes.
  Keep the local pool identity and the external snapshot identities distinct in the hand-back.
- **How found:** comparing all 15 metadata entries located tiamat's InRelease and Packages changes; the record diff identified code, librewolf, meru, nuclear and opera-stable with unchanged relationship fields, then resolution package identities showed whether they entered any qualified root.

### A required package outside the accepted cohort

Resolve generated hard dependencies against the selected pool, published indexes and the edition's declared signed archives before freezing.
If only an unlisted stage provides a dependency, name it as such and check its source receipts; its presence is not publication acceptance.
Keep the designed dependency and obtain the coordinator's source-generation decision rather than deleting it to make APT pass.

- **Symptom:** a simulated dist-upgrade offered 111 upgrades and zero removals but kept the desktop meta back.
  **Cause:** the generated meta required the sound-defaults package, absent from the published tree and selected pool; the journal had accepted it but the take list omitted its stage, which also lacked binary buildinfo and changes.
  **Fix:** report the exact kept package and missing dependency, confirm its journal acceptance with the coordinator, qualify the retained source through a genuine rebuild, and repeat the combined proof on one extended pool. Never equate zero removals with a successful uplift.
  **How found:** an exact-version install simulation named the unsatisfied Depends; the bounded stage table located its archives, the receipt audit found `unrecorded: ["buildinfo"]` and no matching changes, and the coordinator supplied the missing journal acceptance.

### A verification monitor must be able to measure its scratch

Run archive qualification as the lane UID with an explicit writable HOME and private HTTPS APT configuration.
A scratch measurement that fails is a refusal, not a size of zero or permission to continue without the monitor.
Stop only the owned task named by that monitor and retain its diagnostic before retrying.

- **Symptom:** `du` reported permission denied on an archive context and the budget monitor exited while its child task still existed.
- **Cause:** a root verification invocation created a private mode-0700 directory that the lane UID could not inspect; the monitor did not handle a failed measurement.
- **Fix:** use the lane UID for the archive gate, repair ownership only inside the lane's scratch, and make measurement failure stop the literal named task. Exercise that refusal with an unreadable-measurement fixture.
- **How found:** the monitor's traceback and directory owner/mode identified the failure; its fixture then proved the exact stop command and refusal exit.

A live held stage can also change after initial discovery.
Retain disappeared paths as observations, inspect the newly seen descriptor/binaries within that named root, and report a newer unlisted generation without adding it to the frozen pool.
The pool's accepted copies and checksum identity stay independent of that live folder.

- **Symptom:** a whole-pool lintian scan had produced no verdict while its pre-extraction scratch passed 4 GiB beside active archive-link roots.
- **Cause:** submitting every binary together retained many extracted source groups before finishing the scan; compressed pool size did not predict its peak allocation.
- **Fix:** stop that incomplete invocation without counting it, then scan complete source families one at a time, keeping both architectures and companions together. Pair each family with every corresponding published binary, retain return codes and raw tags, and assert full current/published coverage before calculating the delta.
- **How found:** measured scratch separated lintian's growing extraction tree from link roots; the replacement driver emitted each completed family with its binary counts and diagnostics while staying inside the shared lane budget.

- **Symptom:** a real `init.d-script-missing-lsb-section` warning remained in the raw diagnostic list instead of the tag totals.
- **Cause:** the tag parser allowed letters and hyphens but not the dot in this valid tag name.
- **Fix:** retain raw output, parse dotted names too, and explicitly reclassify the previously retained line when rebuilding the delta; do not rescan or alter package archives for a reporting-only correction.
- **How found:** the final QEMU family had the same warning on both sides. Reparsing added exactly one tag to each total, preserved every raw log hash, and left the complete delta unchanged.

- **Symptom:** the 9 GiB guard stopped concurrent archive qualification and lintian below the brief's 10 GiB allocation, after hundreds of dependency cases had resolved.
- **Cause:** four paired Qt dependency roots, their verified archive cache and another check's extraction tree share one allocation; bounding each check independently does not bound their sum.
- **Fix:** retain the interrupted contexts as incomplete evidence, remove their unpacked roots, verify every reused cache object's content hash, and repeat the complete archive gate with fewer workers under the combined guard. Use one worker when one paired case approaches the allocation. Reuse only completed paired lintian families against the same sealed pool, validating coverage and retained raw diagnostics; an interrupted family is rerun. Never infer an archive pass from resolved cases alone.
- **How found:** the guard recorded exact scratch/free-space bytes and stopped only named owned containers; per-directory measurements identified the overlapping roots, and the bounded invocation uses fresh contexts with the unchanged frozen binary inputs.

Worker count and the CPU quota available inside one check are separate controls.
Two simultaneous large theme closures can still exceed the allocation; one Python worker leaves room for their paired roots.
The build repository's `tools/publication-reconcile/archive-one-worker.py` configures the toolkit's worker-count provider while native subprocesses retain the container's four-CPU quota.
Keep every validator file identical to the frozen tree and retain its hash comparison; test complete ordered item coverage, refusal propagation and the release command's return/exit status before using the adapter.
This configures scheduling only; a partial run is still incomplete and every selected package is checked again.

### A clean simulation can still select the old edition

The flat candidate index must carry the same Release Origin used by the edition's preferences.
Before the real transaction, require an exact-version Inst line for every installed package selected for replacement in the frozen pool.
Retain a target table derived from the audited controls and reject a check that exercises no installed replacement.

- **Symptom:** the simulation returned zero removals and nothing kept back, but offered only unrelated Debian updates while selected Qt and edition successors stayed old.
- **Cause:** a regenerated flat Release omitted Origin, so the edition's origin pin continued to prefer the published packages over the newer local candidates.
- **Fix:** restore the declared Origin/Label in the local index, seal the corrected index, and restart the actual proof from the untouched published baseline. Keep the invalid attempt separate and check exact selected versions before installing.
- **How found:** the Inst lines had none of the expected successors; the before snapshot still held published versions, and the Release metadata explained the preference mismatch. The corrected simulation offered 250 Inst and all 164 installed selected replacement targets; negative checker fixtures refuse missing or wrong-version Inst lines.

### A build record that says the tree was dirty

- **Symptom:** the gates pass a package, its sums agree, and its `*.sparky-build.json` says `"recipeDirty": true`: nobody can tell which source made it.
- **Cause:** the package was built while an edit was not committed yet. The gates read the package and its sums, not this field.
- **Fix:** commit, build once more, and compare the two builds file by file: the `dpkg-deb -c` lists, then the sums of the unpacked files. Only the changelog and the seals over it may differ, or the difference has a name.
- **How it was found:** by reading every record of the stage; the check is a dozen lines: for each `.dsc` a record beside it with the same source and version, `recipeDirty` false, a `recipeCommit`, and the SHA-256 of each `.deb` as it lies in the folder.
- **How to apply:** run it on every stage before the hand-back and before the round, once on a stage with a planted dirty record; "nothing to read" is a failure of its own. Commit before the first build, notes and changelog included.

### An upgrade shown only by plans, with DKMS autoinstall off

- **Symptom:** every plan (`apt-get -s full-upgrade`) reaches the new kernel with no `Remv`, and nobody has seen the module of that machine built by the upgrade.
- **Cause:** a plan runs no maintainer script. `/etc/dkms/no-autoinstall`, which makes an upgrade rig quick, also skips the one step that can fail on a new kernel.
- **Fix:** upgrade a machine for real. In a fresh container: the published round as a local source, the published kernel with its headers, the lock, the module and the driver installed, and the module built and signed for the old kernel. Then change the source to a tree of the published round plus the stage and run `apt-get -y full-upgrade`, no `-s`, autoinstall on, with its output kept as the log of what the person is shown.
- **What a pass is:** exit 0; no `Removing` or `Purging` line; nothing kept back; `dpkg --audit` empty; the new image and headers installed; and every module that was there before is there for **both** kernels, by `modinfo -F signer` and `modinfo -F vermagic` of each file, not by `dkms status` alone. The row fails when there was no module before the upgrade, or it would prove nothing.
- **Trap, the kernel's name:** a container answers `uname -r` with the kernel of the computer it runs on, whose headers it does not have, so the packages' scripts choose kernels as they would on no real machine. Put a small `uname` in `/usr/local/bin` that answers `-r` with the published kernel's release and hands everything else to `/usr/bin/uname`.
- **Trap, a base image older than the archive:** the plan carries the base image's own updates too. Read them once and keep them apart from the stage's lines.
- **How it was found:** by looking for a module file at the end of an upgrade log and finding none.
- **How to apply:** one row per module package on one flavour and one module on each other flavour; about 20 minutes a row for NVIDIA's modules at four threads. Plans stay useful beside it for the combinations.

### A module published without the lock of its own revision

- **Symptom:** Hardware Setup says that apt cannot install NVIDIA's driver with the edition's module, for the older cards and the current ones alike; the module's own page in the repository looks right.
- **Cause:** the lock package pins the driver's packages and names the module at its own revision. With a new module and the published lock, apt reaches two conflicting assignments.
- **Fix:** the module and its lock are one source and leave in one stage and one round.
- **How it was found:** `sparky-stereo-hardware/tests/request-meets-the-repository.sh TREE` on a tree made of the published round and the stage: it asks apt exactly what Hardware Setup asks. Four of four requests pass with the locks and four of four fail without them.
- **How to apply:** make that tree for every driver stage: link the published pool, add the stage's packages, and write new indexes in which the stage's packages replace those of the same name. The published round has a separate `binary-all` index: a tree made from `binary-amd64` alone has no `sparky-stereo-apt`, and the check answers "CANNOT JUDGE".

### A clean simulation does not run maintainer scripts

After a required package's configuration fails, preserve the complete transaction, installed statuses and `dpkg --audit` before changing anything.
A source needed by the edition metas cannot simply be removed from the cohort.
Do not turn that failed transaction into a pass by deleting its hook or silently replacing the configuration that triggered it.
Supply a focused reproducer and a proposed source fix separately; the successor and the combined transaction still need qualification.

- **Symptom:** a simulation offered 170 Inst, zero Remv and no kept packages; the real upgrade returned 100 and left the top edition and language meta unpacked.
- **Cause:** the new language task's postinst called its queue helper, which rejected the baseline's comment-only generated locale file because no `LANG=` assignment existed. The helper handled an absent file differently from an existing file without that assignment.
- **Fix:** hold the required transaction and report the exact dependency chain. Propose treating an unset assignment consistently with the existing absent-file rule while preserving rejection of unsupported explicit locales, then rebuild an accepted successor and repeat the frozen proof.
- **How found:** the real log named the postinst, baseline and failed-image locale bytes matched, the status readback showed the helper half configured and both required metas unpacked, and isolated function fixtures reproduced the refusal and exercised the proposed change.

### Keep the verification image's bootstrap explicit

A minimal no-Recommends bootstrap is not the full image package list.
Supply the tools its kernel hooks and language fixtures actually require and record that test scope.

- **Symptom:** the baseline package transaction and audit passed while its initramfs log reported a missing cpio and failed microcode prepend; a Lean fixture separately failed with a missing Go executable.
  **Cause:** the minimal builder omitted tools normally supplied by image/developer recommendations; the initramfs hook's diagnostic did not make the package transaction fail.
  **Fix:** install the bootstrap tools before using the baseline, regenerate its initramfs, and run the real compiler-backed fixtures in a declared verification image. Keep the initial logs and the repaired baseline readback; an empty audit cannot certify a boot image.
  **How found:** the complete install log named cpio, and the fixture traceback passed a missing executable to subprocess; adding the declared tools let those actual operations run.

When immutable offered inputs move to different paths, use a fresh archive invocation context.
A content-addressed local universe may retain symlinks and provenance to its original source paths even when the archive hashes are identical.
Reuse only the independently verified data cache, not that old universe metadata.
Reading the published tree read-only and letting the gate copy only selected archives avoids a redundant copy of the entire offered universe.
This does not permit changing or deleting an input while an invocation still uses it.

### Task metadata is generated after the cohort is known

A task producer's caller-supplied version is not a fixed newer release in its historical changelog.
Reconcile its generated relations separately from ordinary source versions.
In ORDER 587, source inspection located the desktop's Camera dependency in `lists/make-meta.py` and DisplayCAL's two role suggestions in `lists/suggests.tsv`.
Those are the inputs to the next meta build; this inspection alone proves neither a generated package nor an installed upgrade.
Compare every generated field with the published metas, explain each difference by its generating list or code line, then prove the transaction through apt's `Inst` lines, installed versions, no unexpected `Remv` and an empty audit.
For hardware-dependent software offered only on request, check it is absent after installing the tasks with the edition's normal recommendation policy.

Continuation lessons from ORDER 587:

- **Symptom:** `lc-successor.py` refuses a staged application with `not a +lc1 source`.
  **Cause:** a plain binary is not an earlier Lean Code source, and cannot supply that tool's retained toolkit or source-consumer plan.
  **Fix:** recover the exact Debian source, apply the already accepted application patch, then use `lean.debian_prepare` and the conventional source build to make its first lc1 source.
  Keep its complete build record and repeat the accepted behaviour test on the installed successor.
  **How found:** Kamoso's stage had only its plain binary, changes and patch; the successor tool's guard and the source-preparation route identified the correct first migration.
- **Symptom:** a standalone source rebuild produces different archive hashes although its installed contents are unchanged.
  **Cause:** archive timestamps and compression belong to the assembly, and can differ between direct assembly and `dpkg-buildpackage`.
  **Fix:** compare every payload and control member, including modes and links, then retain the actual source-built archives alongside the buildinfo and changes that name their hashes.
  Never attach metadata for one archive to another archive with equal payload but different bytes.
  **How found:** independent member maps and control comparisons showed identical look and HR contents; the source build's metadata identified which final archive bytes to keep.
- **Symptom:** `dpkg-genchanges` cannot find the generated `.buildinfo`.
  **Cause:** buildinfo was written directly into the final stage while genchanges still looked beside its binary inputs.
  **Fix:** keep source, binaries and buildinfo in dpkg's output directory until changes is generated; retain all final files, then write the build record once.
  `dpkg-genbuildinfo` uses `--build=binary`; do not assume every dpkg helper accepts `-b`.
  **How found:** the graphics recipe's failing path named the expected parent directory; the conventional source build showed the working order.
- **Symptom:** the meta link gate cannot resolve `sparky-aptus-appcenter`, and generation omits programs known by another archive.
  **Cause:** the qualification and generator catalogues contained Debian, deb-multimedia and the edition, but omitted the underlying SparkyLinux archives.
  **Fix:** mirror the edition's declared archives with their verified public keys before generating tasks or resolving their closures.
  Inspect the first policy attempt when the last attempt merely reports two mutually exclusive driver locks.
  **How found:** policy attempt zero traced the desktop through the memory page and Stereo AppCenter to the missing SparkyLinux package; its candidate appeared after the signed archive was added.
  Compare all generated relations with the published controls; unavailable names already absent from the published controls are distinct from removed functionality.
- **Symptom:** a full meta closure reports `symlink conflicts at ./etc/grub.d/10_linux`, although the boot package declares a literal diversion.
  **Cause:** its preinst creates the destination parent with `mkdir -p` between two diversion commands, outside the extractor's recognized command grammar.
  **Fix:** model only exact literal destination parents before use, with real dpkg-divert oracle tests and negative cases for unrelated directories, unsafe paths and shell operations; retain the collision refusal for every unmodeled script.
  Carry the corrected toolkit in its next package and repeat qualification against the complete cohort; never use an older boot sibling to make the check green.
  **How found:** the retained unmodeled-preinst report and the failing archive hash identified the accepted boot package; the oracle failed before the change and the 98 diversion tests passed after it.
- **Symptom:** the installed-state check says DisplayCAL is installed although no transaction installed it.
  **Cause:** a substring match for `installed` also matches dpkg-query's `not-installed` state.
  **Fix:** match the complete status value and retain the failed checker run; require the corrected overall rehearsal to exit zero.
  **How found:** the stopped container's status data contained no DisplayCAL installation while the checker used an unanchored grep.
- **Symptom:** a link qualification stops with `Invalid cross-device link` when adding a verified archive to its SHA-256 cache.
  **Cause:** moving only the cache to another filesystem leaves its temporary downloads on the original one; the final rename cannot cross filesystems.
  **Fix:** keep temporary downloads and the cache directory on one filesystem. Stop the run before relocating the scratch tree, verify the copied archive hashes, and restart the complete check; keep final publication stages free of caches.
  **How found:** the failing source and destination paths matched `download.part` and the relocated cache; `lean/archive.py` uses `temporary.rename(archive)` after checking the signed size and hash.
- **Symptom:** a task meta's installed upgrade passes, but its archive link gate reaches the scratch allocation before its predecessor closure is unpacked.
  **Cause:** the gate needs both complete dependency roots at once, besides the archive cache and diagnostics; the size of the meta archive does not predict that space.
  **Fix:** budget both roots and the cache inside the brief's allocation. If they do not fit, retain the diagnostics and nonzero exit, stop the gate, and hold the unqualified source group out of the take list while finishing the other requested proofs.
  **How found:** per-case disk measurements showed the completed current root beside the growing predecessor; moving verified cache files freed space but did not complete the paired-root check. The independently passing installed transaction remained a separate proof.
  A fresh-cache targeted retry distinguishes accumulated cache from a pair that cannot finish with the required stop margin.
  Record the complete root, incomplete predecessor, verified cache, sampled allocation and allocation after the stop; an incomplete predecessor does not establish an exact minimum.
  If that unqualified source supplies the required edition metas, hand back blocked with the unchanged pool identity; the passing installed transaction does not replace archive qualification.

### Case e's checks on a small rig, offline, before the round

To prove a few staged packages together without the full meta (a full case e needs about 28 GiB on Docker's disk), run case e's own checks on a smaller rig (rows 629/802, 2026-11-22):

1. A rig of the published tree installed as case e installs it: the edition's dpkg and dpkg-stereo first, then the packages under test and the packages whose files they touch.
2. Bring it up to date once with its own lists (`apt-get dist-upgrade`, no `update`), as a person's edition is after its updates and as a round's base is; download every installed package's .deb at its installed version into a folder (`apt-get download NAME:ARCH=VERSION`); commit that container as the rig.
3. The stages as one flat source whose Release says `Origin: Sparky Stereo OS`, so the edition's pin treats them as the edition's; read again only that source (`-o Dir::Etc::SourceList=FILE -o Dir::Etc::SourceParts=- -o APT::Get::List-Cleanup=0`).
4. One fresh container per mode, `--network none`: source `proof-common.sh` and `proof-checks.sh` read-only and call their checks (`check_inst_remv`, `check_real_log`, `plant_conffiles`, `check_planted_conffiles`, `check_verify`); require an exact-version `Inst` line for each staged package and none for anything else; put the folder of .debs into APT's cache only around `--verify --deep`, and take it out before the upgrade.

Traps:

- **Symptom:** the simulation installs a dozen Debian packages besides the stages. **Cause:** the rig was made by installing, so packages of the base image stay older than the rig's own lists. **Fix:** step 2. **How found:** the origins on the `Inst` lines.
- **Symptom:** `--verify --deep` prints thousands of `NODEB` rows and "This check is not complete". **Cause:** it compares each file with its package's .deb, taken from APT's cache first, else downloaded; offline, or for a version the lists no longer offer, nothing comes. **Fix:** the folder of .debs in APT's cache around the deep run. **How found:** its summary line.
- **Symptom:** a planted edit of an owning package's copy reads as lost, although it is there. **Cause:** while a diversion stays, the owning package's copy is at the diverted name; the check read the path. **Fix:** read the diverted name while the diversion stays, the path once it is gone.
- **Symptom:** case e passes while a lean conffile has no dpkg-stereo record, so a later change of that file by its package will be taken for the person's. **Cause:** `check_verify` reads `--verify`'s rows, and a lean file without a record gives none. **Fix:** dpkg-stereo 0.1.45 judges every such file (its record back when it is its package's projection, otherwise named as the person's), and a small rig adds its own check after the upgrade: `count-lost-records.py --list` must say 0. **How found:** `count-lost-records.py --list` before and after the upgrade (lean-code, [a file under a dpkg diversion](../../lean-code/references/diverted-files.md)).
- **Symptom:** a person's edit of `/etc/issue`, `/etc/zsh/zshrc` or `/etc/nanorc` on the published edition is replaced at the console's upgrade, and case e passes. **Cause:** `plant_conffiles` plants only into a package's `Conffiles`, and sparky-stereo-console ships these files at the diverted paths as plain files, which dpkg writes at every unpack. **How found:** edits planted in those files beside case e's own.

## The recipe

1. **Freeze the build tree.** `round-worktree.sh WORKTREE [COMMIT]` makes (or reuses) a git worktree of the build repository at one commit; the default commit is `origin/main` as fetched now.
   Freeze the published archive inputs with verified independent read copies as well. A live archive can retain its SHA-256 while inode metadata changes, causing `supplied input changed after its universe was frozen`; keep that guard unchanged and follow [the frozen-input lesson](../../lean-code/references/lessons-2026-11.md). Check every copied hash and that source and destination have different device/inode identities; a symlink or hard link does not freeze the input.

   Every build-repository path of the round (`publish-tree.sh`, the lean toolkit, the supply-chain tools, the pre-round checks) points into that worktree, never into the shared checkout, because branches are merged into the shared checkout while a round runs for hours.
   It prints `round-commit <40 hex> <path>`; the round log, `round-commit.txt` and the supply-chain file `round-toolkit-ROUND.json` (listed in `SHA256SUMS`, so the detached signature covers it) name that commit.
   An existing worktree is reused only at exactly that commit and with nothing changed; any other state stops with the reason.
   Remove it when the round is published: `git worktree remove --force WORKTREE`.
2. **Pass the pre-round checks.** `pre-round-checks.sh WORKTREE OUTDIR` runs, each in its own container (image `lc-linebreak-rebuilds-311-test:1`, `--ulimit core=1`, `--network none`, an ordinary `--user`, and the open system paths that the link-gate tests need for bubblewrap, never together with root: [the build launcher and the host](the-build-launcher-and-the-host.md)), the whole lean suite (`python3 -m pytest lean/tests`: 461 passed, 30 skipped on 2026-11-06, 4 to 5 minutes), `tests/reproducible-sources/test.sh` `tests/supply-chain/test-wiring.sh` and `iso-build/tests/test-zram-check.py`.
   It runs all four even after a failure, prints one PASS or FAIL line each, and exits 1 if any did not pass; `official-part1.sh` stops there, before it copies anything.
3. **Build the tree** (`official-part1.sh`: base check, source forest, destination with the pool hard-linked from the base, `publish-tree.sh`, supply chain). Nothing is signed with a key the script was not given, and nothing is sent.
4. **Prove the upgrade on the edition's own dpkg.** `run-proofs.sh ROUND BASE DEST "a b e"`; case `e` installs the live set's `dpkg` and `dpkg-stereo` first, shows `dpkg --version` and `dpkg-query -W dpkg`, installs the package set under that dpkg, then runs `apt-get dist-upgrade` to the new tree and judges it on apt's own `Inst` and `Remv` lines (below).
   A stock-dpkg proof can pass where the edition's dpkg refuses (a shared Multi-Arch file that dpkg-stereo projected, ORDER 363).
5. **Attribute every newly installed package before the verdict.** apt 3's default solver prints `Inst` lines without a reason; its classic solver prints one per package: `apt-get -s --solver internal -o Debug::pkgDepCache::AutoInstall=1 dist-upgrade` on the committed case e base, with the pool as a second source. Every package must trace to a package the round takes on purpose; a chain through a package the round does not change is a finding ([below](#attribute-the-newly-installed-packages-with-apts-classic-solver)).

## What the upgrade proof (case e) fails on

- the simulated `Inst dpkg` line is not the edition's (`+stereo` in the version): the proof would run on Debian's dpkg;
- the `dpkg` in the database after the base install, or after the upgrade, is not `+stereo`, does not Provide `dpkg-lean-code`, or `dpkg-stereo` is not installed;
- the dist-upgrade installs nothing: no `Inst` line in the simulation (`apt-get -s`), no `Unpacking` line in the real run (a real apt run prints no `Inst` or `Remv` lines; dpkg's `Unpacking` and `Removing` lines are their counterparts), so it proves nothing;
- anything is kept back;
- apt removes a package (`Remv` line in the simulation, `Removing` line in the real run) that `proof-scripts/e-allowed-remv.txt` does not list (one name per line, a reason after it; the default is none; a round that must remove something names it and why);
- a planted conffile edit is gone after the upgrade: before the real upgrade the proof appends a marker line to an on-disk conffile of up to 40 packages the upgrade touches (a person's edit), and after it the marker must still be there;
- a second `dist-upgrade` simulation would still change something; `dpkg --audit` is not empty; `dpkg-stereo --verify` or `--verify --deep` is not clean.

The case's verdict is `OUT/e/verdict.txt` (`PASS (n checks)` or the first `FAIL ...`); `run-proofs.sh` exits 1 when any case's container failed or case e's verdict is not PASS.
`proof-scripts/test-checks.sh` runs every check on planted logs, red and green, in a container: run it after changing `proof-checks.sh`.
Environment for a small rehearsal: `E_PACKAGES` (default the user meta and both developer tasks), `E_I386=0`, `E_ALLOWED_REMV`, `RUN_PROOFS_MIN_MIB` (the disk floor for one case, default 28 GiB because a full case writes about 12 GiB under Docker's root), `PROOF_OUT`, `PROOF_SCRIPTS`.

## Every binary keeps its source

Run the build tree's `sparky-os/repo/check-binary-sources.py` on the finished repository immediately after `publish-tree.sh` succeeds, before the supply-chain step and before authorizing Part 2:

```sh
python3 "$BUILD/sparky-os/repo/check-binary-sources.py" "$DEST" \
    --table "$ROUND_WORK/binary-sources.tsv" > "$ROUND_WORK/binary-sources.log" 2>&1
```

Propagate its exit status: 0 means every indexed binary has its matching source; 1 names every binary whose source is missing or incomplete; 2 means the gate could not check, and also refuses the round.
Print the failure log before stopping.
Keep the table and log with the round's evidence.

The check reads every suite and architecture, including `binary-all`, taking the source name and optional source version from the binary's `Source` field.
An omitted source name means the binary's own package name; an omitted source version means its binary version, as [Debian Policy 5.6.1](https://www.debian.org/doc/debian-policy/ch-controlfields.html#source) specifies.
An explicit source version takes precedence, including for a binary-only rebuild.
The matching `Sources` record in that suite must name a real `.dsc` with the recorded SHA-256 and size, the right source name and version, and the same source components as the descriptor.
Every component must exist with the recorded size.
This is a completeness check; it does not rehash the large component archives or establish that a replacement source produced an existing binary.

Before accepting the gate, run it on a copy of the live indexes that lacks the affected sources and require exit 1 naming those binaries.
After adding genuine, proved source packages and regenerating `Sources`, repeat on that tree and require exit 0.
Keep independent positive and negative fixtures for an explicit source version, compressed-only indexes, a missing descriptor, a missing component and a corrupt descriptor.
Other missing sources must keep the whole-tree verdict red; a kernel-only or synthetic green is labelled with its actual scope.

Trap, found in ORDER 557:

- **Symptom:** the repository retained kernel build 16 binaries but no longer offered their source through `deb-src`, and publication checks had passed.
- **Cause:** the round retired builds 14, 14.2 and 15 with a pattern that also matched their shared `7.3.1.orig.tar.xz` filename.
  A later round starting with build 16 matched that same filename and removed build 16's own orig archives.
  Its descriptors then disappeared from the resulting source index and pool.
- **Fix:** retire only explicit Debian build versions in `old_kernel()`; a filename shared by several builds is never a removal pattern.
  Keep the shared orig while any retained descriptor needs it.
  If an incoming orig has the same name with different bytes, stop on that collision and review the retained source closures before replacing anything.
  Never leave a retained descriptor referring to another build's orig bytes.
  Run the source gate on the completed tree so that this loss cannot pass silently again.
- **How found:** reconcile `Packages` against `Sources` and the actual pool, then compare the round's `kernel-left-pool.txt` with `old_kernel()`.
  The log named all three build-16 orig files even though the comment described only older builds.

A restoration must preserve its evidence too.
Use the exact historical recipe and the published build records, not the current recipe with a new date.
Two regenerated archives being equal proves repeatability; compare their hashes with the recorded source hashes separately.
For a byte-for-byte restoration, a different recorded hash stops staging that replacement.
If the original archives are lost and corresponding-source regeneration is explicitly requested, follow the content proof below and preserve both sets of hashes.
Where no record contains a source hash, label the next-best evidence explicitly, such as a matching retained Git tree, patch hashes, configuration and embedded recipe.
Never relabel an unproved replacement as the source of a published binary.

## A source restored after its archives were lost

An original archive hash and the content needed to rebuild its binary answer different questions.
When the original archives have been removed and cannot be recovered, say so; a regenerated archive never claims their hashes.
For a requested corresponding-source restoration, keep this evidence beside the stage:

1. Recover the historical recipe commit, upstream revision, patch list and patch hashes from the retained build records.
   Reconstruct each flavour and compare its Git tree with the accepted tree; record an ISA-specific tree separately when it differs.
2. Read the actual published packages.
   Recover their changelog, copyright and final configuration verbatim, not a newly dated equivalent.
   Retain compressed records as well as their decoded source inputs when compression is part of the file being compared.
   Keep a file-by-file table with package name, installed/control path, corresponding source path, SHA-256 and comparison result.
   Distinguish restored recipe inputs from retained binary packaging records; a captured control file is evidence of that binary's metadata, not a claim that a source control template has the same format.
3. Preserve the historical build scripts and configuration fragments, and carry the exact published final configuration with them.
   Stop an affected flavour on a content difference and retain its diff.
   Do not rebuild or re-sign the kernel as part of a source-only restoration.
4. Normalize the archive through the reproducible-source route: a fixed recipe epoch, sorted members, normalized times and modes, numeric root owners, and normalized `debian/` plus `include-binaries` inputs before `dpkg-source -b`.
   Normalize the entire orig tree too, after applying patches: a restrictive umask can leave a patched file at 0600 while its Git identity still matches 100644.
   Independently inspect the final archive's owners, times, modes and member order, and reconstruct its Git tree from the archived contents.
   Keep captured installed symlink targets as plain byte records, with their type recorded in the comparison table: absolute installed links can escape a source root and `dpkg-source -x` correctly refuses them.
   Extract every final `.dsc` with ordinary `dpkg-source -x` and repeat the file and link-target comparisons on that extracted source.
   Run it twice from fresh disposable source trees with different zones and umasks; require the same three archive hashes per flavour.
5. Write `REGENERATED.txt` in the stage with the regeneration date, historical recipe commit, accepted and reconstructed tree identities, file-comparison results, and both the original recorded and regenerated archive hashes.
   Explain why the archives differ and where the originals were lost.
   Keep `SHA256SUMS` and `.keep`, then run the all-binary source gate on the copied indexes plus every required stage.

This proves the recorded source content and embedded packaging files, together with repeatable replacement archives.
It does not prove the original archive bytes or a repeated binary build.
A metadata fix to a carried binary must also provide its real source package; otherwise the repository gate correctly remains red.

Trap: a historical source preparer used the clock for its changelog and packed incidental file metadata.
Re-running its commit produced a correct accepted Git tree and different archive hashes.
The binary's embedded changelog exposed the changed dates; restoring those bytes and normalizing the archive made the replacement repeatable without pretending it was the removed archive.
The independent archive inspection also caught v3 patch outputs at 0600: two matching hashes alone did not prove normalized modes.

## Reading a failed round

| You see | It means | First look |
|---|---|---|
| `round-worktree: ... is at X, the round's commit is Y` | the worktree of an earlier try is still there | remove it (`git worktree remove --force`) or name its commit |
| `PRE-ROUND CHECKS FAILED` | one of the four checks | `OUTDIR/summary.txt` names it, `OUTDIR/<check>.log` has the output; the lean suite's first `FAILED` line names the test |
| `wiring: ... docker run lacks "${SPARKY_PROV_ARGS[@]}"` | a build driver does not pass the host's provenance facts | the file named on that line |
| `BASE is not live` | the base copy's InRelease hash differs from the server's | someone published since the copy; start from the live tree |
| `supplied input changed after its universe was frozen` | something touched a file of the base or destination pool while the link gate ran (a hard-link copy, a delete); the gate stamps inode, size and change times | never `cp -al`, delete or rename any tree sharing the pool during a run; reads are safe |
| `zram/zswap gate: refused, N finding(s) and M unreadable in ...` | a selected package sets zram or zswap up, pulls a zram package in, keeps the person from one, or carries a zram unit the gate cannot read | each finding names the package, the file and the line; [the zram and zswap gate](#the-zram-and-zswap-gate-its-verdict-and-what-to-do-on-a-refusal) below |
| `lc1: release blocked: (...): matching HR documentation package is missing` | a package with the lc1 mark went into the source forest without its `-lc-hr` companion | copy the companion from the same pool folder |
| `name clash with different bytes` | two builds with one file name (a kernel rebuilt at the same upstream version) | the old-kernel block in `official-part1.sh` |
| case e: `FAIL apt would install Debian's dpkg` | the pins of the tree under install are not in force, or the live set lost the edition's dpkg | `e1-sim-dpkg.txt` |
| case e: `REMOVED, not allowed: X` | the new tree makes apt remove X | `e2-sim-dist.txt`, the `Remv` line, and the `Conflicts`/`Breaks` of the new package that causes it |
| case e: `planted conffile edits were lost` | a maintainer script or the projection overwrote a person's edit | `e2-planted.tsv` lists path and package; read that package's postinst |

## The zram and zswap gate: its verdict, and what to do on a refusal

`publish-tree.sh` runs `iso-build/zram-check.py --debs-file` on every selected binary package right after the lc1 check, before the link gate and before anything is copied or signed.
The edition never sets zram or zswap up and never caps the person's choice of it; the rules, form by form with their sources, and how to write a unit that retires zram so the gate can read it, are in [power-idle, the zram gate](../../power-idle/references/zram-gate.md).

What the round's log shows:

```
zram/zswap gate: passed, nothing of zram or zswap of ours in N package(s), 0 refused (K -dbgsym and -lc-hr companions are checked through their packages) (the person's opt-in from Stereo APTus is allowed).
zram/zswap gate: K tear-down(s) let through, each read to its end. A tear-down stops, resets or removes zram, or reports; it sets nothing up:
  note: PACKAGE.deb: /usr/libexec/.../script:107: ... echo 1 >/sys/block/zram0/reset ... (a zram device reset, its memory freed: a tear-down)
  note: PACKAGE.deb: /usr/lib/systemd/system/NAME.service: a zram unit that only stops, resets, removes or reports: runs /usr/libexec/.../script, read to the end; 3 tear-down line(s) in what it runs, no set-up
```

A `note:` line is the record of what was let through and why; a round is not held by notes.
Read them once per round all the same: a note for a package that has no reason to touch zram is a question for its lane.
On the published tree of 2026-11-07 (902 packages checked, 66 seconds on four threads) the gate prints six notes: one for the Stereo APTus action's `systemctl stop`, five for the kernel settings' retiring lines and drop-ins.

```
zram/zswap gate: refused, 5 finding(s) and 0 unreadable in 1 package(s), 1 refused (...):
  PACKAGE.deb: /path:LINE: the line (what it is)
```

On a refusal:

1. **Leave the package out of the round and go on**, or stop the round; never pass a flag, edit the selection by hand around the gate, or change the gate inside the round's frozen worktree.
2. **Read the finding against the file** (`dpkg-deb --fsys-tarfile PACKAGE.deb | tar -xO ./path`): what does that line do when it runs, and can it make or grow a zram device or turn zswap on?
3. **If it can, the package changes:** remove the set-up, rebuild at a new version, stage it again.
4. **If it cannot** (the line only stops, resets, removes or reports) and the gate still refuses it, the gate is not exact for that form. That is a change to the gate in the build repository, tests first: a test that the form passes with its note, and tests that every set-up form is still refused beside it, in a unit and in the script the unit runs. A gate is never loosened to let one package through.
5. **`cannot be read` and `nothing passes unread` are refusals on purpose:** a unit whose program the package does not ship, a compiled program, text made at run time, a zram device used in a way the gate does not know. Make the unit readable ([how](../../power-idle/references/zram-gate.md#a-retiring-unit-the-gate-can-read)).

To see the step on its own, run the frozen worktree's `publish-tree.sh` on a throwaway tree: a source folder with the package and its `-lc-hr` companion, a destination that already holds the same files under `pool/main/<letter>/<source>/` (so the link and start gate has nothing new to qualify), a throwaway key, `SPARKY_APPSTREAM=0 SPARKY_INSTALLABLE=off`, in a container without network.
A fixture package that must be refused has to reach the step first: seal it with the tree's own `python3 -m lean.standalone TREE OUT --authoring DIR`, or the lc1 check stops the run before the zram gate looks.

Trap, found in ORDER 558:

- **Symptom:** the round refused the edition's own kernel settings package, accepted and proved on hardware a week earlier, with five findings: three units and a link `a zram unit`, and one script line `a zram device set up through sysfs`. The published version of the same package, with the same script and two drop-ins for the same foreign zram units, had always passed.
- **Cause:** the gate judged a unit by `zram` in its file name, so new units named after what they retire were refused and older drop-ins with neutral names in a zram folder were never read; and its sysfs rule took a line that reads `disksize` and writes `1` to `reset` for a write to `disksize`, because the write was looked for anywhere on the line.
- **Fix:** the gate reads what a zram unit does (its `Exec` lines and the script they run, to the end) and where each write goes; a tear-down passes with a note, every set-up form stays refused, and what cannot be read is refused.
- **How found:** the five findings were read one by one against the unpacked package (what runs, what it can do to a device), then the gate was run on the published version to see why it had passed: its file list showed the two drop-ins the name rule never matched.
  Before accepting the changed gate it was run, old and new, over every package of the published tree: the same verdict for every package, six notes more.

## Traps met while building this (symptom, cause, how it was found)

- **The pre-round check printed `FAIL` twice for one failure.** The second line came from the "FAIL line with exit 0" guard, which fired for logs of checks that had already failed. Found by reading the red run's `summary.txt`; the guard now looks only at checks whose exit status was 0.
- **`official-part1.sh` stopped silently after "base: N binaries, 0 source files".** With no source files in the forest, the glob `$SRC/source/*` stays literal, `readlink` fails inside `t=$(readlink ...)` and `set -e` ends the script with no message. Found by running the script on a small repository (the live one always has sources) and adding `set -x` to the failing section; fixed by skipping names that are not links and by creating the kernel list first.
- **A worktree's `.git` is a file pointing into the repository's common git directory.** Mounting only the worktree read-only into a container leaves `git` (used by `check_producers.py`) unable to work; mount `git rev-parse --git-common-dir` read-only at its own path too, and pass `safe.directory` through `GIT_CONFIG_*` variables.
- **Wrapper variables overwrite the script's.** A wrapper that exported `W=<its own folder>` for the script and then used `$W` for its own paths ran the wrong files; the script's `W` is the round folder, so wrappers use another name.
- **A tiny repository for a rehearsal still needs the lc1 companions.** publish-tree refuses a package with the lc1 mark when its `-lc-hr` documentation package is not in the source forest; copy both from the live pool (read only).
- **A shell command that matches its own command line.** `pkill -f mk-base.sh` run from a shell whose command text contained that name ended the shell (exit 144); kill by process id.
- **Disk.** The lean suite writes about 230 MB of scratch; a rehearsal on a small repository needs under 1 GB; the real round needs the floors in the house rules.

- **The proof's first checks failed on a good system: `dpkg --version` does not say the package version.** It prints `1.23.11+stereo3d2` for the package `1.23.11+stereo3d2+lc1`: the `+lc1` mark is the package's, not dpkg's. Found by reading `edition-dpkg.txt`, which holds both outputs side by side; the check strips the mark.
- **The same check then failed once and passed once on the same bytes.** Under `set -o pipefail`, `cmd | head -1 | grep -q x` fails when `grep -q` leaves early and `cmd` gets SIGPIPE. Found by comparing two runs whose recorded outputs were identical. Capture the output in a variable and match that.
- **The real upgrade died on its first package: "cannot execute ... required file not found" for `rm`, `tee`, `grep`.** A source of SparkyLinux's own `base-files` (a `/bin` directory, not the merged-`/usr` link) was a candidate in the container, so dist-upgrade replaced Debian's `base-files` and removed `/bin`. Found in `e2-dist-upgrade.log`: the first `Unpacking` line was `base-files`, and `e2-sim-dist.txt` showed its `Inst` line from `SparkyLinux:testing`. The edition's pins block that source for such packages; a rehearsal without the real pins must pin `origin repo.sparkylinux.org` at -1.
- **A rebuilt `+lc1` package cannot just get a new version in its control file.** The lc1 manifest (`usr/share/dpkg-stereo/lc/<package>/<arch>.json`) holds the version, and the control field `Sparky-Lean-Code: lc1 <sha256 of the manifest>` binds it; the gate says `lc identity or scope mismatch`. Change the version in the manifest, recompute the sha256, update the field and the manifest's line in `md5sums`.
- **`apt-get dist-upgrade` keeps a conflicting upgrade back instead of removing the installed package it conflicts with** (even with `Replaces` and `Provides`), so a planted removal shows as "kept back" in the proof, not as `Remv`; both are failures. The `Remv` check itself is exercised on planted logs by `test-checks.sh`.

## A package whose proofs bind another package's files (the saver catalogue gate, ORDER 146e)

gl-stereo-savers carries 132 receipts, each the SHA-256 of a saver executable and settings file of XScreenSaver and of gl-stereo's layer. They are true against one XScreenSaver build only: published 0.4.2 against the round's +stereo3d4+lc1 offered 1 of 132 savers and nothing said so.

- **Pin it:** the dependency on every package that owns a bound file is `(= version)`, generated at build time from the files the build just proved equal (`dpkg-query -S` then the installed version into a substvar; gl-stereo `savers/pin.py`), never typed and never `>=`. Both packages are ours and publish in the same round, so the pin costs nothing.
- **Gate it:** `official-part1.sh` runs `gl-stereo/packaging/check-round-savers.py --index $DEST` after publish-tree: it unpacks the tree's own packages in Python and refuses the round when the catalogue would offer fewer savers than it ships against that tree's XScreenSaver, or when Depends is not the exact pin. A round that rebuilds XScreenSaver without requalifying gl-stereo stops here with each saver, file and both hashes named. Exit 2 (no gl-stereo-savers, no xscreensaver, unreadable archive) refuses too: a gate that cannot look is not a pass.
- **Say it:** what a package cannot offer is named where the person looks (gl-stereo's saver list: "Not offered" and the reason), never dropped from a list.
- The same shape fits any package whose qualification binds files of another (check what its catalogue code does with a mismatch before trusting a `>=`).

## Rehearse before the real round

A dry round runs `official-part1.sh` with `ROUND_DRY=1`: the base need not equal the live tree (said loudly), the official key and `build.conf` are never read, and `ROUND_KEY_HOME`/`ROUND_KEY` name a throwaway key.
Make the base from a few packages of the live pool (their `-lc-hr` companions too) with `publish-tree.sh` and the throwaway key (`SPARKY_APPSTREAM=0 SPARKY_INSTALLABLE=off`), make the cohort one rebuilt package (the same package with a higher version), and run the round and the proof on them.
Plant the failures to see the stops: a commit that breaks a wired build script (the pre-round checks fail), a candidate that `Conflicts` with an installed package (case e: packages kept back), a candidate whose postinst overwrites a conffile (case e: planted edit lost). On 2026-11-06 the rehearsal's green case passed 9 checks in about 4 minutes and both planted cases failed with those messages. A rehearsal case needs `E_PACKAGES` small, `E_I386=0`, `PROOF_PIN_DIR` (pins for a repository that has no `sparky-stereo-apt`) and `RUN_PROOFS_MIN_MIB` lowered; say so in the report, because it is not the full proof.

## A round that stops moving: one package, one processor at 100 % (ORDER 622, round r1116a)

- **Symptom:** Part 1's log ended at `== publish-tree` for more than four hours; one `python3 .../zram-check.py --debs-file ...` at 97 % of a processor, its `dpkg-deb --fsys-tarfile` child asleep for almost as long.
- **How the cause was found:** the child's command line names the package (`pgrep -P PID -a`), and its line number in the round's `zram-debs.txt` says how far the gate is (634 of 1,598, unchanged between two looks). The gate was then run on that one package with a stack dump on a timer (`faulthandler.dump_traceback_later(90, exit=True)` before `runpy.run_path(...)`), which named the line.
- **Cause:** a pattern of the form `[^separators]+\.md\b` read with `findall()` over a compiled file. In a long run of bytes with no separator every start position scans to the end of the run and back: quadratic. NVIDIA's `libnvidia-present.so` (66 MB) has such runs.
- **Fix:** find the endings first (`\.(?:md|markdown)\b`, linear), then each ending's run of path bytes. The new function was compared with the old pattern on 200,000 generated byte strings and 700 real files before it replaced it, and the package is read in under four seconds.
- **Restarting the round:** stop Part 1 by process id (its log gets `part1 exit 143`), keep its logs, remove the frozen worktree, `src`, `dest`, `tmp`, `lc-scratch`, the scratch folder and the non-empty `pre-round` folder (Part 1 refuses each), and start again with `ROUND_COMMIT` naming the round's first commit plus only the fix, on a branch pushed under the fix's number. The cohort stays the same.
- **Rule for a gate that reads compiled files:** no pattern that can backtrack over a run of arbitrary bytes; test it on the largest library of the archive, not only on fixtures. When a round's step is quiet for longer than its last run took, look at the process before waiting further.

## Pre-freeze version coverage and a diverted file after the real upgrade

- **Symptom:** the version gate finds fewer replacements than the package inventory, even though generated kernel metas pass.
- **Cause:** reading only native and foreign-machine architecture indexes omits packages published in a separate `binary-all` index.
- **Fix:** give `tools/publication-reconcile/check-replacement-versions.py` every published Packages index, including `binary-all`, and the exact selected binary paths before freezing.
  Require every replacement to satisfy `dpkg --compare-versions NEW gt PUBLISHED`; retain named failures and refuse equal versions too.
  Generate kernel suffixes through the existing recipe input: replacing a published `.703+lc1` with `.794+lc1` keeps the generator's form, while ordinary metas keep their independent round version.
- **How found:** reading all four published indexes increased the non-meta replacement count from 142 to 185; the final generated-and-taken set contained 244 replacements and every comparison passed before copying.

- **Symptom:** an installed upgrade succeeds, preserves planted conffiles, has no removals and an empty dpkg audit, but `dpkg-stereo --verify` reports `CHANGED /etc/grub.d/10_linux`.
- **Cause:** a successor boot package diverts Debian's conffile and installs its own wrapper link at the old name; an earlier projection record still associates that name with Debian's hash.
  The package must not divert a conffile; teaching the verifier about diversions alone does not make that packaging valid.
  The verifier opens the old name and follows the replacement link rather than checking the diverted original.
- **Fix:** stop the proof and preserve its state; do not declare the change a planted person edit or loosen the proof's refusal.
  Hold the diverting boot generation and retain the published predecessor.
  Its owning package needs a successor that provides the boot menu without diverting the conffile; the verifier separately needs diversion-aware ownership checks and regressions for both preserved and changed diverted originals.
  That package repair is separate from a frozen round when the preparation brief forbids changing package content.
- **How found:** the diverted Debian file's SHA-256 exactly matched the stored lean hash, while the old name resolved to the new boot wrapper.
  Reading the verifier showed its direct open of the recorded path; the transaction and all installed selected versions had already passed.
  Inspect the retained baseline too: a pre-existing verification problem is a distinct fact, not an excuse to waive a new failure.

A rebuilt source reconstructed from Git does not qualify an existing binary merely because its complete output filename set matches.
Where the coordinator explicitly authorizes trying this despite a missing staged descriptor, bind both the recipe and upstream commits to the acceptance record and compare every member of every accepted archive.
A 20-for-20 output set with 90 differing payload/control members still fails receipt repair; preserve the comparison and hold the source and dependent pack.
This exceptional authorization does not change the normal requirement to rebuild the retained staged descriptor.

## Propagate holds and bind the evidence of a replacement preparation

- **Symptom:** removing a held generation leaves a selected companion or generated meta requiring it.
- **Cause:** source qualification and acceptance were checked independently of the taken packages' dependency and joint-acceptance conditions.
- **Fix:** read every taken Depends, Pre-Depends and Breaks and the relevant acceptance records before regenerating metas. Hold required or inseparable companions; keep independently accepted successors when the published predecessor satisfies them. Record the relation and acceptance evidence for each decision.
- **How found:** a held boot generation had an unversioned system-meta dependency, while later Plymouth and theme generations had independent acceptances and used an already supported interface. A separately held stereo layer had a pack requiring its newer interface, so that pack stayed held.

A later accepted recipe may be the sole exception to an otherwise frozen build commit when the coordinator explicitly authorizes it.
Bind the recipe directory by Git tree equality between the accepted main commit, the staged build record's commit, and the preparation tree.
Keep every other recipe at the original freeze, and regenerate metas when the new package changes minimum versions.
Do not infer whole-tree provenance from one matching recipe directory.

A new preparation gets a fresh copied pool and manifest; the blocked pool is evidence, never its input.
Checks reused across preparations need an explicit list of equal input hashes, including their tools and published comparison inputs.
Rerun every installed-system check from the retained published baseline.
Only after the new manifest verifies may the old pool be removed by its literal path under the coordinator's cleanup authorization.

Before planting conffile edits, retain the published baseline's verification output and the relevant original file hashes.
A unique appended test marker distinguishes the proof's edit from an already changed baseline file.
Compare baseline and upgraded problem rows side by side, separating explicit planted edits; a coordinator-approved baseline comparison does not waive any newly introduced problem or alter the verifier.
Run deep verification with HTTPS access to the originals it needs, and retain exact download failures when those originals are unavailable.

## A successor audit must distinguish same-version source branches

- **Symptom:** a newer accepted application catalogue lacks an entry and helper found in an older staged package, even though every comparison with the published package passes.
- **Cause:** two different staged source closures use the same version; only one was merged into the build tree. A review acceptance that explicitly holds the code merge does not make the other closure a release predecessor.
- **Fix:** identify each predecessor by descriptor hash and stage path as well as version. Read its acceptance and merge condition, compare the catalogue entries and authored helpers, and name an excluded unmerged branch separately. For accepted predecessors, explain every lost feature; a higher version or a retained filename is not proof of preservation.
- **How found:** comparing catalogue dictionaries showed one missing entry and the native source comparison showed its missing verifier helper. The journal explicitly held that branch's merge, while the accepted same-version branch's entries survived exactly.

Read native authored files and embedded upstream trees as well as quilt series: an unchanged one-patch series can accompany changed application code in the original component.
A file moved between packages needs a comparison at its new owner; retain an assertion that every former association or entry survives there.
Treat a source changelog containment test as a lead for review, not a feature-preservation verdict: qualification headers, combined source packages and held outputs can change the generated history.

For a whole-pool Lintian delta, group increased contexts by tag and demonstrated cause, retaining counts, one concrete example, and the owning fix or false-positive evidence.
A common helper's purge/error handling and a valid space-containing conffile can require reading the actual helper or an isolated dpkg unpack to explain a diagnostic.
Name new error-severity findings in edition-authored packaging at the top of the hand-back even when the functional gates pass; a classified finding is not a corrected package.

A patch-reader size cutoff can silently make two large patches compare equal as two missing values.
Read and hash every member named by `series`, and fail if any member was not read; a large combined edition patch is still a patch that must be compared.
The symptom was identical `missing` hashes for different generations; removing the reader's cutoff exposed the actual depth-conversion and cache-invalidation changes for review.

## An archive failure whose last attempt hides a missing compute repository

- **Symptom:** the link gate's final APT error names two mutually conflicting NVIDIA driver-lock packages while checking a CUDA application's debug companion.
- **Cause:** the supplied archive universe omits the vendor's compute repository. The no-lock and each single-lock solve already fail because the CUDA runtime dependency has no candidate; the final both-lock combination reports its own conflict and masks that first cause in the top-level message.
- **Fix:** preserve every policy-attempt log and the application's actual dependency control. Bind the edition's intended compute repository, public signing key and architecture restrictions from its source-package/ISO configuration, retain the edition's display-driver locks, and rerun the complete archive gate against the corrected explicit universe. Do not waive the failure, request both locks, or classify the application as broken solely from the last attempt. Follow the preparation's explicit failure contract: when archive correction is authorized, bind the missing installed-system archive and rerun from input one; report the exact gap and unchecked tail until that run completes.
- **How found:** the first three solver logs said the exact CUDA runtime had no choices; the archive configuration listed Debian, multimedia and distribution repositories but no vendor compute archive. Reading the policy solver showed that it raises its last unsuccessful alternative, not necessarily the most informative one.

Bind the compute archive from the frozen `packages/sparky-stereo-cuda-repo` recipe: `sparky-stereo-cuda.sources` supplies the HTTPS URI, exact-path suite `/`, no components and `Architectures: amd64`; `cuda-archive-keyring.gpg` in that same recipe supplies Signed-By.
Record the Git commit and hashes and verify that the working files equal that commit; do not obtain another key or disable archive signature verification.
The gate already reads package-shipped policy: compare `91sparky-stereo-cuda` with the recipe's records and `10sparky-stereo-nvidia-driver-lock` with its version-generated template, then retain their package owners and hashes in the solve evidence.
The frozen ISO installs the CUDA source package and main driver lock together before reading the vendor archive; the alternative legacy lock remains mutually exclusive, as the unchanged gate's policy solves require.
No additional preference record is needed to repair a missing archive entry.

- **Symptom:** adding the vendor URL alone leaves the provenance and installed-system policy of the proof unclear.
- **Cause:** archive sources are explicit gate inputs, while pin files come from the supplied binary packages; neither should be inferred from the other.
- **Fix:** bind source, architecture, public key and shipped pin records separately, preserve the unchanged pool manifest before and after, and hash the retained checks' inputs when their reuse is explicitly authorized. Read every solver attempt on a later failure; correct another missing installed-system archive before blaming a candidate package. A real candidate dependency or load failure requires the authorized source-family hold and a new preparation with its dependent proofs.
- **How found:** the frozen source file specified a flat amd64 archive, the public key matched the published source package byte for byte, and both CUDA and generated driver-lock pin records matched the frozen recipes. The earlier failed solver already recorded those pins, proving that the omitted archive entry was a separate configuration gap.

An unchanged pool does not freeze an external archive's next signed index.
Keep the index hashes alongside the pool hash and distinguish a newly selected upstream dependency from a changed edition binary.

- **Symptom:** after restoring the missing compute archive, the full gate fails on its first GUI package, earlier than the original CUDA failure.
- **Cause:** Debian testing's newly signed index advances XMLGUI and the style library to a generation requiring an icon-theme library newer than the edition's unchanged published rebuild. The edition's existing policy correctly refuses replacing that patched library with Debian's build.
- **Fix:** retain every solver attempt and both index digests, compare the unchanged published predecessor's dependency resolution, and check the required meta before proposing a source hold. A selective hold cannot repair a mismatch also present with the published desktop and no candidate packages. Name the published library's qualified-successor requirement; do not waive the gate, invent an archive rollback pin, or silently replace the edition's library. Preserve earlier authorized proofs with their exact input hashes and state their original archive scope.
- **How found:** the previous and new signed Debian index hashes differed while all pool files matched. The published GL package failed through XMLGUI too, and both published and candidate desktop metas failed through Oxygen and the style library on the same icon-theme minimum version.


When a partial Debian Frameworks transition breaks the published desktop as well as the candidate, measure the whole fork set before rebuilding.
Bind one signed snapshot for the successor builds and all index-dependent proofs, preserve every edition patch and binary source fixture, and leave a fork on its current source until testing supplies its successor.
The [Frameworks transition recipe](frameworks-transition.md) records the measurement and source-preparation traps; source preparation alone does not qualify the new binaries.

When a Frameworks transition builds past failed tests or removes a retired Debian compatibility library, use the measured cases in [Frameworks transitions](frameworks-transition.md); the build exit alone does not qualify its tests, and every removal needs its own evidence.


### Published predecessors during an archive transition

If the candidate resolves but its correct published predecessor fails against newly migrated Debian packages, retain every solver attempt and the previous sibling snapshot.
The explicit dated-view rule in the build toolkit’s `lean/archive.md` qualifies the predecessor against a publication-time snapshot of the implicated archive; unrelated archives may retain the candidate’s exact signed indexes only with the checked search-evidence exception.
It checks the external solver cause, archive identities, publication cutoff, signed Packages hashes and absence of candidate packages itself; the candidate never leaves its current frozen view.
The complete recipe, refusal controls and third-party archive requirement are in [Debian Frameworks transitions](frameworks-transition.md#a-repaired-candidate-does-not-repair-its-historical-comparison).
The symptom was a successful 6.32 candidate followed by a 6.30 predecessor blocked by Debian's new XMLGUI minimum; reading the full solver chain identified archive movement rather than a candidate regression.
A baseline image assembled after publication can already contain newer third-party indexes, so retain the signed publication-time metadata when the round goes online.


**Required supply-chain input:** run the candidate qualification with `--archive-evidence` and keep the resulting per-architecture InRelease, Packages, public keys, archive-view.json and SHA256SUMS beside the selected pool's evidence.
The publication script must copy that directory into the round's supply-chain record and run `sha256sum -c SHA256SUMS` in every architecture directory before publishing.
Retain the successful whole-pool gate result as well: an authenticated input snapshot alone is not a passing comparison.
A prior round without these retained archive views cannot supply a dated baseline for an archive that subsequently moves, unless an independent signed snapshot service supplies it.


### A published binding with no usable publication-time baseline

- **Symptom:** the predecessor gate stops on a taken package's old Perl binding, whose required virtual ABI is absent from both signed archive views; the last policy attempt instead names two conflicting driver locks.
- **Cause:** the old package was already uninstallable when published. Judging the failed relation by its owner confuses the taken binding with the external provider it needs.
- **Fix:** use the toolkit's checked publication-time absence rule, never omit the predecessor by hand. It checks concrete names and Provides across both complete edition sets and both authenticated archive views, binds a mandatory dependency path from the requested predecessor, and retains every solver attempt. Providers owned by either edition still block. A predecessor that solves at publication keeps that real baseline. An external name absent then and now yields no usable baseline only after both real solves fail; every candidate link and start result must then pass without comparison allowances.
- **How found:** the first three solver logs named the retired ABI; the fourth ended at a policy conflict. The previous control and both authenticated Packages indexes showed the old relation and the newer runtime's actual Provides. The candidate's exact dependency qualification succeeded with that newer ABI.

Run the full pool with `--collect-predecessor-stops` to collect uncovered eligibility failures once, rather than discovering one per multi-hour invocation.
The mode still exits 1 while any uncovered stop remains; it retains every input, complete solver lines and archive evidence in `predecessor-stops.json`.
Keep `uninstallable-predecessors.json` and the summary's separate list headed `published predecessor not installable at its publication`.
Describe each such input in the round's description as repairing already published breakage; never call the old baseline passing.
The main publication invocation must carry the same historical-view options and evidence bindings; a stage list alone does not select this proof mode.

A provider-presence inventory is not a second policy grammar check for every unrelated signed archive entry.
Keep legacy mixed-case virtual names and compact version syntax literally; a signed third-party office alias exposed this during the full-run startup.
Count a transitive missing dependency only when the required path has no alternate virtual provider, and retain the named path as evidence.
The complete archive solver remains authoritative for installability.


### Exact companion dependencies and a completed failure inventory

- **Symptom:** a checksum-correct, exactly reproduced style package fails candidate qualification because it requires an older exact version of its GTK companion; its menu-bar variant fails through the same relation.
- **Cause:** separate accepted source generations retain an exact cross-source dependency that the selected newer companion cannot satisfy. Receipt equality proves reproduction, not compatibility of the assembled cohort.
- **Fix:** retain all policy-attempt logs and read the actual binary controls of both selected and published style packages. Trace direct dependents and Recommends before naming a source-family hold; leaving out only the new style does not help when its published predecessor has the same old exact dependency. Reconcile that source family through the authorized successor or new-preparation workflow, without changing the already accepted archives or weakening the solver.
- **How found:** the first three policy attempts named the old exact companion version, while the fourth reported the independent driver-lock conflict. Scanning the complete pool's relations found the dependent menu-bar source and the base look's recommendation; the published style control retained the same exact dependency.

Compare the installed proof baseline with the image builder’s default Recommends closure as well.
A transaction on a baseline that omits the incompatible recommended companion does not prove that the image’s requested combination upgrades.
Record the absent packages beside the image-install command and binary relations; do not call a recommendation successfully installed merely because apt can omit it.

`--collect-predecessor-stops` collects predecessor eligibility failures, not arbitrary candidate failures.
A candidate solve or runtime failure still ends that invocation with exit 1.
When the task requires a complete failure inventory, retain that invocation and check the unvisited inputs with the unchanged gate and complete sibling universes, verifying that every invocation uses byte-identical signed archive views.
Record every invocation's input interval and exit, every failed input and all solver attempts, and assert that the union accounts for the entire selection.
Those diagnostic continuations do not turn the interrupted full invocation into a passing whole-pool proof; a corrected preparation still needs its own complete gate.

## A successor family and a bound continuation of its proof

**Symptom:** a look and its menu-bar variant require an obsolete exact GTK package version, while the round carries a compatible newer GTK theme.
**Cause:** a recipe's default version was interpolated into a dependency, independently of the GTK package's actual version.
**Fix:** read the commit introducing the pin and compare the actual theme names, colour-scheme mapping and files it protects.
If equality protects no interface, declare the oldest compatible GTK version as a minimum in the required version-definition file shared by the builders; refuse a missing definition.
Build both look successors from that committed recipe, retain every language file, and compare them with both staged and published predecessors.
Keep an unchanged GTK archive unchanged.
**How found:** the solver's first attempts named the exact pin; the original theme files and current files were equal despite independent package version counters.
The installed upgrade baseline must contain both published looks as the image's Recommends request, and prove their upgrade together with GTK, not merely an edition without those looks.

A predecessor requiring an unavailable publication-time third-party archive has `no-baseline-available` only through the gate's explicit option and checked archive search records.
The unchanged predecessor is first tried in the candidate view; any permitted successful view remains a real baseline.
A failure attributed to an archive without its dated signed index cannot use a later implicated index as a substitute.
Such a candidate gets no inherited-failure allowance and must install, link and start in full in the frozen candidate view.
The real unresolved-library regression control must remain red.
This is not the separate class proving a missing provider in both extant views.

A changed gate rule requires the full toolkit suite on the exact new code, plus a seeded fresh sample of 24 previously completed comparisons, including at least four mixed baselines and both publication-time-uninstallable inputs when present.
Use the gate's bound reuse mode, not a hand-edited passing table.
It checks candidate and predecessor hashes, original sibling inputs, authenticated signed views, code, prior result hashes and the suite record.
Changed inputs, their transitive dependents and inputs without a passing prior result run fresh.
The sample's findings, notes and predecessor classes must agree before reuse is permitted.
Every input then receives one fresh or reused verdict with its binding, and exit zero requires every row to pass.
Retained signed indexes must be restored and authenticated without updating the public archives during either the link proof or installed upgrade; updating the local candidate index must leave those public bytes unchanged.
Record old/new pool digests, the replaced source sets, complete verdict, sample seed/list, exact archive evidence paths and all publication-copy inputs.

### Frozen installed indexes must cover installed foreign architectures

**Symptom:** the expanded installed proof keeps back the two architectures of the stereo declaration library and Mesa, although both architecture link gates pass.
**Cause:** restoring only the amd64 proof indexes omits the i386 public dependency universe; copying the i386 indexes without changing the generated `arch=amd64` selectors still leaves those packages invisible to APT.
**Fix:** authenticate and copy both already-qualified views, require equal shared InRelease hashes, and expose both installed architectures for archives that support both.
Keep NVIDIA's compute archive amd64-only as its edition source declares.
Refresh only the local candidate index, checking the public index hashes before and after.
**How found:** all eight kept-back names were read before any transaction, and the source architecture selectors explained why the copied i386 Packages files were unused.
Retain failed setup attempts separately; do not change pins, package archives or the frozen public view to satisfy the solver.

### Frozen source selection must preserve packaged files

**Symptom:** the installed transaction and ordinary verification pass, but deep verification reports `LCCHANGED` for the edition's deb-multimedia source file.
**Cause:** the proof replaced APT's source selection by deleting every sourceparts file, including a packaged Lean payload; a baseline image captured after that setup inherited the missing file.
**Fix:** preserve packaged source files and select a private sourceparts directory through an unowned proof APT configuration file.
Expose the proof's local edition source there and keep the authenticated public view in the generated main source list, with the same archive keys, architecture selectors and pins.
If a derived baseline already contains the setup mutation, restart from the original published baseline and install its recommended companion packages again before applying the corrected setup.
Rerun the complete installed transaction and deep verification; never exempt the source path or weaken the verifier.
**How found:** deep verification named the one extra path, the stopped container had no such file, and the original published image still held it; the setup's unlink loop and derived-image timing explained the difference.
Keep the failed attempt and compare the public index hashes after the corrected proof as well.

### A migration between preparation and publication

A successful frozen-view qualification is not evidence for a later live archive.
If the official fresh-install check finds a new Frameworks dependency floor, authenticate a new snapshot matching the live InRelease, measure every fork counterpart and every candidate's installability, and prepare the necessary successors with all edition patches.
The [later-migration procedure](frameworks-transition.md#a-later-migration-before-publication) covers disabled Debian patches, installed public-API controls and catalogue source mapping.
After the successor pool is complete, rerun fresh installation and the installed upgrade against both the frozen view and live Debian, recording the live minute and all retained signed indexes.
A library loaded throughout the desktop still needs the real-machine program-start bench before acceptance.

During that measurement, compare failing test packages and Multi-Arch pairs with Debian's own packages in the identical signed view before choosing a rebuild.
The [archive-failure controls](frameworks-transition.md#separate-archive-failures-from-a-forks-regression) distinguish an inherited dependency conflict, task reachability and a base-library fix's actual retirement condition.
Keep every finding in the inventory; report-mode exit zero is completion, not qualification.

### A fresh whole-pool run still uses the frozen indexes

Symptom: a full rerun has no reusable comparison records, but the default archive initialization updates every third-party index even when Debian has a dated URL.
Cause: a dated Debian source does not freeze the other archives; the retained-index loader was exposed only through the reuse path.
Use `check-link --archive-view CONTEXT --previous-archive-view DATED_CONTEXT` for a fresh full comparison on the retained candidate and publication views.
These are the Archive context directories containing metadata.json and state/lists, not a bare Packages file or an unverified mirror.
The loader rechecks source configuration, keys, sizes, hashes, signatures and signed Packages hashes, and the normal predecessor eligibility rules still run.
The options cannot be combined with --reuse-manifest, which already binds its two views.
The failure was found while binding a replacement pool to its accepted frozen view; altered-index and genuinely broken-candidate controls still refuse it.

When copying an isolated apt universe to a different scratch path, rename its local edition list filenames too: apt encodes that URI in the list names.
Otherwise apt ignores the copied local Packages and says the edition metas cannot be located, even though the public indexes are present.
Keep the signed public index bytes unchanged, update the private local URI/list names together, and read the solver's complete lines before attributing that setup failure to a package.

### Prepare both link-gate views and check a small cohort

1. Start with the signed InRelease used by the accepted live proof.
   Read the timestamps in the Debian Snapshot calendar and fetch the testing InRelease from each relevant capture.
   Verify its signature and compare the full signed file's SHA-256 with the proof.
   Bind every Packages file to its signed SHA-256 and size.
2. Take the predecessor cutoff from the record of publication.
   Require both the Debian Snapshot capture and its signed Date to fall at or before that instant.
   For deb-multimedia, SparkyLinux and any vendor archive, check the published round's retained archive evidence first.
   Verify its checksum manifest, reauthenticate the selected InRelease and Packages with the archive key, and record their signed dates.
   Keep the official-mirror, retained-baseline and archive-search results with their hashes.
   Use the checked mixed-view policy only for an archive whose dated signed copy those searches could not find and whose indexes are unrelated to the solver failure.
3. Give the candidate and predecessor source lists the same archive order, suites, components, architecture restrictions and keys.
   Verify the fingerprints of retained public keyrings against the installed public keyrings.
   Keep the dated Debian and third-party indexes under their original repository URIs so APT still knows where to obtain the payload files.
   Supply both retained Archive contexts through `--archive-view` and `--previous-archive-view`.
   Each context needs `metadata.json` with its exact source configuration and key hashes, and the saved `state/lists` files with their sizes and hashes.
   A prior round's exported `archive-view.json` gives the evidence identities for reconstructing a context.
   The retained-context loader reads `metadata.json`, checks the signed indexes again and uses those bytes to solve.
   Put one official argument per line in the round's link argument file and check that its paths agree with the source and context files before handing it back.
4. Run `PYTHONPATH=sparky-os python3 -m lean.release check-diversions POOL` from the frozen build checkout.
   Keep its report with the round. A refusal names the archive, the unsupported preinst and the payload paths at risk.
   Inspect additions with unresolved source paths before proceeding.
5. Run the gate from the frozen build commit on the changed native binary identities and their exact HR companions.
   Give it the complete applicable sibling list from each candidate and published index so each target can solve against its own edition.
   Copy the tested packages by reading the files and verify the copies against the index.
   Sign the disposable subset with a throwaway key and keep it outside the public source lists so predecessor qualification can check for candidate contamination.
   Run with read-only access to the frozen pool and live tree.
   Record wall time, sampled scratch high-water mark, the gate's exit status and every solver or setup refusal.
   Preserve the small result and signed view inputs before releasing generated roots and caches.

Traps met while preparing the views:

- **Capture date.** A capture near publication can contain a Release from after publication.
  The next snapshot after midnight had an InRelease signed several minutes after the round was already online.
  Comparing both timestamps with the recorded cutoff selected the previous capture.
- **Retained evidence.** The current mirrors and an archive search can leave a dated view looking unavailable while the prior round holds signed files that meet the cutoff.
  The retained supply-chain archive evidence supplied all three examined third-party indexes.
  The proof's later local indexes had signed dates beyond the cutoff.
  Keep the searches for each cutoff and use the authenticated retained bytes whenever they qualify.
- **Disposable signature.** Generating Release inside the tree can make the indexer hash a partially written Release.
  Generate it beside the tree, move it into place and sign it there.
  For a cleartext signature use a real output path with `sqv` and check the signed Packages hash and size.
  The comparison of generated and verified Release fields exposed the self-entry and a final line-ending difference.
- **A data-only root reports a conffile collision.** The `sparky-stereo` desktop meta's gate run exposed a collision between the Debian conffile and the edition symlink at `/etc/initramfs-tools/update-initramfs.conf`.
  The exact boot preinst used a literal variable and moved the owning package's pending `.dpkg-new`. The parser supported only the literal loop and direct commands at the time.
  A disposable two-archive `dpkg --unpack` established the diversion, the symlink and both retained conffile hashes.
  Keep the measured package script and extend the gate with the exact script form and a [dpkg-divert oracle test](../../lean-code/references/diverted-files.md#diversions-in-the-link-and-start-gate).
- **An unmodelled preinst may still ship the source name.** The link gate originally found the collision only when assembling the large meta root.
  Comparing each unmodelled script's diversion sources with its data members identified the collision risk in seconds.
  Run `check-diversions` before starting the long gate. The command records modelled and unmodelled scripts with reasons and exits nonzero on payload overlap or an unresolved addition.
  An unmodelled script gains no filesystem operation from this check. The qualified link run still checks collisions in each assembled root.
- **A signed download ends early.** The Chinese LibreOffice help archives returned HTTP 200 and the expected Content-Length from Debian Snapshot, then closed after only part of the body. The gate refused the size and SHA-256 mismatch. A separate HTTPS request reproduced the truncation while Debian's mirror supplied the exact bytes.
  Verify the full size, SHA-256 and package identity against the frozen signed Packages entry before placing either archive at its SHA-256 name in the gate's disposable cache.
  Resume at the first refused input with the same build, views, sibling lists and options. Keep the initial completed verdicts and both transport records. The gate checks the cached bytes and archive identity again.

### Zero removals and a caller's shell mode

Symptom: a fresh task plan resolves thousands of installs and zero removals, then the wrapper exits without a FAIL verdict before installing anything.
Cause: the proof helper counts removals with `grep -c`; zero matches prints zero but returns status one, which a new caller's `set -e` treats as fatal.
The existing upgrade caller already disables errexit around helpers that call `fail` explicitly.
Invoke these explicit-failure helpers in a checked conditional, or use their established caller mode; retain every install, kept-back and removal check.
Read the helper and the complete plan before treating this shell exit as a package failure.
Keep the interrupted invocation, bind the unchanged planned root and signed indexes, and resume the actual transaction only after the same helper passes.
Do not confuse a fresh install command's unrequested bootstrap upgrades with solver-kept packages: name those packages and their versions separately, and still read back every selected edition target exactly.

### APT's versioned terminal assignment is not its request chain

Symptom: an old runtime and its debug companion stop as failures inside the candidate set, although their missing external ABI names exist in the authenticated publication-day view.
Cause: the terminal-owner parser does not recognize `package:architecture=version`, and an unanchored search for `   2. ` can select a nested second request-chain item before the actual second conflicting assignment.
Read the top-level assignment anchored at the start of its line, accept the optional version after the architecture, and use that same terminal section for the unmet relation.
Keep the complete request chain for archive attribution; fixing the terminal parser does not allow a later implicated third-party archive or an edition-owned provider.
The dated solve must still succeed, or the existing checked unavailable/uninstallable-baseline rules must apply; no inherited-failure allowance is invented.
The defect was found by reading every policy attempt and both signed provider indexes, then reproducing the versioned owner and nested chain with a concrete-library transition fixture.
Keep the old full-run evidence, run the whole toolkit suite on the corrected code, and certify any reused comparisons through the bound seeded-sample procedure above.


### A diversion-removal message is not a removed package

**Symptom:** the real-install log checker reports a removed package named `'diversion`, although apt planned no removals and the installed package database retains the baseline names.
**Cause:** `dpkg-divert --remove` prints `Removing 'diversion of /PATH to /OTHER by PACKAGE'` during merged-/usr maintainer-script cleanup.
A parser that takes every line starting with `Removing ` as a package removal confuses that message with dpkg's `Removing PACKAGE (VERSION) ...` record.
**Fix:** exclude the complete known diversion-message form, then apply the unchanged package-removal allow-list to every other `Removing` line.
Unknown lines must still fail; a broad exclusion of removal output would hide real package loss.
Run the proof-check suite with diversion-only, diversion plus an unlisted architecture-qualified removal, diversion plus an allowed removal, and unknown-output controls.
Read the before/after package database as well as the simulation and real log.
**How found:** every rejected line named a diversion path, not a package/version pair; two positive fixtures failed under the old parser and passed after the correction, while real unlisted removals remained red.
If apt completed before this post-install parser stopped, keep the exact transaction log and failed checker output, then resume the checks on the same installed root.
Do not reinstall or discard the completed transaction merely to work around a log-parser fault.


### Deep verification needs the bootstrap's exact originals too

**Symptom:** the real fresh task transaction succeeds, but deep verification prints `NODEB` for an unchanged bootstrap package whose exact version has left the candidate index.
**Cause:** installing the tasks need not upgrade every package already present in the base image, while the verifier needs the original archive of the installed version.
Name these unrequested bootstrap upgrades separately; do not upgrade them merely to erase a verification finding.
**Fix:** recover the exact original into the disposable APT cache, independently authenticating its dated InRelease, archive key, signed Packages hash, binary SHA-256 and package/version/architecture.
Keep that original-only archive evidence separate from the candidate's solver view; neither the installed files nor the candidate indexes change.
Retain the complete first verification output, then rerun the unchanged verifier with the authenticated original available.
The whole-pool rerun must provision the same original when that bootstrap version remains installed.
**How found:** the verifier's download error named the old bootstrap version, the installed readback confirmed it, and its signed historical Packages record bound the recovered archive.

## Lessons from the preparation after r1123a (queue row 933, 26 November 2026)

### The take list reads both journal forms
- **Symptom:** a take list built from the journal's `- TIME, NAME: ... ACCEPTED` lines misses accepted stages, among them a console, a dpkg-stereo and a libXext that waited for "a later round".
- **Cause:** acceptances are also written as section headings (`## TIME  813 ACCEPTED and staged: ...`); the bulleted form is only one of two.
- **Fix:** match both (`^(?:- |## )TIME`) and list every acceptance since the published round froze; then rule each one by name.
- **How found:** the parser saw no acceptance between 19 and 23 November; a plain `grep -n ACCEPTED` over those lines showed the headings.

### A row marked published is not proof that its package is
- **Symptom:** a staged-looking generation (an accepted milestone) is newer than every published record, yet its row is set `published`.
- **Cause:** the round's "rows set published" step matched rows against the pool by script, and a row whose package never entered the pool was set published anyway.
- **Fix:** for every accepted generation newer than the published index, read its row status and the published index together; a mismatch goes to the coordinator, never silently into or out of the take.
- **How found:** the published inventory had no record of that source at all, while the journal had its acceptance with a closure check.

### An edition package's changelog has one entry; prove succession by its recipe commit
- **Symptom:** the winner's `debian/changelog` does not contain the predecessor's version for the console, the boot package, the looks and other native edition packages, so a changelog containment test says "not carried".
- **Cause:** their recipes write a fresh one-entry changelog; their history lives in the build tree.
- **Fix:** read `recipeCommit` from both build records and require `git merge-base --is-ancestor PREDECESSOR WINNER`; a commit from before a history rewrite is first mapped through the commit map the rewrite kept. A held generation's commit that is not in main at all is evidence that its work is not in the winner.
- **How found:** every "not carried" row of the changelog test came from a native package; the build records' commits, mapped, were all ancestors.

### A held branch's patch inside an accepted successor
- **Symptom:** an accepted package (kpipewire +stereo3d10, row 81) is the newest generation, but its patch series carries the patch of a predecessor whose branch is held (row 740's `order740-hevc-packing.patch`).
- **Cause:** the successor's recipe takes the held predecessor's source as its base.
- **Fix:** read the winner's `debian/patches/series` against each held predecessor's; when a held patch is inside, name it first among the disagreements with what holding the winner would cost (here the Throw package requires the winner's library version), and let the coordinator rule.
- **How found:** the succession table showed the held predecessor's changelog entry inside the winner; the series showed the patch.

### translations-shipped.py: a missing SOURCES row, and old gaps beside new ones
- **Symptom:** exit 2 (`not in SOURCES, so no package to look in`), and dozens of `FAIL` lines for packages the round does not even take.
- **Cause:** new catalogue patches were added to `sparky-os/translations` without a SOURCES row; the test also reports every published package that never carried a later catalogue backfill.
- **Fix:** add the rows (a test-table change, committed on the lane branch), then run the test twice, once with the take as `--cohort` and once with an empty cohort over the published tree, and compare per patch: a taken package fails the round only when it lacks strings the published one had or its own new sentences; an equal shortfall is an older gap, reported.
- **How found:** comparing the two runs left exactly one failing taken package, the live captions adapter with 60 of 300 strings.
- A package the test does not cover (no registered patch or JSON catalogue) is read directly: `dpkg-deb -c` for `.mo`, `.qm` and `lang/*.json`. Kaption and captiond shipped none.

### A removed HR blob is read through the lc manifest's `sha_hr`
- **Symptom:** the file-by-file comparison leaves `usr/share/dpkg-stereo/hr/PKG/ARCH/HASH.xz` lines as removed paths needing explanation.
- **Cause:** HR blobs are named by content; a changed authored file gets a new name, and a file that is no longer projected needs no HR copy.
- **Fix:** in the published package's `usr/share/dpkg-stereo/lc/PKG/ARCH.json`, find the entry whose `sha_hr` is HASH; the successor's manifest must list that `path` again (renamed by content), or its entry must say `unchanged` (shipped whole), or the authored file itself left for a reason the successor's changelog or recipe history gives.
- **How found:** 59 of 78 unexplained removals resolved this way; the remaining 14 were read one by one (a list moved to System Settings, `/etc` files shipped as defaults so a person's edit is kept, a check moved into the Problems engine, a README compressed by `dh_compress`).

### Repairing a standalone source's missing buildinfo and changes
- **Symptom:** `requalify-script.sh` stops in `dpkg-buildpackage` with `unmet build dependencies: build-essential:native node-acorn nodejs python3-yaml`; after that is fixed, the repaired record says `recipeDirty: true`; then `metadata.py` reports `not bound by stage SHA256SUMS` for copies of the originals.
- **Cause:** the reconcile Dockerfile lacks the standalone source's build dependencies; the record reads the clone's dirty state (an uncommitted test change); `metadata.py` walks the whole repair folder.
- **Fix:** add those four packages to the builder image; run every build step from a clean checkout of the frozen commit (commit lane changes on the lane branch first, then `git checkout --detach FROZEN`); keep the originals for comparison outside the repair folder.
- **How found:** the first container's log, the record's fields, and the closure check's message, in that order. The repair gave equal payloads and controls for both sources; one pair of archives came out byte-identical, the other only member-equal.

### An index-only candidate tree for check-installable.py
`check-installable.py --unsigned` reads only `dists/` and simulates, so a preparation without a signed tree can give it one: the published binary indexes with each pool binary replacing the record of the same Package and Architecture, and a Release that keeps the published Origin, Label and Codename (a few lines of Python; row 933 kept one beside its report).

### Compare the candidate with the published tree

Run `check-installable.py` in report mode on both trees with the same APT version, engines, profiles and public archives.
Verify the published tree's signatures and let each tree supply its own shipped pins.
Keep the two metadata files, the per-profile solver logs and the signed public `InRelease` and `Packages` files.
Compare public index hashes **per profile** before attributing a difference to the candidate.
If an archive moves, replay each tree against the same authenticated external indexes for attribution and record a fresh live qualification separately.

Join `installable.tsv` by package, architecture and profile, keeping both exact edition versions and the dependency path.
Read the twin rows by package and profile and read collateral rows by origin, package, exact external version, architecture and profile.
A candidate-only report row can be a new package or a new query selected by the checker's policy search.
Run the exact published-side query when an absent row leaves the old solve unclear.
Keep solver and static results together and use APT's actual simulation as the installability verdict.
An inherited failure still needs its owning fix before publication.

- **The same URLs and suite names can yield different package sets.** Debian testing refreshed between profiles in one candidate run.
  Reading the signed release dates and recorded hashes showed that base used the previous day's testing release while NVIDIA and arm64 used the next release.
  Authenticate each retained release with its public key and check the signed size and hash of each Packages file against the recorded profile.
  Simulate with the same public files and the published edition's own signed indexes and pins.
- **A CUDA consumer can fail without the vendor archive and install with it.** The two solver profiles differed, and the pinned firmware and CUDA runtime appeared in the vendor Packages index.
  The ISO installs `sparky-stereo-cuda-repo` before reading the vendor archive and Hardware Setup installs it with the selected driver lock.
  Cite those paths and retain the solver result using the shipped archive and pins.
  For the legacy NVIDIA branch, apply its active preferences before the solve. Asking APT to install a lock package in a simulation does not load the package's preferences.
- **The first profile can spend minutes indexing before it runs an install simulation.** The static checker was walking thousands of literal package selectors for every external package.
  Timing the original and indexed matchers over the same 900 Debian entries with the published pins produced identical decisions and cut that step from 3.244 seconds to 0.026 seconds.
  The indexed matcher preserves pin-record order and keeps the existing glob and regular expression matcher. APT still runs every requested simulation.
- **A collateral row can say the candidate is from another archive even when the edition introduced the failure.** The report attributes only the direct exact relations that triggered the query.
  Exact-version APT simulations passed on the published tree for 29 candidate-only arm64 rows. The candidate's full solver paths led to the newly preferred edition Kirigami data package in 27 of them.
  Compare the exact target and read the full conflicting assignments before attributing the failure. If two archives offer the same package and architecture, preserve a separate exact-version solver log for each.

When Debian replaces a shared-library package, read the first hard dependency the solver cannot satisfy and identify its new provider from today's signed index.
Check the successor's source and development package as well as the new runtime name.
Rebuild the owning edition source with its existing patches and let the shlibs machinery emit the rebuilt binary's dependencies.
Compare all output binaries with their predecessors, retain the whole source closure and Lean Code evidence, and repeat the exact install and live full upgrade before the round takes it.

What the move of 28 December 2026 added (Debian testing replaced `libonnxruntime1.23` with `libonnxruntime1.32`; our PipeWire's `libspa-0.2-modules-extra` named the old one):

- **One replaced library also holds back another archive's packages on installed machines.** deb-multimedia rebuilt `gstreamer1.0-plugins-bad` against the new library while ours still named the old one, and the two cannot both be satisfied. Read the upgrade with both solvers: the default one kept 7 packages back and removed nothing; `apt-get -s --solver internal dist-upgrade` removed `gstreamer1.0-plugins-bad`, `-apps`, `colmap`, `kdenlive`, `kamoso` and `vokoscreen-ng` instead. With the successor, both solvers upgraded all of them and removed only `libonnxruntime1.23`.
- **Read each architecture's own relations.** The i386 `libspa-0.2-modules-extra` never depended on ONNX Runtime (`debian/control` has `libonnxruntime-dev [!i386 ...]`), so only the amd64 package changed.
- **An installed machine from before the move, without a machine:** take Debian from `snapshot.debian.org` at a moment before the move, today's deb-multimedia with its new builds pinned away (`Pin-Priority: -1`), the older builds still in its pool as a flat repository, and the published tree; write the system into dpkg's status with `scripts/edition-system-plan.sh`, mark what was not asked for as automatically installed, then carry `status` and `extended_states` to a container with today's sources and simulate.
- **A stage as a flat repository needs its own `Release` with its own `Origin` to be pinned alone.** `Pin: origin ""` matches every `file:` source, the published tree included.
- **A debug package's folders are build-id prefixes.** Count its files, not its entries, when comparing two builds; counting folders showed differences that were not there.
- **Loading the ONNX filter without downloading a model:** write a one-node model with `python3-onnx`, start `pipewire`, run `timeout 8 pipewire -c FILTER.conf`; green is exit 124 and `found 1 input and 1 output tensors` at `PIPEWIRE_DEBUG=3`. A model file that does not exist ends the client with a segmentation fault (exit 139) after the error line, the same on the published edition's build and on Debian's `1.6.12-1+b2`: not a fault of the rebuild.

### An architecture-independent data package overrides a native cohort

- **Symptom.** Exact Debian Kirigami dependencies fail on arm64 after the edition adds `libkirigami-data`. KRDC fails with the same data mismatch.
- **Cause.** The edition's data at priority 1001 outranks the Debian data required by the only native libraries on arm64.
- **Fix.** Regenerate `sparky-stereo-only-ours` with `make-only-ours.py` from the candidate's architecture indexes. Use the generated architecture selectors to prefer edition data where its native binaries ship. Check the preferences extracted from the resulting package against the preferences used in the proof. Take an architecture-specific successor with its own complete source closure and preserve another architecture's existing source closure if that binary is still taken.
- **How found.** On 27 November 2026, exact APT simulations using the same signed public indexes passed 30 of 32 arm64 requests with the regenerated pin, including all 27 Kirigami regressions. Both exact edition amd64 controls also passed. A metadata model of a matching arm64 edition build passed 16 of the 32 exact requests and left Debian's exact Kirigami requests blocked. The model measured version selection without compiling an arm64 binary.

### Foreign test packages and LLVM OpenCL twins

- **Symptom.** `libglib2.0-tests:i386` fails in an amd64 universe, or APT rejects an amd64 plus i386 pair of `mesa-opencl-icd` at identical versions.
- **Cause.** The GLib tests pull in the Python D-Bus stack, whose amd64 and i386 packages conflict. The two Mesa ICDs pull in conflicting `libclang-cpp21` packages.
- **Fix.** Ask for the GLib test package in a native i386 universe and each OpenCL ICD on its own. Check the supported paths that use foreign-architecture packages and their dependencies. The checker retains the failing solve and marks it designed only for the named conflict. An individual install failure or a twin at mismatched versions still needs its own repair.
- **How found.** On 27 November 2026, the native GLib i386 simulation and the separate ICD requests passed. The archive's reverse dependencies and the Steam, Wine32, DXVK Wine32 and Lutris simulations showed no dependency on the two OpenCL ICDs together. The i386 GLib build recipe states which libraries those gaming routes need.

### A legacy NVIDIA package resolves only after the hardware setup's policy transaction

- **Symptom.** The base profile cannot satisfy the EGL epoch on NVIDIA 580. A CUDA profile can still select the 615 dependencies.
- **Cause.** The base omits NVIDIA's archive. The general CUDA profile loads the open-driver lock and the CUDA repository, and the 580 route adds a separate lock ahead of the open lock.
- **Fix.** Read the exact legacy lock package and replay each rejected exact-version request with both preferences files active. For the legacy DKMS request, also check that APT selects the edition's matching `nvidia-kernel-support`. Count a failure as designed only after that exact solve passes.
- **How found.** The NVIDIA Hardware Setup performs the lock and archive installation before the driver transaction. The round's 27 November 2026 controls selected NVIDIA's EGL packages at `1:1.0.6-1` and the edition's 580 kernel support with the legacy lock active.

### A runtime transition changes the generated dependency name

- **Symptom.** The installed edition's ananicy-cpp still requires `libspdlog1.15-fmt11` after testing replaces the provider.
- **Cause.** The old binary carries the dependency chosen by shlibs at build time. The new Debian package `libspdlog1.17` provides the fmt-specific dependency `libspdlog1.17-fmt12`.
- **Fix.** Rebuild with today's development packages and the source's existing recipe. Inspect the emitted `Depends` with `dpkg-deb -f` and the binary's `NEEDED` entries with `readelf -d`. Supply the recipe's signed Lean archive configuration and each edition-only dependency as a checked sibling for the link gate.
- **How found.** The exact archived package failed under APT. The 27 November 2026 rebuild linked `libspdlog.so.1.17` and `libfmt.so.12`, and the rebuilt archive and its companions passed the Lean release and signed-archive link checks.

### A transition rebuild exposes an indirect linker dependency

- **Symptom.** FreeCAD's `Import.so` fails to link with undefined TBB task group symbols while rebuilding for Debian's new MED library.
- **Cause.** Open CASCADE's headers enable `HAVE_TBB`, so `ImportOCAF.cpp` calls TBB. The Import target's link command leaves out the public library that defines those calls.
- **Fix.** Check the upstream file history and the known issue first. Declare the build dependency and link the specific Import target to `TBB::tbb`. Check the rebuilt module's `NEEDED` entries while retaining the undefined-symbol linker check.
- **How found.** The failed link command showed `--no-undefined` and the Open CASCADE libraries without TBB. On 27 November 2026, the patched target linked and `readelf -d` showed `libtbb.so.12`. [FreeCAD issue 33573](https://github.com/FreeCAD/FreeCAD/issues/33573)

### The Lean gate over a whole pool, and an accepted package without the mark
- **Symptom:** `python3 -m lean.release check-debs POOL/*.deb` stops with `No such file or directory: .../usr/share/dpkg-stereo/lc/NAME-dbgsym/amd64.json`; given only the primaries it stops with `matching HR documentation package is missing`.
- **Cause:** the first stop came from an accepted Debian-source rebuild (anacron `2.3-52+stereo3d1`) that never went through Lean Code: no `Sparky-Lean-Code` field, no `-lc-hr` companion, no `+lc1`; the second is the gate's own rule, a marked package must be given with its HR companion.
- **Fix:** list every primary's `Sparky-Lean-Code` field before the gate (`dpkg-deb -f DEB Sparky-Lean-Code`, skipping `-dbgsym` and `-lc-hr`); hold an unmarked one as a qualification gap (its lc1 source is made with `lean.debian_prepare`, as the Kamoso case above says), then run the gate on every remaining archive, companions included.
- **How found:** the two stops in that order, then the field listing, which named one package of 432.

### A library successor that breaks an edition package pinned to Debian's version
- **Symptom:** case b (a fresh install of `sparky-stereo` and the developer tasks) stops at once: `Reached two conflicting assignments: pipewire-bluez5-codec-aac ... Depends libspa-0.2-bluetooth (= 1.6.9-2)`, while every closure, version and translation check of the take passed.
- **Cause:** an accepted PipeWire rebuild (`1.6.9-2+stereo3d1+lc1`) replaces `libspa-0.2-bluetooth`; the edition's own published AAC codec was built against Debian's library and names it at an exact version; `sparky-stereo-hardware-support` Depends on the codec, so the whole edition cannot install.
- **Fix:** hold the library's source and every taken package that requires its version (Kamoso here), keep the published codec, and name the owed successor: the codec rebuilt against the new library, in the same round as it. Search the published index for every `(= VERSION)` relation on a binary the take replaces before the proofs: `grep -B20 '(= OLD_VERSION)' Packages` over the published binary indexes, or `check-exact-pins.py` with the published index and the pool's index as `--edition` layers (below, row 944).
- **How found:** the solver's chain in `e1-install.log`, then the codec's record in the published index (`+lc1`: ours, not deb-multimedia's).
- **The same pin when Debian moves (row 933, the same evening):** case e passed at 20:00 UTC on Debian testing's 14:09 index; at 21:21 its first check failed, `FAIL simulated dist-upgrade: packages are kept back`, eight PipeWire packages, 0 Remv. Debian's next testing index (signed 20:15 UTC) had migrated PipeWire 1.6.11-2, and the published codec still says `libspa-0.2-bluetooth (= 1.6.9-2)`, so apt keeps PipeWire back on every installed edition rather than remove the codec. Found by `apt-get -s --solver internal -o Debug::pkgProblemResolver=1 install pipewire` on the base with the live lists: `Broken pipewire-bluez5-codec-aac:amd64 Depends on libspa-0.2-bluetooth:amd64 < 1.6.9-2 -> 1.6.11-2 > (= 1.6.9-2)`, then `Fixing ... via keep`. The round's own content is then qualified on the base's dated view (proof-common.sh's `E_FROZEN_PUBLIC_LISTS`: the public lists the base read, only the edition's sources read again) beside the live run, each with its minute, and the codec's successor against Debian's new PipeWire is owed. Before a frozen-view upgrade, compare its `Inst` versions with the live simulation's: a version Debian has since replaced may be gone from its pool (row 933: none was; the live view only added 20 newer Debian upgrades and the 8 kept back). The dated run then passed all ten checks: 382 Inst, 0 Remv, nothing kept back, 248 newly installed, verify and deep verify clean but for the planted edits.

### The pinned package rebuilt the same day, and the watch that sees the next move (row 944)
- **See the move before a person meets it:** `sparky-os/repo/watch-exact-pins.sh OUT PUBLISHED_PACKAGES... [POOL_PACKAGES]` (build repository) reads Debian testing's and unstable's signed indexes through apt in a container and runs `check-exact-pins.py` on every exact `(= V)` pin of the edition. `FAIL testing` names the package to rebuild today; `WARN unstable` names the move that reaches testing in a few days. Run it inside an image of an installed edition (`BASE=`, `PULL=never`) so deb-multimedia and SparkyLinux count, and add NVIDIA's source with `EXTRA_ROOT=` (the published `sparky-stereo-cuda-repo`'s source file and key): without NVIDIA's index the driver's `firmware-nvidia-gsp (= 615.71.09-2)` reads as a FAIL against Debian's 550.163.01. On r1123a's published tree, 2026-11-26 22:51 UTC: 1179 exact pins, one FAIL, the codec. Run it daily (queue row 806 schedules it) and before each round with the pool's index after the published one.
- **Rebuild:** the audio skill's [AAC codec page](../../audio/references/aac-codec.md) has the recipe, the codec's own checks and the traps met on the way (the recipe could not build since 2026-11-06; the link gate needs its archive folder; the predecessor's dated comparison; the FDK library the published codec linked).
- **Compare the controls before anything else:** `dpkg-deb -f` of the successor against the published package is what showed that a build in plain Debian had swapped the edition's FDK AAC (deb-multimedia's `libfdk-aac2 (>= 1:3.0.0)`) for Debian's `libfdk-aac2t64 (>= 2.0.1)`, a second copy that `Replaces: libfdk-aac2`; every closure, link and payload gate had passed it.
- **Into the pool** as any successor: take rows for the source, the package and its dbgsym, a TAKE entry, the closure copied (never linked), `refresh-pool.sh`; the published predecessor is in the published tree, so nothing moves to the leave-out list.
- **Case e: live Debian is the verdict, the dated view beside it.** Row 944 on testing's index of 20:15 UTC: the published codec kept eight PipeWire packages back (402 Inst, 0 Remv, 8 not upgraded); with the successor in the pool, nothing kept back, and case e passed all ten checks (411 Inst, 0 Remv, 411 unpacked, 0 removed; 248 newly installed, the same list as the day's dated pass; 163 upgraded, the dated pass's 134 plus 20 newer Debian upgrades and the nine of PipeWire and the codec; the edition's FDK unchanged; verify and deep verify clean but for the planted edits).
  The dated view now keeps the successor back (1 not upgraded, `pipewire-bluez5-codec-aac`): its frozen Debian index (14:09 UTC) offers libspa-0.2-bluetooth 1.6.9-2 only. That is the expected answer once the round follows Debian's move: report it beside the live verdict, never as the verdict.

### Case e's base phase never reads the pool
`e-base.sh` installs the published edition from `/base` only; the pool is read first by `e-upgrade.sh`. When the take changes while the base installs, let the base finish and commit, and rebuild only the pool's index before the upgrade phase; stopping the base costs its whole install again.

### A new hard dependency on one alternative of a virtual the kernel decides
- **Symptom:** case e simulates hundreds of upgrades and no removal, but keeps back `sparky-stereo-cushion-swap` and a package that requires its new version; a fresh install (case b) of the same pool passes.
- **Cause:** the new version Depends on `initramfs-tools`; the edition's kernel names `dracut | initramfs-tools | linux-initramfs-tool`, dracut first, so the published edition installed with apt has dracut, which conflicts with initramfs-tools; `dist-upgrade` will not remove dracut, so it keeps the upgrade back.
- **Fix:** none in a preparation (it changes a package): name both rulings for the coordinator, a successor that accepts the alternative the kernel installs (or the kernel's order changed on purpose, with the boot proof), or a hold that follows every taken package requiring the new version. Before the proofs, compare every new `Depends` of the take with the alternatives the published kernel and metas name for the same virtual.
- **How found:** `apt-get -s install PACKAGE` in a container from the committed case e base, with the candidate source added (`edition /cand; update_edition` of the proof library), printed `Remv dracut [linux-image-... plymouth]`.
- **As fixed (row 933, ruling A):** the successor Depends on `initramfs-tools | dracut` and does its work with whichever is installed (Cushion Swap 0.3.8: see skill power-idle, "With dracut"). Prove it three ways before the pool takes it: `apt-get -s install ./SUCCESSOR.deb` in the committed case e base (0 to remove; the predecessor's `Remv dracut` is the red row), the feature on each alternative in a VM, then case e's upgrade phase again from the same base. Row 933 measured it: 0.3.7 `Remv dracut`, 0.3.8 0 to remove; four hibernate and resume cycles (swap file and swap disk, dracut and initramfs-tools); case e 383 Inst, 0 Remv, nothing kept back, verify and deep verify clean but for the planted edits.

### A native successor built inside a preparation
- **Symptom:** `lean.debian_custom` stops with `[Errno 2] No such file or directory: 'dch'`; or the recipe's own suite fails every check that reads a kept problem (`kept_problem ... 'update-initramfs -u'`), and the record's `text_en` reads "Package P: step K failed".
- **Cause:** the preparation's tool image is not a builder: the `+lc1` step calls `dch` (devscripts), the recipe's build calls `sparky-stereo-problems catalog`, and the problems engine renders a kept sentence from the package's journal catalogue in `/usr/lib/systemd/catalog`, which exists only where the built package is installed.
- **Fix:** derive a builder from the tool image with devscripts, logrotate and the published `sparky-stereo-problems`; build the recipe's `build-lean.sh` steps up to `dpkg-buildpackage`, then `lean.release check-debs` with `sparky_provenance_init` (it writes the build record; a tree with anything uncommitted under `sparky-os` is recorded as `recipeDirty: true`, and `SPARKY_PROVENANCE_REQUIRED=1` refuses only a missing fact, not a dirty tree: row 944 measured it, so commit first). Run the suite with that build's `/usr/lib/systemd/catalog/*.catalog` copied in and the tests as uid 1000 (`setpriv`), and run the predecessor's suite the same way as the baseline: a check that fails on both is the builder's, not the change's.
- **How found:** the build log's last line; then `sparky-stereo-problems keep` by hand in the builder, whose record had the generic `text_en`.

### Case e's verify fails on planted edits that moved to another package through ucf
- **Symptom:** the real upgrade passes (0 removed, 40 planted edits survived, second pass empty, audit empty), then `FAIL dpkg-stereo --verify rc=1, problems that are not planted person edits: EDITED /etc/issue (kept by sparky-stereo-console through ucf) (differs from the default ... .ucf-dist: left as it is)`, also `/etc/issue.net` and `/etc/update-motd.d/10-uname`.
- **Cause:** the proof planted those edits while base-files owned the files; the round's base-files drops them and `sparky-stereo-console` takes them over through ucf, which keeps the person's edit and puts its own default beside it. dpkg-stereo 0.1.47 reports that in a new form, and `check_verify` in `proof-checks.sh` knew only `EDITED ... (changed by the person: left as they made it)`, so a planted path in the ucf form fell into "other". The upgrade did the right thing.
- **Fix:** in `check_verify`, take `EDITED ... (kept by PACKAGE through ucf) (differs from the default ... left as it is)` as expected when its path is in the planted list, as the other forms are; rerun the upgrade phase so the deep verify runs too (it is never reached after the first FAIL).
- **How found:** the three paths were in `e2-planted.tsv` (owner base-files); `check_planted_conffiles` had passed them; `check_verify` rerun by hand on the kept `e2-verify.log` passed with the new form.

### Attribute the newly installed packages with apt's classic solver
- **Why:** case e's checks read `Inst` and `Remv` lines, so a package that should not come in at all passes them. apt 3's default solver prints no reason for a package it installs; `-o Debug::pkgDepCache::AutoInstall=1` prints reasons only with the classic solver.
- **Recipe:** a container of the committed case e base, `--network none`, the published tree and the pool as two `file:` sources (as `edition /cand` in proof-common.sh writes them), `apt-get update` limited to that sources file; then `apt-get -s --solver internal -o Debug::pkgDepCache::AutoInstall=1 dist-upgrade`. Each `Installing P:ARCH as Depends|Recommends of Q:ARCH` line is one edge; follow the edges up to a meta or a package the round takes on purpose. Check that the classic solver's `Inst` set equals the default solver's (row 933: 383 Inst, 249 newly installed, on both) before reading its reasons as the default solver's.
- **A finding:** a chain that passes through a package the round does not change, such as a carried upstream package's Recommends, brings in something no accepted row asked for.

### A Recommends with alternatives that leave out the edition's own provider
- **Symptom:** case e passes (row 933: 383 Inst, 0 Remv, nothing kept back), but the newly installed packages include a second browser, `firefox-esr` with `libevent-2.1-7t64`, on an edition whose default browser is its own.
- **Cause:** a carried SparkyLinux package keeps its upstream control fields. sparky-about 0.1.49 Recommends `firefox-esr | firefox | chromium | ... | slimjet`, 19 browsers, and the edition's Stereo Browser (`sparky-stereo-browser`, which Provides `www-browser`) is not one of them. An alternatives group is satisfied only by a package it names, so apt installs its first alternative even where the Stereo Browser is installed (measured: same `Installing firefox-esr:amd64 as Recommends of sparky-about:amd64` with and without it). The edition's welcome package Depends on sparky-about, so every upgraded edition gained Firefox ESR.
- **Fix:** keep every upstream alternative and put the provider first: `"recommendsFirst": ["sparky-stereo-browser"]` in the recipe's `upstream.json`; `build-sparky-display-tool.py` prepends it and refuses, with the reason, a control without a Recommends line, a name already in it, a Recommends of more than one group, or anything that is not a list of package names. A recipe without the field builds byte for byte as before (sparky-system: package, HR companion, .dsc and .tar.xz identical across the two builder commits). `sparky-os/repo/tests/display-tool-recommends/run.sh` builds a fixture tool through the builder (4 of 4 pass; the builder before the field fails 3).
- **Prove it:** offline, on the committed case e base, with both solvers. Red with the published package: 383 Inst, 249 newly installed, `firefox-esr` and `libevent-2.1-7t64` among them, also with the Stereo Browser installed first. Green with the successor in the pool: 382 Inst, 248 newly installed, `Installing sparky-stereo-browser:amd64 as Recommends of sparky-about:amd64` and no Firefox; with the Stereo Browser installed first, 381 Inst and nothing new for that group. Lines such as `ignore old unsatisfied important dependency on firefox-esr-l10n-de` are another package's Recommends that apt leaves alone, not installs. Then case e's upgrade phase again from the same base: row 933's newly installed list went from 249 to 248 (`firefox-esr` and `libevent-2.1-7t64` out, `sparky-stereo-browser` in) and its 134 upgrades stayed the same set.
- **Before a round:** list the take's and the published metas' alternatives groups that name another program of a kind the edition ships its own of (a browser here) without naming the edition's own.
- **How found:** the attribution above; every other newly installed package traced to an accepted row.

### The official link gate holds every new package, the rehearsal only the changed ones (r1127a, 28 November 2026)
- **Symptom:** the official first part ends after all 386 link inputs with `release blocked: 3 uncovered predecessor eligibility stops`, each `predecessor failure is not exclusively outside the candidate set`: the rebuilt `pipewire-bluez5-codec-aac 1.6.11-2+aac2+lc1` and the metapackages `sparky-stereo` and `sparky-stereo-hardware-support`. The rehearsal on the 123 changed packages had passed, the two metapackages with a dated predecessor.
- **Cause:** the published codec Depends on Debian's `libspa-0.2-bluetooth (= 1.6.9-2)` and Debian testing had moved to 1.6.11-2, so the published codec, and everything that reaches it, solves only in the publication view. The rule allowed the dated view when the package holding the refused relation was outside the gate's inputs. In the rehearsal the codec's successor was a sibling, not an input; in the official run every package new to the destination is an input, so that package's name was a candidate's and the rule refused.
- **Fix:** `lean/historical.py` (`moved_relations`, build main 0877ca4bb): the dated view is tried when every relation of the refusal is a versioned pin on a name that no candidate or previous-edition package carries, that no version in the candidate view meets and that a version in the publication view does; the dated solve must still succeed. `lean/archive.md`, "A published pin on an outside package that moved", has the conditions and the two cases that stay refusals.
- **How found:** `predecessor-stops.json` in the gate's scratch names each stop's solver log; all twelve attempts ended at the same relation, and the rehearsal's `meta-predecessor-eligibility.json` listed the codec under `outside_candidate`.
- **Before the next round:** rehearse the link gate on the official input list (every package new to the destination, `link-debs.txt` of a dry `publish-tree.sh`), not on the packages changed since the last rehearsal; a rule that reads "is this name one of the inputs" answers differently for the two lists.
- **The gate needs its room before it starts:** with twelve workers the official run's work folders peaked at 56 GB on top of the download cache. When the scratch's disk reaches its floor the gate prints `a disk floor was reached with packages checked side by side` and checks every later package one at a time, in one process: r1127a's last 25 packages took over an hour that way. Read `df` before the start, keep the scratch on the fastest disk, and watch for that line.

### A replaced Multi-Arch: same library without its i386 twin stops the first real upgrade (r1127a, row 981)
- **Symptom:** every gate of the round passes and the tree is signed, then the first real machine refuses it: `apt-get dist-upgrade` exits 100 with `E: Broken packages`, and lines such as `libgtk-3-bin : Depends: libgtk-3-0t64 (>= 3.24.52-3+stereo3d1+lc1) but 3.24.52-3 is to be installed`.
- **Cause:** the round's first builds of gtk+3.0 and gst-plugins-good were for amd64 only. Both replace `Multi-Arch: same` libraries, and a machine with Steam (steam-libs:i386 reaches libdecor's GTK plugin) or with Wine's 32-bit GStreamer has those libraries for i386 too; dpkg installs a `Multi-Arch: same` package for two architectures only at one version, so the amd64 successor cannot go in. The round's upgrade test base had no i386 package of those sources, and the link gate skips foreign-architecture packages (`unsupported execution gate for i386 on amd64; foreign package not runtime-qualified`), so no gate asked.
- **Fix:** build the i386 twin from the round's own `.dsc` at the same version, in the i386 build image, with the amd64 build's options and profiles read from its buildinfo (GTK 3: `nocheck`, `noudeb`; the installer's udeb is not installable in the gate's root). Compare the twins file by file: every file the two architectures share in a `Multi-Arch: same` package must be equal. Differences in packages that are `Multi-Arch: foreign` or not multi-arch at all (demo programs, command-line tools, their compressed manual pages) do not matter, since they are never installed twice.
- **Before a round:** for every source the round rebuilds for the first time, list its binary packages that are `Multi-Arch: same` and ask Debian's i386 index whether each exists there; each one that does needs its twin in the same round. The upgrade test base needs an i386 set a real machine has (Steam's and Wine's).
- **How found:** the first line of apt's refusal names the library; `dpkg -l NAME:i386` on the machine and `apt-cache rdepends --installed NAME:i386` name the chain.

### Adding the twins to a tree that already passed, without the long gate again
- **The facts this rests on:** `publish-tree.sh` is written to be run again on its own destination; the link gate qualifies native and `Architecture: all` packages only; a foreign-architecture package is named and skipped.
- **The second pass:** run `publish-tree.sh` again on the same destination with the twins added to its input, and refuse the result unless all of these hold: the first pass ended with exit 0 and its InRelease verifies with the edition's key and nothing in `dists` or `pool` is newer than its exit record; the build commit of the second pass descends from the first's and differs only in files named by hand in an anchored expression written into the log; every added package is of the foreign architecture, is built from a `.dsc` the tree carries at that version and matches its folder's `SHA256SUMS`; and after the pass the link gate's input list (`link-debs.txt` in publish-tree's work folder, copied before the folder is removed at exit) is empty, with no `predecessor view=` or `archive-qualified link check passed` line in the log. Then the gates after publish-tree run as in a first part: binary source closure, saver catalogue, supply chain.
- **The same idea for a gate that fails after publish-tree:** when the failure is the gate's own (see the two below), the steps after publish-tree are run again on a newer commit under the first three conditions; publish-tree itself, `lean/` and everything they read must be byte for byte what made the tree.
- **What the second pass still costs:** the installability report runs again for every profile (about 85 minutes with its default of four apt workers on r1127a).

### A gate stricter than the package it guards (saver catalogue gate)
- **Symptom:** after publish-tree, `check-round-savers.py` refuses the round: `Depends on xscreensaver-data is "", not an exact version`.
- **Cause:** the gate asked an exact pin on every package that owns a saver, while its own description and the package's design pin only the packages a receipt binds; nobody had run the gate on the new gl-stereo before the round.
- **Fix:** a missing exact pin is refused only for a package a receipt binds and is a printed note otherwise; a wrong exact version is always refused. Run each gate that reads a package on that package's stage at its acceptance, not first in the round.

### A licence name the SPDX library reads as an exception symbol
- **Symptom:** the supply-chain step fails at `sbom validate`: `A license exception symbol can only be used as an exception in a "WITH exception" statement`, for packages whose copyright file names `KFQF-Accepted-GPL`.
- **Cause:** a name with no SPDX identifier was turned into `LicenseRef-NAME`, and the licensing library knows `LicenseRef-KFQF-Accepted-GPL` as an exception symbol, valid only after `WITH`.
- **Fix:** `release/supply_chain.py` (`_licref`): when the library parses the reference as an exception, the reference becomes `LicenseRef-as-licence-NAME`. The fixture's copyright file carries the case, and the test fails without the fix.

### Rehearse the first machine's upgrade plan on the unsigned indexes
While publish-tree's last steps run, the indexes are already written and only the Release is the old one. The plan a real machine will make can be read then, in a private apt state on that machine, without changing its system: copy `/etc/apt` and the lists, point the edition's source at a folder holding the new `Packages` files and a link to the pool, and simulate with `-o Dir::Etc=... -o Dir::State::lists=... -o Dir::Cache=... -o Debug::NoLocking=1`. Three traps, each of which gave a false plan on r1127a:
- **No Release, no Origin.** A source without a Release file has no Origin, so the pin for the edition's repository does not apply; another repository pinned at 1001 then wins (SparkyLinux's plain Wine over the edition's), and the plan removes packages that depend on the edition's builds (`Remv wiz3d`). Make an unsigned Release with the real fields: `apt-ftparchive -o APT::FTPArchive::Release::Origin="..." -o ...Label -o ...Suite -o ...Codename release . > Release`, and mark the source `Trusted: yes`. Check `apt-cache policy` shows the tree at the pin's priority before reading any plan. Without a Release apt also asks for index variants the tree does not have (`binary-amd64v3`).
- **`--ignore-hold` does not release a hold for apt 3's solver.** A held package stays "selected for install" at its version, so everything that needs its successor is kept back. Use a private copy of dpkg's status with `hold ok installed` rewritten to `install ok installed` (`-o Dir::State::status=COPY/status`), and keep a hold on anything installed ahead of the tree: at pin 1001 the tree's older version would downgrade it.
- **A private status needs dpkg's `arch` file beside it.** apt takes the foreign architectures from the status file's folder; without `arch` every i386 package is "not installable".
- **Read the plan in English** (`LC_ALL=C`): a script that greps `kept back` or `newly installed` finds nothing in another language and reports a clean plan.
- **A kept-back line is read before it is blamed:** on r1127a NetworkManager was kept back because Debian testing was mid-way through a ppp transition (upgrading it would have removed the SSTP plug-in, not rebuilt yet); `apt-get -s install NAME` on the private state names what would be removed.

## Lessons from the preparation after r1128a (queue row 1001, 29 November 2026)

### Two stages with different builds of one version: one successor from main retires both
- **Symptom:** two accepted stages each carry `sparky-stereo-hardware 0.1.48+lc1` (and two carry `sparky-stereo-service-defaults 0.1.6+lc1`) with different bytes; each holds its own row's change and not the other's.
- **Cause:** two lanes built the same next version from the same base on the same day; the merge resolved the recipe as a new version (0.1.49, 0.1.7) that no stage holds.
- **Fix:** build the new version from build main as a source closure (the recipe's `build.sh`, then `repo/rebuild-script-source.py` on its `.dsc` for genuine buildinfo and changes, then `lean.release check-debs` with `sparky_provenance_init`), and take neither predecessor. Prove the successor carries both: `dpkg-deb` member lists against each predecessor (nothing may leave), every changed text file read line by line for what left (each line explained by the other row's change), both predecessors' recipe commits ancestors of the successor's, and the package's own tests run on all three generations in one rig: a test that fails with the same FAIL lines on every generation is the rig's, one that fails only on the successor is a regression.
- **How found:** a scan of the inventory for one binary identity with more than one SHA-256 among the generations newer than the published tree.

### Two lanes changing one package at once: the later lane's side (rows 677 and 679, December 2026)
- **Symptom:** two lanes each made "the next" plasma-workspace (+stereo3d15) and "the next" sparky-stereo-look from the
  same published base on the same day, each with only its own change; the first one into build main owns the version.
- **Cause:** both read the newest accepted generation before the other's work was merged.
- **Fix, the later lane's side:**
  - its build of the shared version is a measurement of its change only: kept out of the stage (its build record,
    buildinfo, changes and descriptor go to the lane's evidence) and never shipped;
  - a further measured build before the other lane's work is in main gets a version that cannot be mistaken for a
    shipping one and sorts below it (`4:6.7.4-2+stereo3d16~measured1`; a look `20261210.677.3`, below the other lane's
    `20261210.679.1`), and a dependency written for both (`plasma-workspace (>= 4:6.7.4-2+stereo3d16~)`);
  - the recipe names its predecessor and version per build (`LATER_PREDECESSOR`, its sha256, `LATER_VERSION`), so the
    same recipe makes the measurement on the published base and the shipping build on the other lane's generation;
  - once main has the other lane's work, merge main into the lane's branch with a merge commit, never a rebase: the
    lane's already staged closures name its commits as their `recipeCommit`, and a rebase would leave those records
    naming commits main never gets; the measured recipes stay in the history, replaced by commits on top;
  - the shipping version sorts above the merged generation (`dpkg --compare-versions`), its series is the other lane's
    patches then its own, it is compared package by package with the other lane's build, and one login proves both
    lanes' defaults (each lane's own test or check in the same rig row).
- **How found:** the main session's review of continuation 3 (REVIEW-c3.md): the lane's +stereo3d15 was the second
  build of that version.

### Two accepted lines of different versions, the newer lacking the older's feature
- **Symptom:** the newest accepted KWin (`+stereo3d70`, one row) sorts above another accepted line (`+stereo3d68+recording1`, another row), so "newest wins" would take it, but the other row's Spectacle `Depends: kwin-stereo-recording (>= 1)`, a Provides only the older line has.
- **Cause:** the second line was built on the published generation while the first moved on; neither carries the other's patch.
- **Fix:** one successor from main that carries both (here a `prepare-source-71.sh` that takes the hash-bound newer source and adds the older line's patch and Provides as its own recipe does); until it exists the round takes the newer line and holds every package that needs the older one, named. Before starting such a build, read the disk the previous build of that source took (the KWin build took about 33 GB of the root disk).
- **How found:** `debian/patches/series` of both stages compared, then the dependents' `Depends` read for a Provides.

### An early set for the bench ahead of the round
When the test machine waits, the packages it must try go first as a folder of their own: the source closures copied by reading (a stage may be taken in part, with the reason), a flat `Packages` index and an unsigned `Release` with the edition's Origin and Label (so the edition's pin applies), `SHA256SUMS`, a `plan.txt`, and a one-line ready file with the time and the hash of `SHA256SUMS`.
- Simulate the plan in a container of the published edition installed under the edition's dpkg with the i386 set a real machine has (Steam's installer, Wine and wine32), and once more in the machine's own state: the packages it already has held are installed and held, then the holds released as the person releasing them will, then the plan.
- **Trap:** a base installed without Recommends (case e's default) lacks KDE Connect and bluedevil, so the plan never upgrades them and looks smaller than the machine's. Install what an image install brings (Recommends on) for the packages under test before reading the plan.
- **Trap:** a lane's live stage changed while it was read (its superseded folder moved back into `stage/` minutes later); a comparison against a path that has vanished reads empty fields and reports every relation as "gained". Copy what you need by reading, check each copy against that stage's `SHA256SUMS` at copy time, and rerun any comparison whose input path no longer exists.

### A Multi-Arch: same library left to Debian, decided by measurement
A rebuilt source can carry a library whose code is Debian's (BlueZ's `libbluetooth3`: the edition's two patches touch only `plugins/policy.c` and `profiles/audio/a2dp.c`). Publishing it for amd64 only makes the regenerated pins block Debian's i386 build of the name, and an installed i386 copy then splits from amd64. Measure on today's testing with i386 enabled whether Steam's installer, Wine32 and Lutris pull it (`apt-get -s install ... | grep '^Inst NAME'`), check that nothing of the edition depends on it, and either leave the library and its `-dev`, `-dbgsym` and `-lc-hr` to Debian (the stage taken in part, named) or build its i386 twin.

### Measured on the rehearsed plan, not assumed
- The rehearsal kept back `libgtk-3-0t64`, `libgtk-3-bin` and `gir1.2-gtk-3.0`: the base's Steam set holds `libgtk-3-0t64:i386` at the published version, and the round's GTK 3 had no i386 build. The twin is built from the round's `.dsc` in an i386 image with the amd64 build's `DEB_BUILD_OPTIONS`, `DEB_BUILD_PROFILES` and `SOURCE_DATE_EPOCH` read from its buildinfo, and with the edition's tree as a build source when its buildinfo shows edition packages installed. A plain `i386/debian` image has no `dpkg-dev`: install `dpkg-dev build-essential fakeroot` first.
- **Resuming a twin build after its in-build gate failed:** `dpkg-buildpackage -nc` on the same tree stops at once with `already marked; use a fresh staging tree, never project MR again`: the first run's staging trees were already projected, and debhelper's logs skip reinstalling them. Remove every `debian/<package>` from `dh_listpackages -a`, `debian/.debhelper`, `debian/install`, `debian/tmp`, `debian/*.debhelper.log`, `debian/*.substvars`, `debian/files` and `.sparky-lc`, keep the compiled objects, then resume.
- **The in-build link gate of a twin needs its own inputs:** `check-link needs --archive-config / --scratch` means `SPARKY_LC_ARCHIVE_CONFIG` and `SPARKY_LC_SCRATCH` were not given; the gate also needs `bubblewrap` and the three unconfined security options the recipes' own gates use. When its archive update then fails with `SSL connection failed: ... certificate verify failed` for every https source while the build's own apt works, the gate's sandboxed apt does not see the CA file the HTTPS-only helper named; copying `/run/host-ca.crt` to `/etc/ssl/certs/ca-certificates.crt` (as the KWin container script does) was not enough on the plain i386 image (row 1001, not solved there: the twin's compiled tree was kept for the next try).
- **A late acceptance that retires the round's own successor:** when a stage accepted during the preparation carries a newer generation of a package the preparation built itself (hardware 0.1.50 over 0.1.49), take it, move the retired build out of the lane's stage, and regenerate the pins again: a new name it brings (here `sparky-pjeoffice`) changes the policy file, so `sparky-stereo-apt` needs one more successor before anything is published. Rehearse the plan also from the bench machines' state (the early set installed and held, holds released), where the retired version must go to the new one.
- **A small link gate on a few late packages:** give it the published edition's packages as siblings beside the round's pool, not the pool alone. The reused round views name an older edition tree, so without them a dependency the edition publishes (Kirigami 6.32 +stereo3d2) reads as `not selected for install` and the gate stops on the rig, not on the package.
- An index-only candidate tree is enough for apt's simulation, but `check-installable.py` reads the tree's own `sparky-stereo-apt` at its index path for the pins: give the tree a `pool` link to the published pool and a link for each pool file at its `Filename`.

### Metas regenerated even when their lists did not change
- **Symptom:** `sparky-os/lists` has no commit since the last round, yet the regenerated metas differ: the integrations meta gains `Depends: sparky-stereo-vibe`, an optional task gains `Recommends: ollama`, the creator task loses `Recommends: sparky-stereo-obs`.
- **Cause:** the generator writes only names the archive resolves; a pack whose package first reaches the pool now resolves, and a plugin that left the last round's cohort after its metas were made never reached the archive.
- **Fix:** regenerate the metas over the round's catalogue every round, compare each relation with the published control, and explain each change: a gained relation is what every image newly installs (say it), a lost one is measured (here a Recommends of a name no archive ever offered: nothing a machine could install is lost).

### Small traps
- `scoped-inventory.py` imports its sibling modules: run it without `python3 -I`, from the build clone.
- A stage whose subfolders each keep a `SHA256SUMS` of their `.deb` files only fails `metadata.py` with `not bound by stage SHA256SUMS` for the descriptor and receipts, although they agree with one another and with the build record: report it as a gap of the stage, not of the source closure.
- `translations-parity.py` on the pool: compare every failing row with the same check on the published package (`--pool PUBLISHED --only NAMES`); a taken package fails the round only where it lacks what the published one had.

## Preparing the official part's inputs (queue row 1001, round r1129a, 29 November 2026)
The round's folder (`round-next/rNNNNa`) can be prepared in a lane's own folder and copied by the main session: every path in it names the folder's future place, and every check below runs with the folder mounted at that place.

### The cohort folder holds whole source closures
- **Symptom:** a pool made for the link gate and the installability check (the `.deb` files and each `.dsc`) passes every preparation check, but Part 1 would stop at its `.dsc` check (`source file not linked: X.dsc names X.orig.tar.xz`) and the supply chain would find no `.buildinfo` or build record.
- **Cause:** `official-part1.sh` takes its stage folders from the directory names in `cohort.list` and links, from each (and its `source/`, `sources/`, `../source`, `../src`), every `*.dsc *.tar.* *.orig* *.diff.*` at depth 1; `round-supply-chain.sh` walks the same folders for `.buildinfo` and `*.sparky-build.json`. A source package is the `.dsc` and every file its `Checksums-Sha256` lists (dsc(5)).
- **Fix:** one folder made by reading, holding for each source the `.deb` files taken, the `.dsc` and every file it names, its `.changes`, `.buildinfo` and build record (`SOURCE_VERSION_*`, as `closure.py` matches them). Check each copied file against the sum its `.dsc`, `.changes` or `.buildinfo` carries; the `.changes` and the record are named by none of them, so their sum comes from the stage's `SHA256SUMS`, which a stage with one subfolder per source keeps at its root as `SUBFOLDER/FILE`. Then run `closure.py` over the finished folder and read each failure beside the same source's result in its stage: the same failure, or a binary left out by decision (named), and nothing else. r1129a: 515 pool files became 830 (2.6 GB of closures added).
- `cohort.list`: the `.deb` files, absolute paths. `cohort.sha256`: `SHA256  /absolute/path` lines, so `cd $C && sha256sum -c cohort.sha256` works from any `C`.
- **Trap:** row 9's subfolders (sparky-stereo-gtk, the Kubabbar-Glass looks) keep a `SHA256SUMS` naming only their two `.deb` files; their `.changes` and records have no sum anywhere. Copy them with their bytes compared, name them, and let `closure.py` bind them to the `.deb` files, `.dsc` and `.buildinfo` they name.
- **Trap:** `C` is not only the cohort folder: Part 1 also runs `$C/round-worktree.sh` and `$C/pre-round-checks.sh`. Leave `C` at `round-next` and put the round's pair there, keeping the previous round's pair under its round name.

### The two archive views, made by the toolkit
- The command is the toolkit's own `lean.archive.Archive(config, scratch, arch, min_free_gib, root_min_free_gib)`: a signed apt update into a scratch context. The view is that context's `metadata.json` and the `state/lists` files it names, copied. `check-link` reloads a view (`frozen_view`) and authenticates it again: load both with `--network none` before handing them over. The keyring paths a view records are the ones the official run reads, so build it with the round folder mounted at its round-next path.
- **Candidate Debian:** the snapshot.debian.org capture whose `dists/testing/InRelease` has the SHA-256 of the signed index the round was qualified on. List the month's captures (`/archive/debian/?year=Y&month=M`) and hash each capture's InRelease; the capture time is minutes after the signed `Date`. Snapshot sources keep `check_valid_until: false` (apt.conf(5), Check-Valid-Until).
- **Predecessor:** the last capture at or before the predecessor's publication instant. For archives snapshot does not keep (deb-multimedia, SparkyLinux), use the signed indexes the predecessor's own gate retained under its `archive-evidence/amd64`, bound by that folder's `SHA256SUMS`: put them in place of the live ones in the view's `metadata.json`, and check every signed `Date` against the instant.
- `previous-archive-policy.json`: the gate reads `publication` and `candidate_frozen` only; `dated_sources` is the record. Point its files at copies inside the round folder, so the record outlives the predecessor's work folders.
- **Trap:** the edition source of both views is the live tree (the predecessor's). r1127a's and r1128a's views named r1123a's tree, which was removed the day after, so those views can no longer be rebuilt or loaded.

### A dry gate that reaches the predecessor
- `check-link` pairs a package with its predecessor only through `--previous-siblings-file`; publish-tree gives it every package of the previous edition's amd64 and all indexes. With an empty list every package prints `predecessor view=none`, which proves only that the views load. Give the published edition's packages, pick a small ELF package with a published predecessor, and read `predecessor view=` and each `predecessor archive` line.
- Run the copied lines of Part 1 itself (from the cohort sums check to the diversion pre-check) in a container on scratch, with the round folder at its path and no network: the cohort sums, the SRC forest over the live pool (its name-clash check), the `.dsc` check and the diversion pre-check, in minutes.

### Twins, other architectures and room, counted before the round
- For each `Multi-Arch: same` amd64 library in the cohort, look for a package of the same name in the published tree's `binary-i386` index: a twin must come with it, or the second pass (`official-part1-add.sh`). For each source, look in `binary-arm64` for an older build that would stay behind (r1129a: krdc, whose arm64 build was in the stage and taken).
- Room on the publish folder's disk, added up and said: the BASE copy (the live tree's size; it must be on W's disk, because Part 1 hard-links DEST's pool from it), the cohort's new files (publish-tree copies them into DEST), Part 1's own room check (`MIN_FREE_G`, its measured default) and the link gate's scratch. A shortfall is cleared or moved to another solid-state disk with room; the round sets no floor of its own.

## Lessons from the preparation after r1204b (queue row 1120, 7 December 2026)

### A package that pins another's exact version, found before anything is installed
- **Symptom:** a staged library successor installs on its own lane's rig, but on the first real machine apt removes the edition's top meta and its hardware meta (`Remv sparky-stereo`, `Remv sparky-stereo-hardware-support`) to take it.
- **Cause:** the published AAC codec plugin `Depends: libspa-0.2-bluetooth (= 1.6.12-1)` (Debian's PipeWire, the build it was made on); the round's PipeWire successor (`1.6.12-1+stereo3d2+lc1`) replaces that library, and the hardware meta Depends on the codec. Only a codec built against the successor (`1.6.12-1+stereo3d2+aac2+lc1`) keeps both.
- **Fix:** take the codec's successor with the library, in the same round, and prove the pair before the pool is frozen with the build repository's `repo/check-exact-pins.py`, the published indexes first and the pool's flat index last as `--edition` layers, live Debian testing as `--debian testing=`, and deb-multimedia and SparkyLinux as `--also NAME=PACKAGES` (each takes a name, not a bare path). Make the red control too: the same pool without the codec's records must FAIL on that one pin.
- **How found:** row 1116, on the bench machine's real upgrade. Measured here on the round's pool: 1725 exact pins, 0 fail with the codec successor; 1 fail without it (`pipewire-bluez5-codec-aac 1.6.12-1+aac2+lc1 (amd64) Depends libspa-0.2-bluetooth (= 1.6.12-1); the edition has libspa-0.2-bluetooth 1.6.12-1+stereo3d2+lc1`), in under a second.

### A native source that compiles is rebuilt by its own route
- **Symptom:** building a native edition package with a compiled core (the hotspot, Zig) through the script route stops at `rebuild-script-source.py`: `This is not a standalone script/data source`; before that, its recipe stops at `zig: command not found` and `sparky-stereo-problems (its library in /usr/lib/x86_64-linux-gnu/sparky-stereo-problems) is needed to build`.
- **Cause:** `rebuild-script-source.py` gives receipts to script and data sources only ("Native compiled packages use their original source build instead of this adapter"); the recipe's `.dsc` carries a `debian/rules` whose `binary` target runs the recipe's `build.sh` again.
- **Fix:** a builder with the recipe's build dependencies (here the published `cgm-zig`, `libsystemd-dev` and the round's `sparky-stereo-problems`), then: run `build.sh` once for the `.dsc`; extract it beside links to the build tree's `repo/` and `lean/` (its `build.sh` reaches `../../repo` and puts `../..` on `PYTHONPATH`) in a writable folder; `dpkg-buildpackage -b -us -uc` there for the genuine `.buildinfo` and `.changes`; compare every payload and control member of the first build's binaries with the kept ones; `lean.release check-debs` for the record. The published predecessor's `build.log` begins with `dpkg-buildpackage: info: source package ...`: read it to see the route a source took.
- **How found:** the published 0.1.6's build log in its stage, then the adapter's docstring.

### The rehearsal base without a second copy on the root disk
- **Symptom:** the base of a published system with both developer tasks and the i386 set grows its container to 4 GB and more on `/` (Docker's root) with 9 GB free; the base script then runs `docker commit`.
- **Cause:** `docker commit` writes the container's whole layer (about 6.5 GB for that base) as a new image layer before the container is removed: a second copy on the same disk.
- **Fix:** one long-lived container (`docker run -d ... sleep infinity`) driven step by step with `docker exec`: the base install, the plan simulations, then the real upgrade last; apt's archives bind-mounted from another solid-state disk (`-v OTHER_DISK/LANE/aptcache:/var/cache/apt/archives`). Read `df` of `/` before a base install and before any commit.
- **How found:** `docker ps --format '{{.Size}}'` beside `df -BG /` while the base installed.

### From Debian's Multi-Arch: same package to ours, on a machine with both architectures (row 1119)
- **Symptom:** the real upgrade stops in dpkg after apt unpacked the i386 instance of our successor: `dpkg: error processing archive .../pipewire_1.6.12-1+stereo3d2+lc1_amd64.deb (--unpack): trying to overwrite shared '/usr/lib/systemd/user/pipewire.service', which is different from other instances of package pipewire:amd64`; apt exits 100 and leaves dozens of packages unpacked. The plan was clean (96 Inst, 0 Remv), every installability check passed (the twin check installs fresh, not upgrades), and our two architectures ship that file byte for byte the same.
- **Cause:** the edition's dpkg compares a shared file only when the package set is getting in sync (`pkgset_getting_in_sync()`: the other instance already at the new version), so the first architecture unpacked is extracted and the second is compared. With a dpkg-stereo record of the file (Debian's package was projected after its install; the record sits under one twin, `/var/lib/dpkg-stereo/records/pipewire:i386.tsv`: original, its md5, the projection), `leancode_shared_projection()` takes the Lean Code branch, and `tarobject_matches()` then asks the incoming file to have the authored original's SHA-256. Debian's package ships the authored file, so that holds for Debian to Debian; ours is an lc1 package and ships the projection (here byte for byte the projection on disk), so it never holds: the refusal comes from Debian to ours, once per machine, in either order.
- **Who meets it:** a machine with the package itself in both architectures. Steam's and Wine's i386 set brings PipeWire's i386 libraries but not `pipewire:i386` (measured: 319 i386 packages, no `pipewire:i386`); the rig needs `apt-get install pipewire:i386` to be such a machine.
- **What made it pass (measured):** the same two packages carrying the authored file (Debian's bytes), unmarked: the in-sync comparison finds the authored bytes it unpacks on disk and takes the plain path; dpkg-stereo projects the file after the install, as it does Debian's. Real upgrade on the same base: rc 0, audit empty, 0 removed. After our lc1 package is installed no record is left for the file, so a later upgrade of ours takes the plain path too (measured: no `pipewire*` record after the upgrade).
- **Fix:** a Multi-Arch: same package of ours ships a file its other architecture also ships unprojected; Lean Code projects it on the machine. Before a round, list them from the lc manifests: for each pool pair (amd64 and i386, `Multi-Arch: same`), the paths both archives ship whose manifest entry says `"status": "projected"` (the round after r1204b: pipewire's unit, `pw-jack`, `pw-v4l2`, libspa-0.2-dev's `cleanup.h`). The alternative is in dpkg itself (accept an incoming file whose bytes equal the bytes on disk in the Lean Code branch), which helps only when that dpkg is the one unpacking the package.
- **How found:** the rig's real upgrade (the plan alone cannot show a dpkg refusal), then dpkg-stereo's record of the file read before the upgrade, then `src/main/unpack.c` and `src/main/archives.c` of the published dpkg source; a lone `dpkg --unpack` after the failed run passes (dpkg-stereo's post-invoke had dropped the records), which is why finishing by hand worked on the first machine.
- **Rehearse it:** the published base with the i386 set and `pipewire:i386`, the pool as a second edition source, `apt-get -y dist-upgrade` for real, then the errors, `dpkg --audit` and the package states of both architectures.

### The fix as built: a payload preservation plan on the dh route (row 1119, continuation)
- **Recipe:** a Debian source built through `lean.debhelper` writes `debian/sparky-lean-payload-preserve.json`, `{binary package: {installed pattern: reason}}`, before `dpkg-buildpackage`; `lean.debhelper` passes each package's plan to `release.build_tree` (the same plan `build-tree --preserve-plan` takes for a vendor's files). The file is part of the +lc1 source, so the i386 build from the same .dsc keeps the same files. PipeWire 1.6.12-1+stereo3d3+lc1: `pipewire.service`, `pw-jack`, `pw-v4l2`, `spa/utils/cleanup.h` (sparky-os/packages/pipewire-stereo-61/build.sh).
- **What changes in the packages:** those files' bytes (the authored ones, Debian's), their manifest rows (`left`, `preserved as authored: REASON`), md5sums, the changelog, and the four packages' `-lc-hr` companions, which are no longer made (nothing of theirs is projected). The client skips lc1 packages, so the installed file stays authored too.
- **Trap:** before this the dh route never passed a plan, though `package.prepare` and `build-tree` had one since ORDER 354; a recipe that wrote only `--preserve-source` kept build inputs authored, never installed files.
- **Check:** the new build against the one it replaces, archive by archive (`compare-debs.py` per pair); only the files named in the plan and the records may differ.
- **The pins follow:** `make-only-ours.py` over the candidate tree drops the four companions' names (eight architecture-qualified), so the round needs a sparky-stereo-apt successor too (20261207.2 here); run it again over the final tree until it changes nothing.
- **Measured with the real packages (row 1120, 7 December 2026):** amd64 and i386 against +stereo3d2, 297 differences, none outside the four files and the records (control, md5sums, changelog, lc1 manifest) and the eight companions gone; the codec's plugin byte for byte the same. On the two-architecture rig: red on the +stereo3d2 pool (rc 100, `pipewire_..._amd64.deb (--unpack)` refused, 93 audit lines); the station's finish by hand (lone unpack, `-f install`, a second dist-upgrade: +stereo3d2 on both architectures, the unit projected, no record left); from there to +stereo3d3: 16 Inst, 0 Remv, rc 0, audit empty, the unit Debian's bytes (2936e68f...), `dpkg --verify` clean; green on a fresh machine with Debian's twin pair (the unit projected and recorded, as on the station): 96 Inst, 0 Remv, rc 0, audit empty, 0 removed, no record left.

### A rehearsal rig whose first step is the https-only setup
- **Symptom:** the base install fails at once: `FAIL no 'Inst dpkg' line ... the edition's dpkg would not be installed`, with `dpkg-stereo : Depends: python3 but it is not installable`; the update log shows `Err ... https://deb.debian.org/debian testing InRelease ... certificate verify failed`. Every later step of a chained run then runs on a broken base and its results mean nothing.
- **Cause:** the Debian image has no CA certificates; `/run/https-only-apt.sh` (mounted with the host's bundle at `/run/host-ca.crt`) writes `Acquire::https::CaInfo` and moves the sources to https. A rig started with `docker run ... sleep infinity` has neither until that script runs inside it.
- **Fix:** `rig-step.sh e0-https 'sh /run/https-only-apt.sh && apt-config dump | grep -i cainfo'` before `e-base.sh`; chain the later steps with `&&` up to the real upgrade, so a failed base stops the run.

### A wrapper script edited while a long step runs
- **Symptom:** a chained rig step or a gate rehearsal ends with `linha 8: 120/proof/rig}/e: Arquivo ou diretório inexistente` or `encontrado EOF inesperado enquanto procurava por` (bash's "unexpected EOF"), the step's exit file is missing, the chain stops, and a stopped container is left behind.
- **Cause:** bash reads a script as it runs it; editing the file (here to let it run a second rig or gate beside the first) changes the bytes under the running copy, which then reads the rest of the new file from the old offset.
- **Fix:** never edit a script a running step uses; copy it to a new name for the second instance (`cp run-link-rehearsal.sh run-link-rehearsal.frozen.sh`) and start that. Where it happened: the step's own log decides (it ended with its PASS lines), the container is removed by hand with its ID recorded first.

### Docker's root shared with other lanes
- **Symptom:** `/` falls from 14 GB to under 3 GB in a quarter of an hour while two of the lane's containers grow by about 5 GB; then rises again by 10 GB without the lane doing anything.
- **Cause:** every lane's containers write to the same Docker root on `/` (here another lane's source build, 4.5 GB), and other jobs free and take room there.
- **Fix:** a watch that pauses the lane's own rigs (`docker pause`, never another lane's container) under a floor and says so; builds whose containers come and go run while the rigs are paused; `docker ps --size` names who holds the room.

### The gate rehearsal through snapshot's truncated downloads
- **Symptom:** `lc1: release blocked: https://snapshot.debian.org/archive/debian/.../plasma-theme-oxygen_6.7.4-1%2bb1_amd64.deb: corrupt download, signed size or SHA-256 differs` (and the same for libwrap0 and qml-module-org-kde-kirigami2 the same evening); the gate then prints nothing more and sits at 0 % processor with its workers alive; inputs it had not reached stay ungated.
- **Cause:** snapshot.debian.org ends some downloads early under load; the gate checks every download against the frozen signed entry and refuses the short one, which blocks the whole release by design.
- **Fix:** fetch the same file again (snapshot with `curl --retry`, else `https://deb.debian.org/debian/POOL_PATH` while live equals the snapshot), check size and SHA-256 against the view's own `Packages` entry, place it read-only at `SCRATCH/gate/sha256/SHA256.deb`, stop the idle gate and start it again on the inputs that did not pass. **Which passed:** `lean/release.py` prints an input's `predecessor view=` line when that input's result arrives, in plan order, and raises its error right after that line; so every named input passed except the one named just before a `release blocked` line (the input that met the truncated download, or the refusal). Counting every named input as passed overstated this lane's first run by one: sparky-stereo-look was the input blocked by libwrap0. The lane's `scripts/gate-loop.sh` does this in a loop and ends on any other block. Remove the stopped gate's worker roots afterwards (`SCRATCH/gate/link-amd64-*`, `SCRATCH/gate/dated-predecessor/link-amd64-*`): a meta's universe is 3 to 4 GB each and none is reused (26 GB had piled up here).
- **A start timeout under load is measured again, alone:** `release blocked: kde-spectacle_...: link check failed: /usr/bin/spectacle: 1 new timeout (the previous build resolved them)` came with three gates on one SATA disk at 51 to 59 % I/O wait, workers in uninterruptible disk wait: the loader trace (`LD_TRACE_LOADED_OBJECTS`, `LD_BIND_NOW`) passed its 20 s and 120 s limits. Alone on the disk the same input passed. Never report such a timeout as the package's before that rerun; never run gates side by side on a disk that is already the station's bottleneck (`vmstat`'s `wa` column).
- **Pace:** the metas are the slow inputs: each unpacks its whole dependency universe; split them over two gates with their own scratch, the second seeded with a copy of the first's `sha256` cache, only where the disk is not the bottleneck: on this evening's station three gates side by side were slower than one (3 metas in 34 minutes).

### A load proof for a package that names a plugin package
For a package that depends on another for a plugin (sparky-stereo-audio 0.3.2 on `libspa-0.2-modules-extra` for PipeWire's SOFA plugin), load the package's own graph with a real daemon of the round on the upgraded rig: `python3` imports its graph builder from the installed folder and writes the client configuration, `pipewire` runs as the server, `timeout 8 pipewire -c CONFIG` as the client. Green: the client runs until the timeout (exit 124) with an empty log; red with the plugin's file moved aside: `can't load plugin type 'sofa'` and exit 254. Then the package's own message choice for each case and the message's line in the ten language files.

### The official link list without a dry publish-tree
`publish-tree.sh` writes `link-debs.txt` from its selection: every package of the native architecture or `all` that is not already in the destination, without `-dbgsym` and `-lc-hr` companions; `link-siblings.txt` is every selected package of those architectures (newest per package and architecture, the published ones included), and `link-previous.txt` every package of the destination's `binary-amd64` and `binary-all` indexes. A preparation can compute the three lists from the published indexes and the pool's index with the same rules and give them to `lean.release check-link` with the round's link arguments (the last two, `--archive-evidence PATH`, replaced by the rehearsal's own). Round r1207a: 165 inputs, 1169 siblings, 1131 predecessors.

### The candidate view's Debian capture
- snapshot.debian.org answers `dists/testing/InRelease` with a redirect to `/file/HASH/InRelease`: fetch with `curl -L`, or the hash compared is the redirect page's. Compare it with the live InRelease the installability report read (its `state/lists` copy): today's 14:30 capture equals the index signed at 14:10:09 UTC.
- The view maker's `Archive(..., root_min_free_gib=10)` refuses on a root disk under 10 GiB free (`lean.package.NoSpace: /: insufficient space`); the house floor is 1 GB, so pass the floor the house sets.

### Metas regenerated around a hold, while the gate reads the first ones
A package held late (a sentence missing in eight languages, found by `translations-parity.py` on the pool, new against the published tree) changes the metas: the generator names only what the archive offers, so the creator task's `Recommends` on it goes. Regenerate the metas into a new folder (the gate running on the first metas froze their files; removing them would stop it with `supplied input changed`), then rerun the gate on the regenerated metas only and name that second scope in the hand-back. The regeneration's own scratch must be empty first (`dpkg-source: error: unpack target exists: /scratch/source`).

### Relations Debian's testing took away
A regenerated meta can lose a `Recommends` although no list changed: the generator writes only names the archive resolves, and Debian testing had dropped `dosbox-x` and `nextpnr` (both in unstable at 2026.12.01+dfsg-1 and 0.11.1+dfsg-5). Measure each lost relation with `api.ftp-master.debian.org/madison?package=NAME&text=on`: a name gone from testing cannot be installed fresh with the old meta either, and a `Recommends` that leaves removes nothing installed. Whether the edition builds it until Debian's testing has it again is the coordinator's ruling.

### Small traps of this round
- **A truncated snapshot download again:** the rehearsal's gate printed `release blocked: https://snapshot.debian.org/archive/debian/.../libwrap0_7.6.q-37_amd64.deb: corrupt download, signed size or SHA-256 differs` about an hour in, and its workers went on with the other inputs; the verdict is blocked all the same. The fix is the one under "A signed download ends early" above: the exact bytes from Debian's mirror, checked against the frozen signed Packages entry, placed at their SHA-256 name in the gate's cache, and the gate resumed at that input.
- **The twin check is a fresh install:** `check-installable.py`'s Multi-Arch pairs (0 of 38 failing here) prove that both architectures install together on an empty system; an upgrade from another archive's pair (row 1119 above) needs the real upgrade on the rig.
- **The builder of the installability report needs `gpgv`:** a signed tree stops at `FileNotFoundError: ... 'gpgv'` in a builder made from today's testing (apt no longer pulls it); install `gpgv` (and `sqv`) in the builder, and give the report the engines the official summary used (`--engines apt,static`) so the two summaries compare line by line.
- **The focused candidate report cannot see Debian's moves under the rest of the tree:** `check-installable.py --only POOL_NAMES` on the candidate said 0 failing, while the whole published tree's report of the same afternoon found 22 more packages failing than r1204b's summary: Debian testing had moved poppler (`libpoppler162` gone, `libpoppler166 26.11.0-3`: Calligra and Karbon) and sox-ng (`libsox-ng3` gone, `libsox-ng5 14.9.0.1+ds1-1`: our MLT, and through `libmlt7` Kdenlive and Krita), all outside the pool. Run the whole published report first (two hours on a loaded station) and read every new `library transition` line beside the last round's summary before freezing; Debian's own fix tells the route: a binNMU (`calligra 1:26.08.0+dfsg-1+b2`) asks for our rebuild of the same source, a new upstream in testing (`mlt 7.42.0-1+b1` against our 7.40.0) for a rebase.

### Debian publishes during the preparation: the report again on the new index
- **When:** Debian testing published at 20:22:33 UTC, after the 14:10:09 index the first reports, the view and the plan used, and before the round was frozen.
- **Order:** read the live InRelease (its `Date`, its SHA-256, the signature with `gpgv --keyring debian-archive-keyring.pgp`) and find the snapshot that equals it (`https://snapshot.debian.org/archive/debian/?year=Y&month=M` lists the day's captures; `cmp` the snapshot's InRelease with live); compare the two indexes' main `Sources` for the edition's source names (every `Source` of the published tree's indexes and of the pool) and name every package of ours that relates to a binary that moved or left; run the candidate's focused report again on the live index; checkpoint each result as it comes.
- **Fetching the lists:** snapshot.debian.org can be very slow at night (one 11 MB `Sources.xz` in 20 minutes); deb.debian.org keeps recent indexes under `dists/testing/main/source/by-hash/SHA256/HASH`, checked against the InRelease entry like any copy; an installability report's own scratch already holds the live `Packages` lists apt fetched and verified.
- **Measured (2026-12-07):** 11 Debian sources moved between the two indexes (mapnik 4.4.0 beside 4.3.2, musescore3, plee-the-bear, pysyncobj; seven sources removed: four Go libraries, netkit-telnet-ssl, osmid, zotero-pdfjs-data), none of the edition's 297 source names, and no package of ours names any of their binaries; the frozen candidate on the new index: 0 failing, 0 of 34 twin pairs. The whole published tree's report was not needed again: a source-level difference that touches nothing of ours settles it, and the main session runs the whole-tree report on the signed tree after the first part.

### Testing's dpkg above the edition's
- **What to read:** whether any package of live testing that the edition installs pre-depends on or depends on `dpkg`, `dpkg-dev` or `libdpkg-perl` above the edition's version (`dpkg --compare-versions` over every relation of the main amd64 and i386 lists).
- **Here:** testing's 1.23.12 was already in the 14:10 index; the only relation above 1.23.11+stereo3d3+lc1 is Debian's own `dpkg-dev 1.23.12 Depends libdpkg-perl (= 1.23.12)`, inside the trio the edition replaces whole; the pins keep the edition's trio on an edition machine. A builder image made from today's `debian:testing` starts with 1.23.12, so installing the edition's dpkg there is a downgrade that `apt-get -y` refuses without `--allow-downgrades` (row 1121 met it): an older image digest, or the edition's dpkg installed with that option said, is the builder's choice, never a silent one.

### A late closure joining a frozen cohort
- **Order:** the accepting message first (never the stage before it); the stage's `SHA256SUMS` and each folder's closure; its entries in the decision table and the stage list; inventory, generations, decisions (no other generation of either source left anywhere), the pool, `metadata.py`, `closure.py`; the pins regenerated until nothing changes (a sparky-stereo-apt successor only if the names change); the metas generated into a check folder and their relation fields compared with the ones taken (a new meta version only if they differ); a new official folder made from the old one (round name in every path, the snapshot equal to live), the view remade, the cohort pair, exact pins, the candidate's installability, the gate on the changed inputs; `SHA256SUMS` sealed last.
- **Who else is gated:** the published packages of other sources that depend on the new closures' binaries are found by scanning the published indexes' Pre-Depends, Depends and Recommends for those names (here Kdenlive and Krita for MLT, nothing outside Calligra for Calligra; two metas, which stay with the official part); they are added to the installability check's names; in the gate they stay siblings. Added as inputs beside the closures' own packages, their own link checks run, but every predecessor of the closures then stops at the end: `release blocked: 21 uncovered predecessor eligibility stops ... previous edition dependency qualification failed ... candidate packages in previous edition snapshot: [kdenlive, krita]` (a published package among the candidates overlaps the previous edition snapshot). Gate the closures' inputs alone, as the official list has them; read the dependents' link checks from a separate run if one is wanted.
- **A library another archive offers newer:** deb-multimedia's FFmpeg 10:9.1-dmo2 sorts above the edition's 10:9.1-dmo1+stereo3d18+lc1; the proof that the pins keep it out is read from the installability check's own apt state: `APT_CONFIG=SCRATCH/state-base/apt.conf apt-cache policy libavcodec63` (the edition's at 1001, dmo2 at -1) and `apt-get -s install` of the library's users (Inst lines from Sparky Stereo OS).
- **Measured (2026-12-08):** Calligra 1:26.08.0+dfsg-1+stereo3d2+lc1 and MLT 7.42.0-1+stereo3d2+lc1 joined: 36 sources, 337 packages; pins and metas unchanged; 0 failing of 339 on the live index; exact pins 0 fail; the gate on their 21 inputs passed (after the predecessor fix below).

### A predecessor qualified in the dated view, and deb-multimedia's missing files
- **Symptom:** the late closures' own link checks pass, then `release blocked: 10 uncovered predecessor eligibility stops after 21 inputs`, each `previous edition dependency qualification failed; provide the matching previous sibling snapshot: HTTP Error 404: Not Found`.
- **Cause:** the published predecessors (Calligra +stereo3d1, MLT +stereo3d13) no longer install in the candidate view (Debian removed the libraries they were built on), so the gate qualifies them in the previous round's dated view; that view names deb-multimedia's index of its day, and deb-multimedia keeps no snapshots: three files of that index had left its pool (libbluray4 2:1.5.1-dmo1, libixml22 and libupnp22 2:22.2.4-dmo1).
- **How found:** the apt `--print-uris` lines of the dated attempts in `SCRATCH/dated-predecessor/link-amd64-*/case-*-policy-0-solve.log` (558 URLs), each probed with `curl -I`: 3 answered 404, all on www.deb-multimedia.org.
- **Fix:** the exact bytes from another gate's cache (a file named by its SHA-256) or a deb-multimedia mirror that has not yet synced the deletion (mirror.csclub.uwaterloo.ca, mirrors.ustc.edu.cn, mirrors.tuna.tsinghua.edu.cn and mirror.yandex.ru had them; fau, rwth-aachen, gwdg and init7 did not), each checked against the dated view's signed `Packages` entry, placed read-only at their SHA-256 names in **both** caches: `SCRATCH/sha256` and `SCRATCH/dated-predecessor/sha256` (the dated view is its own archive with its own cache: in the candidate's alone the stops stayed). Then the 21 passed, 10 on a dated baseline. The official folder carries the files and its start script places them before Part 1's gate (round r1208a's `predecessor-cache/`).
- **Not a waiver:** a download failure never authorizes the publication-time absence exception (lean/archive.md); the bytes have to be the signed ones.

### The view remade to equal live
- **Recipe:** read live's InRelease at the minute the folder is sealed; if it equals a snapshot capture, set the view's `TS` to that capture and run make-view.py (with the folder mounted at its round-next path) again; say in the folder which index live was and when it was read, and when Debian's next index is due (about every six hours: 02:20, 08:20, 14:20, 20:20 UTC). Made here in five seconds on snapshot 20261207T205058Z (the 20:22:33 index, read at 2026-12-08 00:08:32 UTC).

## Two Debian testing transitions found by the live report (queue row 1121, 7 December 2026)

The round's live-Debian report on the published tree said, for two sources of ours, "library transition: gone from every archive": `libpoppler162` (calligra, karbon) and `libsox-ng3` (MLT's eight packages and `libmlt7`, and through `libmlt7` Kdenlive and Krita).
Nothing of ours changed: Debian testing moved poppler to 26.11 (`libpoppler166`) and sox-ng to 14.9 (`libsox-ng5`), and rebuilt its own calligra and mlt.
The deb-multimedia form of the same case is [a library transition in deb-multimedia](a-library-transition-in-deb-multimedia.md); this is the Debian form, with two different successors.

### Read what Debian moved, from its signed Sources, before choosing the successor
- `apt-cache showsrc NAME` and `apt-cache policy` in a container on the live testing index (record its `InRelease` SHA-256 and `Date`).
- **The source did not move (calligra):** testing's source is still `1:26.08.0+dfsg-1`; the new binary `1:26.08.0+dfsg-1+b2` is a binNMU, a rebuild with no source change. The successor is the published `+lc1` source with one changelog entry, made by `repo/lc-successor.py --in-place --next 1:26.08.0+dfsg-1+stereo3d2 --item "..."` (the recipe's `make-source-2.sh`) and built against today's library. `+stereo3d2` sorts above Debian's `+b2` (`s` after `b`) and above our `+stereo3d1`: check with `dpkg --compare-versions`. Check that Debian's `.dsc`, `debian.tar.xz` and orig still have the sums the recipe's `source.sha256` names.
- **The source moved (MLT):** testing's source was `7.42.0-1` (uploaded 3 October), while ours stayed on `7.40.0-1`. A fork follows testing's version of its source the day testing moves it, so the successor is the published series rebased onto Debian's `7.42.0-1`, restarting at `+stereo3d1` (`7.42.0-1+stereo3d1+lc1`).

### Rebase a series onto Debian's new source, each patch's fate named
1. Unpack the old orig, commit it, tag it; on an orphan branch unpack the new orig, commit it, tag it.
2. On a branch from the old tag apply the published `debian/patches/series` one patch per commit, with `patch -p1 -F0` as dpkg-source does, never `git apply`: two of MLT's patches (upstream commits carried with their own headers) were refused by `git apply` as "corrupt patch at line 204" and applied cleanly with `patch`.
3. `git rebase --onto NEW_TAG OLD_TAG BRANCH`. At a conflict, read upstream's history for that file between the two tags first (`git log OLD..NEW -- FILE` in a blobless clone of upstream): MLT's `0001` (build the avformat consumer against FFmpeg 8) conflicted because upstream's 06c4785f by Dan Dennedy ("Fix #1280 support for FFmpeg 9") made the same change at all four places in 7.42.0. Skip it (`git rebase --skip`), after checking that no later patch uses what it added (`grep` the series for its two helper functions).
4. `git range-diff OLD_TAG..OLD_BRANCH NEW_TAG..NEW_BRANCH` names every fate: `<` dropped (taken upstream), `=` unchanged, `!` changed (MLT's `0014`: only a context line, upstream's new log line beside it).
5. A clean three-way merge is not a proof that the patch still does its job where upstream reworked the code around it: list the files both upstream and the series touch (`git diff --name-only NEW_TAG NEW_BRANCH`, each against `git diff --stat OLD_TAG NEW_TAG`), read upstream's commits on them, and check that every path the patch hooks is still the one upstream calls. MLT 7.42.0 moved the transition call into a new `process_transition_pair()` and reworked how a filter-only track (`fx_cut`) filters the tracks below it; `mlt_transition_process()` is still the one place a transition's `process` is called, so `0019`'s per-eye hook there still sees every transition. The new `fx_cut` route runs the dummy track's filters, which were set up on a frame that is not a frame of two eyes, in 7.40.0 and in 7.42.0 alike: it is upstream's change, and a render of a 3D project with a filter-only track is the proof still owed.
6. Write each patch back with its own DEP-3 or `git format-patch` header (up to the `---` line, without the stale diffstat) and the new diff from `git diff --full-index C^ C`; then apply the new series with `patch -p1 -F0` to a fresh copy of the new orig and compare the tree with the rebased branch (`diff -r`): equal but for a `.git` file the upstream tarball carries in a vendored submodule.

### Carry the packaging changes, not a copy of the old debian/
- Take Debian's old source (`7.40.0-1`) from snapshot.debian.org through apt: a `deb-src` line on `https://snapshot.debian.org/archive/debian/TIMESTAMP` with `Check-Valid-Until: no` (apt.conf(5): the option "should be preferred to disable the check selectively"), so the files are checked against a signed index. A timestamp after the source left the index finds nothing ("Can not find version"): go back to before the newer upload.
- Diff the old Debian `debian/control` and `debian/rules` against the published ones with Lean Code's additions taken out (the six build dependencies, the rules block after "Distribution-only processing", which `lean.debian_prepare` writes again), add the edition's new files (`libmlt-perl.install`, `libmlt-ruby.install`), and keep that as one reviewable patch (`edition-debian.patch`); it applies to Debian's new `debian/` with offsets only.
- The changelog: the new entry, Debian's new top entry, then the published source's edition entries (they sort between the old and the new Debian version), then the history both share; the recipe's `changelog.py` checks that the shared part is identical.
- Then `lean.debian_prepare` and `reproducible.pack`, as every lc1 source.

### Prove that the programs which only depend on the library install again, without a rebuild
- Their `Depends` on the library is met by the successor (Kdenlive `libmlt7 (>= 7.40.0-1+stereo3d13+lc1)`, Krita `libmlt7 (>= 7.40.0)`).
- The SONAMEs are unchanged (`libmlt-7.so.7`, `libmlt++-7.so.7`), and every symbol their ELF files import that the published library exported is exported by the successor (`nm -D --undefined-only` of the files that name the library in `NEEDED`, intersected with the published library's `nm -D --defined-only`, then compared with the successor's).
- Red and green on live Debian with the published edition: `apt-get -s install` names the gone library on the published set; with the stage as a flat index whose `Release` says `Origin: Sparky Stereo OS` the set installs with nothing removed, `dpkg --audit` is empty, `ldd` of every ELF file finds every library, and each program starts and opens its window in Xvfb as a user.
- The stereo behaviour is the published one: one frame of a 3D project rendered by `melt` with the published MLT (installed with the old library from the snapshot, for this comparison only) and with the successor, compared as raw RGB.

### Measured for row 1121 (7 December 2026)
- **Red, 21:39 UTC** (Debian testing's index of 20:22 UTC, deb-multimedia 08:33, SparkyLinux, the published tree r1204b with its pins): `apt-get -s install` of MLT's nine packages, of Kdenlive and Krita, and of calligra and karbon each exit 100, naming `libsox-ng3 (>= 14.7.0.3)` and `libpoppler162 (>= 26.07.0)`.
- **Green, MLT, 21:43 to 21:48 UTC:** the stage's nine MLT packages with the published Kdenlive `26.08.1-1+stereo3d16+lc1` and Krita `1:6.0.4.1+dfsg-1+stereo3d2+lc1` install (1017 packages set up, nothing removed, `dpkg --audit` empty, `libsox-ng5` in, `libsox-ng3` absent); `ldd` finds every library of every ELF file of the eleven packages; Kdenlive and Krita each run 40 s in Xvfb as a user with their main window mapped and no loader error.
- **No rebuild of the dependents:** both SONAMEs unchanged; the successor exports 1380 symbols, every one of the published 1367 among them; Kdenlive imports 277 of them, Krita 62, none missing.
- **Behaviour:** `sparky-stereo-apt`'s own 3D test (`tests/shadowed/inside.sh`: a side by side picture through `stereo3d_unpack`, left, right and both views) and the same with Crop on each eye give the same pictures with the published MLT and the successor (the view's bytes for left and right; all bytes for both views and for Crop).
- **File lists:** nothing left any package but the library files' own names (`libmlt-7.so.7.40.0` to `.7.42.0`, the same for `libmlt++`), content-addressed HR and debug-symbol names; `libmlt-data` gains `jackrack/filter_lv2.yml`, `producer_lv2.yml` and `lv2blacklist.txt` (Debian's 7.42.0-1 builds MLT's LV2 support with lilv).
- **Calligra, the binNMU successor (continuation, 22:42 to 23:58 UTC):** `1:26.08.0+dfsg-1+stereo3d2+lc1` from `make-source-2.sh` (only the changelog changes) built in 1 h 16 min at 4 threads beside MLT: compilation to 23:42, the 22 packages at 23:47, the link gate 12 minutes ("archive-qualified link check passed for 12 packages", with the notes that `calligra_filter_pdf2odg.so` and `calligra_filter_pdf2svg.so` no longer need `libpoppler.so.162`). Debian's rules build no tests (`-DBUILD_TESTING=OFF`, an empty `override_dh_auto_test`), as for the published build.
  - **What a binNMU rebuild changes besides the moved library:** no path left any of the 12 binary packages (only `.build-id` names in the debug packages), and of the relation fields Karbon's `libpoppler162 (>= 26.07.0)` became `libpoppler166 (>= 26.11.0)` and calligrastage's `libetonyek-0.1-1 (>= 0.1.13)` became `(>= 0.1.15)`: today's shlibs of every other library come in too, so read every relation, not only the one the transition names.
  - **Proof:** red at 23:47 (Karbon Depends `libpoppler162`, not installable); green 23:47 to 23:52 (all 12 packages, 502 set up, nothing removed, `dpkg --audit` empty, `libpoppler166` in), and Karbon, Calligra Words, Sheets and Stage each running 40 s in Xvfb as a user with a 1280x720 window of its own class (`xwininfo -root -tree`, the line with `("calligrawords" "calligrawords")`). A rig that greps `readelf` output needs `binutils` installed, or it prints nothing and looks like a pass.

### Traps
- **Symptom:** `release/build-from-lc-dsc.sh` stops eight seconds in with `E: Packages were downgraded and -y was used without --allow-downgrades.`
  **Cause:** the build image had `dpkg-dev` installed from Debian testing, which by then had dpkg 1.23.12; the edition's pin (1001) prefers the edition's dpkg 1.23.11+stereo3d3, so installing the build tools meant a downgrade.
  **Fix:** give `build-from-lc-dsc.sh` a plain Debian testing base image (it installs its own tools from the edition's repository); keep a fuller image only for the source steps, which run with `--network none`.
  **Found by:** `apt-get -s install build-essential debhelper devscripts dpkg-dev` in the same image with the edition source and pin: `Inst dpkg [1.23.12] (1.23.11+stereo3d3+lc1 ...)`. Debian testing's dpkg moving past the edition's dpkg is itself a move to follow.
- **Symptom:** MLT's build compiles and packages everything, then its link gate stops 25 minutes in: `libmlt++-dev_7.40.0-1+stereo3d13+lc1_amd64.deb: previous edition dependency qualification failed; provide the matching previous sibling snapshot`, the solve log ending `libmlt7:amd64=7.40.0-1+stereo3d13+lc1 Depends libsox-ng3 (>= 14.7.0.3) but none of the choices are installable: [no choices]`.
  **Cause:** the gate compares each rebuilt package with its published predecessor and first solves the predecessor in today's archive (`compare()` in `lean/linkcheck.py`); a library transition took the old library out of every archive. With `release/build-from-lc-dsc.sh`, `SPARKY_LC_SIBLINGS_DIR` feeds only the new side; the predecessor's universe is `SPARKY_LC_PREVIOUS_DIR`, so the old library given as a sibling alone does not reach it.
  **Fix:** before the build, take the old library from snapshot.debian.org through apt (a `deb` line on the last snapshot that still has it, `Check-Valid-Until: no`; `apt-get download`), record its SHA-256, and copy it into the predecessor folder (`SPARKY_LC_PREVIOUS_DIR`) beside the published packages; the published `sparky-stereo-apt` goes into `SPARKY_LC_SIBLINGS_DIR` so the gate applies the edition's pins. The deb-multimedia page's trap says the same for `--previous-siblings-file`.
  **Found by:** the build log and the case's solve log under the gate's scratch (`link-amd64-*/case-*-solve.log`).
- **Symptom:** the station's root disk fell from 13 GB to 3 GB free within minutes while two builds installed their build dependencies.
  **Cause:** each `build-from-lc-dsc.sh` container installs its build dependencies into its own layer, on the disk that holds Docker, and apt kept every downloaded archive there too (MLT 4.5 GB, calligra about 3 GB at their peaks); the build trees themselves are on the bind-mounted work folder.
  **Fix:** `build-from-lc-dsc.sh` now runs `apt-get clean` after `build-dep`; on a station short of room run such builds one after the other, or `docker pause` the second while the first installs, and measure `docker ps -s` before starting another.
- **Symptom:** `apt-get -s install` of the published MLT lists dozens of its dependencies as "not going to be installed".
  **Cause:** apt's fallback output lists everything it could not keep once one dependency fails.
  **Fix:** read the line that names a version with "but none of the choices are installable: [no choices]", or simulate a program that depends on the library (`kdenlive`), whose answer names `libsox-ng3` directly.
- **Symptom:** MLT's build compiles, tests and packages every binary, then `override_dh_builddeb` stops: `/: insufficient space: 3810332672 free, 3221225472 requested, floor 1073741824`.
  **Cause:** the link gate's archive update reserves 1 GiB per configured source (`ensure_space(len(lines) << 30)` in `lean/archive.py`; three sources here) and checks that reservation against the root file system as well as its scratch ("Bind mounts and overlay roots can report different device IDs while sharing backing storage"), so a scratch on another disk does not help: the station's root disk must have the reservation plus 1 GiB free when the gate starts, beside the build container's own layer.
  **Fix:** count it before the build (layer about 3 GB for MLT after `apt-get clean`, then 3 GiB plus the 1 GiB floor for the gate) and keep other containers of the lane paused or gone until the gate has run; the failed build's tree is not resumed (dpkg-shlibdeps needs the whole build environment again), the build is started fresh.
  **Found by:** the last line of the build log, then `space()` in `lean/archive.py`.
- **Symptom:** in a rig with Debian, deb-multimedia and the edition as a `file:` source, the green install of Kdenlive stops: `sparky-stereo-hardware Depends sparky-remsu but none of the choices are installable`; with SparkyLinux's archive added, `dpkg` stops at `*** sparky-stereo-deb-multimedia.sources (Y/I/N/O/D/Z) [default=N] ?` with "end of file on standard input at conffile prompt".
  **Cause:** published Kdenlive Depends `sparky-stereo-partners`, which brings `sparky-stereo-hardware` (it needs SparkyLinux's `sparky-remsu`) and `sparky-stereo-apt`, whose conffiles sit at the paths of the rig's own source files.
  **Fix:** the rig carries every archive an installed edition has (Debian, deb-multimedia, SparkyLinux core and tiamat, the edition), runs apt with `--force-confdef --force-confold` and a dpkg `path-exclude` for `sparky-stereo.sources`, as the round's `proof-common.sh` does. The MLT packages and the `melt` render are not touched by this, so their rows from the failed run stand; Kdenlive's start does not.
- **Symptom:** MLT's link gate ran 49 minutes (the published build's whole build took 32), its four workers in state `D` (`folio_wait_bit_common`) and the scratch disk's I/O pressure at 80 %.
  **Cause:** the gate extracts each package's whole dependency universe, predecessor and candidate, file by file (5 to 7 GB written per worker for MLT, whose closure holds Qt and KDE Frameworks), and the scratch disk was shared with other lanes' builds.
  **Fix:** put `SPARKY_LC_SCRATCH` (the work folder of `build-from-lc-dsc.sh`) on the least loaded solid-state disk with room, and count the gate's time before promising a hand-back; read `/proc/pressure/io` and the workers' `/proc/PID/io` before calling a gate stuck.
- **Symptom:** the successor's `libmlt7` Depends `libavcodec63 (>= 10:9.1)` where the published one said `libavcodec63 (>= 10:9.0.2-dmo1+stereo3d6+lc1)`.
  **Cause:** `debian/control` names the edition's FFmpeg explicitly at `>= 10:9.0.2-dmo1+stereo3d6+lc1`; built against FFmpeg 9.1, `${shlibs:Depends}` gives `>= 10:9.1`, and dpkg-gencontrol keeps only the stronger of two relations on one package, so the edition's revision left the field. On an installed edition the pins still keep deb-multimedia's FFmpeg out; the field alone no longer says it.
  **Fix:** compare every relation field of each successor package with the published one (`dpkg-deb -f` of Depends, Recommends, Conflicts, Replaces, Provides, Breaks), not only the file lists. dpkg-gencontrol(1) "keeps the intersection of multiple dependencies on the same package", dropping the weaker, so the edition's floor survives only when it sorts above what shlibs computes: write it as the exact edition build the source was built against, read from the build's own `.buildinfo` (`grep 'libavcodec63 (= ' *.buildinfo`: `10:9.1-dmo1+stereo3d18+lc1`). `10:9.1-dmo1+stereo3d18+lc1` sorts above shlibs' `10:9.1` (an empty Debian revision sorts first), so it stays.
  **As built (MLT 7.42.0-1+stereo3d2):** `make-source-2.sh` runs `lc-successor.py --in-place --depends "libavcodec63 (>= 10:9.0.2-dmo1+stereo3d6+lc1)" "libavcodec63 (>= 10:9.1-dmo1+stereo3d18+lc1)"` on the staged +stereo3d1 source: only `debian/control` and the changelog change. The red control that proves the floor: `apt-get -s install libmlt7=VERSION libavcodec63=OTHER_VERSION` for each generation (an explicit `=version` overrides a −1 pin, so the edition's block list does not decide it).
  **Measured (23:07 to 23:10 UTC):** deb-multimedia's index offered `libavcodec63 10:9.1-dmo2` by then, which sorts above every edition revision built on `9.1-dmo1` (`dmo2` beats `dmo1+stereo3d18+lc1` at the first digit), so apt takes it with +stereo3d1, with +stereo3d2 and with the published floor alike: no version floor can refuse an archive build newer than the edition's. A control-only stand-in named `libavcodec63` at `10:9.1-dmo1` (deb-multimedia's former build, which its index no longer has) asks the question the floor does answer: +stereo3d1 takes it (exit 0), +stereo3d2 refuses it (exit 100, `Depends libavcodec63 (>= 10:9.1-dmo1+stereo3d18+lc1)`). On an installed edition the pins keep deb-multimedia's FFmpeg out unless a person names its version. Two things follow and are not this recipe's: the edition's FFmpeg is behind deb-multimedia again and its rebase onto `9.1-dmo2` is owed ([rebasing onto a new deb-multimedia build](rebasing-ffmpeg-onto-a-new-deb-multimedia-build.md)); a statement "needs the edition's FFmpeg" that no newer archive build meets needs something other than a version, such as a Provides of the edition's FFmpeg named in the Depends.
  **Against +stereo3d1:** paths equal in all 19 packages, every ELF file byte-equal; only `changelog.Debian.gz` and the lc manifests differ, and of the relation fields only that floor.

## The official first part of r1208a: one stop after eight hours (8 December 2026, queue rows 1126 and 1127)

The first run of the official first part ran 8 h 17 min and ended with exit 1: the link gate had checked all 185 inputs, 184 passed, and one stopped.
Nothing was signed and nothing was sent.
Each lesson below would have saved hours; read them before the next round's start script is written.

### A stop that the rehearsal had already printed
- **Symptom:** `release blocked: 1 uncovered predecessor eligibility stops after 185 inputs`; the input is `obs-studio 1:33.0.3`, its line `predecessor view=unqualified`, the stop `predecessor does not solve in the dated/mixed view`.
- **Cause:** the published `obs-studio 1:33.0.1` Depends on `libdatachannel0.24 (>= 1:0.24.6)`; deb-multimedia had only `libdatachannel0.25` in the previous round's view and in today's, so that package was already uninstallable when the previous round went online (its whole-tree report said so). The gate has a rule for exactly this (`lean/archive.md`, "A published predecessor already uninstallable at publication"), and it did not apply: apt names the package a classic unmet-dependency block belongs to once, on its first row, the missing library stood on the ninth, and the reader took first rows only.
- **Fix:** build main ff30c1aaa7 (`historical.classic_rows`, `names_missing`): a later row counts when it is a mandatory relation of the block's package and apt says `but it is not installable`. With it the input reads `predecessor view=uninstallable-at-publication` and `repaired published input`, and its own link and start check runs without a baseline.
- **How found:** `predecessor-stops.json` in the gate's scratch keeps every solver attempt's lines; the one row that says `not installable` among fifty that say `not going to be installed` is the cause; then the name searched in both views' signed `Packages` files (`contexts/candidate` of this round and of the previous one).
- **The rehearsal had it:** the lane's rehearsal log showed the same `predecessor view=unqualified` and `predecessor eligibility STOP` for this input, and the lane's list of passes counted it, because with `--collect-predecessor-stops` the run goes on and no `release blocked` follows the line. **Count a rehearsal's passes from each input's own `predecessor view=` line: `candidate`, `dated`, `mixed`, `none` and `uninstallable-at-publication` are verdicts, `unqualified` is a stop.** `grep -c 'predecessor view=unqualified' gate.log` must print 0 before a rehearsal is called passed, and the main session runs that grep itself at the acceptance.
- **Try the fix on the one input first:** the gate on the stopped input alone, with the official scratch (warm caches), the round's own link arguments without `--archive-evidence`, and the lane's sibling lists, took 90 seconds and showed the input passes before the whole part was started again. A changed gate still checks every input again in the official run (`lean/archive.md`: an incomplete run or an uncovered refusal never prints a passing whole-pool result, and bound reuse needs four mixed baselines, which this round did not have).

### The gate's scratch needs its room before the start, every round
- **Symptom:** `lc1: a disk floor was reached with packages checked side by side; sparky-stereo_….deb and the packages after it are checked one at a time`, then 70 metapackages one at a time for 3 h 54 min on a machine that was otherwise idle.
- **Cause:** the scratch's disk had 23 GB free; twelve metapackages side by side need about 56 GB (a metapackage's closure is 520 to 1560 packages, unpacked twice). The same line stopped r1129a nine days earlier, and the handoff note of that day said to make the room first.
- **Fix, the gate's side (build main ff30c1aaa7):** at a floor only the packages that did not fit are checked again, with half as many side by side each pass, down to one at a time; the log says `N of them, from NAME on, are checked again M at a time`.
- **Fix, the round's side:** before the start script runs, read the free room of the scratch's disk and compare it with the peak (`df` in the start script, a refusal below a number the round names); clear the main session's own finished trees there first (old rounds' dry runs, report scratches, test folders). A lane's tree and the person's folders are never cleared for room.
- **Nothing heavy beside the gate:** a whole-tree installability report (ten jobs, scratch on the same disk) run beside the one-at-a-time gate raised its time per input; run such a report on the unsigned candidate before the gate, or after it.

### The gate's log is a clock only when it is flushed
- **Symptom:** the log's line count stood still for 68 minutes, then six inputs' lines arrived together; a pace read from it was wrong by a factor of three.
- **Cause:** the gate's standard output was a file, so Python wrote it in blocks.
- **Fix:** the gate flushes after each input (build main ff30c1aaa7), and the start script exports `PYTHONUNBUFFERED=1`. For an older tree, the clock is the newest `case-*-policy-0-solve.log` in the scratch's `link-amd64-*` folders.
- **publish-tree's own log:** the first part's log stays silent during the gate; the gate's lines are in `$W/publish-tree.log`. About 28 minutes pass between `== publish-tree` and the gate's first line (selection checks and the AppStream catalogues).

### A station whose IPv6 route loses every packet
- **Symptom:** the gate's first half ran for hours with idle processors; each worker sat in a download.
- **Cause:** the station had an IPv6 address and a default route that lost every packet (`curl -6` to a mirror: no answer; `ping -6`: 100 % loss; `curl -4`: 30 ms). Python's `urlopen` tries every address of a host in turn and waits out each IPv6 one; a file from a host with several IPv6 addresses cost up to 240 seconds before the IPv4 fetch began.
- **Fix used:** a feeder beside the gate (`r1208a-tools/prefetch.py`): it reads the URLs and signed SHA-256 values the gate's own apt state names, fetches each over IPv4 only, checks size and SHA-256, and places the file in the gate's content-addressed cache under a temporary name and then a rename, so the gate finds it already there. It sends a generic client name and nothing else.
- **Open (row 1126):** the gate's own downloader should prefer the address family that answers; the station's network is the person's and was not changed.
- **A second run is fast on downloads:** the cache is content-addressed and kept, so a second run fetches nothing.

### No processor cap when no lane runs
- The start script of a round written by a lane carries the lane's own cap (`PRE_ROUND_CPUS=4`); the official part on an idle station takes every processor (`PRE_ROUND_CPUS=$(nproc)`). Read the start script for a cap before running it.

### Checks that meet the floor together fail together (the second run, measured)

**Symptom:** in the second run the gate printed 109 verdicts in 76 minutes (10:47 to 12:03 UTC), then nothing for 65 minutes, then `a disk floor was reached with packages checked side by side; 55 of them, from sparky-stereo_20261207.1120_all.deb on, are checked again 6 at a time` (13:08 UTC).
**Cause:** the floor is read at every write, so every check that is writing when the free room crosses the floor is refused in the same second. Twelve metapackage checks grow in step, cross the floor together and all twelve are refused; they rest together (120 s) and start the next twelve together. The `failure.txt` files of the first pass carry four time stamps for 55 refusals (12:26:50, 12:37, 12:50:00 UTC, twelve each). The first pass over the 76 remaining inputs passed 21 and spent about an hour on work that was thrown away.
**Half the width is not enough when it still does not fit:** six side by side need about 28 GB against about 23 usable, and six herded as twelve had: five refused at 13:26 UTC and six at 14:23 UTC, with about four inputs per worker passing between (each input is two cases of about five minutes). A pass at a width that does not fit still makes progress, but every herd throws away one input's work per worker and two minutes of rest.
**How it was found:** the workers' state (`/proc/PID/wchan` says `hrtimer_nanosleep` while a worker rests), the count of `insufficient space` in `link-amd64-*/case-*/failure.txt` under the gate's scratch and their time stamps; the log shows none of it, because results are printed in input order and the first refused input holds every later line back.
**Fix, owed (queue row 1126):** the width must come from the room before the first check starts, not from refusals: measure the largest closure a check of this round can unpack (the first run's evidence has each input's size), and start the side-by-side pool at `floor((free - floor) / largest)`; or let a check reserve its room and wait for it instead of starting. A rest of the same length for every refused worker keeps them in step; if the rest stays, it must differ per worker.
**Until then:** before the start give the scratch the room for the full width (twelve metapackages, about 56 GB), or set the gate's width by hand to what the room holds. The gate's log is not a clock in a floor pass; read the scratch (`failure.txt` count, the pool's child count: twelve, then six, then three).

### How the second run ended (measured, 2026-12-08)

- The gate ran from 10:47 to about 16:06 UTC: twelve at a time, then six, then three; the last 20 inputs (the metapackages, from `sparky-stereo_20261207.1120_all.deb` on) fitted three at a time between 15:07 and 16:06 UTC. All 185 verdicts, none unqualified.
- The tree step's own whole-tree installability report took 16:17 to 18:02 UTC (1 h 45 min for the three profiles: 1668 packages asked of apt for base and again for nvidia). It writes nothing into the gate's scratch or into `publish-tree.log` while it runs, so a watcher that reads only those files reports a stall: read `pgrep -f check-installable` beside them.
- The whole first part took 7 h 52 min (10:13:16 to 18:04:58 UTC); the first run had taken 8 h 17 min to its refusal.
- **The package names that leave can be measured before the second part:** the names in the current tree's pool that the new tree's pool lacks (`find … -name '*.deb' | sed 's#.*/##; s/_.*//' | sort -u` on both, `comm -23`, everything under `LC_ALL=C`: with the session's locale `comm` says the files are not sorted and prints nothing useful).

### After the first part: what ran beside what, and the traps of the two upgrades (measured, 2026-12-08)

- **Times:** the first machine's plan 3 minutes, its real upgrade of 139 packages 8 minutes, restart and read-back 3 minutes; the second part 17 minutes (dry run 3, send 4, online verification 5, supply chain 5). From `PART1A DONE` to `PART2 DONE`: 35 minutes.
- **The tree step's own whole-tree report is the reading the send rests on.** A second report on the signed tree (the main session's, against live Debian) costs no wall time when it runs beside the first machine's proof; the send does not wait for it when the tree step's report is two hours old, the first machine's real upgrade took the signed indexes, and Debian's index has not moved since.
- **`comm` in a bench script needs the script's own `LC_ALL=C`:** the upgrade script sorted its package lists under `LC_ALL=C` and ran `comm` under the session's locale; `comm` said `file 1 is not in sorted order` and the line "gone:" named two packages that were still installed. Export `LC_ALL=C` at the top of every bench script, and read a "gone" list against `dpkg-query -W` before believing it.
- **A hold on a package that is not installed stays after `apt-mark unhold` of the list:** the first machine kept one such hold (a package of an earlier try, removed since); it changes no plan, and it is named in the read-back.
- **The plan "with the holds released" from a private copy of dpkg's status failed on the second machine:** `apt-get -s -o Dir::State::status=COPY dist-upgrade` ended with `steam-installer : Depends: steam-libs-i386 (= …) but it is not installable` and no plan, while the same command on the real status gave a plan; the cause was not found. What was done there: every held package compared with the signed tree first (installed version against the tree's: 26 equal, 24 superseded, none ahead), the list of holds saved, the holds released for real, then the simulation read (no `Remv`, no version going down) before the upgrade.
- **The read-back on each machine runs `timeout -k 2 20 kscreen-doctor -o`, once as the session starts it and once with `QT_QPA_PLATFORM=xcb`, and reads its exit and its lines:** a listing with exit 0 passes; 124 or `Invalid key in Output map` means the screen service's answer is refused ([the trap](../../stereo-proof-rig/references/screen-service-client.md)).
- **A kept-back package of Debian's own is read before it is blamed on the round:** `libopencv-imgcodecs410` stayed back on the second machine; `apt-get -s install` of it shows why (its new Debian build needs `libgdcm3.2` in place of `libgdcm3.0t64`, which only it uses): Debian's transition, the same with the published repository alone.

## Lessons from the preparation after r1208a (queue row 1159, 11 December 2026)

### A package that moves from Architecture: all to a native architecture stops the link gate at its first input
- **Symptom:** the gate rehearsal on the official list ends at once, after one input: `lc1: release blocked: conflicting supplied package: plasma-wallpaper-stereo-image; provide one authoritative edition snapshot`. The package itself checked nothing wrong; the stop comes while the gate builds the first input's universe.
- **Cause:** plasma-wallpaper-stereo-image was `Architecture: all` up to the published 0.1.1-2 and is `amd64` from 0.1.1-8 (it carries a compiled plugin now). publish-tree.sh keeps the newest build per package and architecture, so `(name, all)` and `(name, amd64)` both stayed selected; `link-siblings.txt` held both identities, and the gate's universe (`lean/archive.py`, `universe()`) refuses two identities of one name. The official first part would have stopped there, after its pre-round checks; the tree would also have kept the old all build for arm64 and its source.
- **How found:** the rehearsal's first line, then the refusal's text in `lean/archive.py`, then the selection loop of `repo/publish-tree.sh` (newest per `(pkg, arch)`). The payload comparison had already shown it as "new binary (not in r1208a)" beside "published binary of a taken source not replaced"; read those two lines together.
- **Fix (build branch order1159):** the selection keeps one side of a package moved between all and a native architecture: an all build older than a native build of the same name leaves, and so does a native build older than an all one; `leftout.txt` names each (`NAME:all (VERSION) left out: the package is built for amd64 at VERSION now`); versions that differ between two native architectures are not touched. `repo/tests/publish-tree-arch-move/run.sh` runs the selection phase on fixture packages: red with main's publish-tree.sh, green with the fix.
- **What follows from it:** the candidate tree for the reports and the pins must drop the old record too (the round's `make_candtree.py` and `make-link-lists.py` apply the same rule), and the pins change: the names become architecture-qualified, so sparky-stereo-apt needs a successor (20261211.2 here; a first 20261211.1 made over a candidate tree that still had the all build ranked it at 100 on arm64 and i386, and was never published).
- **Before a round:** list every package name of the pool whose architecture differs from its published build's (`dpkg-deb -f DEB Package Architecture` against the published `Packages`), and run the gate rehearsal's first input early: it refuses within a minute.

### Row 1116's exact pin comes back with every PipeWire generation
- **Symptom:** `check-exact-pins.py` with the pool layered: `FAIL edition pipewire-bluez5-codec-aac 1.6.12-1+stereo3d3+aac2+lc1 (amd64) Depends libspa-0.2-bluetooth (= 1.6.12-1+stereo3d3+lc1); the edition has libspa-0.2-bluetooth 1.6.12-1+stereo3d4+lc1`.
- **Cause:** the camera lane's accepted PipeWire successor (+stereo3d4, row 682) came without its AAC codec; the published codec pins the library exactly, and the hardware meta Depends on the codec, so apt would remove sparky-stereo to take PipeWire.
- **Fix:** the codec by the tree's own recipe, `PIPEWIRE_DIR=` the PipeWire closure, `build.sh 1.6.12 1.6.12-1+stereo3d4+lc1`: four minutes, its own link gate passed. Compare it with the published codec: only the version in the exact pin, the changelog, the lc manifest, md5sums; the plugin had the same size, NEEDED, exported symbols and disassembly (61 bytes differed outside the code). The recipe writes `ID /name` lines to `SPARKY_CONTAINER_IDS`: give it a side file and copy the bare ID into `.container-ids`.
- **Before a round:** a staged PipeWire generation without its codec is a closure check that fails on the round, not on the lane; ask for both together at acceptance.

### Closures copied by reading out of mixed stages and a lane that still works
- A stage folder can hold several generations of one source (row 677's held both plasma-workspace +16 and the taken plasma-stereo-wallpaper 0.1.1-8; row 682's held pipewire +4 with qt6-multimedia +21 and camera 0.1.4, which must never go). `official-part1.sh` links every `.dsc`, `.tar.*` and `.orig*` at depth 1 of each folder `cohort.list` names, so such a folder would put a never-to-go source into the tree; and a lane still working in its folder can move files under a frozen cohort.
- **Recipe:** one folder per taken source in the preparation's scratch, filled by reading: the `.deb` files whose control `Source` and version are the taken ones, the `.dsc` with every file it names, the `.buildinfo`, `.changes` and build records named `SOURCE_VERSION.*`; each file checked against its stage's `SHA256SUMS` at copy time (the round's `copy-closures.py`), the folder sealed with its own `SHA256SUMS` and a `.keep` naming where it came from. `metadata.py` binds files only to the folder's own `SHA256SUMS` (`not bound by stage SHA256SUMS` otherwise).

### A .changes that names its buildinfo "buildinfo"
- **Symptom:** `metadata.py`: `sparky-stereo-hardware 0.1.55+lc1: ambiguous/missing buildinfo: []`; `closure.py`: `... .changes names buildinfo: missing`. Every hash of the closure agreed.
- **Cause:** the lane's route ran `dpkg-genchanges` with the buildinfo at a bare name, so all three checksum fields of the `.changes` list a file called `buildinfo`.
- **Fix:** the receipt repair the method allows: `tools/publication-reconcile/requalify-script.sh` on a copy of the retained `.dsc` (a standalone script source: `tree-modes.json` in it). Both archives came out byte-identical, so the rebuild's genuine buildinfo, changes and record replace the three receipts; the originals stay as evidence. Neither Part 1 nor the supply chain reads `.changes`, which is why no gate had seen it.

### Succession for recipes that keep one edition changelog entry
- Some Debian-source recipes (PipeWire, NetworkManager, Kamoso) write one edition entry over Debian's history, so the published generation's version is not in the successor's changelog and a containment test fails. Prove it from the `debian/` folders instead: unpack both `debian.tar.*` and `diff -rq`; the successor must add patches and touch `series`, `changelog` and the Lean toolkit copies only (+stereo3d3 to +4 of PipeWire: one patch; NetworkManager +1 to +2: one patch; Kamoso +1 to +2: patches 0002 to 0008 and its `control` and `rules`). Native packages: the recipe commit of the published version an ancestor of the successor's record.

### Small traps of this round
- **meta-diff.py reads only index files named `Packages-*`:** given a folder with a file called `Packages`, it finds none and reports every relation of every meta as "added" (2085 entries) without saying it read nothing. Name the files `Packages-ARCH`, or compare each generated meta's fields with the published control yourself; the real changes were nine fields.
- **translations-parity.py and a percent sign:** KScreen's tooltip "at 0% in gray" reads to it as a printf `% i` conversion, and each language's own "% e", "% s" as others: `9 carried strings wrong` while all nine languages carry the sentence whole. Read the fault's note before calling a sentence untranslated.
- **The parity and shipped checks answer different questions:** a new upstream-template sentence a package adds without a catalogue patch (Stereo Variety's autostart entry in `/etc/skel`, English only) fails `translations-parity.py` and is invisible to `translations-shipped.py`, which compares the catalogue patches only. Run both, per package, against the published package.
- **A published package's own dependency fails a rig without Recommends:** installing the published calamares on a base without desktop-base leaves it unconfigured (`sparky-artwork` postinst, row 1132); every image has desktop-base, so give the rig desktop-base before blaming the round.
- **kwin_wayland in a rig container:** `Operation not permitted` at start is its file capability; run a copy under the same name from `/usr/local/bin`, taken from the installed KWin at each run (skill stereo-proof-rig).

### A recipe's docker wrapper fails the pre-round wiring check on main
- **Symptom:** `bash tests/supply-chain/test-wiring.sh` (one of the pre-round checks, so Part 1 would stop at `PRE-ROUND CHECKS FAILED`) on build main: `sparky-os/packages/sparky-stereo-look/build.sh:94: container lacks --ulimit core=1` and the same for line 97, then `FAILED`.
- **Cause:** a merge after the last round (8f5271b09, rows 676 and 677) gave the look recipe a `drun()` wrapper that runs `docker run "$@"` (to record each container's ID); `tests/supply-chain/check-container-core.py` reads each literal `docker run` line and cannot see the callers' arguments, although every caller passed `--ulimit core=1`.
- **Fix (build branch order1159):** the wrapper's two `docker run` lines carry `--ulimit core=1` themselves and the callers no longer repeat it; test-wiring: ALL PASS.
- **How found:** running the merge checks the main session asks for before a merge (`check_producers.py`, `test-wiring.sh`) on the preparation's branch, then the same on main: the two runs differed in nothing but timings.
- **Before a round:** run the pre-round checks on the preparation's build commit (a copy of `pre-round-checks.sh` with an existing image), not only at the official start: a merge between rounds can break them, and they stop the round minutes into its first part.
- **The pre-round image a start script names can be gone:** r1208a's start script set `PRE_ROUND_IMAGE=rp933-cbuild:2`, and neither it nor the script's default (`lc-linebreak-rebuilds-311-test:1`) existed three days later (`pre-round-checks: image ... is missing`, exit 2). Name an image that exists in the round's own start script, and keep it until the first part has run.

### Debian's gpsd transition, found only by the live report's end
- **Symptom:** the live-Debian report on the published tree, started first, ended 2 h 25 min later with 16 packages that cannot be installed against r1208a's 6. Its summary, line by line against r1208a's, differed in one block only: `marble 4:26.04.0-2+stereo3d4+lc1 amd64: fails everywhere it applies`, with marble-plugins `Depends libgps32 (>= 3.22) [library transition: gone from every archive; successor: libgps33 3.28-3 (source gpsd)]`, and marble, marble-behaim, marble-maps and plasma-marble through it.
- **Cause:** Debian testing moved gpsd to 3.28 (libgps33) and binNMU'd its marble to 4:26.04.0-2+b1; our marble, on the image list and in two roles, still named libgps32. The rehearsed upgrade passed anyway, because its base had no marble installed, and an installed libgps32 would have stayed: only a fresh install, as an image build does, fails.
- **Fix:** the binNMU form of [two Debian testing transitions](#two-debian-testing-transitions-found-by-the-live-report-queue-row-1121-7-december-2026). `repo/lc-successor.py --in-place --source-date-epoch NOW --next 4:26.04.0-2+stereo3d5 --item "No source change: rebuilt against ..."` (the plain form refuses: "the lc1 build dependencies are in no place plain-from-lc knows"); the published orig copied beside the new .dsc; `release/build-from-lc-dsc.sh` with a plain Debian testing image, the published tree as REPO and the published marble packages as `SPARKY_LC_PREVIOUS_DIR`. None of marble's 73 build dependencies was in the round's pool, so no siblings were needed.
- **Trap, the build's own link gate:** the first build compiled and then stopped in `override_dh_builddeb` with `libmarblewidget-qt6-28 ... Depends libstereo-declare1 (>= 1.0.0) but none of the choices are installable: [no choices]`. Cause: `SPARKY_LC_ARCHIVE_DIR` held the codec build's `sources.json` (Debian and deb-multimedia only), and the gate solves a package's relations in that archive list, not in the `REPO` apt installs from. Fix: a `sources.json` that also names `{"uri": "file:/repo", "suite": "mashtabba", ...}` with the edition's key copied beside it, as `packages/gtk+3.0/archive-sources.json` does; leave the dbgsym packages out of the predecessor folder, as gtk's recipe does.
- **Trap, the predecessor in the build's gate:** with the edition in the archive list, the second build stopped at the same place on the predecessor: `marble-plugins:amd64=4:26.04.0-2+stereo3d4+lc1 Depends libgps32 (>= 3.22) but none of the choices are installable`. Cause: `SPARKY_LC_PREVIOUS_DIR` makes the build's gate solve the published packages in today's archive, where the transition removed their library; the build's gate has no dated view. Fix: build without `SPARKY_LC_PREVIOUS_DIR` (it is optional) and leave the comparison with the predecessor to the round's link gate, whose previous view is the predecessor round's dated snapshot, where the old library still exists. Each of the two stops cost a whole build (13 minutes for marble): give a transition rebuild the edition-aware `sources.json` and no predecessor folder from the start.
- **How found:** the report's summary compared with r1208a's (`diff` of the two summaries without their first lines), then Debian's own index: marble's `Source: marble (4:26.04.0-2)` with `Version: 4:26.04.0-2+b1` is a binNMU.
- **The round's gate then needs the dated view again,** as in [a predecessor qualified in the dated view](#a-predecessor-qualified-in-the-dated-view-and-deb-multimedias-missing-files): marble's published predecessors no longer install in the candidate view, the dated view (r1208a's, snapshot 20261207T205058Z) names deb-multimedia's index of its day, and nine of its files had left deb-multimedia's pool (the liblivemedia 2026.11.22-dmo1 and VLC 3.0.24-dmo2 sets): `predecessor view=unqualified` with `HTTP Error 404`. All nine were in `round-gate-cache/sha256` under their SHA-256 names; the official folder carries them as `predecessor-cache/` (with its `SHA256SUMS`, each sum also found in the dated view's signed `Packages`), and its start script installs them in both caches, r1208a's form.
- **Trap, a rehearsal's own scratch:** a gate rehearsal started on an empty scratch does not see what the official run will (the start script copies `round-gate-cache/sha256` in first). Seed the rehearsal's `sha256/` and `dated-predecessor/sha256/` the way the start script does, and never remove a seeded scratch between runs.
- **Proof, marble:** fresh install red (`marble-plugins ... Depends libgps32 (>= 3.22)`, apt exit 100) and green (with the pool as a flat source: nothing removed, `dpkg --audit` empty, `ldd` of 73 ELF files clean, `GpsdPositionProviderPlugin.so` naming `libgps.so.33`, marble alive in Xvfb after 40 s with its "Marble Virtual Globe" window); upgrade from the published marble installed with libgps32 3.27.5-3 from Debian's signed snapshot (`Check-Valid-Until: no`): 0 `Remv`, all ten marble packages to the successor, libgps33 new; `autoremove` then offers libgps32 only, and no installed ELF file names `libgps.so.32`. Against the published packages: no path left any of the 28, and the one relation change is `libgps32` to `libgps33`.
- **Before a round:** start the live report on the published tree first, as the brief says, and read it before freezing the cohort: on a loaded station it takes over two hours, longer than everything else of the preparation but the gate.

### The link gate's rehearsal: what to expect
- **Two runs, one list:** the official input list (publish-tree's rule: every amd64 and all package new to the published tree, without dbgsym and lc-hr; 166 in r1211a) split into the non-meta inputs and the metapackages, so the cheap half answers first. With the same sibling lists and the official arguments and views mounted at their round-next paths: 105 inputs took 31 min and the 61 metas 60 min at 4 CPUs, on a station loaded 13 to 17 on 12 processors. Run them one after the other: two gates side by side take 8 processors of the person's desktop.
- **The final run, one list:** the 180 inputs of r1211a (the above plus marble's 14) in one run on the remade view took 84 min at 4 CPUs with the station at load 9 to 12; the live installability report took 2 h 25 min on the published tree and 2 h 9 min on the candidate tree (base profile about 55 to 60 min). Plan a preparation's day around those three.
- **Scratch:** the gate keeps one universe per worker (2.4 to 4.8 GB each for a meta, about 24 GB at most with four workers), and the worker folders of a finished run stay in its scratch (`link-amd64-*`); remove them after the run, never during another one that shares the folder.
- **`predecessor view=none`** for one input is no fault when the package has no published predecessor of its architecture: plasma-wallpaper-stereo-image amd64, whose published build was `all`, is a first publication for amd64.
- **Read the four totals at the end:** `dated predecessor baselines: 0 of N`, `no baseline available: 0`, `published predecessor not installable at its publication: 0`, `archive-qualified link check passed for N packages`. With 0 dated baselines no predecessor needed the previous round's dated view, so its removed edition tree (r1204b's, named in r1208a's view) was never read.

### Proving a KWin library change by running what links it
- **Which packages to run:** only a plugin that links KWin's library can break on a change of its interface. List them from the tree, not from package names: `readelf -d` of every shared object of every package that depends on kwin-wayland, kwin-common, libkwin6 or kwin-dev, keeping those with a `NEEDED` libkwin. In the r1211a round that was one, plasma-stereo-vr-home's `libvrhome.so` (it subclasses `KWin::InputDevice`); kwin-addons, which puts the cube effect and task switchers into KWin, links no KWin library (QML plus one configuration module).
- **The run:** the published base in a container, `kwin_wayland --virtual` (from a copy in `/usr/local/bin`, see above), the effect loaded over D-Bus, the session alive after 30 s, the library's lines in `/proc/PID/maps`, no loader or QML error; once on the published KWin, once after the real upgrade to the round's KWin, and a red control each time with the library moved aside (`module "org.sparky.vrhome" plugin "vrhome" not found`).
- **Trap:** a QML scene effect such as the cube is never loaded on a virtual KWin that composites with QPainter: `QuickSceneEffect::supported()` asks for OpenGL compositing (`src/effect/quickeffect.cpp`), so `loadEffect` answers false whatever the library. Read `kwin_core: Attempting to load the QPainter scene` in the log before counting such an effect as a failure.

### The rehearsed upgrade: read what a plain upgrade keeps back and what the new dependencies start
- **Kept back:** `apt-get upgrade` installs nothing new, so every package whose new version needs a package not yet installed stays at its old version with no error (here 8: kamoso, kio-extras, kio-extras-data, sparky-stereo-desktop, sparky-stereo-look and the three Kubabbar looks, for rclone, cifs-utils, nfs-common, the GStreamer plugins, qBittorrent and Stereo Image). Read the plan's `Inst` lines against the pool: every pool package installed on the base must have its exact `Inst` line (86 of 86 here), and every newly installed package must be traced to the relation that brings it.
- **A new dependency can start a network service:** nfs-common (kio-extras +5's new Depends) brings rpcbind, whose `rpcbind.socket` is enabled at install and listens on port 111 of every address (`systemctl is-enabled`, `ListenStream=0.0.0.0:111` in the unit). Read the units a new dependency enables (`ls /etc/systemd/system/*.wants`) on the upgraded rig, then look the package up in the image's own list (`iso-build/sparky-kde-*.names`) before reporting it: nfs-common and rpcbind were already there, so only a system built from the metas alone (as the rig is) gets them new.

## The official round r1211a: two traps of the first machine's proof (11 December 2026, queue row 1159)

The round itself ran as the preparation had rehearsed it: the first part 3 h 50 min beside working lanes, the first machine's real upgrade of 430 packages 23 minutes, the second part 14 minutes.

- **Symptom:** the watch on the first machine's upgrade never ended, twenty minutes after the upgrade had finished.
  **Cause:** the watch ran `pgrep -f upgrade.sh` over SSH; `pgrep -f` matches whole command lines, and the remote shell that runs the watch carries the pattern in its own.
  **Fix:** the upgrade script writes one last line to its log (`UPGRADE DONE exit N`) and the watch waits for that line; where a process must be watched, `pgrep -x NAME` or a pid file.
  **How found:** the log already held the script's end while the watch still reported it running.
- **Symptom:** the plan's table of held packages had a row with three columns where the others have four, and the upgrade script's unhold step read a version string where the package name should be (nothing was changed by it).
  **Cause:** a held package that is no longer installed has an empty `${Version}` in `dpkg-query -W`, and the table was written with spaces between its columns.
  **Fix:** write `not-installed` in that column and give the row its own verdict (`held-not-installed`); such a hold changes no plan and is named in the read-back.
  **How found:** the read-back after the upgrade still listed the hold, and its row in the plan's table was the short one.

## Lessons from the preparation after r1211a (queue row 1178, 11 December 2026)

### A small round, built on the last preparation
A small round (a few accepted rows the same day the last round went online) is the whole method on a short list, made from the last preparation's own scripts, never rewritten.
Copy the last preparation's `scripts/` into the new lane folder, change in each script only the lane's paths, the prefix, the base tree and the version stamps, and say in each script's first line what changed; a script that replaces one says what was wrong with the old one.

- **Reused as it is:** the builder's Dockerfile (unchanged, it rebuilds from Docker's build cache in seconds to the same image id); `copy-closures.py`, `closure.py`, `succession.py`, `generations.py`, `payload-left.py`, `relations-diff.py`, `make_candtree.py`, `make-flat.sh`; the decision script's hold table (the rows that were held stay held unless their row changed after the last freeze); the rig's base scripts (`e-base.sh`, `e-i386-gaming.sh`, `rig-plan.sh`, `rig-plain.sh`, `rig-upgrade.sh`); the gate rehearsal and the official start script in the last round's form; the check-exact-pins call.
- **Remade every round, however small:** the live report on the published tree (first, before anything else); the inventory against the new published tree; the decision script's table of superseded and never-taken generations (the old one's entries are all published or older now); the take list and the closures copied by reading; the pins regenerated over the base plus the cohort; `sparky-stereo-apt` built from the committed tree at a version above the published one and above any proof build; all the metapackages at a new version (they carry the version tie of the integrations); the candidate view at the Debian snapshot equal to live; the link lists and the gate rehearsal on the official list; the rehearsed upgrade; the pre-round checks on the branch's own commit.
- **The two views of a small round:** the candidate view is new (the snapshot equal to live, the last round's tree as the edition); the predecessor's view is the last round's own candidate view, which is dated before that round's publication (read the instant from its online verification: `online-verification-YYYYMMDD-HHMMSS PASS`). `previous-archive-policy.json` names that instant.
- **Measured for r1212a:** four sources and the metas (74 packages, 5 closure folders) on a station at load 15 to 28 on 12 processors, each step at 4 processor threads (too many at once, see below): the inventory 5 s (149 stage folders), the closures copied in seconds, `sparky-stereo-apt` 4 s, the 61 metas 2 min, the pre-round checks 8 min (the lean suite 7 min), the rig's published base 18 min and its commit 3 min (7.5 GB on the root disk), each apt-sources machine 10 min (plan 1 min, real upgrade 2 min), the gate rehearsal on the official list (68 inputs, 61 of them metas) 80 min, the live report on the published tree 3 h 15 min (23:08 to 02:23 UTC, 4 threads, 2 from 02:00 UTC; its summary equal to the last round's official one line by line) and on the candidate 4 h 5 min (00:20 to 04:25 UTC, beside the other at 4, then 2 from 02:00 UTC; its summary the same but one line: 82 Debian arm64 packages asked instead of 81, the new one Debian's own dreamchess, which pins `dreamchess-data (= 0.3.0-3)` and still installs because the edition's all build ranks 100 on arm64). Start the live report first and run the rest beside it, within the lane's 4 processor threads in all: split them (the report at 2, the step beside it at 2) or run the heavy steps one after the other. This preparation ran up to four 4-thread containers at once (the report, the rig, the pre-round checks, the gate) and then the two reports side by side at 4 each, 8 of the station's 12 processors for two to three hours, until the main session set the two reports to 2 each (`docker update --cpus 2 NAME`, which changes a running container without stopping it). The house rule is the lane's total at any moment, not each container's.

### The last preparation's scratch is gone after its round
- **Symptom:** the copied scripts name `/var/lib/sparky-lanes/round-prep-j-1159/src/build`, `archive/sources-live.json` and the image `rp1159-cbuild:1`; none of them exists any more.
- **Cause:** the main session clears a preparation's scratch and its builder image once the round is online (the scratch held the closures the cohort named).
- **Fix:** clone build main and the skills into the new scratch; make `sources-live.json` from the official `archive-public-sources.json` with its four public keyrings copied beside it; tag the last base image's digest under the new prefix and build the Dockerfile again (`tools/https-only-build.sh --pull=false -t PREFIX-cbuild:1 scripts/image`): with the same Dockerfile and contexts every layer comes from the cache and the image id is the old one.

### A stage folder that also holds the lane's own build of the same version
- **Symptom:** the inventory lists two builds of `torcs 1.3.7+dfsg-5+stereo3d5+lc1` and of `dreamchess 0.3.0-3+stereo3d1+lc1` with different bytes: `stage/` and `stage-as-built-by-the-lane/`.
- **Cause:** the main session rebuilt each from main after a squashed merge (the lane's build record named a commit no remote has), and kept the lane's build beside it.
- **Fix:** take the closure from `stage/` only and give the other folder its own leave reason in the decision script ("the lane's own build of the taken generation: NEVER goes"), so the leave-out list names it and the forest's name-clash check never meets it.

### The metas' mount point after the pool is remade
- **Symptom:** the metas' container exits 125: `error mounting ".../pool" to rootfs at "/pool/p": ... read-only file system`.
- **Cause:** `make-pool.sh` makes `meta/poolapt` again and the generator mounts the pool forest at `/pool/p` inside it; the mount point must exist in the read-only folder before the run (the last preparation's `after-marble.sh` made it, the pool script does not).
- **Fix:** `mkdir -p SCRATCH/meta/poolapt/p` after every `make-pool.sh`.

### The placement check is not one of the pre-round checks
- **Symptom:** a lane reported that `lists/check-programs-placed.py` "exits 1 on 52 other programs of the published tree" with build main's lists, and the round's brief asked to run it "exactly as the last round's pre-round checks ran it".
- **Cause:** no round script runs it. `pre-round-checks.sh` runs five checks (the lean suite, reproducible sources, wiring, the zram gate, the no-sound wording); `official-part1.sh` does not call it either. It is the image build's gate ([the ISO](iso.md#which-programs-the-image-ships)), and its doc names two inputs a bare run lacks: `--metas` (make-meta.py's output) and `--image` (the image's `dpkg -l`).
- **Measured on r1211a with build main ac5060f8f's lists:** the Contents files alone (the lane's form): 153 programs, 101 placed, 52 not; with `--metas` (r1211a's own metas unpacked to `NAME/DEBIAN/control`): 112 placed, 41 not; the candidate (r1211a's Contents plus a Contents of the pool) with the round's metas: 155 programs, 114 placed, the same 41 not. So the 11 extra programs of the lane's run are placed through a meta (vlc-stereo, sparky-stereo-camera, sparky-stereo-hardware and eight more), and the round's own programs (speed-dreams, dreamchess, torcs) are placed; the 41 are the published tree's, unchanged by the round.
- **Fix:** run the check with `--metas` and compare the "not in any list" rows before (published tree, published metas) and after (candidate, the round's metas), never the count, as [the ISO page](iso.md) says; `--image` needs the image model, which stops on `$language_tasks` (same page). A Contents file for the pool: `dpkg-deb -c` of each archive, the path without `./` and `SECTION/PACKAGE` after a tab.
- **How found:** `grep -rn check-programs-placed` over the build tree and the round folder's scripts (only one unit test imports it), then the four runs above.

### The apt sources move inside the upgrade (row 705)
`sparky-stereo-apt`'s postinst changes apt's own sources while apt is upgrading ([moving an unowned system file into a package](moving-an-unowned-system-file-into-a-package.md)). The round rehearses it on the published system it meets, not on the package's own rig: the published r1211a base (both developer tasks, the gamer and simmer roles, Steam's and Wine's i386 set, `pipewire:i386`) committed once as an image, then one container per machine from it, each with its Debian source set first and the whole plan and real upgrade after.

- **Recipe:** `scripts/proof-scripts/k-sources.sh setup MACHINE` takes away the rig's own Debian source (the container image's deb822 file and the rig's extra components file) and writes the machine's: `bootstrap` (the image bootstrap's 82-byte line), `edited` (that line, a comment and a `deb-src` line), `debian-sources` (no sources.list, the file `debian-source print` writes, as new images carry), `both-foreign` (the bootstrap's line beside a `debian.sources` that is not the edition's). `probe TAG` runs the round's own `debian-source state` unpacked from the pool's package (read only: nothing installed), `script -qec 'apt-get update' /dev/null` for the notice, a plain update's exit and warnings, the Debian `InRelease` lines and index targets counted, the copies, the stamps and the kept notices. Then `rig-plan.sh`, `rig-plain.sh`, `rig-upgrade.sh`, the probe again, `apt-get --reinstall install sparky-stereo-apt` (the postinst a second time) and the probe a third time.
- **Measured (r1212a's pool, Debian's 20:13:11 index):** each machine's plan was the same (82 `Inst`, 0 `Remv`, both solvers), its real upgrade exited 0 with `dpkg --audit` empty, and a second simulation had 0 `Inst`, 0 `Remv`.

  | Machine | `state` before | notice before | what the upgrade said | `state` after | notice after | Debian read |
  | --- | --- | --- | --- | --- | --- | --- |
  | bootstrap | migrate | 1 | the move, with the copy's path | none | 0 | once |
  | edited | left-edited | 1 | told once (kept notice, stamp `sources-list-told`) | left-edited | 1 (the person's file) | once |
  | debian-sources | none | 0 | nothing about it | none, the file byte for byte the same | 0 | once |
  | both-foreign | left-both | 0 | told once | left-both, both files the same | 0 | 30 "configured multiple times" warnings, before and after |

  The postinst run a second time said nothing on any machine. Every machine also had the parked deb-multimedia copy removed and said.
- **Trap, the notice:** apt 3.3.7 prints "can be modernized" only on a terminal; a probe without `script` counts 0 on every machine and proves nothing.
- **Trap, a base with the rig's own sources:** the rig's base install reads Debian from the container image's `debian.sources` (testing, testing-updates, testing-security) plus an extra components file; a rehearsal that leaves them in place meets state `left-both` on every machine and never runs the move. Set the machine's source after the base install and before the plan, and read `debian-source state` first.
- **Finding, the left-both sentence:** it says "apt keeps saying that sources can be modernized", but apt 3.3.7 prints no such notice while the same Debian targets come from both files: with the foreign `debian.sources` set aside (`-o Dir::Etc::SourceParts=EMPTY_FOLDER`) the notice comes back, with it apt prints only the 30 "configured multiple times" warnings. The machine's state is the person's and is left as designed; only the sentence's clause about the notice is untrue there.
- **Trap, the parked deb-multimedia copy appears in the rig too:** the rig writes its own deb-multimedia source before installing `sparky-stereo-apt` with `--force-confold`, so dpkg parks the package's file as `.dpkg-dist`, as on images before 2026-11-17; the upgrade removes it and says so (`leftover`), on every machine.

### Debian moved during the preparation
- **What moved (amd64, the four components):** between the 08:10:17 index the last round's view used and the 20:13:11 one (two publications), 15 sources changed and 28 binaries left: the kernel 7.3.6 to 7.3.8, `libx265-216` gone, `vtk9` 9.6.2+ds-3 to -5, `xpra`, the age and hpke Rust crates, `nextcloud-desktop` and a few binNMUs. Compare the view's `Packages` with the live report's own lists (its `scratch/state-base/state/lists`), by binary name and `Source`, and look up each moved source among the published tree's `Source` fields and relations.
- **vtk9 is ours too:** the edition ships `vtk9 9.6.2+ds-3+stereo3d2`, and Debian's -4 and -5 change only riscv64 (`debian/rules`; read at `metadata.ftp-master.debian.org/changelogs/main/v/vtk9/vtk9_9.6.2+ds-5_changelog`); the only Debian relations on `= 9.6.2+ds-5` are vtk9's own binaries, which the pins block, so nothing installs differently. The fork still follows Debian's revision when the next rebuild comes (the edition's rule: a fork follows Debian testing's version of its source), named as a follow-up, not a stop.
- **And once more during the preparation (2026-12-12 02:11:54 UTC):** 149 sources touched; the only one the edition also ships is `wine` (Debian's 11.0~repack-1 to -3: a build fix, a reproducibility fix and one runtime patch, `fixes/temporary-directory.patch`). The edition's wine set pins only its own versions exactly and no Debian package outside wine names a newer wine, so nothing installs differently (the exact-pin check on the new lists gave the same one designed line); the fork following Debian's -3 is a follow-up. Measured by fetching the new index by hash (`dists/forky/COMPONENT/binary-amd64/by-hash/SHA256/HASH`, each checked against the `InRelease` that `gpgv` verified) and comparing it with the live report's lists, and by the candidate's focused report (`--only` the pool's names and wine's) on the new index: 0 of the 74 cannot be installed, in 29 min at 2 threads.
- **The view is remade, not reused:** the candidate view is made at the snapshot whose `InRelease` equals live (`cmp` of `snapshot.debian.org/archive/debian/TS/dists/testing/InRelease`, fetched with `curl -L`, against live's), here 20261211T203604Z for the 20:13:11 index, then 20261212T023308Z for the 02:11:54 one (the gate rehearsal run again on it).

## Lessons from the preparation after r1212a (queue row 1208, 13 December 2026)

### A middle-sized round on the last preparation, and a row added before the freeze
The round after r1212a took eleven items of the main session's take list (21 sources, 307 packages with the apt package and the 61 metas), then two more rows the main session added by message while the preparation ran: row 769's kdeplasma-addons, and row 771's Kubik, a new source that main's image list also gained (23 sources, 331 packages).
The method is round k's: its scripts copied into the lane folder, each changed only where this round needed it (the first line of each says what changed and why).
- **A row added before the freeze is cheap when everything after the inventory is a script:** one line added to `stages.txt` (the folder the brief had left out), the row in `take-sources.tsv`, then the whole chain again from the inventory: every closure copied again by reading (15 s; copy-closures refuses an existing destination folder, so the closures folder is removed by its literal path and made again), sealed, the decision, `metadata.py`, `closure.py`, the succession, the payload and relations tables, the pool forest, the pins (unchanged: the source's names were already the edition's), the exact pins, the rig's flat pools, the gate's three lists and the cohort: about six minutes.
  For row 769 the apt package and the metas were not rebuilt: main's merge of that row touched only its own recipe (`git diff --name-only OLD_MAIN NEW_MAIN` read for `sparky-os/lists`, `sparky-os/apt`, the apt and meta recipes and `lean/`), and their build records keep naming the preparation's own commit, which the merge into main contains.
  Row 771 changed `sparky-os/lists/image.list`, so the metas had to come from the new main: the preparation's branch rebased onto it (its commits touch only the apt recipe and the pin file), the pins regenerated (Kubik's names joined), sparky-stereo-apt built again at a new version (20261213.1208.2; the first build, 1208.1, never left the preparation), the metas generated again at a new version (20261213.1208.1, so no two builds of one version exist even in a scratch), and the gate rehearsal that was half way through the old list stopped by its container's name: it was gating inputs that no longer existed. About 25 minutes of the lane's time, the gate rehearsal's run lost.
- **The pre-round checks run on the commit the round is cut from:** a detached worktree of the new main with the preparation's branch merged (`git worktree add --detach WT origin/main`, `git merge --no-ff BRANCH`), never pushed, removed after the checks.

### Every container's steps in a file of their own
- **Symptom:** round k's runners passed a container's steps as a quoted string: `build-round-apt.sh`, `run-metas.sh` and `run-link-rehearsal.sh` with a single-quoted `bash -c '...'`, `make-pool.sh` with `sh -c "..."`, and `rig-step.sh` with `docker exec NAME bash -c "$1"`.
- **Cause:** nothing failed in round k; the rule comes from row 766, where a quote in a comment closed a single-quoted `bash -c` and the rest of the script ran on the station (refused there only because the lane has no root).
- **Fix:** each container's steps are a script under the lane's `scripts/container/`, mounted read only at `/rig` and run as `bash /rig/FILE`; `rig-step.sh STEP SCRIPT [ARGS]` runs `docker exec NAME bash /proof/SCRIPT ARGS`, so no shell line of the host ever reaches a container.

### closure.py and receipts per architecture
- **Symptom:** `closure.py` failed three sound closures: PipeWire (`2 .changes`, `2 .buildinfo`, `2 build record(s)`, `record does not name the .dsc`), Extreme Tux Racer (`2 .changes`, `2 .buildinfo`) and digiKam (`record does not name the .dsc`), while `metadata.py` passed all 21.
- **Cause:** the script demanded exactly one receipt of each kind per source. A source built for amd64 and i386 has one `.changes`, `.buildinfo` and record per architecture (the i386 record names only its debs), a recipe that also uploads its source writes `_source` receipts beside the `_amd64` ones, and a rebuild from the `.dsc` (the main session's digiKam from main) has a record naming its debs only.
- **Fix:** at least one receipt of each kind, every one verified as before; every deb of the source must be named by some record's `debs`; a `.dsc` named by no receipt and no record is a NOTE (the binary build from the `.dsc` that `metadata.py` accepts), never silent.
- **How found:** the three failure texts against `metadata.py`'s 21 passes, then the receipts' names in each closure folder.

### Succession when the changelog keeps one edition entry
A successor whose changelog has one edition entry (PipeWire, Kamoso, the AAC codec) or one entry at all (a native package such as the installer's settings or the app center) does not carry its predecessor's version, and the published pool has no build records.
- **Recipe:** compare the packaging file by file from each `.dsc`'s own archives (`succession-debian.py WINNER.dsc LOSER.dsc`: added, removed, changed paths; a successor removes nothing) and prove the recipe's ancestry from the predecessor's own record where one survives in an older stage (bounded `find -P ... -maxdepth 6 -name 'SOURCE_VERSION_ARCH.sparky-build.json'`: Kamoso's in the stage of row 61, PipeWire's in the camera lane's first stage, the app center's in a round's add folder), or from the recipe's history when none survives (`git log -S VERSION -- RECIPE_FOLDER` gives the commit that wrote the published version; it must be an ancestor of the successor's record).

### A library whose versioned file name changes
- **Symptom:** the payload table says `1 paths left` for each of stereo-layer's five library packages (`/usr/lib/x86_64-linux-gnu/libstereo-layer.so.1.24.0` and its siblings).
- **Cause:** the file carries the full version (`.so.1.24.0` to `.so.1.25.0`); the SONAME link stays.
- **Check, not a fix:** the SONAME unchanged (`objdump -p`), no exported symbol removed (`nm -D --defined-only` of both, `comm -23`), and every package that depends on the library by exact version is the source's own (here 12 of 60 dependents, all of stereo-layer; the other 47 use `>=`).

### A codec pinned to its library: the rig needs the metapackage, and the default solver hides the removal
- **Red control on a rig that has `sparky-stereo`:** the round's pool without its AAC codec (`FLAT_EXCLUDE='^pipewire-bluez5-codec-aac' make-flat.sh`). apt 3's default solver plans `0 to remove` and keeps back 14 packages (the PipeWire family of both architectures and the Camera page), which reads clean unless the "not upgraded" count is read; the classic solver (`--solver internal`) plans `Remv sparky-stereo`, `sparky-stereo-hardware-support`, `pipewire-bluez5-codec-aac` and `libspa-0.2-bluetooth`. With the codec: 0 `Remv` and 0 kept back with both solvers.
- **So:** a plan is read with both solvers and with its "not upgraded" count, on a base that has the edition's metapackage (`sparky-stereo` brings `sparky-stereo-hardware-support`, which depends on the codec); a rig without it sees neither result.

### Packages that download at installation, inside a rehearsal
digiKam's four model packages (row 748) download about 932 MiB from KDE's server in their `postinst`, and `sparky-stereo-desktop` recommends them, so a full upgrade of any published machine installs them.
- **Recipe:** plan with the network; fetch every archive with it (`apt-get -y -d dist-upgrade`); take the network away from the container (`docker network disconnect bridge NAME`, checked inside with `getent hosts`); then the real `apt-get -y dist-upgrade`.
- **Measured (offline, both cohorts):** each package's `postinst` prints its feature, size and files, "Could not tell whether this connection is metered (NetworkManager did not answer ...)", the announcement with its size and source, the licence texts, then `Model installation failed: <urlopen error [Errno -3] Temporary failure in name resolution>`; the problems engine keeps one `download` problem per package with its Repair (`/usr/lib/sparky-stereo-apt/model-profilectl install PACKAGE`); the four packages are installed (`ii`), digiKam's model paths stay links to files not there yet, the upgrade exits 0, `dpkg --audit` is empty and a second simulation has nothing to do.
- **Trap, where the announcement comes from:** apt's own announcement before an installation is the package's JSON hook (`AptCli::Hooks::Install` in `/etc/apt/apt.conf.d/61sparky-install-downloads`), set to announce only on a metered connection (`Sparky::Install-Downloads::Announce "metered"`). In the rig (no NetworkManager, so the state is unknown) the unattended `apt-get` upgrade printed nothing before its downloads; whether the hook runs under `apt-get` at all was not measured. So on such a machine the person's only notice is the one each package prints from its `postinst`, inside dpkg's configure step, and its last sentence ("apt asks no question here, because only the packages you named are installed, so the installation goes on. Press Ctrl+C now to stop before anything is downloaded.") is untrue there: nobody named these packages (they came as new Recommends), and Ctrl+C would stop dpkg half way. A wording follow-up for the package, not a stop: the designed result (installed, problem kept, Repair offered) is what happened.
- **Trap, the container's cache cleaner:** the Debian image's `/etc/apt/apt.conf.d/docker-clean` empties apt's archive cache after every dpkg run, so an offline run after any other dpkg run fails to fetch (`Temporary failure resolving 'deb.debian.org'`, exit 100); remove it in the guest first (row 766's rig met it too).
- **Trap, a container without journald:** `sparky-stereo-problems: The system journal could not be reached` after each kept problem; the problem is kept all the same (`sparky-stereo-problems list` shows it).

### A second metapackage generation in the same scratch
- **Symptom:** `run-metas.sh` exits 1 after building all 61 metas: `dpkg-source: error: unpack target exists: /scratch/source`, from `tools/publication-reconcile/rebuild-native.py`.
- **Cause:** `generate-metas.sh` builds in `BUILD_ROOT=/scratch` (the lane's `meta/scratch`) and `rebuild-native.py` unpacks the new `.dsc` into `/scratch/source`; the first generation's tree was still there.
- **Fix:** remove the meta scratch by its literal path before every generation (keep the failed output aside, never mix it with the next one).

### The live report's engines must be the official summary's
- **Symptom:** the live report on the published tree compared with the last round's official summary differs in 43 lines: `engines: apt,static,dose` against `apt,static`, and every "engines that disagree" row has one more column.
- **Cause:** `check-installable.py` adds the dose engine whenever `dose-debcheck` is on the builder's PATH (`--engines` unset), and the builder image has it; the official first part ran with `apt,static`. The runner has no default for it: the last preparation gave `--engines apt,static` on its command line, and this preparation's first run (the published tree) left it out.
- **Fix:** pass `--engines apt,static` (the candidate's report here did); to compare a report that already ran, set the engines line and the last column aside (`summary-compare.py`), and read dose's own verdicts apart (here 4 FAIL, the i386 `libglib2.0-tests` pair that apt fails too; 38 ok where apt fails and the static engine passes: the packages that need NVIDIA's CUDA repository).
- **Measured:** with that set aside the published tree's report on Debian's 2026-12-13 02:07:11 index equals r1212a's official summary line by line; it took 5 h 16 min (3 processors, then 2 from the second hour, beside the rest of the preparation).
  The candidate's report (`--unsigned --engines apt,static`, Debian's 08:08:15 index) took 5 h 17 min (2 processors beside the gate rehearsal, 4 once the gate ended) and differs from the official summary only in the versions its unchanged failure rows name (the i386 `gstreamer1.0-qt6` now naming Qt +stereo3d27, `spirula-studio-cuda` at +stereo3d8, still installable only with NVIDIA's CUDA repository): the same 6 failures, 42 disagreements, 0 of 0, 0 and 82 Debian packages, 0 of 250 twins. So a round of 23 sources costs a preparation day mostly in these two reports and the gate (3 h 21 min at 2 processors for 199 inputs): run them one after the other at 4 processors when the day allows, never more than 4 in all.

### Debian published during the preparation, again
Debian's 08:08:15 index (2026-12-13) touched five sources (cairo-5c, nickle, racket-mode, rust-object, the new pthash), none the edition ships, no binary gone, and no Debian package it changed names a package of the candidate at an exact version (`debian-moved.py OLD_LISTS NEW_LISTS CANDTREE`, the lists fetched by `fetch-debian-lists.py`: InRelease checked with gpgv, each `Packages.xz` fetched by its SHA-256 through `by-hash` and checked). The exact-pin check on the new lists gave the same one designed line. So the gate's rehearsal on the 02:07:11 view stands for the round's packages; the official part remakes the view at its start when live has moved (the round folder's README says how).

### The stuck machine: a maker's package under our name, inside a round
[Our package over a maker's own .deb](our-package-over-a-makers-deb.md) found that a machine with the maker's OpenLinkHub 0.9.5 or newer and the edition's origin at 1001 stops every unattended update; the round carries the fix (openlinkhub at 500 in the new `sparky-stereo-apt`). The question for the release note is whether the round's own update reaches that machine.
- **Rig:** the published base with the published openlinkhub 0.9.4-2+lc1, then a stand-in for the maker's 0.9.7 (`Package: openlinkhub`, `Version: 0.9.7`, the maker's `/opt/OpenLinkHub` layout, `Depends: libudev-dev`, no maintainer scripts: apt's decision depends on the name, the version and the pins) installed with `apt install ./openlinkhub_0.9.7_amd64.deb`, as the maker's README says.
- **Measured:** on the published tree alone the plan already says `DOWNGRADED: openlinkhub` and the unattended `apt-get -y ... dist-upgrade` exits 100 with "Packages were downgraded and -y was used without --allow-downgrades." before anything changes: such a machine is stuck today, before the round. With the round's pool the plan holds `Inst sparky-stereo-apt [20261212.1...] (20261213.1208.1...)` and `Inst openlinkhub [0.9.7] (0.9.4-3+lc1 ...)` together: apt plans with the pins it has, so the unattended run stops the same way (exit 100, nothing changed) and the new pin package never arrives by itself. `apt-get install sparky-stereo-apt` installs only that package (exit 0, openlinkhub still 0.9.7, `apt-cache policy` ours at 500); the next unattended `dist-upgrade` exits 0, takes the round (94 upgraded, 32 new, 0 removed) and keeps the maker's 0.9.7.
- **So the release note says it:** a machine that has the maker's OpenLinkHub 0.9.5 or newer runs `sudo apt-get install sparky-stereo-apt` once; nothing else in the round changes for it.

### New Recommends bring new packages: attribute each
The full upgrade of the published base installed 32 new packages, each traced with the classic solver (`Debug::pkgDepCache::AutoInstall=1`): KMahjongg as the gamer role's new Recommends (18 with its own: KHelpCenter, man-db and its timer), geoclue-2.0 as Recommends of row 769's plasma-widgets-addons (9: iio-sensor-proxy, ModemManager and wpa_supplicant, both services enabled at install), the four model packages and Kubik (the desktop's new Recommends; Kubik's runtime Depends were all on the base already). A rig installed without Recommends meets ModemManager and wpa_supplicant as new; an image has them through network-manager's own Recommends.
A plain `apt-get upgrade` keeps back every package whose new version recommends a package not installed and everything pinned to it exactly: the desktop metapackage, the gamer task, plasma-widgets-addons (its new geoclue-2.0), kdeplasma-addons-data (the held plasma-widgets-addons depends on its old version exactly) and the five other packages of that source that depend on the data package at its exact version.

## Lessons from the preparation after r1213a (queue row 1237, 14 December 2026)

A small round whose reason is a breakage: Debian testing rebuilt KDE PIM 4:26.08.2-3 against ktextaddons 2.3.0 and left three users built on the old library, so the edition carried the transition to its end itself ([a fork Debian testing overtook](a-fork-debian-overtook.md)).
The round took the library's successor and Debian's own sources of the three users rebuilt against it (pim-sieve-editor, kdepim-addons, libksieve, each `+stereo3d1`), both stages together, with five other accepted rows, the pins and the metas: 139 packages from 12 folders.
The method is round l's: its scripts copied into the lane folder, one substitution for the lane's paths, prefix, base and round (said in each script's second line), and the few changes below.

### A round whose reason is a Debian transition left half done
- **Read the users' state in Debian at the start, in testing and unstable, from the signed indexes:** for each binary whose `Source` is one of the users, its version, whether it is a binNMU (`+bN`) and the library versions it depends on (the round's `pim-transition-watch.py` over lists fetched by `fetch-debian-lists.py KEYRING OUT SUITE`). Here all three were still 26.08.2-2 in both, built against 2.1.2, at the start and at the freeze.
- **The master archive can be ahead of the mirrors.** At 04:06 UTC deb.debian.org still served testing's index of 20:12:53 UTC, while snapshot.debian.org's 20261214T024603Z already held the master archive's 02:26:10 UTC index; deb.debian.org served it at 07:11 UTC (still the old one at 05:38). Fetch that snapshot's lists too (`fetch-snapshot-lists.py`, its InRelease checked with gpgv, each `Packages.xz` against the sum it names) and run the same watch and `debian-moved.py` on them: what the mirrors will serve in a few hours is known before they serve it. The candidate view stays at the snapshot equal to what live serves (`cmp` of the two InRelease files), and is made again when live moves.
- **Debian's own source, checked twice:** the users' `.dsc` against testing's signed `Sources` (`debian-dsc-check.py`: the index fetched by hash, each descriptor's SHA-256 and size compared), then our packaging against Debian's file by file (`succession-debian.py OURS.dsc DEBIANS.dsc`): the orig tarballs byte-equal, `debian/` differing only in the changelog, the Lean Code hooks in `rules`, the identity fields and the `libktextaddons-dev (>= 2.3.0~)` floor in `control`, and the Lean Code toolkit copy; nothing removed.
- **The generated block list names every binary of the first-time sources by architecture:** `make-only-ours.py` over the candidate tree added 40 names to each of the Debian and deb-multimedia blocks (the 16 binaries of the three sources and the new `-lc-hr` companions, each `:amd64` and `:i386`) and ranked the `Architecture: all` ones of sources built for amd64 only (`libksieve-data`, `libktextaddons-data-lc-hr`) at 100 on arm64 and i386. Nothing left the list.
- **Retirement, measured by version order:** `26.08.2-2+stereo3d1+lc1` sorts above Debian's binNMU `26.08.2-2+b1` and below a new revision `26.08.2-3` (`dpkg --compare-versions`). So a new Debian revision replaces ours on every machine by itself once the source leaves the round and the list; a binNMU never does: our build stays installed (higher), and Debian's `+b1` stays blocked as long as the published tree carries our binaries, because the list is generated from the tree. Retiring a rebuild that Debian answered with a binNMU therefore needs the binaries taken out of the published tree as well, which no round script does today (a follow-up, not measured).
- **The library's Breaks at `<< 26.08.2-2+b1~`** let our rebuilds through (`26.08.2-2+stereo3d1+lc1` sorts above `+b1~`) and break exactly the old builds, so the rehearsal reads them in the plan as the removal or holding back of those old builds, never of ours.

### The installability report does not see this breakage; read Debian's versioned relations on our names
- **Symptom:** the live report on the published tree lists the same packages as r1213a's official summary (its base profile's failures are the NVIDIA and CUDA rows and the i386 GStreamer and GLib tests it had then), while KMail, KOrganizer, KAddressBook and Akregator cannot be installed on any edition machine.
- **Cause:** `check-installable.py` asks every package of the tree with `--no-install-recommends`, and asks Debian's and deb-multimedia's packages only where they depend at an exact version on an `Architecture: all` package of the tree (its ORDER 321 rule). KDE PIM is Debian's, the edition's metapackage only recommends it, and its relation is `libkf6textaddonswidgets1 (>= 2.3.0~)`, a minimum on a library package: none of the three is read.
- **Fix, a first read beside the report:** `debian-users-unmet.py TREE/dists/mashtabba/main LISTS` lists every Debian package whose Depends or Pre-Depends group names only packages the tree ships (so the policy blocks Debian's builds of them) and none of whose alternatives the tree's version meets. On the published r1213a tree and testing's 20:12:53 index: akregator, kaddressbook, kmail, korganizer and libkpim6addressbookimportexport6 (11 relations on six ktextaddons libraries; kaddressbook-data follows kaddressbook at its exact version), plus Debian's own 550 NVIDIA driver packages against the edition's 580 (designed). On the candidate: the NVIDIA rows only. It runs in seconds; it is not a solver (virtual names and alternatives outside the tree count as met), so a hit is confirmed with apt on a rig.
- **How found:** the report's `apt/` folder held the same file names as r1213a's, then `check-installable.py`'s own description of what it asks.

### Breaks inside a rehearsal: the machine that had KMail
- **Rig:** the published base (the edition's metapackage, both developer tasks, the gamer, simmer and designer roles without Recommends, Steam's and Wine's i386 set), then the six KDE PIM binaries Debian moved, taken at 4:26.08.2-2 from snapshot.debian.org by exact version (`apt-get download NAME=VERSION` against the snapshot's signed index, the snapshot source removed after) and installed with their Recommends from live testing, as a person's machine has them (`m1-pim-before.sh`). The published tree alone then plans 0 removed and the six kept back, the published state of the day.
- **Trap, the snapshot's date:** row 1229's snapshot 20261213T120000Z serves the 08:08:15 UTC index, which already has 4:26.08.2-3 (`E: Version '4:26.08.2-2' for 'kmail' was not found`, exit 100); 20261212T143806Z (the 14:11:18 index of 12 December) has the old version. Read the InRelease date of each snapshot before choosing it.
- **Red control, the successor alone** (the pool without the three rebuilt sources, `FLAT_EXCLUDE`): apt 3's solver plans 0 removed and keeps 12 back (the KDE PIM programs and seven ktextaddons libraries); the classic solver plans `Remv kmail`, `kdepim-addons`, `pim-sieve-editor` and `libkpim6ksieveui6`. That is why the two stages go together.
- **Green:** 69 `Inst`, 0 `Remv`, 0 kept back with both solvers; 64 upgraded and 5 new: `python3-venv`, `python3.14-venv`, `python3-pip-whl` and `python3-setuptools-whl` as Depends of `libktextaddons-data`, and `libkf6textautogeneratetextmcpprotocolwidgets1` as a new Depends of `libkf6textautogeneratetext1` (the classic solver's reasons). The real upgrade exits 0, `dpkg --audit` is empty, a second simulation has nothing to do, all 45 pool packages the machine had end at the pool's version, and autoremove offers nothing.
- **Read the loader as well as apt:** `m-elf-scan.sh` lists every installed ELF file naming a ktextaddons or libksieve library and runs `ldd -r` on each, before and after the real upgrade (119 files, then 121; 0 undefined symbols both times). It does not see a changed class layout ([the fork page](a-fork-debian-overtook.md#when-upstream-broke-the-abi-under-an-unchanged-soname)), which the row's own rows had measured.
- **A plain `apt-get upgrade` keeps back the whole transition:** 28 packages (every ktextaddons library, the three users and the KDE PIM programs), because `libktextaddons-data` gains a Depends and `libkf6textautogeneratetext1` a new library; the round's note names the full upgrade.

### A machine that lost its Recommends while the transition was open
- **Since Debian's move, a fresh install of the edition comes without KMail:** apt leaves out a Recommends it cannot satisfy. Simulated on a bare testing container with the edition's sources (`f-fresh-desktop.sh`), `apt-get install sparky-stereo-desktop` on the published tree alone installs Kontact only; with the round's pool it installs KMail, KOrganizer, KAddressBook, Akregator and Kontact, with our three rebuilds, both solvers, 0 removed.
- **On a machine that already lost them, the round does not bring them back** (machine m2, the committed base as it is: the desktop metapackage installed, its KDE PIM Recommends not): after the real upgrade 0 of the five are installed, since apt adds only Recommends a new version brings. `apt-get install sparky-stereo-desktop` does nothing (already the newest) and `--reinstall` reinstalls the metapackage alone. Naming the programs works: `apt-get install kmail korganizer kaddressbook akregator kontact` exits 100 on the published tree and plans 133 `Inst`, 0 `Remv` with the round (both solvers), our rebuilds among them. That command is the sentence for the round's note.

### The i386 side of a first-time Debian source
- libksieve's four libraries and its development package are `Multi-Arch: same` and Debian builds them for i386, so r1127a's rule asks whether a machine can hold them. Measured: Debian's i386 `libkpim6ksieveui6` and `libkpim6ksievecore6` (through `libkpim6pimcommon6`) depend on ktextaddons' i386 libraries, which the published pins block at -1 since the edition carries ktextaddons for amd64 only; `libkpim6kmanagesieve6` and `libkpim6ksieve6` depend on none, but nothing of Steam's, Wine's or the edition's i386 set needs them, and the rig with that set and KMail had no i386 KDE PIM or ktextaddons package. The regenerated pins now block all of them by name. No twin was built; a machine holding one of them by hand would keep the amd64 successor back (not measured).

### An accepted stage added after the pins and metas were built
The main session accepted the Stereo Browser by message after this preparation had built its pins, apt package and metas, and main moved to carry the browser's recipe.
- Read what moved first (`git diff --name-only OLD NEW`): only `sparky-os/packages/waterfox-yt3d`, so the pins, the apt package and the metas stand (the browser's names were already the edition's).
- Merge main into the preparation's branch with a merge commit (`git merge --no-ff origin/main`): the apt and meta records keep naming the branch's own commit, an ancestor of the merge, and the pre-round checks run on the merge (5 min 35 s at 2 processors).
- Then the chain again from the closures, by its literal folder (copy-closures refuses an existing destination): about two minutes.

### Small traps of this round
- **`payload-left.py` takes the decision's `files.tsv`,** not `take-files.tsv`: the latter has no `kind` column (`KeyError: 'kind'`).
- **`tee FILE | head` cuts the evidence file:** `head` closes the pipe and `tee` stops writing at its next line (SIGPIPE), so the file kept two of three comparisons. Write the file first, then read it.
- **`translations-shipped.py` over the whole tree outlasts a bounded wait** (exit 124 under `timeout 170`) and reports every published gap; run it with `--only` the catalogue patches of the round's sources (KWin's five, ktextaddons' three recipe catalogues; the browser's packaging patch changes no gettext catalogue), on the round (`--cohort` the round's list) and on the published tree (`--cohort /dev/null`).
- **A stage's `.keep` whose first line is only a date** (both of row 1229's stages): nothing says why the folder waits or what reads it; the closures' own `.keep` say it.

## Lessons from the preparation after r1214a (queue row 1258, 15 December 2026)

A round of seven accepted pieces (eleven sources: the Cooling page's three, Anthropic's Agent Skills with the skills helper, the app center, Marble with the RadioGlobe widget, the Stereo Browser, KWin, the sound defaults), the regenerated pins and the metas: 125 packages from 13 folders.
The method is round m's: its scripts copied into the lane folder, one substitution for the lane's paths, prefix, base and round (said in each script's second line), and the changes below.
It ran the morning after a storm had stopped the station.

### One source with two staged generations, one accepted and one not
- **Symptom:** the inventory lists two newer generations of KWin, `+stereo3d80` (accepted) and `+stereo3d81` (built and staged by a lane still running, built on the staged +80); "the newest accepted generation wins" read as "the newest version wins" would take +81.
- **Cause:** a lane stages before its review, and its stage folder looks like an accepted one: a `.keep` that says "for review and the successor round", `SHA256SUMS`, a complete closure.
- **Fix:** decide by the journal's ACCEPTED line and the queue row's state, never by version: the decision script names the unaccepted generation in its superseded table with the reason ("built and staged, not accepted; taken only on the main session's written word before the freeze, never with +80"), the take list names the accepted one, and the metas' version floors follow the taken generation (`sparky-stereo-system` and `task-sparky-stereo-os-developer` say `>= +stereo3d80`). The keys of that table carry the epoch as the inventory writes it (`4:6.7.4-2+stereo3d81+lc1`); a key without it never matches and the generation reads "NO RULING".
- **How found:** `generations.tsv` listed both as newer; the queue row of the second said `in-flight`, and the journal had no ACCEPTED line for it.
- **When the other generation is accepted during the preparation (it was, an hour in, by the main session's written word):** stop the gate rehearsal by its container's name (it is gating inputs that will not exist) and keep its log as a partial scope; merge the new main into the preparation's branch with a merge commit (the generation's recipe arrives with it); inventory again, because a stage that was not accepted can be rebuilt in place (here its files were rebuilt seven minutes after the first inventory read them, with another record commit); swap the take row, name the old generation in the superseded table with what replaces it, copy every closure again by reading, seal, `closure.py`, `metadata.py`, the succession over the published generation and over the one it replaces (`succession.py`: in the changelog and the record commit an ancestor), the payload and relations tables, the library's exports against the published one and every linking program's imports (here 4 `RenderViewport` and 2 `Options` functions added, none removed; the VR home's plugin imports 72 symbols of the library and none of `RenderViewport`, whose size grew at its end), `make-only-ours.py` (unchanged: the same binary names), the metas at a new version from the merge (their KWin floors move; the first generation set aside and never taken; a kernel meta suffix that also sorts above it, `.1258.1+lc1` over `.1258+lc1`), the exact pins and their red control, the rig's machines again, the pre-round checks on the merge, the gate on the whole official list again, the candidate's report on the new tree; the official start script then asks for both the merge commit and the generation's record commit in `ROUND_COMMIT`. Measured: from the message to the new pool about five minutes (the gate stopped at 02:30:31 UTC, the new gate started at 02:35:16 UTC); the three rig machines 12 minutes at one processor.

### A pair that must go together: a library's generation and the widget that needs it
- **The relation that ties them:** the widget's new version `Depends qml6-module-org-kde-marble (>= 4:26.04.0-2+stereo3d6)`; its published version named no Marble package at all (`relations-diff.py`).
- **Red control on a machine that has the widget:** the pool without Marble's binaries (`FLAT_EXCLUDE` on the 28 names, `make-flat.sh`): both solvers keep the widget back (`Depends on qml6-module-org-kde-marble ... (>= ...stereo3d6) can't be satisfied!` in the classic solver's debug lines) and remove nothing. With both stages: the widget's and Marble's `Inst` lines together, nothing kept back, nothing removed; on a machine without the widget Marble upgrades alone.
- **A git snapshot version above a release:** `0.3.1+git20261214.8ffcee2-1` sorts above `0.3.1-1` (a `+` after the upstream part sorts after its end); prove it with `dpkg --compare-versions NEW gt OLD` on the machine that has the old one, never by eye.
- **Everything that links the library:** list the relations on its binary names in the published indexes, the pool and Debian testing (`relations-on.py SOURCE VERSION NAMES LABEL=Packages ...`: each relation, met or a finding), then compare the library's exports (`nm -D --defined-only`, removed and added) and each linking program's imports (`nm -D --undefined-only` intersected with the old exports, then against the new). Here KPhotoAlbum was the edition's one program linking `libmarblewidget-qt6.so.28` (48 imports, all exported by the successor); Debian's kgeotag depends on the library too and is on no image.
- **A plain upgrade keeps nothing back** when the machine already has the module the new widget needs (the image's desktop recommends Marble); a machine with the widget and no Marble would get the module and its data as new packages and keep the widget back on a plain `apt-get upgrade` (not rehearsed).

### Resuming after a power event
- **What was gone:** every Docker socket proxy and tmux window (the station restarted; the last preparation's proxy socket was absent from its lane folder), and the rig base tag, which the last preparation had removed at its hand-back; nothing of it ran (`docker ps -a --filter name=PREFIX`).
- **What was still there and served:** the last preparation's scratch (read only), whose saved Debian lists of the last round's view gave `debian-moved.py` its old side; the base image's digest under other lanes' tags (`docker images --digests`), tagged again under this lane's prefix; the published tree and its pointer.
- **Fix:** a `CHECKPOINT.md` line after each step with what is done, what runs and the command to resume it, then `sync`; long steps started in the background with a DONE line at their end, and waited for in bounded steps.
- **Trap, a bounded wait around the step itself:** `timeout 170 bash run-metas.sh` killed the wrapper at 170 s while its container went on and finished with exit 0 nineteen seconds later; the wrapper's last lines (the container's ID into `.container-ids`, its logs, `docker rm`, `finished.txt`) never ran. Done by hand: `docker inspect -f '{{.Id}}'`, `docker logs`, `docker rm`, the container's `FinishedAt` written as the finish with a note. Never wrap a step that can run longer than the bound; start it in the background and wait in bounded steps.

### The official part's room when the root disk is short
- **Symptom:** the published tree is 28 GB and the root disk has 29 GB free, while the official part needs a plain copy of the tree on the publish folder's disk plus about 56 GB of gate scratch.
- **Fix:** the start script takes `ROUND_ROOT` (default `/mnt/build/round-NAME`, beside `ROUND_WT`) for the publish folder, its base copy and the gate's scratch, and asks for 75 GB free there once the base is copied (DEST's pool is hard-linked from the base, so the base must be on the same disk); `official-part1.sh` already accepts any `W` and `BASE` on one disk.

### Debian moved a source the edition ships, and nothing installs differently
- **Symptom:** `debian-moved.py` names one source the edition ships, QEMU (testing 1:11.1.3+ds-2 to 1:11.1.4+ds-1; the edition's fork 1:11.1.2+ds-3+stereo3d8), and lists seventeen Debian relations at an exact version on QEMU names that are not the edition's.
- **Measured:** the edition ships every architecture-specific binary of the source, so Debian's builds are pinned at -1 and their exact relations are among themselves; the one Debian binary the edition takes, `qemu-system-data`, satisfies the fork's own floor (`>> 1:11.1.2+ds~`) and breaks only old versions; `debian-users-unmet.py` names no QEMU package.
- **So:** no stop and no rebuild inside the preparation; the fork's rebase onto Debian's version is named as a follow-up with these measurements.

### Small traps of this round
- **An adopted widget's new sentences in its author's two languages:** the widget's upstream branch adds 16 sentences in English and French (the author's catalogue); `translations-parity.py` does not count an adopted program's upstream strings as the edition's, so it passes. Count them from the package (`i18n(...)` in its QML against the published package, and its `.mo` files) and put the ruling to the main session.
- **A catalogue patch that reached no generation:** `translations-shipped.py --only` on the round and with `--cohort /dev/null` on the published tree both said 0 of 36 strings for Marble's catalogue patch; an equal shortfall is an older gap, reported, not the round's.
- **HR blobs that left a companion:** `hr-left.py PAYLOAD_LEFT.tsv PUBLISHED_TREE CLOSURES` reads each removed blob's `sha_hr` in the published lc manifest and the same path in the successor's: 28 of 28 renamed by content or now left unprojected here.
- **A new program on no list by design:** the placement check names the upstream window of a service the hardware layer installs (`coolercontrol`), which the row's review keeps off every plan on purpose; the check passes only with its line in `not-on-image.tsv`, which records a ruling and is the main session's.
- **`comm` on a list sorted in another locale:** the last preparation's `stages.txt` was sorted in the session's locale; sort both sides with `LC_ALL=C sort` before `comm`, or it says the input is not sorted and prints nonsense.

## Lessons from the same preparation two days later (queue row 1258, 17 December 2026)

The preparation's session ended on 15 December at 04:42 UTC with its work done but the hand-back; the main session resumed it on 17 December at 04:58 UTC with a continuation: live Debian again, everything that depends on the view again, the candidate's whole report, the hand-back.

### A Debian library transition during the pause: a published source of ours rebuilt in the binNMU form
- **Symptom:** none of the usual checks says anything: `debian-users-unmet.py` names only the designed NVIDIA rows, the exact pins pass, the rig's machines plan no removal. Yet the published `libspa-0.2-libcamera` (PipeWire +stereo3d13, on the image's names list) `Depends: libcamera0.7 (>= 0.7.2)`, and Debian testing replaced libcamera 0.7 by 0.8 on 17 December (index 02:10:12) and rebuilt its own PipeWire as the binNMU `1.6.12-1+b1`; on today's archives `apt-get -s install libspa-0.2-libcamera` says "Depends: libcamera0.7 (>= 0.7.2) but it is not installable".
- **Cause:** `debian-users-unmet.py` reads Debian's relations on the edition's names and the exact pins read versions between packages; nothing read the edition's relations on a name that no index carries any more. Debian's binNMU sorts below ours (`+b1` < `+stereo3d13`), and the pin holds ours anyway, so nothing of Debian's replaces it.
- **How found:** `gone-names.py TREE/dists/mashtabba/main LISTS_DIR [MORE_PACKAGES...]` (the lane's scripts): every Depends and Pre-Depends group of the tree whose alternatives all name a package or Provides that no index given carries. The published tree: 2 (the plugin on amd64 and i386); the candidate after the rebuild: 0. Run it on the published tree and on the candidate with every new view.
- **Fix:** the published source rebuilt unchanged with one changelog entry, as Debian's own binNMU: `lc-successor.py --in-place --next 1.6.12-1+stereo3d14` on the published `.dsc` (its SHA-256 and the orig's checked first) in a container without network, then `build-from-lc-dsc.sh` with the published tree as the repository and `SPARKY_LC_ARCHIVE_DIR` at the round's view (the snapshot equal to live, deb-multimedia, the published tree), amd64 and i386 (the calligra route of row 1121); then the AAC codec at `+stereo3d14+aac2`, whose exact pin on `libspa-0.2-bluetooth` moves with it, with the published +13 codec in its gate. The recipe is one script beside the published one (`make-source-14.sh`); `versions.sh` keeps the recipe's own generation and says that its next one is +15.
- **Proof that it is the transition and nothing else:** each binary against the published one under `LC_ALL=C` (control fields, file lists, NEEDED): one relation (`libcamera0.7 (>= 0.7.2)` to `libcamera0.8 (>= 0.8.0)`) and one ELF (`libspa-libcamera.so` NEEDED the 0.8 names); every other difference a `.build-id` path in a `-dbgsym`; `check-twins.py` on the i386 twins; the pins' names unchanged, so `sparky-stereo-apt` is not rebuilt; the metas regenerated into a scratch folder 61 of 61 equal (PipeWire has no floor in them); `dpkg --compare-versions`: +14 above +b1 and +13, below `1.6.12-2` (Debian's next upload of the source is the rebase, a follow-up).
- **The machine that shows it:** none of the rig's machines had the camera plugin, so none could; machine n4 is a published system with the plugin as images have it (installed from the snapshot of the day before the transition; an image installs `lib*` names as dependencies, `base-list.sh` skips them, so `libcamera0.7` is automatic there). Red row on today's archives; on the pool without the rebuild the default solver keeps `libcamera-ipa` back and the classic one puts libcamera 0.8's IPA beside the plugin still on 0.7. On the final pool the default solver removes `libcamera0.7` (automatic, carried by no archive, needed by nothing after the upgrade: measured with its file list from the snapshot), the classic one leaves it for autoremove, and a plain upgrade keeps all of PipeWire back (a new package, libcamera0.8): the round's plan is a full upgrade. After it the plugin links libcamera 0.8 and `spa-inspect` loads it (three factories). **How to apply:** for each source of ours that a Debian move touches, a machine with that source's packages as the image installs them.
- **The codec's succession over the published pool fails by method:** its changelog is written anew at each build (two entries) and the published pool keeps no build record; prove it by ancestry over the accepted stage (the stage's record commit an ancestor of the branch) and say both results.

### After a pause: what is run again
- The live lists by hash and `gpgv`; `debian-moved.py` against the round's view, each source the edition ships that moved named as a follow-up with its measurement (here KDE Gear 26.12 for Kamoso and KolourPaint, deb-multimedia's gst-plugins-good 1.28.10 and x265 4.4, QEMU), and Debian's own successors of our forks with their changelog lines (kwin -3 and plasma-desktop -2: a missing Qt::Qml link; calamares -3: tests allowed to fail off amd64; mesa 26.3.2-2: a TLSDESC check restored); `gone-names.py`; `debian-users-unmet.py`; the exact pins; every rig machine's plan and real upgrade; the gate on the whole official list (glibc 2.43-9 and 385 other sources moved under every input's closure, so the earlier pass holds for the earlier view only; measured: 119 inputs in 2 h 4 min at two processors, against 93 in 2 h 54 min on 15 December; the camera plugin's two packages, whose published predecessors no longer solve in today's view, took r1214a's dated view as their baseline, which is the gate's designed path for a transition); the candidate's whole report (measured: 5 h 11 min at two processors, one for its first half hour; its summary against the last round's differed in one report-only line, a deb-multimedia build of a Debian package's data); the view in the official folder and the make-view default snapshot.
- At the hand-back Debian had moved again (08:10:59, 26 sources, none the edition ships): the lists, `debian-moved.py`, `gone-names.py`, `debian-users-unmet.py`, the exact pins and one plan-only machine took about ten minutes and showed only Debian's own lines (Node.js 24.24); the folder's view stays on the snapshot the gate was rehearsed on, and the official part makes its own view at its own minute (the README says so).
- A full upgrade is still the plan: a plain upgrade keeps back `libfaad2` on every machine (Debian's 2.12.0-2 needs deb-multimedia's new `libfaad3-0` and `libfaar0`) and, with the camera plugin, all of PipeWire.

### Small traps of the second day
- **The session's locale changes what tools print:** under pt_BR `gpgv` translates its status words (match the exit status, not "Good signature"), `readelf -d` prints "Biblioteca partilhada" (a NEEDED comparison by the English words matched nothing and looked equal), `comm` warns about order after a sort in another locale, `sha256sum -c` says "SUCESSO". Every evidence command runs under `LC_ALL=C`.
- **snapshot.debian.org answers with a redirect:** `curl -L`.
- **`metadata.py` under `python3 -I`** stops on ModuleNotFoundError for its sibling module (`-I` leaves the script's folder off `sys.path`): run it with `python3 -B`.
- **`build-from-lc-dsc.sh` names its container from the version with `+` as `-`:** `...-1-stereo3d14-lc1--amd64` has a double dash, and a watcher filtering on one dash recorded nothing; take the name from the script's own line.
- **A stage glob without the dbgsym:** `pipewire-bluez5-codec-aac_*` does not match `pipewire-bluez5-codec-aac-dbgsym_*`; count the built files against the stage's.
- **A check run of the metas into another folder** overwrote the round's own run times (`meta/started.txt`, `finished.txt`) and stopped at its record step on the round's scratch: a run into another `META_OUT` keeps its own times and scratch.
- **A rig chain that ends leaves its machine sleeping:** remove the container by name once its evidence is read.
- **The official start script's room setting and the gate's arguments:** with `ROUND_ROOT` set away from its default, `W` moved while `link-args.txt` still named the default folder for `--archive-evidence`; the start script now stops on that with the reason.
- **Two views fetched under the suite's two words:** `debian-moved.py` compares list files by name, and testing's lists fetched as `testing` against a view fetched as `forky` (the same suite) showed every source as gone (40657 changed, 106688 binaries gone). Fetch every view under the same word; the earlier view's file names say which.
- **`ls -l` prints the host's local time:** on a host whose zone is not UTC a queue file changed after the lane's last read showed a time hours earlier and looked older than that read. Read a file's time with `date -u -r FILE`.

## Lessons from the preparation after r1215a (queue row 1323, 22 December 2026)

The round's reason: accepted fixes had gone to two machines as hand-installed files on hold, and the repository still offered the older builds.

### A fix installed by hand while the repository offers the older one: the next update plans a downgrade
- **Symptom:** a machine runs accepted fixes installed from their stages with `dpkg` and held. The day the holds are released (or on a machine where nobody held them) a plain `apt-get upgrade` lists `Inst` lines that put the published, older builds back. Measured on a copy of one machine's real package state on 22 December: 13 packages held, 13 downgrades planned by the default solver, by the classic one and by a plain upgrade alike.
- **Cause:** the edition's origin is pinned at 1001. apt_preferences(5): a priority of 1000 or more "causes a version to be installed even if this constitutes a downgrade of the package". The installed local file has priority 100, so the published version is the candidate however old it is. The pin is right (it keeps our stack ours); the repository was late.
- **Fix:** publish. The round takes the stage's own files, never a rebuild under the same version string: two builds of one version differ in their hashes, and apt then lists the package again as an update to the same version. Compare the installed set's files with the pool by SHA-256 before the freeze.
- **The hold is a stopgap with a date:** the hand-over of a fix installed by hand names the round that will carry it. Until that round is online the hold stays.
- **Not every hold goes:** read who placed each one. Here a transcription program was held because the person runs its maker's newer release than our package, and vendors' packages were held by their owner; releasing "all holds" would have downgraded the first.
- **How it was found:** the main session read the plan of an ordinary update on the test machine before accepting it, and saw the older versions.

### Rehearse a machine's plan with its holds released, on its real state, without touching it
- Copy `/var/lib/dpkg/status` **and** `/var/lib/dpkg/arch` (without the second apt forgets the foreign architectures and the plan loses every i386 line), apt's lists, `extended_states` and the sources into a private folder; replace the edition's source by the published tree on disk; run `apt-get -s` as an ordinary user with `Dir::State`, `Dir::State::status`, `Dir::Cache` and `Dir::Etc::sourceparts` set to it and the machine's own pins left in force.
- Release a hold in the copy by changing `Status: hold ok installed` to `Status: install ok installed` for the names of the round only.
- Run it three times: holds kept (the control), holds released without the round (the red: the downgrades), holds released with the round's flat pool (no downgrade, no removal). A downgrade looks like any other `Inst` line in a simulation: compare the two versions on each line with `dpkg --compare-versions`, or read the summary's "downgraded" count.

### Packages kept back for days: ours or Debian's?
- **Symptom:** every published machine's full upgrade keeps 15 to 23 packages back, 15 on the rig's (Qt WebEngine and what shows web pages with it, Konqueror, re2, Arrow, ONNX Runtime, Firebird, dnsdist), and the classic solver would go on only by removing one edition package. It looks like a Debian transition to wait for.
- **Cause, one package of ours:** Marble's map window declares `qt6-webengine-private-abi (= 6.11.2)`, a versioned virtual that Debian's new WebEngine provides at `(= 6.140.0)`. WebEngine could not move without breaking it; the new abseil builds came in the same set through WebEngine; so one unrebuilt package held them all.
- **How to tell them apart:** first run the classic solver (`apt-get -s --solver internal dist-upgrade`): the edition package in its `Remv` lines is the one that blocks. Then list every relation of the published tree that no version, **real or provided**, in any index can meet. A check of names alone passes here (the virtual's name still exists), and so does a check of real versions; the provided version has to be read from `Provides: NAME (= VERSION)`. `check-exact-pins.py` reads provided versions and names this one, but only for `=` relations; run it against live Debian on the days between rounds too, not only on a candidate. Debian's own unfinished transitions show up as Debian packages with unmet relations, ours as edition packages.
- **Fix:** a rebuild of ours alone, in the binNMU form of [the PipeWire case above](#a-debian-library-transition-during-the-pause-a-published-source-of-ours-rebuilt-in-the-binnmu-form): the published source with one changelog entry; the changed relation is generated by the build.
- **`Remv` lines beside it:** the classic plan also removed two old Arrow generations. Measured: nothing installed depends on them, no archive carries them any more, and they ask for re2's old abseil name; they are leftovers of finished transitions.
- **Measured on a rig machine as published, 22 December:** without the round 15 packages kept back (default solver) or `marble-maps` removed (classic); with it, the **full** upgrade of both solvers plans 190 `Inst`, no `Remv`, nothing kept back, and a plain `apt-get upgrade` still keeps 32 back (those with a new dependency, the system metapackage among them): say "nothing kept back" of the full upgrade only. The real full upgrade ended with an empty audit and an empty second plan.
- **How it was found:** the order for the round brought the classic solver's plan of a published machine, with one edition package in its `Remv` lines; a script that reads every relation of the published tree against every version, real or provided, then named the one relation nothing meets.

### The rebuild passes its own gate and the round's gate stops on the package it replaces
- **Symptom:** `marble-maps: predecessor view=unqualified`, `predecessor failure is not exclusively outside the candidate set`, although Marble's build had ended with its link check passed. In the official run this ends the publication at the gate.
- **Cause:** the round's gate also solves the published predecessor. That one pins a versioned virtual name (`qt6-webengine-private-abi (= 6.11.2)`), which is exactly why it was rebuilt; the rule that sends such a predecessor to the publication-day view compared only the versions of packages called by that name, and no package is.
- **Fix:** in the toolkit (`lean/historical.py`, `offered_versions`): the versions a name is **provided** at count too, as Debian Policy 7.5 has it. A provide without a version, a version the publication day never offered and a name the round itself provides stay refusals.
- **How it was found:** the gate rehearsed on the round's own list with its own views, with `--collect-predecessor-stops`; read the log for `view=unqualified` in the first minutes instead of waiting for the end.

### One leftover library marked manual holds the whole transition on one machine
- **Symptom:** the rig's published machine upgrades whole, and one real machine, with the same round, still keeps 33 packages back with the default solver; the classic solver goes on, with four removals.
- **Cause:** an old runtime library (`libarrow2300`) carried the mark "installed by hand". Nothing needs it and no archive has it, but it asks for the old re2, and apt 3's default solver never removes a package the person asked for, so everything that needs the new re2 waits.
- **Fix:** on that machine `apt-mark auto libarrow2300`, then the full upgrade. Proved in the private copy by changing that one line of `extended_states` and nothing else: 70 upgraded, 10 new, the four Arrow leftovers removed, one vendor package on hold.
- **How it was found:** the plan of the station's own copied state was compared with the rig machine's: 33 kept back against none, same round, same index. The classic plan's `Remv` lines gave four names, `apt-mark showmanual` answered for one of them, and changing that one mark in the copy moved the whole set.

### A fix installed by hand takes the developer packages of its source away
- **Symptom:** after the runtime files of KWin and the stereo layer were installed from their stages, a machine with the operating system developer's role had lost `kwin-dev`, four `libstereo-*-dev` and the role task itself. The round upgrades the machine without a complaint and does not bring them back.
- **Cause:** a `-dev` package depends on its library at the exact version. apt, given only the runtime files, removes what no longer fits, and says so only in its `REMOVED` lines.
- **Fix:** list the installed packages of the same source first (`dpkg-query -W -f='${source:Package} ${Package}\n'`), install every one of them from the stage in the same command, and stop when the plan has a `Remv` line. Where it already happened, installing the role task again is the advice; it was not run as a row of the rig.
- **How it was found:** the held machine's autoremove list after the round had 17 names where the plain published machine's had 2.

### After fixes installed by hand, `apt autoremove` takes what a developer works with
- **Warning:** on such a machine no `apt autoremove`, and no "remove the packages no longer needed", before the role task is back. Its list named 17 packages, among them `sparky-stereo-skills`, `sparky-stereo-skills-engine`, `libstereo-declare-dev`, `libavcodec-dev`, `mesa-common-dev`, `libgbm-dev` and `libdrm-dev`.
- **Cause:** those packages came in as dependencies of the role task and carry the mark "automatic"; the task went with the `-dev` packages (the trap above), so nothing asks for them any more, and the full upgrade ends without a word about it.
- **Fix:** in the hand-over's steps the role task comes first, then the holds, then the upgrade, and the names an autoremove would take are printed there, so a person recognises them.
- **How it was found:** the second reader compared the two rigs' autoremove lists; the preparation had measured the list and written it only into the skill, not into the steps the person follows.

### A published base for the rig when today's Debian no longer installs the published edition
- **Symptom:** the machine "as published" cannot be built any more: the published package that needs the rebuild is uninstallable on today's Debian, so the base either fails or silently lacks the package under test.
- **Cause:** the published tree was complete on the day it went online; Debian testing moved a versioned virtual that one of its packages pins, and testing keeps no older version beside the new one.
- **Fix:** build the base from the snapshot of the day the published round went online, at the normal priority, with the live mirror listed too but pinned at 90; apt files a version found in both archives once and can fetch it from the fast mirror. Then remove the snapshot source and plan against live Debian, as a person's machine does.
- **How it was found:** the published tree's relations read against that morning's lists named `marble-maps`, one of the packages the rig's list installs, before the first rig was built.

### Sources overtaken before the last round stay invisible to a two-date comparison
- **Symptom:** `debian-moved.py` compares the lists of two dates; a source of ours that Debian passed before the first date never appears again, whatever its age.
- **Cause:** the script asks what moved between two days, not what is behind; each round's first date is the last round's view, so what that round left behind is outside every later window.
- **Fix:** also compare every source of the published tree with every archive's current index by version alone, each time, and put the list in the hand-back. The first run named 60 rows for 316 sources.
- **How it was found:** a library Debian had moved weeks earlier was missing from the list of moved sources although our build of it was older than testing's.

### Small traps of this round
- **A gate rehearsal that stays at one package at a time after `docker update --cpus 4`:** `lean/parallel.py` reads the container's `cpu.max` once, when it starts, and makes that many workers. Start the gate with the processors it shall have (`GATE_CPUS`) and let the other containers take the smaller share, since those can be raised later. Found in the gate's log, which went on one package at a time after the update, and then in the source, by searching for where the number of workers is set. With one worker, on a station four lanes shared, 119 packages took 6 h 28 min; round r1215a's rehearsal of 119 took 2 h 4 min with two.
- **A rebuild that compiles for forty minutes and dies in the link gate on "Connection reset by peer":** the gate inside the package's own build downloads its universe, and one reset ends the build. `build-from-lc-dsc.sh` wants an empty output folder, so the cache cannot be laid there first: start the build, wait until `OUT/link-scratch` exists, then copy the verified downloads of earlier gates into `OUT/link-scratch/sha256`. The gate checks every file's hash again. Found in the failed build's own log: the compile had ended, and the last lines named a download. The build is run again whole, never finished by hand: its record describes one run.
- **A stage's package without its buildinfo and changes** (built by its recipe's own script): the receipts are made by a rebuild from the stage's own `.dsc` with `tools/publication-reconcile/requalify-script.sh`, which refuses unless every payload member and control is equal. The `.deb` then differs from the stage's in file times only: say so, since its hash is no longer the one the review names. Found by the closure check, which wants every file a `.dsc`, a `.changes` and a `.buildinfo` name.
- **A source that also builds a binary its review keeps out of the pool:** the take list is written per source, so the exclusion needs its own table by source and binary, the companion package included; a check of the pool for the name closes it. The order named the program; the take list by source had no way to leave it out, which showed when the list was written.
- **A program's sentence "50 % on NOAA's map"** is reported by `translations-parity.py` as a lost format code: it reads `% o` as printf's flag and conversion. Read the string before calling a language faulty; compare with the published build's rows, and only what is new counts. Found by opening the reported string in the catalogue.
- **Two disks, neither with the room of one:** the gate's scratch is reached by symbolic links, so it may stand on another disk than the publish folder; the base copy, the publish folder and the new tree must share one (the pool is hard-linked). Give the two roots their own variables and their own room checks. Found by reading the start script's one room figure beside `df` before the start.

### A package whose review owes its translations is taken because its stage is whole
- **Symptom:** the round's cohort carries an app center and a hardware program whose newest sentences are English in all nine other languages, though the reviewed translations have lain ready for four days in another row's folder. The closure, the gate, the installability report and the two translation checks were all green.
- **Cause:** the order named the versions, and the preparation read each row's review for "accepted" and not for "owed". `translations-parity.py` reports a sentence only when some other language has it; `translations-shipped.py` reads patches, and these programs are sources of our own.
- **Fix:** beside every taken row write what its review and its follow-up rows still owe; a row that owes sentences waits for the successor that carries them, or the exception is written down by who may give it. Here the successors were built in the round and replaced the ordered versions, each superseded version named.
- **How it was found:** a second reader opened each package's language files and compared them with the English one.

### Sentences that are English everywhere: the check, and what it cannot see
- **What it does:** for every package of the cohort, read from the built `.deb` files: each sentence of the JSON sets, the shell `LOCALn=` files, the gettext and Qt catalogues and the journal catalogues that is byte-equal to English, or absent, in all nine languages; a set with no file for a language is a fault of its own. A list of allowed entries carries a reason beside each (a proper name, a credit line, a terminal's help), a stale entry is a fault, and an entry that says OWED keeps the run red.
- **Run it red first:** on the predecessors it has to name the sentences already known. Here it named the thirteen, then four of a third package and six of a fourth that nobody had looked for.
- **What it cannot see:** a sentence in compiled code or QML that no patch line passes to a translation call; keys of `.desktop`, `.policy` and `.notifyrc` files (it counts them and says so); a wrong translation; one English word inside a translated sentence. It first missed a sentence that Marble's Qt front end passes to `tr()`, since only `i18n()` calls and `.mo` files were read: list the source's own ways of marking a sentence before trusting a green.
- **How it was found:** no check of the round compared a language file with the English one for a source of our own.

### A catalogue patch in the tree that no source's series names
- **Symptom:** a patch with reviewed translations stands in the build tree for a month, the receivers' table names the package, and `msgunfmt` finds none of its sentences in the published `.mo` or `.qm` files.
- **Cause:** the patch was written for a generation that stayed a recipe. The next generation was started from the published source, whose `debian/patches/series` never had it.
- **Fix:** append the patch to the series in the next rebuild, and prove it on the built package by the program's own lookup in every language, never by finding the sentence in some `.mo` file (the next section is what that cost here).
- **How it was found:** `grep` for the patch's file name in the `series` of every published generation of that source: no hit.

### The catalogue holds the translation and the program still shows English: the wrong domain
- **Symptom:** `msgunfmt` finds "Stereo 3D" translated in the package's `marble.mo` in nine languages, the round's check is green, and the button of Marble Maps is English in every one of them.
- **Cause:** gettext looks in one catalogue only, the one of the domain the program sets. Marble Maps calls `KLocalizedString::setApplicationDomain("marble-maps")`; the patch had put the entry into `po/LANG/marble.po`, the domain of another program of the same source. The check merged all the catalogues of a source, so it accepted a sentence its program cannot find.
- **Fix:** put the entry into the catalogue of the program's domain. Read the domain from the source, never from the package's name: `setApplicationDomain`, `TRANSLATION_DOMAIN`, `textdomain`, the domain argument of `i18nd`, the module name of a System Settings page. Then ask as the program asks: that domain, that context, a generated UTF-8 locale per language (never C or C.UTF-8, where gettext translates nothing), and compare the answer with the reviewed text and with the English.
- **The check now:** `english-everywhere.py` looks each sentence up in the domain of the code that shows it, and says `NODOMAIN` where it cannot tell the domain, instead of passing. Its red is kept on the faulty build, its green on the next one.
- **How it was found:** a second reader ran the lookup in three languages for a claim that rested on a listing.

### The round's stage owes translations that no row's note lists
- **Symptom:** a fix that passed on both test machines is staged and accepted; six of its sentences are English in all nine other languages; neither its report nor its review says so.
- **Cause:** the fix was urgent and its rows measured the fault. No step of a row compares the package's sentences with its catalogues, and the round trusts the row's note.
- **Fix:** run the whole-cohort check at the start of the preparation, before anything is built on the stage. What it names gets a successor that changes catalogues, changelog and version only, made in two turns. First the sheet: each text traced to the line that shows it, each term as the shipped catalogues already say it, a draft. Then readers who did not draft it, one of them by translating back; their strings are taken out of their reports by a script, never retyped, and the script writes for each string who decided it.
- **How it was found:** by the check, written only for the second pass of the preparation, after the stage had been taken.

### A whole script on the check's allow list hides every later sentence of it
- **Symptom:** a new English sentence in a script is not reported, because the list allows that script "as a log's own words".
- **Cause:** the entry names a file. Five phrases of the same file reached a person all along, inside translated sentences, as arguments.
- **Fix:** one entry per sentence with its own reason, written by a script from the check's rows; the check refuses an entry that names a file, reports an entry nothing uses, and has a word of its own (`LATER`, with the row that owes it) for what the published version already says.
- **How it was found:** a reader planted an `echo` in an allowed script and the check stayed green.

### A build in a container changes the station's kernel settings
- **Symptom:** `/proc/sys/kernel/core_pattern` of the machine that builds is `core`, though its own settings hand crashes to the journal's collector; from that minute no crash of any program is recorded.
- **Cause:** a build brings in `procps`, whose maintainer script applies every `sysctl.d` file. Docker mounts `/proc/sys` read-only, but a launcher that gives the link gate its nested sandbox (`--security-opt systempaths=unconfined`) leaves it writable for root, and `kernel.core_pattern` belongs to the whole machine.
- **Fix:** root never holds the open paths: [the build launcher and the host](the-build-launcher-and-the-host.md) gives them to the build user's own container alone. `-e container=docker`, which every launcher also passes, is the interim guard: `procps` skips the settings when the first process carries that word, and another package's script need not ask. Prove it at each build: the container's `/var/log/apt/term.log` sets up `procps` and does not hold "Applying updated sysctl configuration", and `core_pattern` on the station reads the same before and after. A before-and-after reading of a value counts only when the value was right beforehand: on a station that already reads `core` the two readings are equal whatever the build did, and the log is the proof.
- **How it was found:** the station's value differed from its files; the scripts of `procps` named the condition, and one container's start time matched the change.

### Two sources for one set of binaries in a stage folder
- **Symptom:** a closure folder holds `NAME_V.dsc` and `NAME_V+lc1.dsc`; only the second has binaries, and the official part would publish both.
- **Cause:** the recipe writes the authored source beside the Lean Code source made from it, and the official part links every `.dsc` it finds in a stage folder.
- **Fix:** list the authored pair in the round's `exclude-source-files.txt`, the list the official part reads; the published source stays the one the binaries name. Prove it by running the official part's own source step on a copy of the folder, with and without the list.
- **How it was found:** a reader counted the sources of each folder.

### A README whose rename does not reach a script beside the folder
- **Symptom:** the round's folder is renamed by the README's own words, and the README's next step stops on a folder that no longer exists.
- **Cause:** the substitution runs inside the folder; the script that makes the view stood outside it and carried the round's name in two paths.
- **Fix:** such a script takes the folder as an argument, reads the name from it, and refuses when the folder's content names another round. Prove it: copy the folder, rename the copy with the README's lines as they are printed, run the next step on it.
- **How it was found:** a reader followed the steps in order with another name in mind.

### An installability run that stops recording and goes on for hours
- **Symptom:** `check-installable.py` keeps asking apt about later packages, but a package known to be refused left no file under `report/apt`.
- **Cause:** the tool gives one question 300 seconds. On a machine at load 60 one took longer; the exception is raised in the loop that records the answers, and it surfaces only after every queued question has ended.
- **Fix:** run it through a wrapper that lengthens the time limits (the lane's `check-installable-patient.py`), and after the first quarter of the run look for a refusal you expect. The profile without NVIDIA's archive, asked of every package, decides who is refused; the second profile is then needed only for the names the first refused.
- **How it was found:** the run had passed `marble-maps` in the alphabet and recorded nothing for it, while the same question asked by hand in its container was refused.
- **Related:** a shell script edited in place while bash is still running it continues at the wrong byte: two rig chains lost their last line that way. Write the new version beside it and rename it over.

## Lessons from the preparation after r1223a (24 December 2026)

The round's reason: Debian testing had rebuilt thirteen of our sources at the same upstream version and moved dpkg to a new one, and accepted fixes were waiting in their stages.
How the sources were carried is in [rebasing a staged recipe](rebasing-a-staged-recipe.md#many-sources-following-debians-new-revisions-in-one-round); this section is about the round around them.

### A package that leaves the repository: nothing in the round takes it out by itself
- **Symptom:** Debian's own package now carries the fix ours was built for. The round leaves ours out of its cohort, and ours is still published after it.
- **Cause:** the new tree starts as a copy of the published one, and `publish-tree.sh` keeps the newest build of every name it finds there. A source nobody rebuilds stays for ever, and the pin of 1001 keeps every machine on it.
- **Fix, three places together:**
  1. the files leave the round's sources and the new tree before `publish-tree.sh` runs: `retire-from-base.txt`, one path below `pool/` per line, read by the first official part, which refuses a line that is not a file of the base;
  2. the candidate tree the pins are generated from is made without them, so Debian's build of that name is no longer blocked at −1;
  3. the second official part stops on any package name that leaves, so its `ALLOWED_GONE` carries exactly those names.
- **Measure what a machine does:** it takes two upgrades. The machine still has the published pins while it makes the first one, so its plan says nothing about the retired name; that upgrade installs the new pins, and the next one moves the package to Debian's build. A rehearsal that stops at the first upgrade proves nothing about the retirement: run the second for real too, and read a third plan as empty. Rehearse once with the retired package's HR companion installed: it names no version of its package, so it stays as text without a source, and nothing is removed.
- **In a rehearsal the candidate tree replaces the published one as the edition's source.** With both in apt's sources, the published tree still offers the retired package at 1001, and the plan shows no move at all.
- **How it was found:** the script that builds the tree was read for the place where an unselected old binary leaves; there is one for superseded kernels, by name, and none for anything else.

### The survey shows retirements nobody ordered
- **Symptom:** the survey lists a source as one Debian revision behind, like the thirteen others.
- **Cause:** the package was ours only until Debian finished a library transition, and its recipe says when it goes: when Debian's own build accepts the library we ship. That had happened.
- **Fix:** before rebuilding a row of the survey, read its recipe for the reason it exists ([a fork Debian overtook](a-fork-debian-overtook.md)). Where the condition is met, compare Debian's `Depends` with what we ship and retire it.
- **How it was found:** its recipe carries no patch of ours and names the library it was rebuilt for; Debian's new `Depends` asked for that version. Its two sister sources, rebuilt for the same reason, stay: Debian's builds of those still ask for the old one.

### A stage's fixes on a Debian revision the round leaves behind
- **Symptom:** an accepted stage is a whole source closure, and its package cannot be taken: Debian moved the same source, and our successor starts from the older published generation.
- **Fix:** the stage's own source, not the published one, is what is carried onto Debian's new revision, so its patches come along; the stage goes into the table as carried, with the new version beside it. For a source two pieces of work changed, list the generations of every stage first: here the newest accepted one was two above the one first named for the round, built on it.
- **How it was found:** the inventory lists every staged generation of a source beside the published one.

### The official part's first script belongs to whoever publishes
A change to it goes into the round's folder as a patch, with a check in the round's own start script that refuses to begin while the patch is missing.
The preparer runs the changed lines alone, taken out of the patched file by `sed`, on the published tree with links only: green with the list, red with a line that names no file.

### A published program stops installing between two reads of testing's index
- **Symptom:** the morning's report on the published tree names no fault of ours; the afternoon's index checks name one more package nothing can meet (KiCad, `Depends: libnng1 (>= 1.12.4)`).
- **Cause:** a library transition reached testing in between: `nng` 1.12.4 left with `libnng1`, and 2.1.0 brought `libnng2`. Machines that have the program keep the old library; a new installation cannot have it.
- **Fix:** the program needs a rebuild against the new library, in this round or first in the next one. Ask the solver for that one name on the new lists and hand its lines over. A task that only recommends the program still installs, without it, and says nothing.
- **How it was found:** the long installability report reads one index for its whole run of many hours. The three index checks (`gone-names`, `versioned-unmet`, `debian-users-unmet`) take a minute, so they are repeated on the published tree and on the candidate at every new index.

### The sentence check on rebuilt Debian sources
- **Symptom:** the check for sentences left in English is red with thousands of rows as soon as dpkg or Qt is in the cohort.
- **Cause:** it reads a source with no Debian series of its own as ours, so every upstream sentence without all nine languages counts.
- **Fix:** run it on the published versions of the same sources too, and compare the rows: what matters is a row only the rebuild has. All 51 such rows were dpkg 1.23.12's own new sentences.
- **How it was found:** the same check on the published versions gave 4871 rows where the rebuild gave 4910, so the thousands were not the rebuild's.

### Read the note the last round left
`round-next/ROUND/AFTER-THE-ROUND.md` is written after the round, so no prepared README can know it: here it raised the room for the gate's scratch from 60 to 70 GB.

## Lessons from the repair round of 29 December 2026

The round's reason: an outside archive had dropped a library one of our published plugins names, so a new installation could no longer have that plugin or the about 300 packages that reach it; a second published package pinned a private interface of a library Debian had since moved.
The round carried the rebuilds of both and one unrelated fix: 106 packages of three sources.

### The gate stops a repair on the broken package it replaces
- **Symptom:** an hour and twenty minutes into the first official part: `release blocked: 7 uncovered predecessor eligibility stops after 35 inputs`. Six inputs say `predecessor does not solve in the dated/mixed view`, one says `predecessor failure is not exclusively outside the candidate set`. Nothing was signed.
- **Cause:** the check compares each new package with the published one it replaces, so it installs the published one first, in today's archives and in the archives of the day the previous round went out. A package that could be installed in neither has no baseline. The rule that recognises this case counted a library name as present whatever its version: Debian still offered the dropped library under the same name at a lower version, which does not meet `(>= 1:4.3)`, and the pinned interface was provided at another version (`Provides: NAME (= VERSION)`, Debian Policy 7.5).
- **Fix:** in the toolkit, never in the round. The rule reads versions; the path from the asked package to the unmet relation may pass a package of an outside archive only where the solver has no choice about it (one provider, the same single version in both views); the unmet relation must belong to one of our published packages that has a successor in the round; and APT's own terminal must name that relation in both views. The limits are in the toolkit's `archive.md`, section "A published predecessor already uninstallable at publication".
- **What the fix must not lose:** without a baseline the check still reads the published package's own files. A stereo call the rebuild lost is a finding, and a library or a dependency it no longer names is a note. The first form of the fix skipped that comparison; a second reader found it.
- **How it was found:** each stop's record in `predecessor-stops.json` keeps every solver attempt; then every version of the two names, read from the signed `Packages` files of the last three rounds' views.

### "At its publication" is the previous round's publication
The summary line says `published predecessor not installable at its publication`.
A build carried unchanged through three rounds was installable when it was first published; the archives changed under it later.
Write "when the previous round was published" in a report, and never "it could never be installed".

### Rehearse the predecessor check before the tree is built
A round that repairs a published package nobody can install is exactly the round this check stops, and the stop comes after the tree, the source closure and hours of other inputs.
- Run `publish-tree.sh`'s own first step alone to get `selection.tsv`, the newest version of each package, and take the siblings and the new packages from it.
- **Symptom of the shortcut:** with every file of the source folder as siblings, the check ends in a minute with `conflicting supplied package: NAME; provide one authoritative edition snapshot`, which says nothing about the rule: the folder holds the old and the new version of each package.
- Give it the round's own arguments, with only the archive evidence folder moved, and the published tree's index as the previous list.
- Count the passes from each input's `predecessor view=` line and the last line `archive-qualified link check passed for N packages`; with `--collect-predecessor-stops` a stop is printed and the run goes on.
- Seven inputs took eight minutes. The official part had taken an hour and twenty minutes to reach the same answer.

### A second reader for a change to the gate
The first form of the fix passed its own tests, the whole suite and six of the seven inputs.
A reader who had not written it found that the seventh reaches the broken plugin through one of Debian's libraries, where the walk ended, and that the new branch skipped a comparison the old one made.
Both were then shown by a test that fails on the first form.
A change to a rule of the gate gets that reading before it merges, and the rehearsal on the round's inputs runs from the final commit.

### The archive view is made again when the round starts again
Debian testing published a new index while the first part ran.
The second start uses a view at the newer snapshot, and the difference between the two indexes is read by name first: which sources moved, which names left, and whether any of them is one the edition publishes or one the cohort was rebuilt against.

## Lessons from the preparation after r1231a (1 January 2027)

A round made only of stages accepted on different days: nineteen sources on Debian's new versions, a Mesa series, a program with its model packages and one helper package. None of them had met the others, and each had been built against another day's Debian index.

### Each stage is qualified again, against live Debian and against the others
- **Recipe, in this order:** the published tree's installability report and its index checks (`gone-names.py`, `versioned-unmet.py`, `debian-users-unmet.py`, `check-exact-pins.py`) before anything of the round is touched, so every later red has a known start; each stage copied by reading and checked as a source closure; one pool of all of them with the metapackages and the regenerated pins; the same checks on the candidate tree; the link gate on the one official input list; one upgrade that installs all of it in a single transaction.
- **What the comparison must show:** the candidate's list is the published list without the rows the round repairs, and nothing new. Here nine relation groups nothing could meet became seven, and the two that went are the two repairs.
- **A succession the changelog cannot show:** a source that follows Debian's new revision starts from Debian's changelog, so a check that looks for our last entry in it fails for a healthy successor. The proof is then another one: the version sorts above, the recipe folder at the recorded commit equals main's (the commits were merged squashed), and every patch that left has its fate in the stage's own review.
- **How it was found:** the changelog method was green for six sources of twenty-three and red for seventeen that were all sound.

### A library that changes its name keeps the old package while another archive needs it
- **Symptom:** `libabsl20260817` enters, nothing of ours depends on `libabsl20260526` any more, and the list of names that leave looks ready.
- **Cause:** a package of another archive the edition carries in its sources (SparkyLinux) still depends on the old library, and Debian no longer has it.
- **Fix:** before a name is retired, every index a person's machine reads is asked who depends on it, not only the edition's own. Here the old library stays and no name leaves.
- **How it was found:** a script that lists each published binary of a taken source with no successor, then every reader of it in all the indexes.

### A helper package that one stage carries and the round builds again
- **Symptom:** a stage holds its own build of `sparky-stereo-apt`, and the round needs one with the pins of the whole cohort. Two builds of one package, each with something the other lacks.
- **Fix:** the round builds it from the committed tree at a version above the stage's, and the stage's build stays out of the pool. What proves that nothing was lost is the comparison with the stage's build, member by member, maintainer scripts included: here only the generated list, its sums and the version differ. Then the repair the stage was accepted for is run again with the round's own build.
- **A committed list can lag the published tree:** the last rounds published names (a kernel build, a module) that the committed list did not hold yet. Regenerate it over the published tree plus the cohort, never by adding the cohort's names to the committed file.

### A version number with a queue number in it loses to the next round
- **Symptom:** round versions written `DATE.ROW` sort by the row's number on one day, and the next preparation of the same day starts under it.
- **Fix:** `DATE.1`, then `.2`. Check it with `dpkg --compare-versions` against the published one and every staged one.

### A package only one solver removes, or only one keeps back
- **Symptom:** the same machine, the same candidate: apt's default solver plans 189 `Inst` and two `Remv` (`libclc-21`, `libclc-21-dev`), the classic one 179 `Inst`, no `Remv` and `mesa-opencl-icd` kept back.
- **Cause:** the new Mesa moves from LLVM 21 to 22, and Debian's `libclc-22` cannot stand beside `libclc-21`. The default solver lets the old one go with its only user's upgrade; the classic one will not remove a package for it. On another set of installed packages the classic solver removed `mesa-opencl-icd` instead: its answer depends on the machine.
- **How the plan is read:** the default, the classic (`-o APT::Solver=internal`) and the plain `upgrade`, each with its `Inst`, `Remv` and kept-back lines. Each `Remv` is measured on the machine before the upgrade: its files, who depends on it, which ELF file outside it needs its libraries, whether a person asked for it. A package one solver keeps back gets the command that carries it (`apt-get -o APT::Solver=internal full-upgrade mesa-opencl-icd`), simulated too.
- **The classic solver's answer also depends on Debian's index of the hour:** the same machine and the same candidate kept `mesa-opencl-icd` back on the index of 14:09 and removed it, with `libclc-21`, on the index of 20:23, where no package of Mesa or LLVM had moved. Plan with the earlier lists in the same hour before a new `Remv` is laid on the packages that joined.
- **"0 to remove" alone hides it:** the classic plan says 0 to remove, and it is the plan that leaves a package behind.
- **How it was found:** the two plans of one machine side by side; the earlier record for the same package, from another machine, said "removed".

#### The update through the default front end is a row of its own
Discover updates through PackageKit, and nothing in apt's own plans says which answer its back end gives.
- **Recipe:** in the rehearsed machine, on the round's final lists: `dbus-daemon --system --fork`, then `/usr/libexec/packagekitd` in the background, then `pkgcli list-updates` and `pkgcli update` answered with "n".
  The plan stands under "The following packages have to be installed", "have to be removed" and "have to be updated", and the run ends with "user declined simulation" and exit 5.
- **What it showed here:** the back end gave the default solver's answer: `libclc-22` and `libclc-22-dev` installed, `libclc-21` and `libclc-21-dev` removed, `mesa-opencl-icd` updated.
  The classic solver's plan, which leaves or removes `mesa-opencl-icd`, is then one a person reaches only by asking for that solver.
- **Whose answer it is:** read the relations of the archive's own build of the same version beside ours (`apt-cache show`).
  Debian's `mesa-opencl-icd` 26.3.3-1 has the same `Depends`, so the classic solver's answer comes from Debian's `libclc` packages and not from the rebuild.
- **Trap: the client has another name.**
  PackageKit 1.4 ships `pkgcli`; `pkcon` is gone.
  A script that still calls `pkcon` ends every call with 127 and leaves empty result files, and a row that only looks for removal lines in them passes.
  Print and read the exit of each call.
- **How it was found:** the first run of the row printed three times `rc=127`.

### A repair is shown red on the published tree first, on the machine it is for
- **A new system:** a bare container with the edition's sources and pins is asked for each program with both solvers on the published tree (exit 100, the missing library named), then on the candidate, then the program is really installed and started for its version.
- **A joint removal:** the published packages are installed and purged together (apt's exit 100), then the same machine is upgraded to the candidate and purged (exit 0). Read the exit of the purge itself: packages that stop at their own question in a container (a licence nobody answers) already make the installation end with 100, and that is another fault than the one under test.

### The published machine for the rig is moved, not built again
- **Recipe:** the last preparation's committed base, moved by a full upgrade to the last published round on the Debian snapshot of the day before it, then the packages of the cohort it does not hold, installed from the published tree. That is the road a person's machine took, and it takes half an hour instead of several.
- **Trap: a program that no longer installs fresh has to be on the base.** KiCad and OpenSCAD need libraries Debian dropped weeks ago: a second, earlier snapshot source for those libraries, taken away before the base is committed.
- **Trap: a snapshot's timestamp must be exact.** A rounded one is redirected for the indexes and answers 404 for some files; apt then exits 100 and ignores all the new indexes, and the next upgrade looks healthy against old ones. Take the timestamp from snapshot.debian.org's own list and read the update's exit before the upgrade.
- **Trap: `libxnvctrl0` has no candidate on a machine without an NVIDIA driver lock**, so VTK's Python module and everything else that reaches OpenMPI's `libhwloc-plugins` cannot be installed there. The installability report does not show it, because its profiles install the lock. The rig allows the library while the base is built and takes the allowance away; on a person's machine it is a fault of the edition's preferences.

### A newer build of a source is accepted while the long checks run
- **Symptom:** the link gate and the installability report are hours into the cohort when a successor of one source is accepted, with a second package it depends on.
- **Fix:** the running checks are left alone. The successor gets its own copy of the closure, a second pool and candidate tree that differ only in it, and a second pair of lists beside the first, sorted the same way (`LC_ALL=C sort`), so that a plain `diff` shows the swapped files and nothing else. Then only what the long checks would have said of those packages is run: the link gate on them with the siblings swapped too, their install requests in every profile, and the upgrade plan of the same machine, read beside the first plan line by line.
- **Trap: the second plan differs by more than the swap.** Debian's index moved between the two plans and five AppStream packages came in. Read each line's origin before blaming the swap.
- **What it cost:** five packages took 27 minutes in the gate and nine in the report, against almost six hours for the whole gate.

### A stage joins the prepared round after its long checks ran
A browser with its compositor and its shared library, 35 packages of three sources, came in when the link gate (six hours) and the installability report (seven) had ended.

- **Recipe, in this order:** the closures, the successions and the file comparison as for any stage; a third pool and candidate tree from the last pair's own take list plus the new closures; the generated list and the metapackages asked again; a third pair of lists; the gate and the install rows for what has to be judged now; the plans of one machine with the last pair and with the new one in the same hour; the real upgrade and one real start with the final lists. The long checks are not started again.
- **Which verdicts are carried is decided by bytes and by links, not by judgement.** Each input of the official list falls in one of four groups: the same bytes an earlier gate read and no tie to the added set (carried: here 165 of 252); added now; tied to the added set; made again for it (the metapackages). A tie is an ELF `NEEDED` on a library the set provides, or a relation field that names one of its packages: read both from the packages themselves. Here one cohort package linked against the library (`qemu-system-gui`) and three named the compositor in `Breaks`; all four were judged again.
- **Packages of the published tree that link against the set are no input of the gate.** Nobody judges them unless it is asked: compare the exported symbols of each library, old and new, and look for every symbol that left among the undefined ones of its users. Here one C++ function of the compositor's library changed its arguments, and its one outside user, a KWin plug-in, does not call it. Ask for the install rows of all those users too, on both trees.
- **Metapackages change although the list does not.** The list of the edition's own builds holds names, so a set with no new name leaves it byte for byte the same. The metapackages hold floors: two of them named the published compositor and library. They are made again under the next version, never under the version already handed back.
- **Keep every pair of lists.** The pair in use is a copy of the newest named folder; the older folders stay untouched, with the metapackages they name, so going back is a copy and a seal.

#### Trap: a pool script with a default takes the old list
- **Symptom:** the generated list, the metapackages and the comparison all came out equal with and without the added set, which was the hoped answer.
- **Cause:** the script that makes the pool read the first pair's take list by default; the new pair's own list was never opened. Every later result was a comparison of the old pool with itself.
- **Fix:** the take list follows the pair's folder, and the script is told a few packages with their versions it must find in the finished index, and stops without them. Plant one unknown name in a copy of the index too: the generator has to answer with another list.
- **How it was found:** the new metapackages' floors still named the old compositor. A result that is equal because nothing was compared looks exactly like a good one.

#### Trap: the rehearsed machine does not have the program
- **Symptom:** the plan with the browser set is clean and has no `Inst` line for the browser.
- **Cause:** the machine was built without recommended packages, and the browser, the image viewer and the players are recommended ones.
- **Fix:** before any plan, install the published generation of every added package and of every program tied to the set (here 39 names, 470 packages with what they need), then plan without the round, with the last pair and with the new one. Look for the `Inst` line of each added package before reading the totals.
- **How it was found:** the line-by-line difference of the two plans, read for the one name the work was about.

#### The real upgrade is repeated with the final lists, and one program is really started
- **Recipe:** the same completed machine; the browser started before the upgrade (the published generation, as the control) and after it; each time a virtual compositor as an ordinary user, the browser on a local page, the container off every network. The page itself answers a small server on the container's loopback after two animation frames, with its visibility, its size and one pixel it drew, and the compositor's own window list must hold the window with the page's title. A process that is alive proves neither.
- **The exit code is read from apt, not from the chain.** The step that runs the upgrade also collects evidence and ends with 0; the chain has to look for apt's own code before it calls the run good.
- **What this cannot show:** a graphics card, two eyes on a screen, the browser's sandbox with user namespaces, sound. Say so beside the result.

#### Trap: Debian publishes while the added set is being judged
- **Symptom:** the second plan of one machine has six more lines than the first, none of them the set's.
- **Fix:** read the `Date` of testing's `InRelease` beside every plan, list what moved by name over the candidate tree, run the index checks on the new lists, make the archive view again at the snapshot whose `InRelease` has the live one's sum, and repeat the short gate and the install rows of the set on it. They are short because only the set and its ties are in them.
- **How it was found:** `chrony` and ICU in the difference of two plans that should have been equal.

#### Trap: the host's crash list stays empty for a container
- **Symptom:** the crash list read after the start holds nothing, as hoped.
- **Cause:** the rig's containers run with a core limit of 1, which makes the kernel drop the dump before any handler sees it. A process killed on purpose inside the container did not appear in the list either.
- **Fix:** run the whole session under `strace -f --seccomp-bpf -qq -e trace=exit_group -e signal=SIGSEGV,SIGABRT,SIGBUS,SIGILL,SIGFPE,SIGTRAP`, end one process inside the same session with SIGSEGV, and demand exactly that one in the log. strace is unpacked beside the system, so no package of the machine changes. The browser's own crash records in its profile are read too.
- **How it was found:** the planted crash. An empty list without one is not evidence.

#### Trap: an upgrade ends with 100 on a download that has nothing to do with the round's packages
- **Symptom:** every package stands at its new version, the second plans are empty, and apt ended with 100: two packages are left unconfigured.
- **Cause:** `flightgear-data-installer` fetches 1.75 GiB from SourceForge while it is configured, and one connection timed out. It said so and kept the part it had.
- **Fix:** `dpkg --configure -a` continued the download and ended with 0. Keep both facts, and run the whole upgrade once more for a clean exit code: a repaired 100 is not a 0.
- **How it was found:** `dpkg --audit` names the two packages, and the log above them holds the installer's own sentence.

### The image of the pre-round checks is set by one script only
- **Symptom:** the first part passes the pre-round checks, and the step that adds a package later stops with `pre-round-checks: image ... is missing`.
- **Cause:** the round's own start script exports `PRE_ROUND_IMAGE`; the add and resume scripts call the checks without it and get the default, an image that is gone.
- **Fix:** export `PRE_ROUND_IMAGE` by hand before the add or resume script, name the image in the round's README, and keep it until the first part has run.
- **How it was found:** each script that calls the checks was read for the variable; only the start script sets it.
