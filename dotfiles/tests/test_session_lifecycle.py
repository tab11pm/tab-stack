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
