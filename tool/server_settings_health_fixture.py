"""Loopback-only PocketBase health fixture. Never accesses inventory or production."""
import http.server
import json
from pathlib import Path
import time

ROOT = Path(__file__).resolve().parents[1]/'artifacts/shared-preferences-fix'
ROOT.mkdir(parents=True, exist_ok=True)
MODE = ROOT/'health-mode.json'
MODE.write_text('{"mode":"success"}', encoding='utf-8')

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        mode=json.loads(MODE.read_text(encoding='utf-8'))['mode']
        with (ROOT/'health-requests.jsonl').open('a',encoding='utf-8') as output:
            output.write(json.dumps({'path':self.path,'mode':mode,'authorization_present':bool(self.headers.get('Authorization'))})+'\n')
        if mode=='timeout': time.sleep(12)
        status=200 if mode!='error' and self.path=='/api/health' else 503
        body=json.dumps({'code':status,'message':'Isolated native preference verification'}).encode()
        self.send_response(status)
        self.send_header('Content-Type','application/json')
        self.end_headers()
        try:self.wfile.write(body)
        except (BrokenPipeError,ConnectionResetError):pass
    def log_message(self,*args): pass

if __name__=='__main__':
    server=http.server.ThreadingHTTPServer(('127.0.0.1',0),Handler)
    (ROOT/'health-runtime.json').write_text(json.dumps({'port':server.server_port,'production_contacted':False}),encoding='utf-8')
    print('Loopback health fixture port',server.server_port,flush=True)
    try:server.serve_forever()
    except KeyboardInterrupt:pass
    finally:server.server_close()
