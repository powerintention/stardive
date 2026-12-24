"""Generate an AltSource entry only from a real Stardive IPA."""
import datetime, hashlib, io, json, plistlib, re, sys, zipfile
from pathlib import Path

BID = 'io.github.danielou1208.stardive'
ROOT = 'https://github.com/powerintention/stardive/releases/download/'

def require(ok, message):
    if not ok:
        raise ValueError(message)

def version(s):
    require(re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', s), 'Expected x.y.z')
    return tuple(map(int, s.split('.')))

def generate(source, data, tag):
    require(source['version'] == 2 and len(source['apps']) == 1, 'Expected one v2 app')
    app = source['apps'][0]
    require(app['bundleIdentifier'] == BID and 'marketplaceID' not in app, 'Wrong app')
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        require(z.testzip() is None, 'Invalid archive')
        names = [n for n in z.namelist() if n.endswith(('.app/Info.plist', '.appex/Info.plist'))]
        require(len(names) == 2, 'Unexpected targets')
        info = plistlib.loads(z.read('Payload/Stardive.app/Info.plist'))
        v, b = info['CFBundleShortVersionString'], info['CFBundleVersion']
        require(info['CFBundleIdentifier'] == BID and b.isdecimal(), 'Invalid build')
        require(tag == 'v' + v, 'Tag must match marketing version')
        targets = set()
        for name in names:
            m = plistlib.loads(z.read(name))
            targets.add(m['CFBundleIdentifier'])
            require((v,b) == (m['CFBundleShortVersionString'],m['CFBundleVersion']), 'Widget mismatch')
            for k, val in m.items():
                if k.endswith('UsageDescription'):
                    require(app['appPermissions']['privacy'].get(k) == val, 'Review privacy change: ' + k)
        require(targets == {BID, BID+'.widgets'}, 'Unexpected extension')
    entry = dict(version=v, buildVersion=b, size=len(data), sha256=hashlib.sha256(data).hexdigest(),
                 minOSVersion=info['MinimumOSVersion'], downloadURL=ROOT+tag+'/Stardive.ipa')
    versions = app['versions']
    if versions and all(versions[0].get(k)==val for k,val in entry.items()):
        return source
    for old in versions:
        require(version(v)>version(old['version']) and int(b)>int(old['buildVersion']), 'Increase both versions')
    entry['date'] = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    entry['localizedDescription'] = 'Stardive PI ' + v + ' · build ' + b
    versions.insert(0,entry)
    return source

if __name__ == '__main__':
    source = Path('source.json')
    result = generate(json.loads(source.read_text()), Path(sys.argv[1]).read_bytes(), sys.argv[2])
    source.write_text(json.dumps(result, indent=2, ensure_ascii=False)+'\n')
