import configparser
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
UNITS = ('elephant.service', 'xdg-desktop-portal.service', 'xdg-desktop-portal-gtk.service', 'xdg-desktop-portal-wlr.service', 'xdg-desktop-portal-shojiwm.service')


class UnitOwnershipTests(unittest.TestCase):
    def read_unit(self, name):
        p = ROOT / 'config/systemd/user' / name
        self.assertTrue(p.is_file(), f'Missing session ownership definition: {name}')
        parser = configparser.ConfigParser(interpolation=None)
        parser.read(p)
        return parser

    def test_stop_lease_contains_only_explicit_desktop_services(self):
        target = self.read_unit('tab-stack-session.target')
        self.assertEqual(set(target['Unit']['Wants'].split()), set(UNITS))
        self.assertEqual(target['Unit']['StopWhenUnneeded'], 'no')
        self.assertNotIn('Install', target)
        self.assertFalse(any(key in target['Unit'] for key in ('Requires', 'BindsTo', 'PartOf')))
        for unit in UNITS:
            source = unit if unit == 'elephant.service' else unit + '.d/tab-stack-session.conf'
            definition = self.read_unit(source)
            self.assertEqual(definition['Unit']['PartOf'].split(), ['tab-stack-session.target'])
            self.assertEqual(definition['Service']['TimeoutStopSec'], '10s')
            self.assertNotIn('Install', definition)

    def test_elephant_runs_portable_executable_with_bounded_restart(self):
        definition = self.read_unit('elephant.service')
        self.assertEqual(definition['Service']['ExecStart'], '/usr/bin/elephant')
        self.assertEqual(definition['Service']['Restart'], 'on-failure')
        self.assertEqual(definition['Service']['RestartSec'], '2')


if __name__ == '__main__':
    unittest.main()

# These tests catch takeover, partial startup leakage, and stale environment cleanup.
import dataclasses
import fcntl
import os
import sys
import tempfile
from unittest.mock import patch
sys.path.insert(0, str(ROOT / 'config/shojiwm/scripts'))
import session_state as state
import session_lifecycle as lifecycle
from session_fixtures import Backend, TARGET


class LifecycleTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.backend = Backend(self.temp.name)

    def ready_record(self):
        b = self.backend
        state.prepare_runtime(b.runtime)
        state.save_session(b.runtime, state.SessionRecord(b.owner, b.child_identity, 'starting', UNITS))
        return {**b.environment, 'TAB_STACK_SESSION_TOKEN': b.owner.token}

    def test_other_graphical_login_is_not_stopped(self):
        b = self.backend
        b.records.append({'Id': '9', 'User': str(os.getuid()), 'Type': 'x11', 'Class': 'user'})
        with self.assertRaises(ValueError):
            lifecycle.start_session(b, b.environment)
        self.assertIsNone(b.spawn_env)
        self.assertEqual(b.calls, [])

    def test_active_legacy_backend_refused_before_spawn(self):
        b = self.backend
        b.states['elephant.service'] = 'active'
        with self.assertRaises(ValueError):
            lifecycle.start_session(b, b.environment)
        self.assertEqual(b.states['elephant.service'], 'active')
        self.assertIsNone(b.spawn_env)

    def test_duplicate_lock_and_stale_marker_refused(self):
        b = self.backend
        state.prepare_runtime(b.runtime)
        with (b.runtime / 'lock').open('w') as lock:
            os.chmod(lock.name, 0o600)
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            with self.assertRaises(ValueError):
                lifecycle.start_session(b, b.environment)
        state.save_session(b.runtime, state.SessionRecord(b.owner, None, 'failed-cleanup', ()))
        with self.assertRaises(ValueError):
            lifecycle.start_session(b, b.environment)
        self.assertEqual(b.calls, [])

    def test_wrong_token_caller_peer_and_environment_cause_no_service_writes(self):
        env = self.ready_record()
        b = self.backend
        for case in ('token', 'caller', 'peer', 'environment', 'reused'):
            with self.subTest(case=case):
                b.caller_valid = case != 'caller'
                b.peer_valid = case != 'peer'
                b.owner = dataclasses.replace(b.owner, start_ticks=124 if case == 'reused' else 123)
                invalid = dict(env)
                if case == 'token': invalid['TAB_STACK_SESSION_TOKEN'] = 'wrong'
                if case == 'environment': invalid.pop('WAYLAND_DISPLAY')
                with self.assertRaises(ValueError):
                    lifecycle.ready_session(b, invalid)
                self.assertEqual(b.calls, [])

    def test_ready_imports_before_service_refresh_and_duplicate_is_idempotent(self):
        env = self.ready_record()
        b = self.backend
        b.states['xdg-desktop-portal.service'] = 'active'  # D-Bus startup since baseline.
        lifecycle.ready_session(b, env)
        self.assertEqual(state.load_session(b.runtime).phase, 'ready')
        self.assertEqual(b.manager['DISPLAY'], ':2')
        self.assertEqual(b.calls[0][0][:2], ['dbus-update-activation-environment', '--systemd'])
        self.assertTrue(all(b.states[u] == 'active' for u in UNITS))
        previous = len(b.calls)
        lifecycle.ready_session(b, env)
        self.assertEqual(len(b.calls), previous)

    def test_failed_service_does_not_signal_success_and_partial_import_is_owned(self):
        env = self.ready_record()
        b = self.backend
        b.fail_unit = 'elephant.service'
        with self.assertRaises(ValueError):
            lifecycle.ready_session(b, env)
        self.assertNotEqual(state.load_session(b.runtime).phase, 'ready')
        lifecycle.cleanup_session(b, b.owner)
        self.assertFalse((b.runtime / 'owner.json').exists())
        self.assertEqual(b.manager, {})
        self.assertTrue(all(b.states[u] == 'inactive' for u in UNITS))

    def test_cleanup_preserves_changed_foreign_values_and_invalidates_owned_dbus_values(self):
        env = self.ready_record()
        b = self.backend
        lifecycle.ready_session(b, env)
        b.manager['DISPLAY'] = ':foreign'
        lifecycle.cleanup_session(b, b.owner)
        self.assertEqual(b.manager, {'DISPLAY': ':foreign'})
        invalidation = next(argv for argv, _ in b.calls if argv[0] == 'dbus-update-activation-environment' and argv[1] != '--systemd')
        self.assertIn('WAYLAND_DISPLAY=', invalidation)
        self.assertFalse(any(arg.startswith('DISPLAY=') for arg in invalidation))

    def test_cleanup_failure_retains_guard_and_command_budget(self):
        env = self.ready_record()
        b = self.backend
        lifecycle.ready_session(b, env)
        b.fail_command = 'stop'
        with self.assertRaises(Exception):
            lifecycle.cleanup_session(b, b.owner)
        self.assertEqual(state.load_session(b.runtime).phase, 'failed-cleanup')
        self.assertTrue(all(0 < timeout <= 10 for _, timeout in b.calls))

    def test_compositor_exit_before_ready_cleans_only_owned_lease(self):
        b = self.backend
        b.exit_before_ready = True
        self.assertEqual(lifecycle.start_session(b, b.environment), 1)
        self.assertFalse((b.runtime / 'owner.json').exists())
        self.assertTrue(all(b.states[u] == 'inactive' for u in UNITS))

    def test_normal_exit_status_preserved_with_complete_cleanup(self):
        b = self.backend
        self.assertEqual(lifecycle.start_session(b, b.environment), 3)
        self.assertFalse((b.runtime / 'owner.json').exists())
        self.assertEqual(b.manager, {})
        self.assertTrue(all(b.states[u] == 'inactive' for u in UNITS))

    def test_readiness_timeout_terminates_only_tracked_child(self):
        b = self.backend
        b.ready_on_poll = False
        with patch.object(lifecycle, 'READINESS_SECONDS', 0.01):
            self.assertEqual(lifecycle.start_session(b, b.environment), 1)
        self.assertEqual(b.child.status, -15)
        self.assertFalse((b.runtime / 'owner.json').exists())

    def test_new_services_are_not_restarted_after_first_target_start(self):
        env = self.ready_record()
        lifecycle.ready_session(self.backend, env)
        self.assertFalse(any(argv[:3] == ['systemctl', '--user', 'restart'] for argv, _ in self.backend.calls))

    def test_import_failure_does_not_start_target_and_cleanup_remains_explicit(self):
        env = self.ready_record()
        b = self.backend
        b.fail_command = '--systemd'
        with self.assertRaises(Exception):
            lifecycle.ready_session(b, env)
        self.assertEqual(b.states[TARGET], 'inactive')
        self.assertTrue((b.runtime / 'ready.json').exists())
        b.fail_command = None
        lifecycle.cleanup_session(b, b.owner)
        self.assertFalse((b.runtime / 'owner.json').exists())

    def test_symlink_runtime_refused_without_service_mutation(self):
        b = self.backend
        b.runtime.symlink_to(Path(self.temp.name))
        with self.assertRaises(ValueError):
            lifecycle.start_session(b, b.environment)
        self.assertEqual(b.calls, [])

    def test_check_is_read_only(self):
        env = self.ready_record()
        lifecycle.ready_session(self.backend, env)
        before = {p.name: p.read_bytes() for p in self.backend.runtime.iterdir()}
        count = len(self.backend.calls)
        lifecycle.check_session(self.backend, env)
        self.assertEqual(before, {p.name: p.read_bytes() for p in self.backend.runtime.iterdir()})
        self.assertEqual(count, len(self.backend.calls))

    def test_cleanup_refuses_foreign_login_or_owner(self):
        env = self.ready_record()
        b = self.backend
        lifecycle.ready_session(b, env)
        before = dict(b.states)
        b.records.append({'Id': '9', 'User': str(os.getuid()), 'Type': 'wayland', 'Class': 'user'})
        with self.assertRaises(ValueError):
            lifecycle.cleanup_session(b, b.owner)
        self.assertEqual(b.states, before)
        self.assertEqual(state.load_session(b.runtime).phase, 'failed-cleanup')
