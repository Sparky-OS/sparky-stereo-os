# A red CI on the project's own branch: read it, repair it, offer the repair as its own pull request

Written on 2026-12-15 from ORDER 860 (MetaversalCorp/Halogen, whose GitHub Actions failed on its own `master` while our change waited behind it).
Use it when a change of ours cannot show a green CI because the project's default branch is already red, or when a fork's run is red and nobody knows whether the change or the branch did it.
The general rules are in [upstream-outreach](../SKILL.md) and [search-upstream-first](../../search-upstream-first/SKILL.md); this page is the order of work and the traps.

## Working recipe

1. **Read upstream's own run before blaming your change.**
   - The runs on the default branch: `gh api "repos/OWNER/REPO/actions/runs?event=push&per_page=100" --paginate -q '.workflow_runs[]|[.id,.head_sha[:7],.head_branch,.conclusion,.created_at[:10]]|@tsv'`.
     The last green run and the first red one name the commit between them.
   - One run's jobs and times: `gh run view RUN -R OWNER/REPO --json jobs -q '.jobs[]|[.name,.conclusion,.startedAt,.completedAt]|@tsv'`.
   - A job's log, with no administrator rights: `gh api repos/OWNER/REPO/actions/jobs/JOB/logs > job.log`, then `grep -a -E 'error:|FAILED:'`.
     Count the errors per job; "the same two lines in every job" is a different finding from "a different failure per platform".
2. **Search upstream first** ([search-upstream-first](../../search-upstream-first/SKILL.md)): branches that touch the workflow or the build files (`git diff --stat master...origin/BRANCH -- .github cmake CMakeLists.txt`), pull requests and issues of all states, and the sibling project that builds the same dependency (the people who keep both usually solved it once).
3. **Reproduce the stop in a container with the project's own inputs.**
   Take the toolchain from the job (compiler, standard library, flags) and the dependency from the address the workflow names, fetched into a new folder, its SHA-256 compared with the release's published digest (`gh api repos/OWNER/REPO/releases/tags/TAG -q '.assets[]|[.name,.digest]|@tsv'`).
   Build with `ninja -k 0` so every error is listed, not only the first.
4. **Name every path and cost it from runs you read.**
   Minutes per job come from the project's and the sibling's own runs (the job list above), cold and cached; what a contributor must keep in step is written down as a line per path.
   Offer one, with the reason; the other is in the pull request as a sentence of cost, never "if you prefer".
5. **The repair is its own pull request, ahead of the change that needed it.**
   One subject, nothing of the held change in it; the held change is rebased on it afterwards (check with a throwaway `git cherry-pick`, then build it) and its fork run is expected green only then.
6. **Prove it red and green, and the neighbouring case.**
   Without the repair: red with the same errors and no others. With it: green on the dependency CI downloads and on the one the code was written for.
   Then the case that must still fail or stay unchanged (a build log with no new warning; the other dependency still red where it should be).
7. **Say what CI no longer covers.**
   A repair that compiles an optional call out of the build means the build with that call is no longer tested by that job; the pull request says so in one sentence.
