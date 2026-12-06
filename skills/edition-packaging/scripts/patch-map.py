#!/usr/bin/env python3
"""Per-patch map of a Debian quilt series against newer upstream revisions.

Run with python3 -I.  Nothing is built, pushed or fetched; only the given
clone is written (detached worktrees and commits that no branch holds).

1. The series is applied in order on BASE (the upstream tag the package was
   made from), one commit per patch (git apply --index; translation folders
   po/ and poqm/ excluded, since KDE's git has none).  A patch that does not
   apply there is reported, never forced.
2. Each of those commits is replayed in order onto every TARGET with git's
   3-way merge (cherry-pick, zdiff3).  Verdict per patch and target:
     clean      the patch text applies with its exact context (git apply --check)
     fuzz       the exact context is gone or moved, the 3-way merge applies it
     conflicts  the 3-way merge stops; files and conflict regions counted
     upstream   the merge adds nothing: the target already has the change
     obsolete   every file the patch changes was deleted on the target
     translations  the patch only touches po/ or poqm/
   After a conflict the patch is replayed again with -X theirs (our side of each
   conflicting region kept, upstream's other changes kept), a file upstream
   deleted stays deleted, and the next patch builds on that result: the counts
   are what a rebase that keeps our code meets, patch by patch.

Usage:
  patch-map.py --package NAME --repo CLONE --debian DEBIAN_DIR --base REV \
      --target LABEL=REV [--target ...] --work DIR --out PREFIX
Writes PREFIX.tsv (one row per patch), PREFIX-conflicts.tsv (one row per
conflicting file) and PREFIX-targets.tsv (each revision and its date).
"""

import argparse
import fnmatch
import os
import re
import subprocess
import sys

ENV = dict(os.environ)
ENV.update({
    "GIT_AUTHOR_NAME": "patch-map", "GIT_AUTHOR_EMAIL": "patch-map@invalid",
    "GIT_COMMITTER_NAME": "patch-map", "GIT_COMMITTER_EMAIL": "patch-map@invalid",
    "GIT_AUTHOR_DATE": "2026-01-01T00:00:00Z", "GIT_COMMITTER_DATE": "2026-01-01T00:00:00Z",
    "LC_ALL": "C", "GIT_TERMINAL_PROMPT": "0",
})
GITC = ["-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false",
        "-c", "merge.conflictStyle=zdiff3", "-c", "advice.detachedHead=false",
        "-c", "rerere.enabled=false", "-c", "gc.auto=0"]
EXCLUDES = ["po/*", "poqm/*"]


