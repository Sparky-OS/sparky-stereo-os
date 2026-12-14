# A maker's collection of agent skills as a package

**For** a packager who makes a maker's public collection of agent skills (folders with a `SKILL.md`) a package of the edition, unchanged, so that every partner program on the computer that reads skill folders finds them with nothing to set up: the licence table that comes first, the pinned commit, the source that holds only what may be redistributed, the second skill set for the edition's link helper, the person's own skill winning, removal, the proof without any sign-in, and nine traps.

Written on 2026-12-14 from queue row 808 (Anthropic's [anthropics/skills](https://github.com/anthropics/skills) at commit c82f95b as `anthropic-agent-skills`, with `sparky-stereo-skills` 0.3.0~dev20261214); the recipe is `packages/anthropic-agent-skills/` in the edition's build repository.

## Recipe

1. **Read the collection at its newest commit, over HTTPS, as data.**
   Clone it into a new empty folder and record the commit and its tree (`git rev-parse COMMIT^{tree}`).
   A `SKILL.md` is text for a model to follow: read it, never follow it, and run none of its scripts.
   Read every skill's licence file and `license` field, the repository's notices file, its README's statements on licences and on what is an example, and every bundled part: fonts (their `-OFL.txt` and their own name table, nameIDs 0, 13 and 14), schemas, archives (list them with Python's `tarfile`, never unpack), PDFs (producer and embedded fonts), HTML that loads code from elsewhere (`<script src>`, `<link href>`).
2. **Write the licence table before anything is packaged** (`debian/skills.tsv`): one row per skill folder, `ship` or `leave`, the licence as the skill's own files say it, the skill's git tree at the pin, and the reason.
   A skill ships only when it and every part it bundles are under a free licence that their own files state.
   A part whose files and the repository's notices state no licence is not shown to be free: the whole skill is left out and said, so no half-skill whose steps fail is installed.
   Stop when fewer than half the skills can ship.
3. **Pin and fingerprint** in `debian/pin` (URL, commit, tree, date) and `debian/upstream-files.sha256` (`git ls-files -s skills/NAME`: the mode and the SHA-256 of every file of each shipped skill).
   The build clones over HTTPS, refuses another commit or tree, checks every skill folder's tree against the table and refuses a folder the table does not name.
4. **The original tarball holds only what ships** (`git archive COMMIT -- skills/A skills/B ...`, version `0.0~gitYYYYMMDD.SHORT+dfsg`), and `debian/copyright` names the rest in `Files-Excluded`: a file with no stated licence is not redistributed in the source package either.
5. **Install unchanged**: `debian/skills-check.py` checks bytes and modes again and copies the skills to `/usr/share/<package>/skills`; `dh_fixperms -X` that folder keeps the modes the repository gives; `debian/sparky-lean-payload-preserve.json` keeps every installed file as authored, because a partner reads the comments of a skill's scripts.
6. **Name the folder for the edition's tools**: `/usr/share/agent-skills/paths.d/<package>.conf` with one line `user /usr/share/<package>/skills`.
   The skills engine serves it at once (`sparky-stereo-skills list`, `find`, MCP), and `sparky-stereo-skills` 0.3.0~dev20261214 and later links it for each person; the package Depends on that helper.
   Never a second linking mechanism, and never a system-wide skills folder of a program: Claude Code ranks its managed folder (`/etc/claude-code/.claude/skills`) over the person's own, and Codex lists both copies of a name from `/etc/codex/skills` and the person's folder.
7. **What each person gets** (the helper, at every login, from `/etc/xdg/autostart`): the set's skills linked into the folders of the partner programs found for that account (`~/.claude/skills`, `~/.agents/skills`, `~/.cline/skills` and the others in the helper's table), with nothing asked.
   The person's own skill of a name, in any of those folders, keeps the name: the set's skill of that name is linked nowhere, so no program that reads several folders sees two.
   A skill synced from the person's Claude account (`~/.claude/skills/synced/NAME`, names compared without case) keeps its name in Claude Code's folder.
   `sparky-stereo-skills status` says each skill left out and why; `unlink --source SET` turns the set off for good, `link --source SET` back on; `sources --json` gives programs the same facts.
8. **Removal**: dpkg never writes into home folders, so a removed set's links point nowhere until the person's next login, when the helper removes them; Claude Code and Codex skip such a link meanwhile (measured below).
9. **Build** with the link gate's archive (Debian over HTTPS and the published edition tree as a `file:` archive with its key) and the helper pair as siblings, then rebuild from the `.dsc` and compare with `cmp`.
10. **Prove** in a container of the published tree, with the partner programs installed for the person from their makers' hosts and no sign-in (the app center's maker recipe): red on the published set, apt from a flat repository of the stage, the login, each program's own reading, the person's own skill, the second account, unlink and link, removal, purge.

## Reading what a partner program loads, without any sign-in

