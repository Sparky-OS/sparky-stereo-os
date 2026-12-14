#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""lane-keeper: a lane's report, its end and its cost are kept by the setup, not by hand.

A lane is a subagent whose dispatch names a lane folder of the queue (QUEUE/LANE/BRIEF.md). From the dispatch on, this
hook knows which agent works for which lane, and then:
- the report a lane hands back (the SubagentHandback tool's message) is written to the lane folder as REPORT.md;
- a lane that ends its turn without a hand-back is told to hand back, a few times, and then recorded as stopped;
- a lane whose turn ends on an API error (a usage limit, an overloaded server) is recorded as stopped, with the error;
- the tokens and the time a lane took are written to usage.json in its folder;
- a lane's compaction is told what must survive it;
- the coordinator's session is told, at its next prompt, which lanes stopped.

It refuses one thing only: a lane's stop before its hand-back. It never refuses a hand-back.
"""
import fcntl
import json
import os
import re
import sys
import time

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'lib'))
import hookkit  # noqa: E402

AGENT_ID = re.compile(r'\bagent[_ ]?id["\']?\s*[:=]\s*["\']?([A-Za-z0-9_-]{6,})', re.I)


class Lanes:
    """Which agent works for which lane: one file for every session and agent, behind its own lock."""

    def __init__(self, kit):
        os.makedirs(kit.state_dir, exist_ok=True)
        self.file = os.path.join(kit.state_dir, 'lanes.map')
        self.lock = open(self.file + '.lock', 'w')
        for _ in range(50):
            try:
                fcntl.flock(self.lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except OSError:
                time.sleep(0.1)
        else:
            raise hookkit.HookError(f'lock not taken after 5 s: {self.file}.lock')
        try:
            with open(self.file, encoding='utf-8') as f:
                self.map = json.load(f)
        except (OSError, ValueError):
            self.map = {}
        self.changed = False

    def save(self, keep_days):
        if not self.changed:
            return
        limit = time.time() - keep_days * 86400
        self.map = {k: v for k, v in self.map.items() if v.get('seen', 0) >= limit}
        tmp = f'{self.file}.{os.getpid()}.tmp'
        with open(tmp, 'w', encoding='utf-8') as f:
            json.dump(self.map, f, indent=1)
        os.replace(tmp, self.file)


def stamp(t=None):
    return time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime(t))


def lane_of_text(kit, text):
    """The lane folder a dispatch prompt names: the first existing folder of the queue whose brief it points to."""
    queue = os.path.realpath(kit.path('queue'))
    brief = kit.cfg.get('brief_pattern') or r'(?:BRIEF[^/\s"\'`]*|AGENTS|CONTINUATION[^/\s"\'`]*)\.md'
    for m in re.finditer(re.escape(queue) + r'/([A-Za-z0-9][A-Za-z0-9._-]*)/' + brief, text):
        folder = os.path.join(queue, m.group(1))
        if os.path.isdir(folder):
            return folder
    return ''


def inside_queue(kit, folder):
    """True when the folder is a real folder directly under the queue: nothing is ever written anywhere else."""
    queue = os.path.realpath(kit.path('queue'))
    real = os.path.realpath(folder)
    return os.path.isdir(real) and os.path.dirname(real) == queue


def agent_of_response(payload):
    response = payload.get('tool_response')
    if isinstance(response, dict):
        for key in ('agentId', 'agent_id'):
            if response.get(key):
                return str(response[key])
        response = json.dumps(response)
    m = AGENT_ID.search(str(response or ''))
    return m.group(1) if m else ''


def write_atomic(path, text):
    tmp = f'{path}.{os.getpid()}.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        f.write(text)
    os.replace(tmp, path)


def usage_of(transcript):
    """Tokens, tool calls and wall time of one agent, read from its transcript. Each model answer is counted once:
    a transcript writes one line per content block and repeats the answer's usage on each."""
    per_answer, first, last, tools, lines = {}, None, None, 0, 0
    with open(transcript, encoding='utf-8') as f:
        for line in f:
            try:
                row = json.loads(line)
            except ValueError:
                continue
            lines += 1
            when = row.get('timestamp')
            if isinstance(when, str):
                first, last = first or when, when
            message = row.get('message') if isinstance(row.get('message'), dict) else {}
            if row.get('type') != 'assistant':
                continue
            for block in message.get('content') if isinstance(message.get('content'), list) else []:
                if isinstance(block, dict) and block.get('type') == 'tool_use':
                    tools += 1
            if isinstance(message.get('usage'), dict):
                per_answer[message.get('id') or row.get('requestId') or row.get('uuid') or lines] = message['usage']
    total = {}
    for usage in per_answer.values():
        for key in ('input_tokens', 'output_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens'):
            if isinstance(usage.get(key), int):
                total[key] = total.get(key, 0) + usage[key]
    return {'first': first, 'last': last, 'answers': len(per_answer), 'tool_calls': tools, 'tokens': total}


def seconds_between(first, last):
    try:
        import datetime
        a = datetime.datetime.fromisoformat(first.replace('Z', '+00:00'))
        b = datetime.datetime.fromisoformat(last.replace('Z', '+00:00'))
        return int((b - a).total_seconds())
    except (AttributeError, ValueError):
        return None


def write_usage(kit, entry, payload):
    transcript = os.path.expanduser(str(payload.get('agent_transcript_path') or ''))
    if not transcript or not os.path.isfile(transcript):
        return
    try:
        usage = usage_of(transcript)
    except OSError:
        return
    usage['wall_seconds'] = seconds_between(usage['first'], usage['last'])
    usage['written'] = stamp()
    usage['note'] = 'tokens and time only; read from the agent transcript, whose layout is not a documented format'
    write_atomic(os.path.join(entry['lane'], kit.cfg.get('usage_name') or 'usage.json'), json.dumps(usage, indent=1) + '\n')


def compaction_text(kit, entry):
    lane = entry['lane']
    briefs = sorted(n for n in os.listdir(lane) if re.fullmatch(r'(BRIEF|AGENTS|CONTINUATION)[^/]*\.md', n))
    lines = [
        'You are a lane working from a brief. Keep these in the summary, word for word:',
        f'- the lane folder: {lane}',
        f'- the brief and its continuations, to be read again in full right after this compaction, before any other step: {", ".join(os.path.join(lane, n) for n in briefs) or "none found"}',
        '- your container and image prefix, your scratch folder, your Docker socket, your branch names and where your bundles are',
        '- every proof row already run with its result and its time window, and the rows still to run',
        '- every stop rule you met and what you did about it, every fact of the brief you found wrong',
        '- what you built on (the earlier partner\'s branches and files) and each decision you took with its reason',
        '- the sections the hand-back must carry, and that the work ends with one hand-back whose first line is its status',
    ]
    extra = kit.cfg.get('compaction_lines')
    if isinstance(extra, list):
        lines += [str(x) for x in extra]
    return '\n'.join(lines)


def handle(event, kit):
    cfg = kit.cfg
    lanes = Lanes(kit)
    try:
        agent = event.agent
        entry = lanes.map.get(agent) if agent else None
        if entry:
            entry['seen'] = kit.now
            lanes.changed = True

        if event.kind == 'after-tool' and event.tool == 'dispatch' and not agent:
            started = agent_of_response(event.raw)
            lane = lane_of_text(kit, str(event.input.get('prompt') or ''))
            kind = str(event.input.get('subagent_type') or '')
            if kind.rsplit(':', 1)[-1] in (cfg.get('not_lanes') or ['sparky-reviewer', 'Explore', 'Plan']):  # also a plugin's scoped name
                return None  # a reviewer or a search reads a brief without being the lane
            if started and lane and inside_queue(kit, lane):
                lanes.map[started] = {'lane': os.path.realpath(lane), 'since': kit.now, 'seen': kit.now,
                                      'handback': False, 'reminders': 0, 'guard': True}
                lanes.changed = True
            return None

        if event.kind == 'prompt' and not agent:
            told = []
            for other in lanes.map.values():
                if other.get('stopped') and not other.get('stopped_told'):
                    told.append(f'{os.path.basename(other["lane"])}: {other["stopped"]}')
                    other['stopped_told'] = True
                    lanes.changed = True
            if told:
                return kit.context('LANES STOPPED without a hand-back (lane-keeper; each lane folder holds .stopped): '
                                   + '; '.join(told) + '. A stopped lane is not running: read its folder and resume or close it.')
            return None

        if not entry or not inside_queue(kit, entry['lane']):
            return None
        lane = entry['lane']

        if event.kind == 'agent-start':
            entry.update(handback=False, reminders=0)
            entry.pop('stopped', None)
            entry.pop('stopped_told', None)
            try:
                os.unlink(os.path.join(lane, '.stopped'))
            except OSError:
                pass
            return None

        if event.kind == 'after-tool' and event.tool == 'handback':
            if kit.on('save_report'):
                message = str(event.input.get('message') or '')
                name = cfg.get('report_name') or 'REPORT.md'
                target = os.path.join(lane, name)
                if os.path.exists(target):
                    root, ext = os.path.splitext(name)
                    target = os.path.join(lane, f'{root}-handback-{time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())}{ext}')
                write_atomic(target, message.rstrip('\n') + '\n')
                entry['report'] = target
                kit.log('lanes.log', f'{stamp()} {os.path.basename(lane)} report saved as {os.path.basename(target)} ({len(message)} characters)')
            entry['handback'] = True
            return None

        if event.kind == 'agent-stop':
            if kit.on('usage'):
                write_usage(kit, entry, event.raw)
            if entry.get('handback') or not entry.get('guard', True) or not kit.on('guard_stop'):
                return None
            limit = int(cfg.get('reminders', 3))
            if entry.get('reminders', 0) >= limit:
                entry['stopped'] = f'ended its turn {limit + 1} times without a hand-back'
                write_atomic(os.path.join(lane, '.stopped'), json.dumps({'when': stamp(), 'why': entry['stopped']}) + '\n')
                kit.log('lanes.log', f'{stamp()} {os.path.basename(lane)} {entry["stopped"]}')
                return None
            entry['reminders'] = entry.get('reminders', 0) + 1
            return kit.deny(cfg.get('stop_reason') or (
                'Your work as a lane ends with one hand-back: call SubagentHandback with your report, its first line '
                '"STATUS: review" or "STATUS: blocked". If a job of yours still runs, do not end your turn: wait for it '
                'in bounded steps (for example `timeout 170 bash -c \'until grep -q DONE LOG; do sleep 5; done\'`), '
                'repeated, then hand back.'))

        if event.kind == 'stop-failure':
            error = str(event.raw.get('error') or 'unknown')
            entry['stopped'] = f'the turn ended on an API error: {error}'
            write_atomic(os.path.join(lane, '.stopped'), json.dumps(
                {'when': stamp(), 'why': entry['stopped'], 'error': error,
                 'details': str(event.raw.get('error_details') or '')[:400]}) + '\n')
            kit.log('lanes.log', f'{stamp()} {os.path.basename(lane)} {entry["stopped"]}')
            return None

        if event.kind == 'before-compact' and kit.on('compaction'):
            return kit.context(compaction_text(kit, entry))
        return None
    finally:
        lanes.save(float(cfg.get('state_keep_days', 30)))


if __name__ == '__main__':
    sys.exit(hookkit.main('lane-keeper', handle))
