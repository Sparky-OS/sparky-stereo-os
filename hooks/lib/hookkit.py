# SPDX-License-Identifier: GPL-2.0-or-later
"""hookkit: what every hook in this folder shares.

A hook is a program that reads one event as JSON on stdin and writes one answer as JSON on stdout.
Its logic works on a plain event and a plain answer.
This module does the rest:
- it turns a tool's own event into the plain one and the plain answer into the tool's own (a dialect per tool);
  besides the four common events (session-start, prompt, before-tool, after-tool) Claude Code's SubagentStart,
  SubagentStop, StopFailure and PreCompact are agent-start, agent-stop, stop-failure and before-compact: a "deny"
  at agent-stop keeps the subagent running, and a context at before-compact is written as plain text;
- it finds the hook's one configuration file and the folders of the workspace it names;
- it keeps the hook's state, one file per session or agent, and its logs;
- it makes every failure inside a hook fail open: the action goes ahead, the failure is written to errors.log,
  and the person is told in one line.

A hook's own file is small: it defines handle(event, kit) and calls main("its-name", handle).
"""
import fcntl
import glob
import hashlib
import json
import os
import re
import shlex
import sys
import time
import traceback

# The default folder layout, relative to the workspace. Every path is a configuration value: "paths" in a
# hook's configuration replaces any of them, with a path relative to the workspace or an absolute one.
LAYOUT = {
    'memory': 'memory',
    'memory_index': 'memory/MEMORY.md',
    'skills': 'repos/sparky-stereo-os/skills',
    'partners': 'partners',
    'queue': 'partners/queue',
    'private': 'private',
    'drafts': 'private/drafts',
    'register': 'private/branches.tsv',
    'clones': 'private/clones.tsv',
    'state': 'state/hooks',
}

# What each tool calls its events and its tools. "can_ask" says whether the tool can put a question to the person
# from a hook; where it cannot, an "ask" answer becomes what the hook's configuration says ("ask_becomes").
DIALECTS = {
    'claude': {
        'events': {'SessionStart': 'session-start', 'UserPromptSubmit': 'prompt',
                   'PreToolUse': 'before-tool', 'PostToolUse': 'after-tool',
                   'SubagentStart': 'agent-start', 'SubagentStop': 'agent-stop',
                   'StopFailure': 'stop-failure', 'PreCompact': 'before-compact'},
        'tools': {'Bash': 'shell', 'Read': 'read', 'Write': 'write', 'Edit': 'edit',
                  'Agent': 'dispatch', 'Task': 'dispatch', 'SubagentHandback': 'handback'},
        'can_ask': True,
        'shell_reads': False,
        'named_hooks': False,
        'flat_events': (),
    },
    'codex': {
        'events': {'SessionStart': 'session-start', 'UserPromptSubmit': 'prompt',
                   'PreToolUse': 'before-tool', 'PostToolUse': 'after-tool'},
        'tools': {'Bash': 'shell', 'apply_patch': 'write', 'spawn_agent': 'dispatch', 'Agent': 'dispatch'},
        'can_ask': False,
        'shell_reads': True,
        'named_hooks': False,
        'flat_events': (),
    },
    'antigravity': {
        'events': {'SessionStart': 'session-start', 'PreInvocation': 'prompt',
                   'PreToolUse': 'before-tool', 'PostToolUse': 'after-tool',
                   'PostInvocation': 'other', 'Stop': 'other'},
        'tools': {'run_command': 'shell', 'read_file': 'read', 'write_file': 'write', 'edit_file': 'edit',
                  'invoke_subagent': 'dispatch', 'swarm': 'dispatch', 'run_workflow': 'dispatch',
                  'send_message': 'handback'},
        'can_ask': True,
        'shell_reads': False,
        'named_hooks': True,
        'flat_events': ('SessionStart', 'PreInvocation', 'PostInvocation', 'Stop'),
    },
}
CONTEXT_LIMIT = 9000
SHELL_SYNTAX = re.compile(r'[|;&<>`$(){}\n]')
PATCH_FILE = re.compile(r'^\*\*\* (?:Add|Update) File: (.+)$', re.M)


SHELLS = {'sh', 'bash', 'dash', 'zsh', 'ksh'}
WRAPPERS = {'env', 'command', 'builtin', 'exec', 'nohup', 'time', 'timeout', 'nice', 'ionice', 'stdbuf', 'setsid', 'sudo',
            'doas', 'xargs'}
WRAPPER_OPTIONS_WITH_VALUE = {'-u', '-g', '-n', '-s', '-k', '-I', '-P', '-L', '-d', '-c', '-C', '-p', '-r', '-t', '-D', '-h'}
# words of the shell's own grammar that stand in front of a simple command: `do CMD`, `then CMD`, `! CMD`, `{ CMD; }`
KEYWORDS = {'if', 'then', 'else', 'elif', 'fi', 'do', 'done', 'while', 'until', '!', '{', '}', 'coproc'}
OPERATORS = ('&&', '||', ';;', '|&', '<<<', '<<-', '<<', '&>>', '>>', '<&', '>&', '>|', '&>', '<>', ';', '&', '|', '(', ')',
             '<', '>')  # the longer ones first
