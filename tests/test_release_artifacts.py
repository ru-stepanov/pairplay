import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile


MODULE = Path(__file__).parents[1] / 'scripts/verify-release-artifacts.py'


class SourceVerificationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.archive = self.root / 'Pairplay-1.2.3-corresponding-source.zip'
        content = b'-----BEGIN ' + b'RSA PRIVATE KEY-----\npublished upstream test vector'
        self.source = {
            'sourceCommit': 'a' * 40, 'sourceTag': 'v1.2.3',
            'verification': {
                'nativeBundleInventoryVerified': True, 'protocolGitBundleVerified': True,
                'GoModuleSourcesDownloadedAndVerified': True, 'licenseTreeGenerated': True,
                'sourceSafetyScanPassed': True,
            },
        }
        members = {'upstream-test.go': content,
                   'source-manifest.json': json.dumps(self.source).encode()}
        inventory = [{'path': name, 'bytes': len(data),
                      'sha256': hashlib.sha256(data).hexdigest()}
                     for name, data in members.items()]
        with zipfile.ZipFile(self.archive, 'w') as archive:
            for name, data in members.items():
                archive.writestr('MirrorMe-source/' + name, data)
            archive.writestr('MirrorMe-source/file-inventory.json', json.dumps(inventory))
        self.manifest = {
            'tag': 'v1.2.3', 'sourceCommit': 'a' * 40,
            'sourceArchive': {'name': self.archive.name, 'bytes': self.archive.stat().st_size,
                              'sha256': hashlib.sha256(self.archive.read_bytes()).hexdigest()},
            'verification': {'sourceArchiveContentsVerified': True, 'sourceTreeSafetyScanPassed': True},
        }
        self.record = {'version': '1.2.3', 'applicationCommit': 'a' * 40}
        spec = importlib.util.spec_from_file_location('verify_release', MODULE)
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)

    def write_metadata(self):
        (self.root / 'release-manifest.json').write_text(json.dumps(self.manifest))
        (self.root / 'build-record.json').write_text(json.dumps(self.record))

    def test_verified_source_is_identified_exactly(self):
        self.write_metadata()
        self.assertEqual(self.module.verify_source(self.root), self.archive)

    def test_modified_archive_is_rejected(self):
        self.archive.write_bytes(self.archive.read_bytes() + b'changed')
        self.write_metadata()
        with self.assertRaises(ValueError):
            self.module.verify_source(self.root)

    def test_unverified_source_is_rejected(self):
        self.manifest['verification']['sourceTreeSafetyScanPassed'] = False
        self.write_metadata()
        with self.assertRaises(ValueError):
            self.module.verify_source(self.root)

    def test_wrong_application_commit_is_rejected(self):
        self.record['applicationCommit'] = 'b' * 40
        self.write_metadata()
        with self.assertRaises(ValueError):
            self.module.verify_source(self.root)

    def test_unsafe_archive_name_is_rejected(self):
        self.manifest['sourceArchive']['name'] = '../other.zip'
        self.write_metadata()
        with self.assertRaises(ValueError):
            self.module.verify_source(self.root)

    def test_unlisted_archive_member_is_rejected_even_with_matching_outer_hash(self):
        with zipfile.ZipFile(self.archive, 'a') as archive:
            archive.writestr('MirrorMe-source/unlisted.txt', 'unexpected')
        self.manifest['sourceArchive'].update(bytes=self.archive.stat().st_size,
                                             sha256=hashlib.sha256(self.archive.read_bytes()).hexdigest())
        self.write_metadata()
        with self.assertRaises(ValueError):
            self.module.verify_source(self.root)

    def test_public_source_test_keys_do_not_bypass_scanning_other_assets(self):
        self.write_metadata()
        scanner = Path(__file__).parents[1] / 'upstream/mirror-me/scripts/ci/scan-artifacts.py'
        command = [sys.executable, str(MODULE), str(self.root), str(scanner)]
        safe = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(safe.returncode, 0, safe.stdout + safe.stderr)
        (self.root / 'unexpected.txt').write_text('ghp_' + 'a' * 30)
        unsafe = subprocess.run(command, capture_output=True, text=True)
        self.assertNotEqual(unsafe.returncode, 0)
        self.assertIn('PROBLEM credential: unexpected.txt', unsafe.stdout)


if __name__ == '__main__':
    unittest.main()
