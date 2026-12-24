import io, json, plistlib, unittest, zipfile
from pathlib import Path
from update_source import BID, generate

def sample(version='1.6.1', build='12', widget='12', extra=False, bid=BID):
    data = io.BytesIO()
    with zipfile.ZipFile(data,'w') as z:
        for path, suffix, number in [('','',build),('PlugIns/Widget.appex/', '.widgets',widget)]:
            p = dict(CFBundleIdentifier=bid+suffix, CFBundleShortVersionString=version,
                     CFBundleVersion=number, MinimumOSVersion='26.5')
            if extra:
                p['NSCameraUsageDescription']='test'
            z.writestr('Payload/Stardive.app/'+path+'Info.plist',plistlib.dumps(p))
    return data.getvalue()

class Tests(unittest.TestCase):
    def setUp(self):
        self.src=json.loads(Path('source.json').read_text())
        self.src['apps'][0]['versions']=[dict(version='0.1.0',buildVersion='7')]
    def test_insert_replay(self):
        ipa=sample()
        s=generate(self.src,ipa,'v1.6.1')
        versions=generate(s,ipa,'v1.6.1')['apps'][0]['versions']
        self.assertEqual(len(versions),2)
        self.assertEqual(versions[0]['size'],len(ipa))
        self.assertEqual(versions[0]['version'],'1.6.1')
    def test_refusals(self):
        for ipa,tag in [(sample('0.1.0'),'v0.1.0'),(sample(widget='10'),'v1.6.1'),
                        (sample(extra=True),'v1.6.1'),(sample(),'v1.6.2'),(sample(bid='wrong'),'v1.6.1'),
                        (sample(build='6',widget='6'),'v1.6.1')]:
            with self.subTest(tag=tag), self.assertRaises(ValueError):
                generate(self.src,ipa,tag)

if __name__ == '__main__':
    unittest.main()