REDIRECTIONS = {'<<<', '<<-', '<<', '&>>', '>>', '<&', '>&', '>|', '&>', '<>', '<', '>'}
PIPES = {'|', '|&'}
SHELL_COMMAND_OPTION = re.compile(r'-[A-Za-z]*c[A-Za-z]*')  # -c, -lc, -ec
HEREDOC = re.compile(r'<<-?[ \t]*(?:\'([\w.-]+)\'|"([\w.-]+)"|\\?([\w.-]+))([^\n]*)\n')
ASSIGNMENT = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*=')
UNEXPANDED = re.compile(r'\$|`')   # a word the shell would still expand: a variable, a substitution
FOLDER_BUILTINS = {'cd', 'pushd', 'popd'}
GIT_VALUE_OPTIONS = ('-C', '-c', '--git-dir', '--work-tree', '--namespace', '--exec-path')


class Unreadable(Exception):
    """A shell text with a quote or a substitution left open."""


class _Lexer:
    """Reads shell text as far as a guard needs: words with their quotes taken off, operators, comments,
    continuation lines, here-documents and command substitutions. Nothing is expanded and nothing is run.
    `drops` collects the spans of the text that a command only carries (comments, joined line ends, and later the
    here-documents no shell reads)."""

    def __init__(self, text):
        self.text = text
        self.drops = []

    def lex(self, pos, close=None, end=None):
        """The tokens from pos to `end`, or to the `)` or the backtick that closes a substitution; returns them with
        the position after. A token is ('word', value, substitutions), ('op', operator), ('newline',) or
        ['heredoc', body start, body end]."""
        text = self.text
        n = len(text) if end is None else end
        tokens, word, subs, started = [], [], [], False
        pending, depth = [], 0

        def flush():
            nonlocal word, subs, started
            if started:
                tokens.append(('word', ''.join(word), subs))
            word, subs, started = [], [], False

        while pos < n:
            c = text[pos]
            two = text[pos:pos + 2]
            if c == '\\':
                if two == '\\\n':
                    self.drops.append((pos, pos + 2))  # a continuation line: the two lines are one
                else:
                    word.append(text[pos + 1:pos + 2])
                    started = True
                pos += 2
            elif c == "'":
                stop = text.find("'", pos + 1, n)
                if stop < 0:
                    raise Unreadable
                word.append(text[pos + 1:stop])
                started, pos = True, stop + 1
            elif c == '"' or two == '$"':
                started, pos = True, self._double(pos + len(two if c == '$' else c), n, word, subs)
            elif two == "$'":
                started, pos = True, self._ansi(pos + 2, n, word)
            elif text.startswith('$((', pos) or (two == '((' and not started):
                stop = self._balanced(pos + (3 if c == '$' else 2), n, 2, '(', ')')  # arithmetic: no commands inside
                word.append(text[pos:stop])
                started, pos = True, stop
            elif two == '${':
                stop = self._balanced(pos + 2, n, 1, '{', '}')
                word.append(text[pos:stop])
                started, pos = True, stop
            elif two == '$(':
                inner, pos = self.lex(pos + 2, ')', n)
                subs.append(inner)
                word.append('$(...)')
                started = True
            elif c == '`':
                if close == '`':
                    flush()
                    return tokens, pos + 1
                inner, pos = self.lex(pos + 1, '`', n)
                subs.append(inner)
                word.append('`...`')
                started = True
            elif c == '#' and not started:
                stop = text.find('\n', pos, n)
                stop = n if stop < 0 else stop
                self.drops.append((pos, stop))  # a comment, to the end of its line
                pos = stop
            elif c == '\n':
                flush()
                tokens.append(('newline',))
                pos += 1
                for token, word_end, strip_tabs in pending:
                    token[1] = pos
                    while True:
                        stop = text.find('\n', pos, n)
                        stop = n if stop < 0 else stop
                        line = text[pos:stop].lstrip('\t') if strip_tabs else text[pos:stop]
                        if line == word_end or (close == ')' and line.startswith(word_end + ')')):
                            token[2] = pos
                            pos = min(stop + 1, n) if line == word_end else stop - len(line) + len(word_end)
                            break
                        if stop >= n:  # no closing line: the shell takes everything that is left
                            token[2] = pos = n
                            break
                        pos = stop + 1
                pending = []
            elif c in ' \t':
                flush()
                pos += 1
            else:
                op = next((o for o in OPERATORS if text.startswith(o, pos)), None)
                if op is None:
                    word.append(c)
                    started = True
                    pos += 1
                    continue
                flush()
                pos += len(op)
                if op == ')' and close == ')':
                    if depth == 0:
                        return tokens, pos
                    depth -= 1
                elif op == '(':
                    depth += 1
                tokens.append(('op', op))
                if op in ('<<', '<<-'):
                    while pos < n and text[pos] in ' \t':
                        pos += 1
                    stop = pos
                    while stop < n and text[stop] not in ' \t\n;&|()<>':
                        stop += 1
                    word_end = text[pos:stop].replace("'", '').replace('"', '').replace('\\', '')
                    if word_end:
                        token = ['heredoc', None, None]
                        tokens += [('word', word_end, []), token]
                        pending.append((token, word_end, op == '<<-'))
                        pos = stop
        flush()
        if close is not None:
            raise Unreadable
        return tokens, pos

    def _double(self, pos, n, word, subs):
        text = self.text
        while pos < n:
            c = text[pos]
            if c == '"':
                return pos + 1
            if c == '\\' and pos + 1 < n:
                following = text[pos + 1]
                if following == '\n':
                    self.drops.append((pos, pos + 2))
                else:
                    word.append(following if following in '"\\$`' else c + following)
                pos += 2
            elif text.startswith('$((', pos):
                stop = self._balanced(pos + 3, n, 2, '(', ')')
                word.append(text[pos:stop])
                pos = stop
            elif text.startswith('$(', pos):
                inner, pos = self.lex(pos + 2, ')', n)
                subs.append(inner)
                word.append('$(...)')
            elif c == '`':
                inner, pos = self.lex(pos + 1, '`', n)
                subs.append(inner)
                word.append('`...`')
            else:
                word.append(c)
                pos += 1
        raise Unreadable

    def _ansi(self, pos, n, word):
        text = self.text
        while pos < n:
            c = text[pos]
            if c == "'":
                return pos + 1
            if c == '\\' and pos + 1 < n:
                word.append(text[pos + 1])
                pos += 2
            else:
                word.append(c)
                pos += 1
        raise Unreadable

    def _balanced(self, pos, n, depth, opening, closing):
        text = self.text
        while pos < n and depth:
            depth += (text[pos] == opening) - (text[pos] == closing)
            pos += 1
        return pos


