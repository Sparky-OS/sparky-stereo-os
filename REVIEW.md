# What a review of this repository checks

For a person or an AI partner reviewing a change here (Claude Code's `/code-review` follows this file from the default branch).
Report what would go wrong for a reader or a user, with file and line. Leave out style that a formatter or a check already decides.

## Every change

- **Walk every rule against the diff.** A change to a skill, a hook or a tool is read against each rule that the same skill or its neighbours already teach; a fix that breaks a rule the page has taught for weeks is the most common fault here.
- **A name must exist.** A package, path, command, flag, function or URL that the change names is checked at its source; a name written from recall is a finding.
- **A claim carries its proof.** A measured number has its device and its command; a fix has a test that fails without it; "works" names what was run. Status words are exact: proposed, implemented, tested, packaged, published, accepted upstream.
- **Public text is safe to publish.** We never write a person's contact details into our own text or code: an address learned from a mail, a list or a tracker stays private. What an author published in their own work stays as they wrote it (a sign-off line, a copyright line, the author line of their own patch). No host name, no private project or product name, no secret. People and projects are credited by the names in their own records.
- **Plain words.** One sentence per line in prose; no dash in the middle of a sentence; a term is explained where a newcomer first meets it.

## Skills (`skills/`)

- The description says when to load the skill, in the reader's symptoms, within 1024 characters and the index window; `python3 -I tools/check-skills.py` passes.
- A trap has its symptom, its cause, its fix and how the cause was found.
- A recipe names what it was run on and when; a fact with a date keeps its date.
- The stereo contract of `skills/sparky-stereo/SKILL.md` holds in every example: a program hands the compositor two complete eye pictures side by side, left first, each at its own resolution, declared once; it offers no output formats and never stretches an eye; a program that renders its own scene offers no eye swap; a program never writes the user's file on its own; no program scales the person's depth limits by its own size.
- Nothing forbids a project's own rule: a `contrib-<project>` page follows that project's contribution rules and its stance on AI, each with its source and the day it was read.

## Hooks (`hooks/`)

- A hook fails open: a failure inside it lets the action through and is written to its log.
- Its README says what it refuses or adds, why, and how it fails; `config.example.json` holds every key; `wiring.json` names only events the tool documents.
- Its tests pipe events into it and read the answer, with no network and no model; `python3 hooks/tests/run.py` passes.
- A hook that writes files writes only under the folders its configuration names.

## Never

- A review does not post, comment or push. Findings go to the person who asked.
