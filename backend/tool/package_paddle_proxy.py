"""OCR proxy only; never packages a server, model, fixture, migration or database."""
import hashlib
import io
import json
import pathlib
import tarfile

root=pathlib.Path(__file__).resolve().parents[2]
report=json.loads((root/'build/backend-v3/ocr-proxy-report.json').read_text())
assert report['proxy']=='passed' and report['count']>=14 and report['production_contacted'] is False
byte_checks=report['byte_equivalence']
assert len(byte_checks)>=6 and all(item['expected_sha256']==item['forwarded_sha256'] for item in byte_checks)
assert len({item['forwarded_sha256'] for item in byte_checks})>=2,'Require original JPEG and PNG checks'
gates=report['transport_gates']
assert gates['status']=='passed' and gates['legacy_contract_cases']>=14
assert all(entry.get('unchanged',entry.get('spill_observed',False)) for entry in gates['cleanup_observations'])
for name,digest in report['source_sha256'].items():
    assert hashlib.sha256((root/name).read_bytes()).hexdigest()==digest,'Retest changed proxy before packaging'
v2=json.loads((root/'build/backend-v2/latest-report.json').read_text())
assert v2['count']>=13 and v2['flutter_live_sdk']=='passed'
files={
    'pb_hooks/ocr_v3.pb.js':(root/'backend/catalog_v3/pb_hooks/ocr_v3.pb.js').read_bytes(),
    'pb_hooks/lib/paddle_proxy.js':(root/'backend/catalog_v3/pb_hooks/lib/paddle_proxy.js').read_bytes(),
    'README.md':(root/'docs/ocr-transport-optimization.md').read_bytes(),
    'ocr-operator-gates.md':(root/'docs/ocr-operator-gates.md').read_bytes(),
    'transport-only-release.md':(root/'docs/ocr-transport-only-release.md').read_bytes(),
}
files['SHA256SUMS']=''.join(hashlib.sha256(data).hexdigest()+'  '+name+'\n' for name,data in sorted(files.items())).encode()
archive=root/'build/backend-v3/releases/store-paddle-proxy.tar.gz'
archive.parent.mkdir(parents=True,exist_ok=True)
with tarfile.open(archive,'w:gz') as output:
    for name,data in files.items():
        info=tarfile.TarInfo(name);info.size=len(data);info.mode=0o644
        output.addfile(info,io.BytesIO(data))
with tarfile.open(archive) as bundle:
    assert {member.name for member in bundle.getmembers()}==set(files)
    for member in bundle.getmembers():assert bundle.extractfile(member).read()==files[member.name]
checksum=hashlib.sha256(archive.read_bytes()).hexdigest()
checksum_path=archive.with_name(archive.name+'.sha256')
checksum_path.write_text(checksum+'  '+archive.name+'\n',encoding='ascii')
print(archive);print('SHA256:',checksum);print('Checksum file:',checksum_path)