def _runs_a_shell(words):
    """Whether a simple command hands what it reads to a shell: a shell named anywhere among its words
    (`sudo -u x bash`, `docker exec -i c sh`), or a remote one (`ssh host`)."""
    return bool(words) and (os.path.basename(words[0]) == 'ssh' or any(os.path.basename(w) in SHELLS for w in words))


class _Where:
    """The folder a shell is in at one point of a line: a path, or None with the reason it cannot be told from the
    line; with the folder before the last cd (for `cd -`) and the stack of pushd."""

    def __init__(self, folder, why='', previous=None, stack=()):
        self.folder, self.why, self.previous, self.stack = folder, why, previous, list(stack)

    def copy(self):
        return _Where(self.folder, self.why, self.previous, self.stack)

    def take(self, other):
        self.folder, self.why, self.previous, self.stack = other.folder, other.why, other.previous, list(other.stack)

    def here(self):
        return self.folder, self.why

    def go(self, place):
        self.previous = self.here()
        self.folder, self.why = place

    def resolve(self, word, verb):
        """(folder, why) of a cd's operand, from this folder; glob characters are matched against the disk."""
        if UNEXPANDED.search(word):
            return None, f'`{verb} {word}` names its folder with a shell variable or a substitution, which a reader of the line cannot expand'
        path = os.path.expanduser(word)
        if not os.path.isabs(path):
            if self.folder is None:
                return None, self.why
            path = os.path.join(self.folder, path)
        if any(c in word for c in '*?['):
            matches = [m for m in glob.glob(path) if os.path.isdir(m)]
            if len(matches) != 1:
                return None, f'`{verb} {word}` matches {len(matches)} folders on this disk, so its folder cannot be told'
            path = matches[0]
        return os.path.normpath(path), ''

    def change(self, words):
        """Apply a cd, pushd or popd that the shell itself runs (its options -L, -P, -e, -@ and -- left out)."""
        name, operands, ended = words[0], [], False
        for word in words[1:]:
            if not ended and word == '--':
                ended = True
            elif not ended and len(word) > 1 and word[0] in '-+' and not (name == 'cd' and word == '-'):
                if name != 'cd' and (word[1:].isdigit() or word == '-n'):
                    if word == '-n':
                        return  # pushd -n and popd -n change only the stack
                    self.go((None, f'`{name} {word}` turns the stack of folders, which a reader of the line does not follow'))
                    return
            else:
                operands.append(word)
        if name == 'popd':
            if self.stack:
                self.go(self.stack.pop())
            return
        if name == 'pushd':
            if not operands:
                if self.stack:
                    top = self.stack.pop()
                    self.stack.append(self.here())
                    self.go(top)
                return
            target = self.resolve(operands[0], name)
            self.stack.append(self.here())
            self.go(target)
            return
        if not operands:
            self.go((os.path.expanduser('~'), ''))
        elif operands[0] == '-':
            self.go(self.previous or (None, '`cd -` goes back to a folder that this line does not name'))
        else:
            self.go(self.resolve(operands[0], name))


def _folder_builtin(words):
    """The words of a cd, pushd or popd that the shell itself runs (after assignments, keywords, `command` or
    `builtin`); None for any other command, and for one started through another program: `timeout 5 cd X` runs no
    shell's builtin and changes nothing."""
    i = 0
    while i < len(words) and (ASSIGNMENT.match(words[i]) or words[i] in KEYWORDS):
        i += 1
    while i < len(words) and words[i] in ('command', 'builtin'):
        i += 1
    return words[i:] if i < len(words) and words[i] in FOLDER_BUILTINS else None


