---
name: contrib-peertube
description: >-
  Contribute to PeerTube on GitHub: the issue-first workflow, pnpm and the exact test gates (lint, build:server,
  migrations and LAST_MIGRATION_VERSION), the repository's AGENTS.md, and the public transcoding review record. Load it
  with upstream-outreach before a PeerTube pull request on transcoding, a container's stereo packing kept through a
  transcode, or a player change.
---

# Contributing to PeerTube

**Check freshness first.**
Written on 2026-10-24.
The project's own contribution rules, read again before each round, win over this page.

Written on 2026-10-24 from PeerTube's contribution guide, repository `AGENTS.md`, pull-request template and public pull request [#7816](https://github.com/Chocobozzz/PeerTube/pull/7816), read 2026-10-24.
The rules that come first were added on 2026-11-02 from `CODE_OF_CONDUCT.md`, `.github/CONTRIBUTING.md`, `.github/PULL_REQUEST_TEMPLATE.md` and `AGENTS.md` on `develop`, read that day.
Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first; this skill is PeerTube's own practice.
Re-read those files in the current `develop` tree before every round.

## The rules that come first
- **PeerTube's Code of Conduct** (`CODE_OF_CONDUCT.md`, adapted from the Contributor Covenant 1.4) applies "whenever you are representing the project or community", for example in a project space online or in public ("github.com, framacolibri.org, IRC").
  - It asks for welcoming and inclusive language, respect for differing viewpoints, accepting constructive criticism gracefully, focusing on what is best for the community and empathy, and to recognise people who make an extra effort to keep the community welcoming.
  - Maintainers may remove, edit or reject contributions not aligned with it, and ban for behaviour they deem inappropriate.
    Reports go to the project team at the address the file gives.
- **The route:** an issue first, claimed before coding, then a draft pull request and a full one against `develop`, as below.
- **AI:** PeerTube's contribution guide, code of conduct and pull-request template state nothing about AI assistance (checked 2026-10-24 and 2026-11-02).
  Its `AGENTS.md` gives guardrails for agents working in the tree (files they must not modify, the checks before pushing, no new dependency without explicit approval) and no AI-authorship policy.

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first and re-read `CODE_OF_CONDUCT.md`, `.github/CONTRIBUTING.md`, `.github/PULL_REQUEST_TEMPLATE.md` and `AGENTS.md` on `develop`.
2. Find or open the GitHub issue on `develop` and claim it in comments before writing code, fitting stereo behaviour into PeerTube's existing transcoding profile system.
3. Install dependencies with `pnpm install --frozen-lockfile` (Node.js >= 22, PostgreSQL, Redis, FFmpeg), bump `LAST_MIGRATION_VERSION` if adding a migration, and run `npm run build:server`, `npm run lint` and OpenAPI validation if changed.
4. Record a minimal reproducible transcoding test showing stream layout survives PeerTube's FFmpeg path, open a draft pull request first (`fixes #issue_number`) on your fork and move to full PR only after Daniel approves.

## Where
- Work on GitHub against PeerTube's `develop` branch.
- The guide says: "Always talk about features you want to develop by creating/finding and commenting the issue tackling your problem before you start working on it, and inform the community that you begin coding by claiming the issue."

## Pull stages and linking
- Submit a draft pull request to show work in progress.
- Submit a full pull request when it is ready for code review before merge.
- Link it with PeerTube's exact instruction: `fixes #issue_number`.
- The template asks for a description with context, related issues and screenshots where relevant.
- The guide says development happens on `develop` and that a new branch in the contributor's fork must be supplied to push: `git push --set-upstream me <your branch name>`.

## Proof and tests
- The template offers four truthful choices: you added tests, the PR is a draft still needing work, the PR does not update server code, or you need help.
- `AGENTS.md` sets Node.js 22 or newer, `pnpm >= 10.9`, PostgreSQL, Redis and FFmpeg as the project's tools.
- It says do not use npm or yarn for install; install dependencies with `pnpm install --frozen-lockfile`.
- It requires `npm run build:server` and `npm run lint` to pass before pushing.
- Changing the OpenAPI surface requires `npm run swagger-cli -- validate support/doc/api/openapi.yaml`.
- A schema change requires a new migration and `LAST_MIGRATION_VERSION` in `server/core/initializers/constants.ts` to be incremented.
- For a transcoder change, record a small generated input, the exact invocation and the resulting stream metadata; verify the declared stereo layout survives PeerTube's FFmpeg path.
- PeerTube's existing FFmpeg transcoding configuration is the surface for codec or container behavior, not a parallel stereo copy of it.

## Public record
- Merged pull request [#7816](https://github.com/Chocobozzz/PeerTube/pull/7816) used the issue-and-draft route.
- On 2026-10-13, maintainer `Chocobozzz` merged pull request #7816 as commit `341818e`.
- GitLab reshaped the proposed behavior into an existing transcoding profile and handled rotation during that review.
- That review shows that PeerTube prefers fitting a stereo change into its existing transcoding profile system, not adding a parallel path.

## Replies
- Answer each review point with its relevant command, migration, OpenAPI check or playback path.
- Thank the reviewer for the specific review work.
