from pathlib import Path
from zipfile import ZipFile
import json
import plistlib
import struct
import sys

def verify(path):
    with ZipFile(path) as archive:
        assert archive.testzip() is None
        info = plistlib.loads(archive.read('Payload/Emulsion.app/Info.plist'))
        executable = archive.read('Payload/Emulsion.app/'+info['CFBundleExecutable'])
        magic, cpu = struct.unpack('<II', executable[:8])
        assert magic == 0xfeedfacf and cpu == 0x0100000c, 'Expected arm64 Mach-O device executable'
        assert info['CFBundlePackageType'] == 'APPL'
        assert info['UIDeviceFamily'] == [2]
        assert 'iPhoneOS' in info['CFBundleSupportedPlatforms']
        assert not any('.local/' in n or 'snapshot.json' in n or n.endswith('.sqlite') for n in archive.namelist())
        return {'bundle':info['CFBundleIdentifier'],'version':info['CFBundleShortVersionString'], 'minimumOS':info['MinimumOSVersion'], 'architecture':'arm64','platform':'iPhoneOS','unsigned':not any('/_CodeSignature/' in n for n in archive.namelist()),'bytes':Path(path).stat().st_size}

if __name__ == '__main__':
    print(json.dumps(verify(sys.argv[1]), ensure_ascii=False, indent=2))