def _commands(lexer, tokens, depth, where):
    """The simple commands of a token list, in order, each as (words, folder, why): wrappers and the shell's own
    keywords taken off, the text given to `sh -c` read too; after each, the commands of its substitutions, and after
    each pipeline the commands of the here-documents a shell of that pipeline reads. The folder is where the command
    runs, from `where` and the cd, pushd and popd before it, scoped as the shell scopes them: a subshell's, a
    pipeline's and a background job's cd ends with them, a substitution and a shell started with -c begin in the
    folder of the command and keep their cd to themselves, eval keeps it. The here-documents no shell reads are added
    to the lexer's drops. None when a text handed to a shell cannot be read."""
    out, pipeline, scopes = [], [], []
    current, subs, heredocs, skip = [], [], [], False

    def end_command(ending):
        nonlocal current, subs, heredocs
        words = _unwrap(current)
        in_pipeline = bool(pipeline) or ending in PIPES
        pipeline.append((words, heredocs, where.copy()))
        found = [(words, *where.here())] if words else []
        if words:
            name = os.path.basename(words[0])
            inner, own = None, False
            if name in SHELLS:
                at = next((i for i, w in enumerate(words[1:], 1) if SHELL_COMMAND_OPTION.fullmatch(w)), None)
                if at is not None and at + 1 < len(words):
                    inner = words[at + 1]
            elif name == 'eval':
                inner, own = ' '.join(words[1:]), True
            if inner is not None and depth < 3:
                found = _read_in(inner, depth + 1, where if own else where.copy())
        for inner_tokens in subs:
            more = _commands(lexer, inner_tokens, depth, where.copy())
            found = None if found is None or more is None else found + more
        change = _folder_builtin(current)
        if change and not in_pipeline and ending != '&':
            where.change(change)
        current, subs, heredocs = [], [], []
        return found

    def end_pipeline():
        found = []
        for i, (_, docs, there) in enumerate(pipeline):
            shell_reads = any(_runs_a_shell(w) for w, _, _ in pipeline[i:])
            for _, start, stop in docs:
                if start is None:
                    continue
                if shell_reads:
                    more = _commands(lexer, lexer.lex(start, None, stop)[0], depth, there.copy())
                    found = None if found is None or more is None else found + more
                else:
                    lexer.drops.append((start, stop))
        pipeline.clear()
        return found

    for token in list(tokens) + [('newline',)]:
        kind = token[0]
        if kind == 'word':
            subs += token[2]  # a substitution runs wherever it stands, in a redirection's target too
            if skip:
                skip = False  # the target of a redirection is a file, not a word of the command
            else:
                current.append(token[1])
            continue
        skip = False
        if kind == 'heredoc':
            heredocs.append(token)
            continue
        if kind == 'op' and token[1] in REDIRECTIONS:
            skip = True
            if current and current[-1].isdigit():
                current.pop()  # the descriptor number of 2>&1
            continue
        ending = token[1] if kind == 'op' else '\n'
        found = end_command(ending)
        if found is not None and ending not in PIPES:
            more = end_pipeline()
            found = None if more is None else found + more
        if found is None:
            return None
        out += found
        if ending == '(':
            scopes.append(where.copy())  # a subshell: what it changes ends at its `)`
        elif ending == ')' and scopes:
            where.take(scopes.pop())
    return out


def _read(command, where=None, depth=0):
    lexer = _Lexer(command)
    commands = _commands(lexer, lexer.lex(0)[0], depth, where or _Where(None))
    return commands, lexer.drops


def _read_in(command, depth, where):
    try:
        return _read(command, where, depth)[0]
    except Unreadable:
        return None


def _acting_text_by_pattern(command):
    """acting_text for a line that cannot be read as shell: here-documents found by their look alone."""
    out, pos = [], 0
    while True:
        m = HEREDOC.search(command, pos)
        if not m:
            break
        word = m.group(1) or m.group(2) or m.group(3)
        end = re.compile(r'^\t*' + re.escape(word) + r'[ \t]*$', re.M).search(command, m.end())
        body_end = end.end() if end else len(command)
        owner = re.split(r'[\n;|&(){}]', command[:m.start()])[-1].split()
        read_by_shell = any(os.path.basename(w) in SHELLS for w in owner) or '|' in m.group(4)
        out.append(command[pos:m.end()])
        if read_by_shell:
            out.append(command[m.end():body_end])
        pos = body_end
    out.append(command[pos:])
    return ''.join(out)


def acting_text(command):
    """The command without the text it only carries: comments, and the body of a here-document unless a shell
    reads it (bash <<EOF, cat <<EOF | sh), so a file being written (cat > file <<EOF, python3 - <<EOF) is not taken
    for a command being run. Lines joined by a backslash are one line."""
    try:
        _, drops = _read(command)
    except Unreadable:
        return _acting_text_by_pattern(command)
    out, pos = [], 0
    for start, stop in sorted(drops):
        if start >= pos:
            out.append(command[pos:start])
            pos = stop
    out.append(command[pos:])
    return ''.join(out)


def shell_commands(command, depth=0):
    """The simple commands a shell line runs, each as its list of words: comments left out, continuation lines
    joined, wrappers such as env or timeout and keywords such as `do` or `then` taken off, and read as commands too:
    the text given to `sh -c`, a command substitution (also inside double quotes) and a here-document a shell reads.
    None when the line cannot be read as shell (the caller then searches the text instead). A guard built on this
    is a guard rail, not a wall: a program can still hide a command where no reader of shell text finds it."""
    found = _read_in(command, depth, _Where(None))
    return None if found is None else [words for words, _, _ in found]


