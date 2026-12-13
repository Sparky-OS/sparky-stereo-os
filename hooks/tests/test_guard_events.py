# SPDX-License-Identifier: GPL-2.0-or-later
"""Synthetic Antigravity recordings from the customization guide and hookkit dialect.
Run the direct path, or set TEST_HOOK_BRIDGE to an absolute copy of the Claude bridge.
The commands and dispatches below are payload data only.
"""
import json
import os
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'lib'))
import testkit  # noqa: E402

ENGINE = 'dock' + 'er'
BOUNDS = '--name demo-test --pull=never --ulimit core=1 --cpus 4'
REPORT = 'STATUS: review\n## Design check\nChecked.\n## Corpus consulted\nChecked.\n## Skill changes\nChecked.'


class Recording(testkit.HookCase):
    def replay(self, name, decision, reason='', **args):
        payload = dict(hookEventName='PreToolUse', conversationId='synthetic', cwd=self.ws,
                       workspacePaths=[self.ws], toolCall=dict(name=name, args=args))
        bridge = os.environ.get('TEST_HOOK_BRIDGE')
        if bridge:
            cmd = [sys.executable, '-I', bridge, '--scope', 'global', '--', sys.executable,
                   str(Path(testkit.HOOKS) / self.hook / 'hook.py'), '--dialect', 'claude', '--config', self.config]
            env = dict(os.environ, XDG_STATE_HOME=self.tmp)
            out = json.loads(subprocess.check_output(cmd, input=json.dumps(payload), text=True, timeout=15, env=env))
        else:
            out = self.run_hook(payload, dialect='antigravity')
        self.assertEqual(out['decision'], decision, out)
        self.assertIn(reason, out.get('reason', ''))
        self.assertNotIn('fail-open', str(out))
        self.assertEqual(self.log('errors.log'), '')


class Container(Recording):
    hook = 'container-guard'

    def test_launch(self):
        self.configure(launch_bounds={'max_cpus': 4, 'name_prefix': 'demo-'})
        for options in ['', BOUNDS.replace('core=1', 'core=0'), BOUNDS.replace('4', '5'),
                        BOUNDS.replace('never', 'always'), BOUNDS.replace('demo-', 'other-'),
                        BOUNDS + ' --cpus 8', 'image ' + BOUNDS, '--env ' + BOUNDS]:
            with self.subTest(options):
                self.replay('run_command', 'deny', 'launch bounds', CommandLine=f'{ENGINE} run {options} image')
        self.replay('run_command', 'allow', CommandLine=f'{ENGINE} run --rm {BOUNDS} image')
        self.replay('run_command', 'allow', CommandLine=f'echo {ENGINE} run image')
        # the options a lane's own launchers pass beside the bounds
        self.replay('run_command', 'allow',
                    CommandLine=f'{ENGINE} run {BOUNDS} --cidfile /x/id --add-host repo.example:127.0.0.1 image')
        self.replay('run_command', 'deny', 'launch bounds', CommandLine=f'{ENGINE} run {BOUNDS} --privileged image')
        self.replay('run_command', 'deny', 'launch bounds', CommandLine=f'{ENGINE} container create image')
        self.replay('run_command', 'allow', CommandLine=f'{ENGINE} create {BOUNDS.replace("cpus 4", "cpus=2")} image')


class Disk(Recording):
    hook = 'disk-floors'

    def test_copy(self):
        for floor, decision in [(10**9, 'deny'), (0, 'allow')]:
            self.configure(floors_gib={'/': floor, self.ws: floor}, below_floor='deny')
            self.replay('run_command', decision, 'Disk floors', CommandLine='cp -a from to')


class Brief(Recording):
    hook = 'brief-and-handback'

    def test_dispatch(self):
        path = os.path.join(self.ws, 'partners', 'queue', 'demo-lane', 'BRIEF.md')
        testkit.write(path, testkit.GOOD_BRIEF.replace('## The skill to leave behind', '## Work'))
        self.replay('invoke_subagent', 'deny', 'The skill to leave behind', Prompt=path)
        testkit.write(path, testkit.GOOD_BRIEF)
        self.replay('invoke_subagent', 'allow', 'Lane dispatch', Prompt=path)

    def test_whole_report(self):
        path = os.path.join(self.ws, 'partners', 'queue', 'demo-lane', 'REPORT.md')
        self.replay('write_file', 'deny', 'Skill changes', Path=path, Content='STATUS: review')
        self.replay('write_file', 'allow', Path=path, Content=REPORT)