def git(cwd, *args, inp=None, check=False):
    r = subprocess.run(["git", *GITC, *args], cwd=cwd, env=ENV, input=inp,
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if check and r.returncode != 0:
        sys.exit(f"git {' '.join(args)} failed in {cwd}: {r.stderr.decode(errors='replace')}")
    return r


def out(r):
    return r.stdout.decode(errors="replace")


def read_series(debian):
    pdir = os.path.join(debian, "patches")
    items = []
    with open(os.path.join(pdir, "series"), encoding="utf-8") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            strip = 1
            for opt in parts[1:]:
                m = re.fullmatch(r"-p(\d+)", opt)
                if m:
                    strip = int(m.group(1))
            items.append((parts[0], os.path.join(pdir, parts[0]), strip))
    return items


def header_of(path):
    with open(path, "rb") as f:
        raw = f.read().decode("utf-8", errors="replace")
    head = []
    for line in raw.splitlines():
        if line.startswith(("--- ", "diff ", "Index: ")):
            break
        head.append(line)
    text = "\n".join(head)
    summary = ""
    m = re.search(r"^Subject:\s*(.*(?:\n[ \t]+.*)*)", text, re.M)
    if m:
        summary = re.sub(r"\s+", " ", m.group(1))
        summary = re.sub(r"^\[PATCH[^\]]*\]\s*", "", summary)
    if not summary or "short summary of the patch" in summary:
        m = re.search(r"^Description:\s*(.*)", text, re.M)
        if m and m.group(1).strip():
            summary = m.group(1).strip()
    if "short summary of the patch" in summary:
        summary = ""
    author = ""
    m = re.search(r"^(?:From|Author):\s*(.*)", text, re.M)
    if m:
        author = re.sub(r"\s*<[^>]*>", "", m.group(1)).strip()
    origin = ""
    m = re.search(r"^Origin:\s*(.*)", text, re.M)
    if m:
        origin = m.group(1).strip()
    applied = ""
    m = re.search(r"^Applied-Upstream:\s*(.*)", text, re.M)
    if m:
        applied = m.group(1).strip()
    files = set()
    hunks = 0
    for line in raw.splitlines():
        if line.startswith("+++ ") and "/dev/null" not in line:
            p = line[4:].split("\t")[0].strip()
            files.add(p.split("/", 1)[1] if "/" in p else p)
        elif line.startswith("--- ") and "/dev/null" not in line:
            pass
        elif line.startswith("@@ "):
            hunks += 1
    return {"summary": summary[:160], "author": author, "origin": origin,
            "applied": applied, "files": sorted(files), "hunks": hunks, "raw": raw}


def is_translation(path):
    return any(fnmatch.fnmatch(path, e) for e in EXCLUDES)


def fresh_worktree(repo, path, rev):
    if os.path.isdir(path):
        git(repo, "worktree", "remove", "--force", path)
    git(repo, "worktree", "prune")
    git(repo, "worktree", "add", "--detach", "--force", path, rev, check=True)


def commit(wt, msg):
    git(wt, "commit", "-q", "--allow-empty", "--no-verify", "-m", msg, check=True)
    return out(git(wt, "rev-parse", "HEAD")).strip()


def build_stack(repo, work, base, series):
    wt = os.path.join(work, "base")
    fresh_worktree(repo, wt, base)
    stack = []
    for i, (name, path, strip) in enumerate(series, 1):
        h = header_of(path)
        code_files = [f for f in h["files"] if not is_translation(f)]
        entry = {"n": i, "name": name, "h": h, "code_files": code_files, "base": "", "commit": "", "parent": ""}
        if not code_files:
            entry["base"] = "translations"
            stack.append(entry)
            continue
        args = ["apply", "--index", f"-p{strip}", "--whitespace=nowarn"]
        for e in EXCLUDES:
            args += ["--exclude", e]
        r = git(wt, *args, os.path.abspath(path))
        method = "git-apply"
        if r.returncode != 0:
            git(wt, "reset", "-q", "--hard", "HEAD")
            fd = subprocess.run(["filterdiff", "-x", "*/po/*", "-x", "*/poqm/*", path],
                                stdout=subprocess.PIPE, check=True).stdout
            pr = subprocess.run(["patch", f"-p{strip}", "-F0", "-N", "-s", "--no-backup-if-mismatch"],
                                cwd=wt, input=fd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            if pr.returncode != 0:
                git(wt, "reset", "-q", "--hard", "HEAD")
                git(wt, "clean", "-q", "-fd")
                entry["base"] = "fails: " + (out(r).strip() or r.stderr.decode(errors="replace").strip()).splitlines()[0][:120]
                stack.append(entry)
                continue
            git(wt, "add", "-A")
            method = "patch-F0"
        entry["parent"] = out(git(wt, "rev-parse", "HEAD")).strip()
        entry["commit"] = commit(wt, f"{i:03d} {name}")
        entry["base"] = method
        stack.append(entry)
    return stack


def added_lines(diff_text):
    cands = []
    for line in diff_text.splitlines():
        if line.startswith("+") and not line.startswith("+++"):
            s = line[1:].strip()
            if len(s) >= 24 and not s.startswith(("//", "*", "/*", "#")) and re.search(r"[A-Za-z]{4}", s):
                cands.append(s)
    cands.sort(key=len, reverse=True)
    return cands[:4]


def find_upstream(repo, base, rev, diff_text, files):
    for s in added_lines(diff_text):
        for spec in (files, []):
            r = git(repo, "log", "--format=%h\t%an\t%ad\t%s", "--date=short", "-S", s,
                    f"{base}..{rev}", "--", *spec)
            lines = [l for l in out(r).splitlines() if l.strip()]
            if lines:
                return lines[-1]
    return ""


OWN_ORIGIN = None   # --own-origin: a header Origin naming our own forks names no upstream commit


def header_commits(repo, h, revs, base):
    """Upstream commits a patch header names, and whether each target has them:
    yes (an ancestor), same-subject:SHA (a cherry-pick on that line), or no."""
    found, has = [], {lbl: "" for lbl, _ in revs}
    text = " ".join([h["origin"], h["applied"], h["raw"][:4000] if "cherry picked from commit" in h["raw"][:4000] else ""])
    if OWN_ORIGIN and re.search(OWN_ORIGIN, h["origin"]):
        return "", has
    seen = set()
    for sha in re.findall(r"\b[0-9a-f]{7,40}\b", text):
        if git(repo, "cat-file", "-e", sha + "^{commit}").returncode != 0:
            continue
        full = out(git(repo, "rev-parse", sha + "^{commit}")).strip()
        if full in seen:
            continue
        seen.add(full)
        subj = out(git(repo, "log", "-1", "--format=%s", full)).strip()
        parts = []
        for label, rev in revs:
            if git(repo, "merge-base", "--is-ancestor", full, rev).returncode == 0:
                state = "yes"
            else:
                same = [l for l in out(git(repo, "log", "--format=%h", "-F", "--grep", subj, f"{base}..{rev}")).splitlines() if l]
                state = f"same-subject:{same[-1]}" if same else "no"
            parts.append(f"{label}:{state}")
            if state != "no" and not has[label]:
                has[label] = f"{full[:10]} {subj} ({state})"
        info = out(git(repo, "log", "-1", "--format=%h %an: %s", full)).strip()
        found.append(f"{info} [{' '.join(parts)}]")
    return "; ".join(found), has


def unmerged(wt):
    stages = {}
    for line in out(git(wt, "ls-files", "-u", "-z")).split("\0"):
        if not line:
            continue
        meta, path = line.split("\t", 1)
        stage = int(meta.split()[2])
        stages.setdefault(path, set()).add(stage)
    return stages


def count_markers(wt, path):
    p = os.path.join(wt, path)
    try:
        with open(p, "rb") as f:
            return sum(1 for l in f if l.startswith(b"<<<<<<< "))
    except OSError:
        return 0


def replay(repo, work, base, label, rev, stack, revs):
    wt = os.path.join(work, label)
    fresh_worktree(repo, wt, rev)
    rows, conflicts = {}, []
    for e in stack:
        if not e["commit"]:
            rows[e["n"]] = {"verdict": "translations" if e["base"] == "translations" else "base-fails"}
            continue
        diff = git(repo, "diff", "--binary", e["parent"], e["commit"]).stdout
        exact = git(wt, "apply", "--check", "-", inp=diff).returncode == 0
        r = git(wt, "cherry-pick", "--no-commit", e["commit"])
        res = {"verdict": "", "cfiles": 0, "chunks": 0, "paths": "", "upstream": "", "gone": ""}
        if r.returncode == 0:
            if git(wt, "diff", "--cached", "--quiet", "HEAD").returncode == 0:
                res["verdict"] = "upstream"
                res["upstream"] = find_upstream(repo, base, rev, diff.decode(errors="replace"), e["code_files"])
            else:
                res["verdict"] = "clean" if exact else "fuzz"
        else:
            st = unmerged(wt)
            if not st:
                sys.exit(f"{label} {e['name']}: cherry-pick failed without conflicts: {r.stderr.decode(errors='replace')}")
            gone, parts, chunks = [], [], 0
            for path, stages in sorted(st.items()):
                if 2 not in stages:
                    kind = "deleted-upstream"
                    gone.append(path)
                elif 3 not in stages:
                    kind = "we-delete"
                elif 1 not in stages:
                    kind = "both-add"
                else:
                    kind = "content"
                n = count_markers(wt, path)
                chunks += n
                parts.append(f"{path}({n if kind == 'content' or kind == 'both-add' else kind})")
                conflicts.append((e["n"], e["name"], path, kind, n))
            res["cfiles"] = len(st)
            res["chunks"] = chunks
            res["paths"] = "; ".join(parts)
            dels, moved = [], []
            for path in gone:
                d = out(git(repo, "log", "--diff-filter=D", "--format=%h\t%an: %s", f"{base}..{rev}", "--", path)).splitlines()
                if not d:
                    continue
                sha, desc = d[0].split("\t", 1)
                dest = ""
                for l in out(git(repo, "show", "-M", "--name-status", "--format=", sha)).splitlines():
                    f = l.split("\t")
                    if f[0].startswith("R") and len(f) == 3 and f[1] == path:
                        dest = f[2]
                if dest:
                    moved.append(path)
                    dels.append(f"{path} -> {dest} (renamed and changed by {sha} {desc})")
                else:
                    dels.append(f"{path} <- deleted by {sha} {desc}")
            res["gone"] = "; ".join(dels)
            truly_gone = [g for g in gone if g not in moved]
            if truly_gone and len(truly_gone) == len(st) and not [f for f in e["code_files"] if f not in truly_gone]:
                res["verdict"] = "obsolete"
            else:
                res["verdict"] = "conflicts"
            if moved:
                res["paths"] = res["paths"].replace("(deleted-upstream)", "(deleted-upstream)")
                for m in moved:
                    res["paths"] = res["paths"].replace(f"{m}(deleted-upstream)", f"{m}(renamed-upstream)")
                conflicts[:] = [(n, nm, pth, ("renamed-upstream" if (n == e["n"] and pth in moved) else k), c) for (n, nm, pth, k, c) in conflicts]
            git(wt, "reset", "-q", "--hard", "HEAD")
            r2 = git(wt, "cherry-pick", "--no-commit", "-X", "theirs", e["commit"])
            if r2.returncode != 0:
                for path, stages in unmerged(wt).items():
                    if 2 not in stages or 3 not in stages:
                        git(wt, "rm", "-q", "--cached", "--ignore-unmatch", "--", path)
                        fp = os.path.join(wt, path)
                        if os.path.lexists(fp):
                            os.remove(fp)
                    else:
                        git(wt, "checkout", "--theirs", "--", path)
                        git(wt, "add", "--", path)
        commit(wt, f"{e['n']:03d} {e['name']}")
        rows[e["n"]] = res
    tip = out(git(wt, "rev-parse", "HEAD")).strip()
    return rows, conflicts, tip


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--package", required=True)
    ap.add_argument("--repo", required=True)
    ap.add_argument("--debian", required=True)
    ap.add_argument("--base", required=True)
    ap.add_argument("--target", action="append", default=[])
    ap.add_argument("--work", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--own-origin", default="", help="regular expression: an Origin header matching it is our own fork, so its commit ids are not upstream's")
    ap.add_argument("--debian-series", default="", help="Debian's own series at the same version: those patches are marked debian, the rest ours")
    a = ap.parse_args()
    global OWN_ORIGIN
    OWN_ORIGIN = a.own_origin or None
    debian_names = set()
    if a.debian_series:
        with open(a.debian_series, encoding="utf-8") as f:
            debian_names = {l.split("#", 1)[0].split()[0] for l in f if l.split("#", 1)[0].strip()}
    repo = os.path.abspath(a.repo)
    work = os.path.abspath(a.work)
    os.makedirs(work, exist_ok=True)
    targets = [t.split("=", 1) for t in a.target]
    revs = [(lbl, out(git(repo, "rev-parse", rev + "^{commit}", check=True)).strip()) for lbl, rev in targets]
    series = read_series(a.debian)
    stack = build_stack(repo, work, a.base, series)
    results, allconf, tips = {}, {}, {}
    for (lbl, rev) in revs:
        results[lbl], allconf[lbl], tips[lbl] = replay(repo, work, a.base, lbl, rev, stack, revs)
    with open(a.out + "-targets.tsv", "w", encoding="utf-8") as f:
        f.write("package\tlabel\trevision\tcommitter_date\tsubject\treplayed_tip\n")
        base_sha = out(git(repo, "rev-parse", a.base + "^{commit}")).strip()
        f.write(f"{a.package}\tbase\t{base_sha}\t{out(git(repo, 'log', '-1', '--format=%cI', base_sha)).strip()}\t{a.base}\t\n")
        for lbl, rev in revs:
            meta = out(git(repo, "log", "-1", "--format=%cI\t%s", rev)).strip()
            f.write(f"{a.package}\t{lbl}\t{rev}\t{meta}\t{tips[lbl]}\n")
    hdr = {e["n"]: header_commits(repo, e["h"], revs, a.base) for e in stack}
    for lbl, _ in revs:
        for e in stack:
            r = results[lbl][e["n"]]
            r["merge"] = r.get("verdict", "")
            named = hdr[e["n"]][1][lbl]
            if named and r["merge"] not in ("translations", "base-fails"):
                r["verdict"] = "upstream"
                if not r.get("upstream"):
                    r["upstream"] = "named in header: " + named
                else:
                    r["upstream"] += " | named in header: " + named
    cols = ["package", "n", "patch", "owner", "summary", "author", "origin", "files", "hunks", "base_apply", "header_upstream"]
    for lbl, _ in revs:
        cols += [f"{lbl}_verdict", f"{lbl}_merge", f"{lbl}_conflict_files", f"{lbl}_conflict_regions",
                 f"{lbl}_upstream_has_it", f"{lbl}_deleted_by", f"{lbl}_conflict_paths"]
    with open(a.out + ".tsv", "w", encoding="utf-8") as f:
        f.write("\t".join(cols) + "\n")
        for e in stack:
            h = e["h"]
            row = [a.package, str(e["n"]), e["name"], "debian" if e["name"] in debian_names else "ours", h["summary"] or "(no summary in header)", h["author"],
                   (h["origin"] + (" | Applied-Upstream: " + h["applied"] if h["applied"] else ""))[:200],
                   str(len(e["code_files"])), str(h["hunks"]), e["base"], hdr[e["n"]][0]]
            for lbl, _ in revs:
                r = results[lbl][e["n"]]
                row += [r.get("verdict", ""), r.get("merge", ""), str(r.get("cfiles", "")), str(r.get("chunks", "")),
                        r.get("upstream", ""), r.get("gone", ""), r.get("paths", "")[:600]]
            f.write("\t".join(x.replace("\t", " ").replace("\n", " ") for x in row) + "\n")
    with open(a.out + "-conflicts.tsv", "w", encoding="utf-8") as f:
        f.write("package\ttarget\tn\tpatch\tfile\tkind\tregions\n")
        for lbl, _ in revs:
            for (n, name, path, kind, cnt) in allconf[lbl]:
                f.write(f"{a.package}\t{lbl}\t{n}\t{name}\t{path}\t{kind}\t{cnt}\n")
    summ = {}
    for lbl, _ in revs:
        c = {}
        for e in stack:
            v = results[lbl][e["n"]].get("verdict", "")
            if e["name"] in debian_names:
                v = "debian:" + v
            c[v] = c.get(v, 0) + 1
        summ[lbl] = c
    base_fail = sum(1 for e in stack if e["base"].startswith("fails"))
    print(f"{a.package}: {len(stack)} patches; base failures {base_fail}; " +
          "; ".join(f"{lbl}: " + ", ".join(f"{k} {v}" for k, v in sorted(c.items())) for lbl, c in summ.items()))


if __name__ == "__main__":
    main()