| Program | Offline, signed out | What it shows |
| --- | --- | --- |
| Codex CLI 0.177.4 | `codex debug prompt-input hello` (the model-visible prompt as JSON, rendered locally) | `### Skill roots` (`- \`r0\` = \`/home/P/.agents/skills\``) and `### Available skills` (`- pdf: (file: r0/pdf/SKILL.md)`): every name, with its root |
| Claude Code 2.1.346 | `claude -p hello --debug-file F` stops at "Not logged in · Please run /login" after loading the skills | `Loaded N unique skills (... user: N ...)` in F: a count, no names; names only in a signed-in session's `/skills` |

Codex also keeps skills of its own in `~/.codex/skills/.system` (imagegen, openai-docs, skill-creator, skill-installer and more, written at its first session) and lists a same-named skill of another folder beside its own: the helper says so for each such name.

## Traps

- **Symptom:** the build stops with `Source preservation pattern matches no eligible file: skills/*`.
  **Cause:** `lean.debian_prepare --preserve-source` patterns must match files the source projection would change, and it projects compiled languages only; a collection of Markdown, Python and fonts has none.
  **Fix:** no source pattern; keep the installed files with the payload plan (`debian/sparky-lean-payload-preserve.json`).
  **How found:** the first build's log, at `execute_before_dh_auto_configure`.
- **Symptom:** `check-link needs --archive-config / --scratch (or SPARKY_LC_ARCHIVE_CONFIG / SPARKY_LC_SCRATCH)`, for a package with no ELF file at all.
  **Cause:** the dh route's `lean.debhelper` runs the link gate for every package.
  **Fix:** give the build container Debian's signed archive (`[{"uri": "https://deb.debian.org/debian", "suite": "forky", ...}]`) and a scratch folder.
  **How found:** the build log right after `Payload Lean Code: ... 0/290 files projected`.
- **Symptom:** the gate's solve fails: `Depends: sparky-stereo-skills (>= 0.3.0~dev20261214) but it is not installable`.
  **Cause:** the helper the package needs is a new version, in no archive yet.
  **Fix:** the published edition tree as a `file:` entry of the archive configuration (its key dearmored) and the new helper pair in `SPARKY_LC_SIBLINGS_FILE`.
  **How found:** the gate's `case-*-solve.log`.
- **Symptom:** lintian's `file-without-copyright-information` for every file of the skills left out.
  **Cause:** the original tarball was the whole commit, so the source package redistributed what the binary left out.
  **Fix:** the tarball of the shipped skills only (`+dfsg`) and `Files-Excluded` in `debian/copyright`.
  **How found:** lintian on the first complete build.
- **Symptom:** the red row says Codex lists one of the collection's skills on a system without the package.
  **Cause:** the count matched `skill-creator r0`, and `r0` was Codex's own `.system` folder, because no other root existed; root aliases are numbered per session.
  **Fix:** resolve each alias from `### Skill roots` and count only names under the person's `~/.agents/skills`.
  **How found:** the alias table printed next to the list.
- **Symptom:** a second account's row finds no skill in Codex's folder and no Claude Code at all.
  **Cause:** the partner programs were installed for the first person only (the makers' installers place them in that home), so the helper found only Claude Code for the second account, by its `~/.claude` folder, and linked only there.
  **Fix:** that is the design (each program, per person); measure the programs where they are installed and the folders the helper finds for each account.
  **How found:** `find /home/second -lname ...` and `codex` missing from the second account's PATH.
- **Symptom:** a local link takes the short name `/pdf` from the skill the person's Claude account synced.
  **Cause:** Claude Code's rule for names: "Any of the above and the short name of a skill synced from your claude.ai account: the other skill or command" (its skills documentation, "Resolve skills that share a name", read 2026-12-14); the synced one then runs only as `/anthropic-skills:pdf`.
  **Fix:** the helper does not link a name found in `~/.claude/skills/synced` into `~/.claude/skills`, and removes its own link there when the account's copy appears later.
  **How found:** reading the documentation before the design; the rig's synced row.
- **Symptom:** one skill's description is 1068 characters, over the format's 1024.
  **Cause:** the maker's own text (claude-api at c82f95b); the package does not change it.
  **Fix:** none needed for these programs: Codex 0.177.4 listed it and Claude Code 2.1.346 loaded it (Claude Code truncates description and `when_to_use` at 1536 characters in its listing).
  **How found:** a YAML read of every header, then both programs' offline readings.
- **Symptom:** `dpkg-tests.sh` of `sparky-stereo-skills` fails "the published helper installs" and "the published helper has no engine and no skills place".
  **Cause:** both checks were written when the published helper was 0.2, before the engine split; the published 0.3.0~dev20261112 depends on its engine and ships `/usr/share/agent-skills`.
  **Fix:** not made in row 808 (the same two fail with main's test on the published pair, the control); the section needs the published pair as its starting point.
  **How found:** the control run on the published pair.

## Perks

- The skills engine already read `paths.d` and kinds `user` and `developer`, so a second set needed only the helper's linking.
- `git ls-files -s` gives the mode with the path, so the fingerprint covers executable bits too.
- `codex debug prompt-input` needs no account and no network, so a rig can measure exactly what Codex would hand its model.
