# SPDX-License-Identifier: GPL-2.0-or-later
"""lane-keeper: each event piped into the hook, the lane folder read afterwards."""
import json
import os
import sys
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'lib'))
import testkit  # noqa: E402


class LaneKeeper(testkit.HookCase):
    hook = 'lane-keeper'

    def setUp(self):
        super().setUp()
        self.lane = os.path.join(self.ws, 'partners', 'queue', 'demo-lane')

    def dispatch(self, agent='agent-1', lane=None, response=None):
        prompt = f'Your brief is the file {os.path.join(lane or self.lane, "BRIEF.md")}. Read it whole.'
        if response is None:
            response = {'isAsync': True, 'status': 'async_launched', 'agentId': agent}
        return self.run_hook(self.event('PostToolUse', 'Agent', {'prompt': prompt}, tool_response=response))

    def handback(self, agent='agent-1', message='STATUS: review\n\n# Report\n'):
        return self.run_hook(self.event('PostToolUse', 'SubagentHandback', {'message': message}, agent=agent))

    def stop(self, agent='agent-1', **more):
        return self.run_hook(self.event('SubagentStop', agent=agent, stop_hook_active=False, **more))

    def read(self, name):
        with open(os.path.join(self.lane, name), encoding='utf-8') as f:
            return f.read()

    def test_a_handed_back_report_is_saved_in_the_lane_folder(self):
        self.assertIsNone(self.dispatch())
        self.assertIsNone(self.handback())
        self.assertEqual(self.read('REPORT.md'), 'STATUS: review\n\n# Report\n')
        self.assertIsNone(self.stop())  # after its hand-back a lane may end

    def test_a_second_report_never_replaces_the_first(self):
        self.dispatch()
        self.handback()
        self.run_hook(self.event('SubagentStart', agent='agent-1'))  # the lane is continued
        self.handback(message='STATUS: blocked\nsecond')
        self.assertEqual(self.read('REPORT.md'), 'STATUS: review\n\n# Report\n')
        others = [n for n in os.listdir(self.lane) if n.startswith('REPORT-handback-')]
        self.assertEqual(len(others), 1)
        self.assertEqual(self.read(others[0]), 'STATUS: blocked\nsecond\n')

    def test_an_agent_that_is_no_lane_is_left_alone(self):
        self.assertIsNone(self.handback(agent='stranger'))
        self.assertIsNone(self.stop(agent='stranger'))
        self.assertIsNone(self.run_hook(self.event('SubagentStop', stop_hook_active=False, agent_type='')))
        self.assertFalse(os.path.exists(os.path.join(self.lane, 'REPORT.md')))

    def test_a_dispatch_that_names_no_lane_of_the_queue_maps_nothing(self):
        outside = os.path.join(self.tmp, 'elsewhere', 'demo-lane')
        testkit.write(os.path.join(outside, 'BRIEF.md'), testkit.GOOD_BRIEF)
        self.dispatch(lane=outside)
        self.handback()
        self.assertFalse(os.path.exists(os.path.join(outside, 'REPORT.md')))
        self.assertFalse(os.path.exists(os.path.join(self.lane, 'REPORT.md')))

    def test_a_reviewer_that_reads_the_brief_is_not_the_lane(self):
        prompt = f'Read {os.path.join(self.lane, "BRIEF.md")} and the diff.'
        self.run_hook(self.event('PostToolUse', 'Agent', {'prompt': prompt, 'subagent_type': 'sparky-reviewer'},
                                 tool_response={'agentId': 'agent-1'}))
        self.handback()
        self.assertFalse(os.path.exists(os.path.join(self.lane, 'REPORT.md')))
        self.assertIsNone(self.stop())

    def test_the_agent_is_found_in_a_text_response_too(self):
        self.dispatch(response='Async agent launched successfully.\nagentId: agent-1 (internal)')
        self.handback()
        self.assertTrue(os.path.exists(os.path.join(self.lane, 'REPORT.md')))

    def test_a_lane_that_ends_without_a_hand_back_is_told_then_recorded(self):
        self.dispatch()
        for _ in range(3):
            out = self.stop()
            self.assertEqual(out.get('decision'), 'block')
            self.assertIn('SubagentHandback', out.get('reason'))
        self.assertIsNone(self.stop())
        self.assertIn('without a hand-back', json.loads(self.read('.stopped'))['why'])
        told = self.added_context(self.run_hook(self.event('UserPromptSubmit', prompt='status?')))
        self.assertIn('demo-lane', told)
        self.assertIsNone(self.run_hook(self.event('UserPromptSubmit', prompt='again?')))  # told once
        self.run_hook(self.event('SubagentStart', agent='agent-1'))  # resumed: the record goes
        self.assertFalse(os.path.exists(os.path.join(self.lane, '.stopped')))
        self.assertEqual(self.stop().get('decision'), 'block')

    def test_the_stop_guard_is_the_persons_choice(self):
        self.configure(on={'guard_stop': False})
        self.dispatch()
        self.assertIsNone(self.stop())

    def test_a_turn_that_ends_on_an_api_error_is_recorded(self):
        self.dispatch()
        self.assertIsNone(self.run_hook(self.event('StopFailure', agent='agent-1', error='rate_limit', error_details='429')))
        record = json.loads(self.read('.stopped'))
        self.assertEqual(record['error'], 'rate_limit')
        self.assertIn('rate_limit', self.added_context(self.run_hook(self.event('UserPromptSubmit', prompt='x'))))

    def test_each_line_of_the_log_carries_one_time(self):
        self.dispatch()
        self.run_hook(self.event('StopFailure', agent='agent-1', error='rate_limit', error_details='429'))
        self.run_hook(self.event('SubagentStart', agent='agent-1'))
        for _ in range(4):
            self.stop()
        self.run_hook(self.event('SubagentStart', agent='agent-1'))
        self.handback()
        lines = self.log('lanes.log').splitlines()
        self.assertEqual(len(lines), 3)
        for line in lines:
            self.assertRegex(line, r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ demo-lane ')

    def test_tokens_and_time_are_written_each_answer_counted_once(self):
        transcript = os.path.join(self.tmp, 'agent-1.jsonl')
        usage = {'input_tokens': 10, 'output_tokens': 5, 'cache_read_input_tokens': 100, 'cache_creation_input_tokens': 7}
        rows = [
            {'type': 'user', 'timestamp': '2026-01-01T10:00:00.000Z', 'message': {'role': 'user', 'content': 'go'}},
            {'type': 'assistant', 'timestamp': '2026-01-01T10:00:05.000Z',
             'message': {'id': 'm1', 'usage': usage, 'content': [{'type': 'text', 'text': 'a'}]}},
            {'type': 'assistant', 'timestamp': '2026-01-01T10:00:06.000Z',
             'message': {'id': 'm1', 'usage': usage, 'content': [{'type': 'tool_use', 'name': 'Bash', 'input': {}}]}},
            {'type': 'assistant', 'timestamp': '2026-01-01T10:10:00.000Z',
             'message': {'id': 'm2', 'usage': usage, 'content': [{'type': 'text', 'text': 'b'}]}},
        ]
        testkit.write(transcript, ''.join(json.dumps(r) + '\n' for r in rows) + 'not json\n')
        self.dispatch()
        self.handback()
        self.stop(agent_transcript_path=transcript)
        got = json.loads(self.read('usage.json'))
        self.assertEqual(got['tokens'], {'input_tokens': 20, 'output_tokens': 10, 'cache_read_input_tokens': 200,
                                         'cache_creation_input_tokens': 14})
        self.assertEqual((got['answers'], got['tool_calls'], got['wall_seconds']), (2, 1, 600))

    def test_a_lanes_compaction_is_told_what_must_survive_as_plain_text(self):
        self.dispatch()
        r = self.run_raw(json.dumps(self.event('PreCompact', agent='agent-1', trigger='auto', custom_instructions=None)))
        self.assertEqual((r.returncode, r.stderr), (0, ''))
        self.assertIn(os.path.join(os.path.realpath(self.lane), 'BRIEF.md'), r.stdout)
        self.assertFalse(r.stdout.lstrip().startswith('{'))
        main = self.run_raw(json.dumps(self.event('PreCompact', trigger='auto', custom_instructions=None)))
        self.assertEqual(main.stdout, '')  # the coordinator's own compaction is not this hook's

    def test_a_failure_of_the_hook_says_nothing_into_a_compaction(self):
        r = self.run_raw(json.dumps(self.event('PreCompact', agent='agent-1', trigger='auto')), config=os.path.join(self.tmp, 'missing.json'))
        self.assertEqual((r.returncode, r.stdout), (0, ''))


if __name__ == '__main__':
    unittest.main()