8. **Switch a fork's Actions on only when asked to, and read the run on the exact commit.**
   A fresh fork runs nothing until `gh api -X PUT repos/ORG/REPO/actions/permissions -F enabled=true -f allowed_actions=all`, then `gh repo sync ORG/REPO -b MAIN`, a push of the branch and a pull request inside the fork (never upstream's CI as a test bench). `gh run list --commit SHA` is read for every workflow of that commit; "no checks reported" is not green.
   If every new run is refused with "HTTP 422: Actions has been disabled" while the API says enabled, the fork's Actions tab shows a banner with a button only its owner can press.

## Traps (symptom, cause, fix, how it was found)

- **The build tree writes into the source tree.**
  Symptom: with the source mounted read-only the configure step fails with "file failed to create symbolic link ... code_gen: Read-only file system".
  Cause: the project's top `CMakeLists.txt` makes a link `code_gen` beside itself.
  Fix: build from a writable copy of the checkout (`cp -a`), not a read-only mount.
  Found by: the error text in `configure.log`, line of the CMake file named in it.
- **The tests need a display the container lacks.**
  Symptom: seven of ten test programs "Failed", output "Failed to open X display. (exiting)".
  Cause: the workflow runs `xvfb-run -a ctest`; the build image had no Xvfb.
  Fix: add `xvfb` to the image (apt over HTTPS through `/K3D/partners/https-only-apt.sh`, `docker commit`) and run the same `xvfb-run -a ctest -LE windowed`.
  Found by: the first green build and a red test step in the same container; the CI file shows the missing command.
- **A golden-picture test fails the same on every variant.**
  Symptom: `ScreenshotTest` failed five cases (mismatch numbers 104, 152, 118, 129, 147) on the project's own master with the dependency it was written for.
  Cause: the pictures are compared against files made with another Mesa; here Mesa 26.1.6 on llvmpipe.
  Fix: keep it as a control row, not a claim: the failing set and the md5 of its "Mismatched channels" lines must be equal on every variant, so the change cannot have caused it.
  Found by: running the unchanged master on the good dependency first.
- **A row that expects zero passes when nothing is measured.**
  Symptom: the row "no warning on the fork" passed, and the row "two warnings on stock" read 0 and failed; the first row's pass proved nothing, since 0 was the answer on both.
  Cause: the warning never reached the program: Halogen's `Device::deviceCommitParameters()` did not call the helium base class, so the device state never got the status callback and every object message (errors too) was dropped; also, a commit is deferred until a frame renders or `anariGetProperty(..., ANARI_WAIT)` flushes it.
  Fix: a row that expects zero is paired with the row that expects the other number on the other variant; the test flushes the commit before it counts; the callback wiring is its own one-line change.
  Found by: printing every message in the test's callback (none), then an `fprintf` in `Light::commitParameters` (it ran, with `global=1`), then reading `BaseDevice::deviceCommitParameters`.
- **A fork-only tag does not build with the project's own flags.**
  Symptom: the Metaversal Filament fork at `v1.71.0.mv.7` is the dependency the code was written for, and its build is the second path's cost, but it has no release assets and its `View.cpp` still has a 56-byte capture that fails `-Werror` under libc++ ("Job::storage (48 bytes)").
  Cause: the fork's `prepareVisibleLights` lambda captures six more pointers than the stock one.
  Fix: apply the sibling project's `deps/filament-view-job.cmake` (Apache-2.0) before configuring, as it does; say in the cost table that this patch is part of the path.
  Found by: reading the sibling project's `deps/filament.cmake` and the comment in that script, then building the tag (734 s at four threads, 2,166 MB shallow clone).
- **A matched pair of runs looks the same until the jobs are listed.**
  Symptom: "CI is red" read as many failures.
  Cause: one cause in every job.
  Fix: the job list per run and the error count per job (recipe step 1) before the first sentence of the report.

## Perks

- A green run of the project's whole workflow took 3 min 47 s with warm caches (run 33670057525); the sibling project's cold Linux build of the same dependency from source took 20 min 40 s on a GitHub runner (run 47778627186 of MetaversalCorp/Sneeze), its macOS runs about 1 h 19 min. These are the figures a cost table starts from.
- Halogen's merged pull requests use two forms, "Problem / Fix / How found" and "Summary / Why / Test plan"; its `.github/copilot-instructions.md` is a style guide for assistants (C++20, `camelCase`, no comments after closing braces, warnings as errors) and says nothing about AI contributions; it has no CONTRIBUTING and no pull request template.
- A proof for this kind of work is one command into a new folder, one row per claim, exit status 1 on any row not as expected; its rows here were: master red on the stock SDK, master green on the fork SDK, the repair green on both, the object file's reference to the optional call present on one and absent on the other, no warning in the repair's build log, and the held change cherry-picked onto the repair.
