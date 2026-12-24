"""Verify the indexed legacy IPA before offering it as a fallback."""
from pathlib import Path
import hashlib, json, plistlib, sys, zipfile

path, version, build = sys.argv[1:]
file = Path(path)
app = json.loads(Path('source.json').read_text())['apps'][0]
entry, = [v for v in app['versions'] if (v['version'],v['buildVersion']) == (version,build)]
if file.stat().st_size != entry['size'] or hashlib.sha256(file.read_bytes()).hexdigest() != entry['sha256']:
    raise ValueError('Legacy release size or checksum mismatch')
with zipfile.ZipFile(file) as z:
    info = plistlib.loads(z.read('Payload/Stardive.app/Info.plist'))
    if (info['CFBundleIdentifier'],info['CFBundleShortVersionString'],info['CFBundleVersion'],info['MinimumOSVersion']) != (app['bundleIdentifier'],version,build,entry['minOSVersion']):
        raise ValueError('Legacy metadata mismatch')
