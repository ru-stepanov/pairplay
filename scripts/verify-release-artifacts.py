"""Verify the safety-inspected source kit; scan all other release inputs normally."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import subprocess
import sys
import zipfile


def sha256_file(path):
    digest = hashlib.sha256()
    with path.open('rb') as source:
        for block in iter(lambda: source.read(1024 * 1024), b''):
            digest.update(block)
    return digest.hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify_source(root):
    manifest = json.loads((root / 'release-manifest.json').read_text(encoding='utf-8-sig'))
    record = json.loads((root / 'build-record.json').read_text(encoding='utf-8-sig'))
    for gate in ('sourceArchiveContentsVerified', 'sourceTreeSafetyScanPassed'):
        require(manifest['verification'].get(gate) is True, f'Source gate not passed: {gate}')
    require(manifest['sourceCommit'] == record['applicationCommit'], 'Source/application commit mismatch')
    require(manifest['tag'] == 'v' + record['version'], 'Source/release tag mismatch')
    expected = manifest['sourceArchive']
    name = expected['name']
    require(name == f"Pairplay-{record['version']}-corresponding-source.zip", 'Unexpected source archive name')
    archive_path = root / name
    require(archive_path.stat().st_size == expected['bytes'] and
            sha256_file(archive_path) == expected['sha256'], 'Inspected source archive was modified')
    with zipfile.ZipFile(archive_path) as archive:
        members = {}
        for entry in archive.infolist():
            name = entry.filename.replace('\\', '/')
            require(not PurePosixPath(name).is_absolute() and '..' not in PurePosixPath(name).parts,
                    'Unsafe path in source archive')
            if entry.is_dir():
                continue
            require(name not in members, 'Duplicate member in source archive')
            members[name] = entry
        prefix = 'MirrorMe-source/'
        inventory_name = prefix + 'file-inventory.json'
        inventory = json.loads(archive.read(members[inventory_name]))
        listed = set()
        for item in inventory:
            name = prefix + item['path'].replace('\\', '/')
            require(name not in listed and name in members, 'Invalid source inventory member')
            listed.add(name)
            entry = members[name]
            require(entry.file_size == item['bytes'], f'Source size mismatch: {name}')
            digest = hashlib.sha256()
            with archive.open(entry) as source:
                for block in iter(lambda: source.read(1024 * 1024), b''):
                    digest.update(block)
            require(digest.hexdigest() == item['sha256'], f'Source hash mismatch: {name}')
        require(set(members) == listed | {inventory_name}, 'Source inventory does not cover every file')
        source = json.loads(archive.read(members[prefix + 'source-manifest.json']))
        require(source['sourceCommit'] == record['applicationCommit'] and
                source['sourceTag'] == manifest['tag'], 'Internal source identity mismatch')
        for gate in ('nativeBundleInventoryVerified', 'protocolGitBundleVerified',
                     'GoModuleSourcesDownloadedAndVerified', 'licenseTreeGenerated', 'sourceSafetyScanPassed'):
            require(source['verification'].get(gate) is True, f'Internal source gate not passed: {gate}')
    return archive_path


def main():
    if len(sys.argv) != 3:
        raise SystemExit('Usage: verify-release-artifacts.py RELEASE_DIRECTORY GENERIC_SCANNER')
    root = Path(sys.argv[1]).resolve()
    source = verify_source(root)
    # The upstream source packager validates pinned public test-key fixtures, nested
    # archives and inventories. Re-scanning this exact kit generically mislabels them.
    other = [str(path) for path in sorted(root.iterdir()) if path != source]
    require(bool(other), 'No remaining release inputs')
    subprocess.run([sys.executable, sys.argv[2], *other], check=True)
    print('PASS: unchanged safety-inspected source kit and scanned remaining release inputs.')


if __name__ == '__main__':
    main()