def commands_in_folders(command, cwd):
    """shell_commands with the folder each command runs in: [(words, folder, why)]. The folder starts at cwd and
    follows the line's own cd, pushd and popd; it is None, with why saying which word made it so, after a cd whose
    folder holds a shell variable or a substitution, or a `cd -` to a folder the line does not name. None when the
    line cannot be read as shell. The text inside quotes is never taken for a cd."""
    return _read_in(command, 0, _Where(cwd))


def _unwrap(words):
    """Drop leading VAR=value words, the shell's keywords and wrapper programs with their own options."""
    words = list(words)
    while words:
        if ASSIGNMENT.match(words[0]) or words[0] in KEYWORDS:
            words.pop(0)
        elif os.path.basename(words[0]) in WRAPPERS:
            wrapper = os.path.basename(words.pop(0))
            while words and (words[0].startswith('-') or (wrapper == 'env' and ASSIGNMENT.match(words[0]))):
                option = words.pop(0)
                if option in WRAPPER_OPTIONS_WITH_VALUE and words:
                    words.pop(0)
            if wrapper == 'timeout' and words:
                words.pop(0)  # the duration
        else:
            break
    return words


def git_subcommand(words):
    """("push", the words after it) for a git command line, skipping git's own options; (None, []) otherwise."""
    if not words or os.path.basename(words[0]) != 'git':
        return None, []
    i = 1
    while i < len(words) and words[i].startswith('-'):
        i += 2 if words[i] in GIT_VALUE_OPTIONS else 1
    return (words[i], words[i + 1:]) if i < len(words) else (None, [])


def _git_dash_c(words):
    """The values of git's own -C options, in order; an option of the subcommand (git switch -C NAME) is not one."""
    values, i = [], 1
    while i < len(words) and words[i].startswith('-'):
        if words[i] == '-C' and i + 1 < len(words):
            values.append(words[i + 1])
        i += 2 if words[i] in GIT_VALUE_OPTIONS else 1
    return values


def push_places(rest):
    """The remote and the refs of a `git push`, from the words after "push": its options are left out, and so is
    the value of -o (a push option such as ci.skip)."""
    places, skip = [], False
    for word in rest:
        if skip:
            skip = False
        elif word == '-o':
            skip = True
        elif not word.startswith('-'):
            places.append(word)
    return places


def git_folder(words, cwd):
    """The folder a git command line acts in: its -C options, else cwd. Each -C that is not absolute counts from the
    one before it, as git(1) says of several -C options."""
    folder = cwd
    for value in _git_dash_c(words):
        if value:  # -C "" leaves the folder as it is (git(1))
            path = os.path.expanduser(value)
            folder = path if os.path.isabs(path) else os.path.join(folder, path)
    return folder


def git_place(words, folder, why=''):
    """(folder, why) a git command line acts in, from the folder its shell is in (None, with why, when that cannot be
    told): each -C of git's own options, in order. (None, why) when a -C holds a shell variable or a substitution, or
    is relative to a folder that cannot be told."""
    for value in _git_dash_c(words):
        if not value:
            continue
        if UNEXPANDED.search(value):
            return None, f'`-C {value}` names the folder with a shell variable or a substitution, which a reader of the line cannot expand'
        path = os.path.expanduser(value)
        if os.path.isabs(path):
            folder, why = os.path.normpath(path), ''
        elif folder is not None:
            folder = os.path.normpath(os.path.join(folder, path))
    return folder, why


class HookError(Exception):
    """The hook cannot do its work, and the message says what to do."""


