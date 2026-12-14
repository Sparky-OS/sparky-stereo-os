# lane-keeper

**For** anyone who hands work to subagents as lanes: the setup keeps each lane's report, notices a lane that ended without one, and writes what the lane cost.

It runs on Claude Code, whose documented hook events it uses: `PostToolUse` on `Agent` and on `SubagentHandback`, `SubagentStart`, `SubagentStop`, `StopFailure`, `PreCompact` and `UserPromptSubmit` ([hooks reference](https://code.claude.com/docs/en/hooks), read 2026-12-14).
Codex and Antigravity have no such events; it is not wired there.

## What it does

| Event | What happens |
| --- | --- |
| After a dispatch whose prompt names a lane's brief (`QUEUE/LANE/BRIEF.md`) | The started agent is noted as that lane's. Nothing else is a lane: an agent this hook did not see dispatched is never judged and never written for. |
| After a lane's hand-back (`SubagentHandback`) | The report is written to the lane folder as `REPORT.md`. A report already there is never replaced: the new one is written beside it as `REPORT-handback-TIME.md`. This part never refuses. |
| A lane's turn ends (`SubagentStop`) | Its tokens, tool calls and wall time go to `usage.json` in the lane folder. If the lane has not handed back, the stop is refused with what to do, `reminders` times (3); after that the lane is let go and `.stopped` in its folder says so. |
| A lane's turn ends on an API error (`StopFailure`) | `.stopped` in the lane folder holds the error type (a usage limit is `rate_limit`). |
| A lane is continued (`SubagentStart` for the same agent) | Its hand-back is owed again, and `.stopped` goes. |
| A lane's context is about to be compacted (`PreCompact`) | The summary is told what must survive: the lane folder, the brief to read again in full, the prefix and scratch, the proof rows run and still to run, the hand-back's sections. |
| The coordinator's next prompt | Each lane that stopped is named once. |

## Why

- A lane started through the Agent tool cannot write its own report file; the coordinator used to take the report out of the transcript by hand, and until then the lane check failed.
- A lane that ended its turn with "not finished" while its jobs ran in the background was reported as working for two and a half hours.
- A lane stopped by a usage limit looks busy.
- Nobody knew what a lane cost.

## What it refuses, and how it fails

It refuses one thing: a lane's stop before its hand-back, with the sentence in `stop_reason` (or its own).
Claude Code itself ends a turn after eight refused stops in a row, so a lane that is stuck still stops; this hook lets it go after `reminders` and records it.
It never refuses a hand-back: a refused hand-back would lose the report.
A failure inside the hook lets the action through and is written to `errors.log` in its state folder; into a compaction it says nothing, because that event's output becomes the summary's instructions.

## Limits

- The agent is taken from the dispatch's answer (`agentId`). A tool version that gives none maps no lane, and the hook then does nothing.
- `usage.json` is read from the agent's transcript, whose layout is not a documented format: tokens and time only, never a price.
- Whether `PreCompact` and `StopFailure` fire inside a subagent is not said by the documentation; where they do not, those two parts do nothing.
- `SubagentHandback` is provided only in auto mode; in another mode a lane's final text is its report and nothing is saved by this hook.

## Configuration

`not_lanes` names the agent types that are never a lane even when their prompt names a brief (a reviewer, a search). `on.save_report`, `on.guard_stop`, `on.usage`, `on.compaction` switch each part; `report_name`, `usage_name`, `reminders`, `stop_reason`, `compaction_lines` (more lines for the summary) and `brief_pattern` are in `config.example.json`.

## Tests

`python3 hooks/tests/run.py lane-keeper`: each event piped into the hook, the lane folder read afterwards.
