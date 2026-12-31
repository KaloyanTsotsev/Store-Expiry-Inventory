"""Native release verification helpers; refuses physical devices. No app data clearing."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ADB = r'C:\Users\cocev\AppData\Local\Android\Sdk\platform-tools\adb.exe'
SERIAL = 'emulator-5556'
PACKAGE = 'com.expiry_tracker.expiry_tracker'
OUT = Path(__file__).resolve().parents[1]/'artifacts/shared-preferences-fix'
sys.stdout.reconfigure(encoding='utf-8')

def adb(*args):
    return subprocess.check_output([ADB, '-s', SERIAL, *args], timeout=30).decode('utf-8', errors='replace')

def snapshot(name):
    adb('shell', 'uiautomator', 'dump', '/sdcard/storeflow-native-verification.xml')
    data = adb('exec-out', 'cat', '/sdcard/storeflow-native-verification.xml')
    (OUT/(name+'.xml')).write_text(data, encoding='utf-8')
    (OUT/(name+'.png')).write_bytes(subprocess.check_output([ADB,'-s',SERIAL,'exec-out','screencap','-p']))
    return ET.fromstring(data)

def tap(root, label):
    matches = [n for n in root.iter('node') if n.get('content-desc') == label or n.get('text') == label]
    if len(matches) != 1:
        raise RuntimeError(f'Expected one visible target {label!r}, got {len(matches)}')
    tap_node(matches[0])

def tap_node(node):
    x1,y1,x2,y2 = map(int,re.findall(r'\d+',node.get('bounds')))
    adb('shell','input','tap',str((x1+x2)//2),str((y1+y2)//2))

if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('action',choices=['snapshot','tap','type-url','restart'])
    parser.add_argument('value')
    args=parser.parse_args()
    if args.action == 'restart':
        adb('shell','am','force-stop',PACKAGE)
        adb('shell','am','start','-n',PACKAGE+'/'+PACKAGE+'.MainActivity')
        time.sleep(2)
    root=snapshot(args.value if args.action in ('snapshot','restart') else 'before-action')
    if args.action == 'tap':
        tap(root,args.value)
    elif args.action == 'type-url':
        fields=[n for n in root.iter('node') if n.get('class')=='android.widget.EditText']
        if len(fields)!=1: raise RuntimeError('Expected settings URL field only')
        tap_node(fields[0])
        time.sleep(0.6)
        adb('shell','input','keyevent','KEYCODE_MOVE_END')
        adb('shell','input','keyevent','--delay','5',*(['KEYCODE_DEL']*(len(fields[0].get('text',''))+2)))
        adb('shell','input','keyevent','--delay','5',*(['KEYCODE_FORWARD_DEL']*(len(fields[0].get('text',''))+2)))
        adb('shell','input','text',args.value)
        adb('shell','input','keyevent','KEYCODE_BACK')
    print(json.dumps([{'text':n.get('text'),'label':n.get('content-desc'),'class':n.get('class'),'bounds':n.get('bounds')}
        for n in root.iter('node') if n.get('text') or n.get('content-desc')],ensure_ascii=False))