class Event:
    """One event of a tool, in plain terms."""

    def __init__(self, payload, dialect):
        names = DIALECTS[dialect]
        self.raw = payload
        self.dialect = dialect
        self.name = str(payload.get('hook_event_name') or payload.get('hookEventName') or '')
        self.kind = names['events'].get(self.name, 'other')
        tool_call = payload.get('toolCall') if isinstance(payload.get('toolCall'), dict) else {}
        raw_tool_name = str(payload.get('tool_name') or tool_call.get('name') or '')
        tool_input = payload.get('tool_input')
        if not isinstance(tool_input, dict):
            tool_input = tool_call.get('args')
        self.input = tool_input if isinstance(tool_input, dict) else {}
        if raw_tool_name == 'call_mcp_tool' and self.input.get('ServerName') and self.input.get('ToolName'):
            self.tool_name = f"mcp__{self.input['ServerName']}__{self.input['ToolName']}"
        else:
            self.tool_name = raw_tool_name
        self.tool = names['tools'].get(self.tool_name, self.tool_name)
        if self.tool_name == 'write_file' and self.input.get('Append'):
            self.tool = 'edit'
        self.agent = payload.get('agent_id') or None
        self.session = str(
            self.agent
            or payload.get('transcript_path')
            or payload.get('transcriptPath')
            or payload.get('session_id')
            or payload.get('conversationId')
            or 'unknown'
        )
        workspaces = payload.get('workspacePaths')
        first_ws = workspaces[0] if isinstance(workspaces, list) and workspaces else ''
        self.cwd = str(payload.get('cwd') or first_ws or os.getcwd())
        self.source = str(payload.get('source') or '')
        self.prompt = str(payload.get('prompt') or payload.get('lastUserInput') or '')
        self.command = str(self.input.get('command') or self.input.get('CommandLine') or '') if self.tool == 'shell' else ''
        self.path = ''
        self.paths = []
        self.text = ''
        self.whole = False
        if self.tool == 'read':
            self.path = self._absolute(self.input.get('file_path') or self.input.get('Path'))
            self.whole = not any(self.input.get(k) for k in ('offset', 'limit', 'StartLine', 'EndLine', 'ByteOffset'))
        elif self.tool in ('write', 'edit'):
            if self.tool_name == 'apply_patch':
                self.text = str(self.input.get('command') or '')
                self.paths = [self._absolute(p.strip()) for p in PATCH_FILE.findall(self.text)]
                self.path = self.paths[0] if self.paths else ''
            else:
                self.path = self._absolute(self.input.get('file_path') or self.input.get('Path'))
                self.paths = [self.path] if self.path else []
                if self.tool == 'write':
                    self.text = str(self.input.get('content') or self.input.get('Content') or '')
                else:
                    self.text = str(
                        self.input.get('new_string')
                        or self.input.get('Replacement')
                        or self.input.get('Content')
                        or ''
                    )
        elif self.tool == 'dispatch':
            prompt = self.input.get('prompt') or self.input.get('Prompt') or self.input.get('brief')
            self.text = prompt if isinstance(prompt, str) else json.dumps(self.input)
        elif self.tool == 'handback':
            self.text = str(self.input.get('message') or self.input.get('Message') or '')

    def _absolute(self, path):
        if not path:
            return ''
        path = os.path.expanduser(str(path))
        return path if os.path.isabs(path) else os.path.join(self.cwd, path)

    def acting_command(self):
        """The shell command without the text it only writes to files."""
        return acting_text(self.command)

    def commands(self):
        """The simple commands the shell line runs (see shell_commands); None when it cannot be read as shell."""
        return shell_commands(self.command)

    def commands_in_folders(self):
        """The simple commands the shell line runs, each with the folder it runs in (see commands_in_folders)."""
        return commands_in_folders(self.command, self.cwd)

    def working_folder(self, words=None):
        """One folder for the whole line: the folder of the first `cd DIR &&` found in its text, else the event's cwd.
        A line with several cd, or a cd written another way, needs commands_in_folders() instead."""
        m = re.search(r'(?:^|[;&|\n])\s*cd\s+("[^"]+"|\'[^\']+\'|\S+)\s*(?:&&|;|\n)', self.acting_command())
        if not m:
            return self.cwd
        path = os.path.expanduser(m.group(1).strip('\'"'))
        return path if os.path.isabs(path) else os.path.join(self.cwd, path)

    def reads(self, shell_reads=None):
        """The files this event read in full. A plain `cat FILE...` counts where the tool has no reading tool of
        its own, or where the hook's configuration says so ("shell_reads")."""
        if self.tool == 'read':
            return [self.path] if self.whole and self.path else []
        if shell_reads is None:
            shell_reads = DIALECTS[self.dialect]['shell_reads']
        if self.tool == 'shell' and shell_reads and not SHELL_SYNTAX.search(self.command):
            try:
                words = shlex.split(self.command)
            except ValueError:
                return []
            if len(words) > 1 and words[0] == 'cat' and not any(w.startswith('-') for w in words[1:]):
                return [self._absolute(w) for w in words[1:]]
        return []


