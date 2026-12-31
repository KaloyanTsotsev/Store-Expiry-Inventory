"""Test the installed, minified signed APK on the isolated Android emulator."""
import json
from pathlib import Path
import subprocess
import sys
import time

from verify_server_settings_android import adb, snapshot, tap, OUT, PACKAGE

checks=[]
fixture='http://127.0.0.1:18090'

def passed(name):
    checks.append(name);print('PASS',name,flush=True)

def labels(root):
    return ' '.join(n.get('text','')+' '+n.get('content-desc','') for n in root.iter('node'))

def current(root):
    return [n.get('text') for n in root.iter('node') if n.get('class')=='android.view.View' and n.get('text','').startswith(('http://','https://'))]

def open_settings(name):
    root=snapshot(name+'-login');tap(root,'Настройки на сървъра')
    return snapshot(name+'-settings')

def restart(name):
    adb('shell','am','force-stop',PACKAGE)
    adb('shell','am','start','-n',PACKAGE+'/'+PACKAGE+'.MainActivity')
    time.sleep(1)
    return open_settings(name)

def save(url,name,mode='success'):
    (OUT/'health-mode.json').write_text(json.dumps({'mode':mode}),encoding='utf-8')
    subprocess.run([sys.executable,str(Path(__file__).with_name('verify_server_settings_android.py')),'type-url',url],check=True,stdout=subprocess.DEVNULL)
    root=snapshot(name+'-input')
    assert [n.get('text') for n in root.iter('node') if n.get('class')=='android.widget.EditText']==[url]
    tap(root,'Провери и запази')
    time.sleep(9 if mode=='timeout' else 0.5)
    return snapshot(name)

if __name__=='__main__':
    open_settings('new-release')
    root=save(fixture,'native-save-success')
    assert 'Връзката е успешна' in labels(root),labels(root)
    assert current(root)==[fixture],current(root)
    passed('New signed release opens settings, types full HTTP URL/port, verifies and persists successfully')
    root=restart('persisted-after-restart')
    assert current(root)==[fixture]
    passed('Actual native SharedPreferences URL survives process force-stop/restart')

    root=save('not-a-url','native-invalid')
    assert 'Неуспешна проверка' in labels(root) and current(root)==[fixture]
    assert 'java.lang' not in labels(root)
    passed('Invalid address rejected visibly without changing saved URL')

    root=save('http://127.0.0.1:18092','native-unreachable')
    assert 'Няма връзка' in labels(root) and current(root)==[fixture]
    passed('Unreachable server refused, previous address remains active')

    adb('reverse','tcp:18091','tcp:'+str(json.loads((OUT/'health-runtime.json').read_text())['port']))
    root=save('http://127.0.0.1:18091','native-timeout','timeout')
    assert 'не отговори навреме' in labels(root) and current(root)==[fixture]
    passed('Real delayed health request times out without saving the candidate address')
    root=restart('retained-after-failures')
    assert current(root)==[fixture]
    passed('Restart confirms invalid/offline/timeout attempts did not overwrite native preferences')

    subprocess.check_call([r'C:\Users\cocev\AppData\Local\Android\Sdk\platform-tools\adb.exe','-s','emulator-5556','install','-r',str(Path('build/app/outputs/flutter-apk/app-release.apk').resolve())])
    root=restart('persisted-after-apk-update')
    assert current(root)==[fixture]
    passed('Fresh install -r update retains saved server address; no uninstall/clear-data')

    (OUT/'health-mode.json').write_text('{"mode":"success"}',encoding='utf-8')
    requests=[json.loads(line) for line in (OUT/'health-requests.jsonl').read_text().splitlines()]
    assert all(not r['authorization_present'] for r in requests)
    report={'passed':checks,'native_release':True,'device':'emulator-5556','physical_phone':False,'inventory_writes':False,'user_data_cleared':False}
    (OUT/'native-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print('RESULT',len(checks),'native release scenarios passed',flush=True)
