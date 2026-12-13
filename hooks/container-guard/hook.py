#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""container-guard: on a machine where every partner shares one container daemon, a command acts only on the
containers it names as its own.

Before a shell command, refused:
  an action (kill, stop, rm, restart, pause) on a list of containers that no filter narrows
  (`docker kill $(docker ps -q)`, `docker ps -q | xargs docker stop`);
  an action that names one of the services the configuration protects;
  with "refuse_global_prune" on, a prune of everything on the daemon.
README.md beside this file has the configuration and the reasons.
"""
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'lib'))
import hookkit  # noqa: E402

ACTIONS = r'(?:kill|stop|rm|restart|pause)'


def reason_for(command, cfg):
    engines = '(?:' + '|'.join(re.escape(e) for e in cfg.get('engines') or ['docker', 'podman']) + ')'
    act = re.compile(r'\b' + engines + r'\s+(?:container\s+)?' + ACTIONS + r'\b')
    protected = [p for p in cfg.get('protected') or [] if p]
    if protected:
        service = re.compile(r'\b' + engines + r'\s+(?:container\s+|compose\s+)?' + ACTIONS + r'\b[^|;&\n]*(?<![\w.-])(?:'
                             + '|'.join(re.escape(p) for p in protected) + r')(?![\w.-])')
        if service.search(command):
            return ('this names a service that stays running on this machine (' + ', '.join(protected) + '). '
                    'Act only on your own containers, by name.')
    if cfg.get('refuse_unfiltered_lists', True) and act.search(command):
        listing = r'\b' + engines + r'\s+(?:container\s+)?(?:ps|ls)\b'
        lists = [m.group(1) for m in re.finditer(r'\$\(\s*' + listing + r'([^)]*)\)', command)]
        lists += [m.group(1) for m in re.finditer(r'`\s*' + listing + r'([^`]*)`', command)]
        lists += [m.group(1) for m in re.finditer(listing + r'([^|;&\n]*)\|[^;\n]*\b(?:xargs|while)\b', command)]
        if any(not re.search(r'--filter|(?:^|\s)-f[\s=]', options) for options in lists):
            return ('this would act on every container of the shared daemon, other people\'s services and other lanes\' work '
                    'included. Act only on your own containers, by name or with a filter on your own prefix '
                    '(ps -q --filter name=YOUR_PREFIX).')
    if cfg.get('refuse_global_prune', False):
        prune = re.search(r'\b' + engines + r'\s+(?:system|image|container|volume|builder|network)\s+prune\b([^|;&\n]*)', command)
        if prune and not re.search(r'--filter\s+\S*label', prune.group(1)):
            return ('a prune removes what every lane on the shared daemon left unused, bases that other lanes pinned among '
                    'them. Remove your own images and containers by name.')
    return ''


def launch_problem(event, kit):
    limits = kit.cfg.get('launch_bounds')
    if not limits:
        return ''
    prefix = limits.get('name_prefix', '')
    if limits.get('queue_only'):
        relative = os.path.relpath(event.cwd, kit.path('queue'))
        lane = relative.split(os.sep)[0]
        if lane in ('.', '..'):
            return ''
        prefix = lane + '-'
        try:
            with open(os.path.join(kit.path('queue'), lane, '.prefix'), encoding='utf-8') as f:
                prefix = next(iter(f.read(256).split()), prefix)
        except FileNotFoundError:
            pass
    maximum = limits['max_cpus']
    advice = (f'launch bounds require --pull=never --ulimit core=1 --cpus N (0 < N <= {maximum})'
              + (f' --name {prefix}NAME' if prefix else '') + ' before the image. Use explicit options.')
    engines = kit.cfg.get('engines') or ['docker', 'podman']
    commands = event.commands()
    if commands is None:
        return advice if any(e in event.acting_command() for e in engines) else ''
    for words in commands:
        if os.path.basename(words[0]) not in engines:
            continue
        args = words[1:]
        if args[:1] == ['container']:
            args = args[1:]
        if args[:1] not in (['create'], ['run']):
            if args and args[0].startswith('-') and any(a in ('create', 'run') for a in args):
                return advice
            continue
        # Stop at the image. Unknown options could consume a required flag as their value.
        flags = {}
        tail = iter(args[1:])
        for word in tail:
            if not word.startswith('-') or word == '--':
                break
            key, sep, value = word.partition('=')
            if key in ('--rm', '--init', '-i', '-t', '-it', '-d', '--detach', '--read-only', '--interactive', '--tty'):
                continue
            if key not in ('--pull', '--ulimit', '--cpus', '--name', '--platform', '--network', '--net',
                           '-v', '--volume', '--mount', '-e', '--env', '--env-file', '-u', '--user', '-w',
                           '--workdir', '--memory', '--memory-swap', '--pids-limit', '--label', '--entrypoint',
                           '--security-opt', '--cap-drop', '--tmpfs', '--group-add', '--device', '--shm-size',
                           '--cidfile', '--add-host', '-h', '--hostname'):
                return advice
            if not sep:
                value = next(tail, '')
            if key == '--ulimit' and not value.startswith('core='):
                continue
            if key in ('--pull', '--ulimit', '--cpus', '--name'):
                if key in flags:
                    return advice
                flags[key] = value
        cpus = flags.get('--cpus', '')
        if (flags.get('--pull') != 'never' or flags.get('--ulimit') != 'core=1'
                or not re.fullmatch(r'[0-9]+(?:\.[0-9]+)?', cpus) or not 0 < float(cpus) <= maximum
                or not flags.get('--name', '').startswith(prefix)):
            return advice
    return ''


def handle(event, kit):
    if event.kind != 'before-tool' or event.tool != 'shell':
        return None
    command = event.acting_command()
    why = reason_for(command, kit.cfg) or launch_problem(event, kit)
    if not why:
        return None
    kit.log('refused.log', ' '.join(command.split())[:200])
    return kit.deny('Refused: ' + why)


if __name__ == '__main__':
    sys.exit(hookkit.main('container-guard', handle))