class Kit:
    """What a hook's logic is handed besides the event: its configuration, its folders, its state and its logs."""

    def __init__(self, name, cfg, config_path):
        self.name = name
        self.cfg = cfg
        self.config_path = config_path
        self.now = time.time()
        workspace = cfg.get('workspace') or os.environ.get('SPARKY_WORKSPACE')
        if not workspace:
            raise HookError(f'no workspace: set "workspace" in {config_path}')
        self.workspace = os.path.abspath(os.path.expanduser(str(workspace)))
        self.state_dir = os.path.join(self.path('state'), name)
        self._state = None
        self._state_file = None
        self._lock = None

    def path(self, key):
        """A folder or file of the layout: "paths" in the configuration, else the default."""
        value = (self.cfg.get('paths') or {}).get(key, LAYOUT.get(key))
        if value is None:
            raise HookError(f'no path named "{key}": add it under "paths" in {self.config_path}')
        return self.resolve(value)

    def resolve(self, value):
        """A path of the configuration: absolute, or from the workspace, or from a folder of the layout when it is
        written "memory:file.md" or "skills:name/SKILL.md"."""
        value = str(value)
        key, colon, rest = value.partition(':')
        if colon and key in LAYOUT:
            return os.path.normpath(os.path.join(self.path(key), rest))
        value = os.path.expanduser(value)
        return os.path.normpath(value if os.path.isabs(value) else os.path.join(self.workspace, value))

    def lookup_hint(self, words):
        """The command that searches the memory by content, for a refusal or a reading text: the configuration's
        own text, none when it says false, else the lookup beside this file."""
        hint = self.cfg.get('lookup_hint', True)
        if hint is True:
            return f'python3 {os.path.join(os.path.dirname(os.path.abspath(__file__)), "design_lookup.py")} --memory {self.path("memory")} {words}'
        return hint or ''

    def on(self, key, default=True):
        """A switch under "on" in the configuration: what the hook enforces is the person's choice."""
        return bool((self.cfg.get('on') or {}).get(key, default))

    def bind(self, event):
        """Name the state of the session or agent this event belongs to. Nothing is read and no lock is taken until
        the hook's logic touches `state`."""
        os.makedirs(self.state_dir, exist_ok=True)
        key = hashlib.sha1(event.session.encode()).hexdigest()[:16]
        self._state_file = os.path.join(self.state_dir, key + '.json')
        self._prune()

    @property
    def state(self):
        """What this hook remembers for the session or agent: a dictionary, read behind a lock that is held until
        the run ends, so a tool that starts the hook several times at once cannot lose an update. A hook that keeps
        no state never takes the lock, and so never waits for another run of itself."""
        if self._state is None:
            if self._state_file is None:
                raise HookError('the state was asked for before the event was read')
            self._lock = open(self._state_file[:-5] + '.lock', 'w')
            for _ in range(50):  # parallel tool calls run this hook several times at once
                try:
                    fcntl.flock(self._lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except OSError:
                    time.sleep(0.1)
            else:
                raise HookError(f'state lock not taken after 5 s: {self._state_file}; retry after the other hook finishes')
            try:
                with open(self._state_file, encoding='utf-8') as f:
                    self._state = json.load(f)
            except (OSError, ValueError):
                self._state = {}
        return self._state

    def save_state(self):
        if self._state is not None:
            tmp = f'{self._state_file}.{os.getpid()}.tmp'
            with open(tmp, 'w', encoding='utf-8') as f:
                json.dump(self.state, f)
            os.replace(tmp, self._state_file)

    def _prune(self):
        """Once a day, drop the state of sessions not seen for "state_keep_days" (30) and move a log over 1 MiB aside (NAME.log.1, one older copy)."""
        stamp = os.path.join(self.state_dir, '.pruned')
        try:
            if self.now - os.path.getmtime(stamp) < 86400:
                return
        except OSError:
            pass
        with open(stamp, 'w'):
            pass
        keep = float(self.cfg.get('state_keep_days', 30)) * 86400
        for entry in os.scandir(self.state_dir):
            try:
                if entry.name.endswith(('.json', '.lock')) and self.now - entry.stat().st_mtime > keep:
                    os.unlink(entry.path)
                elif entry.name.endswith('.log') and entry.stat().st_size > 1 << 20:
                    os.replace(entry.path, entry.path + '.1')
            except OSError:
                pass

    def log(self, filename, line):
        write_log(self.state_dir, filename, line)

    # the plain answers
    @staticmethod
    def deny(reason):
        return {'decision': 'deny', 'reason': reason}

    @staticmethod
    def ask(reason):
        return {'decision': 'ask', 'reason': reason}

    @staticmethod
    def context(text):
        return {'context': text}


def write_log(folder, filename, line):
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, filename), 'a', encoding='utf-8') as f:
        f.write(time.strftime('%Y-%m-%dT%H:%M:%SZ ', time.gmtime()) + ' '.join(str(line).split()) + '\n')


def fallback_state_dir(name):
    base = os.environ.get('XDG_STATE_HOME') or os.path.join(os.path.expanduser('~'), '.local', 'state')
    return os.path.join(base, 'sparky-stereo-hooks', name)


def find_config(name, argv):
    """--config FILE, else SPARKY_HOOKS_CONFIG_DIR/<name>.json, else SPARKY_WORKSPACE/private/hooks/<name>.json."""
    if '--config' in argv:
        i = argv.index('--config')
        if i + 1 >= len(argv):
            raise HookError('--config needs a file')
        return argv[i + 1]
    if os.environ.get('SPARKY_HOOKS_CONFIG_DIR'):
        return os.path.join(os.environ['SPARKY_HOOKS_CONFIG_DIR'], name + '.json')
    if os.environ.get('SPARKY_WORKSPACE'):
        return os.path.join(os.environ['SPARKY_WORKSPACE'], LAYOUT['private'], 'hooks', name + '.json')
    raise HookError(f'no configuration named: wire the hook with --config /path/to/{name}.json')


def load_config(path):
    try:
        with open(path, encoding='utf-8') as f:
            cfg = json.load(f)
    except OSError as e:
        raise HookError(f'cannot read the configuration {path}: {e.strerror}') from e
    except ValueError as e:
        raise HookError(f'the configuration {path} is not valid JSON: {e}') from e
    if not isinstance(cfg, dict):
        raise HookError(f'the configuration {path} must be a JSON object')
    return cfg


def dialect_of(argv, cfg, payload=None):
    name = cfg.get('dialect') or os.environ.get('SPARKY_HOOK_DIALECT')
    if '--dialect' in argv and argv.index('--dialect') + 1 < len(argv):
        name = argv[argv.index('--dialect') + 1]
    if not name:
        name = 'antigravity' if isinstance(payload, dict) and 'hookEventName' in payload else 'claude'
    if name not in DIALECTS:
        raise HookError(f'unknown dialect "{name}": one of {", ".join(sorted(DIALECTS))}')
    return name


def _render_antigravity(event, decision, reason, context, notice):
    """Render an Antigravity hook answer in its camelCase schema."""
    if event.kind == 'before-tool':
        dec = decision if decision in ('allow', 'deny', 'ask', 'force_ask') else 'allow'
        out = {'decision': dec}
        msg = '\n'.join(x for x in (reason, notice, context) if x)
        if msg:
            out['reason'] = msg
        return out
    if event.kind in ('session-start', 'prompt'):
        if decision == 'deny':
            msg = reason or notice or 'Blocked by hook.'
            return {'injectSteps': [{'errorMessage': {'userMessage': msg}}], 'terminationBehavior': 'terminate'}
        if decision == 'ask' and reason:
            context = '\n'.join(x for x in (context, reason) if x)
        msg = '\n\n'.join(x for x in (notice, context) if x)
        if msg:
            return {'injectSteps': [{'systemMessage': {'systemMessage': msg}}]}
    return {}


def render(event, answer, ask_becomes='deny'):
    """The plain answer in the tool's own JSON; None when there is nothing to say."""
    out = {}
    answer = answer or {}
    if answer.get('notice'):
        out['systemMessage'] = str(answer['notice'])
    decision, reason = answer.get('decision'), str(answer.get('reason') or '')
    context = answer.get('context')
    if decision == 'ask' and not DIALECTS[event.dialect]['can_ask']:
        if ask_becomes == 'context':
            decision, context = None, '\n'.join(x for x in (context, reason) if x)
        else:
            decision = 'deny'
            reason += '\nThis tool cannot put the question to the person from a hook, so the call is refused: fix what is named above, or let the person run it.'
    if context and len(context) > CONTEXT_LIMIT:
        context = context[:CONTEXT_LIMIT] + '\n[cut here: the rest did not fit]'
    if event.dialect == 'antigravity':
        return _render_antigravity(event, decision, reason, context, out.get('systemMessage'))
    if event.kind == 'before-tool':
        specific = {'hookEventName': event.name}
        if decision:
            specific['permissionDecision'] = decision
            specific['permissionDecisionReason'] = reason
        if context:
            specific['additionalContext'] = context
        if len(specific) > 1:
            out['hookSpecificOutput'] = specific
    elif event.kind == 'before-compact':
        # Claude Code takes this event's plain stdout as instructions for the summary; JSON would be read as text.
        return context or None
    else:
        if decision == 'deny' and event.kind in ('prompt', 'agent-stop'):
            out['decision'], out['reason'] = 'block', reason
        if context and event.kind in ('prompt', 'session-start', 'after-tool', 'agent-start'):
            out['hookSpecificOutput'] = {'hookEventName': event.name, 'additionalContext': context}
    return out or None


def main(name, handle, argv=None):
    """Run one hook: read the event, answer, and never let a failure of the hook stop the action."""
    argv = sys.argv[1:] if argv is None else argv
    state_dir = fallback_state_dir(name)
    dialect = os.environ.get('SPARKY_HOOK_DIALECT') or 'claude'
    if '--dialect' in argv and argv.index('--dialect') + 1 < len(argv):
        dialect = argv[argv.index('--dialect') + 1]
    event_name = ''
    try:
        payload = json.load(sys.stdin)
        if not isinstance(payload, dict):
            raise HookError('the event on stdin is not a JSON object')
        event_name = str(payload.get('hookEventName') or payload.get('hook_event_name') or '')
        config_path = find_config(name, argv)
        cfg = load_config(config_path)
        dialect = dialect_of(argv, cfg, payload)
        event = Event(payload, dialect)
        if not cfg.get('enabled', True):
            if dialect == 'antigravity':
                sys.stdout.write(json.dumps(render(event, None, cfg.get('ask_becomes', 'deny'))))
            return 0
        kit = Kit(name, cfg, config_path)
        state_dir = kit.state_dir
        kit.bind(event)
        answer = handle(event, kit)
        kit.save_state()
        if event.dialect == 'antigravity':
            sys.stdout.write(json.dumps(render(event, answer, cfg.get('ask_becomes', 'deny'))))
        elif answer:
            out = render(event, answer, cfg.get('ask_becomes', 'deny'))
            if out:
                sys.stdout.write(out if isinstance(out, str) else json.dumps(out))
    except Exception as e:  # fail open, and say so
        try:
            write_log(state_dir, 'errors.log', traceback.format_exc().replace('\n', ' | '))
            where = os.path.join(state_dir, 'errors.log')
        except Exception:
            where = 'no log could be written'
        problem = str(e) if isinstance(e, HookError) else f'{type(e).__name__}: {e}'
        notice = f'Hook {name} could not run and let the action through: {problem} ({where})'
        if dialect == 'antigravity':
            if event_name == 'PreToolUse':
                out = {'decision': 'allow', 'reason': notice}
            elif event_name in ('SessionStart', 'PreInvocation'):
                out = {'injectSteps': [{'systemMessage': {'systemMessage': notice}}]}
            else:
                out = {}
            sys.stdout.write(json.dumps(out))
        elif event_name != 'PreCompact':  # that event's stdout becomes the summary's instructions: say nothing there
            sys.stdout.write(json.dumps({'systemMessage': notice}))
    return 0
