"""PB 0.40.4 real JSVM proxy -> contract fixture (not a new OCR service)."""
import base64
import concurrent.futures
import email.parser
import email.policy
import json
import pathlib
import threading
import time
import statistics
import urllib.request
import urllib.error
import http.client
import hashlib
import struct
import zlib
import os
import shutil
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

def execute_ocr_proxy_tests(api,owner,work,pb_url,ocr_port,admin):
    assert pb_url.startswith('http://127.0.0.1:')
    root=pathlib.Path(__file__).resolve().parents[2]
    fixture=json.loads((root/'test/fixtures/paddle/http-test-v2.json').read_text(encoding='utf-8'))
    state={'status':200,'calls':0,'mode':'ok','expected':None,'record_bytes':True,'byte_equivalence':[]}
    started,release=threading.Event(),threading.Event()
    image=(root/'test/fixtures/oneplus6/document.jpg').read_bytes()
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args):pass
        def do_POST(self):
            state['calls']+=1
            assert self.path=='/ocr'
            assert not self.headers.get('Authorization'), 'Never forward employee tokens to unauthenticated OCR'
            body=self.rfile.read(int(self.headers['Content-Length']))
            message=email.parser.BytesParser(policy=email.policy.default).parsebytes(
                ('Content-Type: '+self.headers['Content-Type']+'\r\nMIME-Version: 1.0\r\n\r\n').encode()+body)
            parts=list(message.iter_parts())
            assert len(parts)==1 and parts[0].get_param('name',header='content-disposition')=='image'
            actual=parts[0].get_payload(decode=True);expected=state['expected'] or image
            assert actual==expected
            if state['record_bytes']:
                state['byte_equivalence'].append({'bytes':len(actual),'expected_sha256':hashlib.sha256(expected).hexdigest(),'forwarded_sha256':hashlib.sha256(actual).hexdigest(),'content_type':parts[0].get_content_type()})
            if state['mode']=='disconnect':self.close_connection=True;return
            if state['mode']=='hold':started.set();release.wait(5)
            if state['mode']=='timeout':time.sleep(2)
            self.send_response(state['status']);self.send_header('Content-Type','application/json');self.end_headers()
            try:self.wfile.write(json.dumps(fixture if state['status']==200 and state['mode']!='malformed' else {'error':'test failure'}).encode())
            except (BrokenPipeError,ConnectionResetError,ConnectionAbortedError):pass
    server=ThreadingHTTPServer(('127.0.0.1',ocr_port),Handler)
    threading.Thread(target=server.serve_forever,daemon=True).start()
    body={'image_base64':base64.b64encode(image).decode()}
    passed=[]
    timings=[]
    def check(name):passed.append(name);print('PASS PADDLE '+name,flush=True)
    def request(payload=image,token=owner,parts=None,fields=None,raw=None,content_type=None,path='/api/store/ocr/recognize',chunked=False):
        boundary='storeflow-local-contract-boundary'
        if parts is None:parts=[('image','document.jpg','image/jpeg',payload)]
        chunks=[]
        for key,value in (fields or {}).items():
            chunks.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode())
        for key,name,mime,data in parts:
            chunks.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"; filename="{name}"\r\nContent-Type: {mime}\r\n\r\n'.encode()+data+b'\r\n')
        chunks.append(f'--{boundary}--\r\n'.encode())
        data=b''.join(chunks) if raw is None else raw
        headers={'Content-Type':content_type or f'multipart/form-data; boundary={boundary}',
                 'X-OCR-Correlation-ID':'a'*32}
        if token:headers['Authorization']=token
        if chunked:
            headers['Transfer-Encoding']='chunked'
            connection=http.client.HTTPConnection(urllib.parse.urlparse(pb_url).netloc,timeout=30)
            try:
                connection.request('POST',path,body=(data[i:i+65536] for i in range(0,len(data),65536)),headers=headers,encode_chunked=True)
                response=connection.getresponse();value=response.read()
                return response.status,json.loads(value or b'{}')
            finally:connection.close()
        req=urllib.request.Request(pb_url+path,data=data,headers=headers)
        try:
            with urllib.request.urlopen(req,timeout=30) as response:
                return response.status,json.loads(response.read())
        except urllib.error.HTTPError as error:
            return error.code,json.loads(error.read())
    try:
        assert api('POST','/api/store/ocr/recognize',{'image_base64':'auth-test'})[0]==401
        assert api('POST','/api/store/ocr/recognize',{'image_base64':'auth-test'},'invalid-or-expired-token')[0]==401
        assert state['calls']==0
        check('anonymous/invalid token rejected before upstream')
        code,result=api('POST','/api/store/ocr/recognize',body,owner)
        assert code==200,(code,result,{'mock_calls':state['calls']})
        assert result==fixture
        check('real multipart JPEG forwarded byte-for-byte; full real 37-row JSON preserved; no token forwarded')
        code,result=request(fields={'@jsonPayload':'{}'})
        assert code==200,(code,result)
        assert result==fixture
        check('binary multipart and SDK empty JSON part forward identical bytes and preserve every response field')
        def chunk(kind,data):return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data)&0xffffffff)
        png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',2,1,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b'\x00'+b'\xff\x00\x00\xff'*2))+chunk(b'IEND',b'')
        state['expected']=png
        assert request(parts=[('image','document.png','image/png',png)],fields={'@jsonPayload':'{}'})==(200,fixture)
        assert api('POST','/api/store/ocr/recognize',{'image_base64':base64.b64encode(png).decode()},owner)==(200,fixture)
        state['expected']=None;state['record_bytes']=False
        check('original PNG binary and legacy preserve SHA-256 and full response without conversion')
        for token in [None,'invalid-or-expired-token']:
            # Tiny body: on Windows an early auth rejection may reset a socket
            # while urllib is still writing a multi-MiB body.
            assert request(payload=b'auth-test',token=token)[0]==401
        for role in ['employee','manager','admin','']:
            assert api('PATCH','/api/collections/employees/records/emp000000000001',{'role':role},admin)[0]==200
            expected=200 if role else 403
            role_body=body if role else {'image_base64':'forbidden'}
            assert api('POST','/api/store/ocr/recognize',role_body,owner)[0]==expected
            assert request(payload=image if role else b'forbidden')[0]==expected
        assert api('PATCH','/api/collections/employees/records/emp000000000001',{'role':'employee'},admin)[0]==200
        check('both formats authenticate; refreshed employee/manager/admin allowed, empty role forbidden')
        before=state['calls']
        for parts,status in [([],400),([('image','x.jpg','image/jpeg',b'')],400),
            ([('image','x.jpg','image/jpeg',b'not jpeg')],415),
            ([('image','x.txt','image/jpeg',image)],415),
            ([('image','x.jpg','text/plain',image)],415),
            ([('image','x.png','image/png',image)],415),
            ([('image','x.jpg','image/jpeg',png)],415),
            ([('image','x.png','image/jpeg',png)],415),
            ([('image','x.jpg','image/jpeg',image)]*2,400),
            ([('image','x.jpg','image/jpeg',image),('extra','x.jpg','image/jpeg',image)],400)]:
            code,result=request(parts=parts)
            assert code==status,(code,result,status)
        for fields in [{'extra':'x'},{'@jsonPayload':'{"url":"http://example.test"}'}]:
            assert request(fields=fields)[0]==400
        assert request(raw=b'broken multipart')[0]==400
        assert request(parts=[('image','x.jpg','image/jpeg',b'x')]*1001)[0] in [400,413]
        assert request(raw=b'{}',content_type='text/plain')[0]>=400
        assert request(payload=b'x'*(9437184+1))[0]==413
        # Header-only request tests early bodyLimit rejection without a Windows
        # send/reset race while writing a body the server has already refused.
        connection=http.client.HTTPConnection(urllib.parse.urlparse(pb_url).netloc,timeout=5)
        connection.putrequest('POST','/api/store/ocr/recognize')
        connection.putheader('Authorization',owner)
        connection.putheader('Content-Type','multipart/form-data; boundary=oversized')
        connection.putheader('Content-Length',str(12587009))
        connection.endheaders()
        response=connection.getresponse();assert response.status==413
        response.read();connection.close()
        assert state['calls']==before
        check('multipart empty/missing/duplicate/extra/malformed/spoofed media and oversize inputs rejected before upstream')
        for size in [9437183,9437184]:
            padded=image+b'\0'*(size-len(image))
            state['expected']=padded
            assert request(payload=padded)[0]==200
            assert api('POST','/api/store/ocr/recognize',{'image_base64':base64.b64encode(padded).decode()},owner)[0]==200
        state['expected']=None
        check('binary limit accepts below and exactly 9 MiB, rejects above; route body limit remains unchanged')
        before=state['calls']
        for payload in [{},{'image_base64':''},{'image_base64':'invalid'},{'image_base64':base64.b64encode(b'not an image').decode()}]:
            assert api('POST','/api/store/ocr/recognize',payload,owner)[0] in [400,415]
        assert api('POST','/api/store/ocr/recognize',{'image_base64':'A'*12582916},owner)[0]==413
        assert state['calls']==before
        check('missing, invalid, unsupported and oversized input never reaches OCR')
        for upstream,expected in [(400,400),(413,413),(429,429),(500,503),(504,504)]:
            state['status']=upstream
            assert api('POST','/api/store/ocr/recognize',body,owner)[0]==expected
            assert request()[0]==expected
        state['status']=200;state['mode']='malformed'
        assert api('POST','/api/store/ocr/recognize',body,owner)[0]==502
        assert request()[0]==502
        state['mode']='timeout'
        assert api('POST','/api/store/ocr/recognize',body,owner)[0]==503
        assert request()[0]==503
        check('upstream validation, busy, failure, timeout and malformed response mapped safely')
        for first_multipart in [False,True]:
            state['mode']='hold';before=state['calls'];started.clear();release.clear()
            with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
                first=pool.submit(request) if first_multipart else pool.submit(api,'POST','/api/store/ocr/recognize',body,owner)
                assert started.wait(4)
                assert api('POST','/api/store/ocr/recognize',body,owner)[0]==429
                assert request()[0]==429
                release.set();assert first.result()[0]==200
            assert state['calls']==before+1
        state['mode']='ok'
        assert api('POST','/api/store/ocr/recognize',body,owner)[0]==200
        check('atomic single-flight across concurrent JSVM requests and lock released after failures')
        from test_ocr_transport_gates import execute_transport_gates
        gates=execute_transport_gates(api,owner,work,request,fixture,image,state,started,release)
        check('production B legacy/error compatibility and filesystem-observed multipart cleanup gates')
        png_path=work/'original-format.png';png_path.write_bytes(png)
        for label,path,data in [('jpeg',root/'test/fixtures/oneplus6/document.jpg',image),('png',png_path,png)]:
            state['expected']=data;state['record_bytes']=True
            command=[shutil.which('flutter'),'test','--no-pub','test/ocr_original_integration_test.dart',
                '--dart-define=PB_V2_TEST_URL='+pb_url,'--dart-define=OCR_RELEASE_INPUT='+str(path),
                '--dart-define=OCR_TRANSPORT=multipart','--dart-define=OCR_COMPRESS=false']
            completed=subprocess.run(command,cwd=root,capture_output=True,text=True,shell=os.name=='nt')
            (work/('flutter-original-'+label+'.log')).write_text(completed.stdout+'\n'+completed.stderr,encoding='utf-8')
            assert completed.returncode==0,'Original '+label+' Flutter/PB integration failed: '+str(work/('flutter-original-'+label+'.log'))
        state['record_bytes']=False;state['expected']=None
        check('Flutter original JPEG/PNG through actual PB preserve SHA-256, full JSON and original attachment')
        compressed=root/'build/ocr-transport/compressed.jpg'
        assert compressed.exists(),'Run dart run tool/benchmark_ocr_preprocessing.dart first'
        for label,data in [('original',image),('compressed',compressed.read_bytes())]:
            state['expected']=data
            for transport in ['legacy','multipart']:
                durations=[]
                for _ in range(5):
                    start=time.perf_counter()
                    reply=request(payload=data) if transport=='multipart' else api('POST','/api/store/ocr/recognize',{'image_base64':base64.b64encode(data).decode()},owner)
                    durations.append((time.perf_counter()-start)*1000)
                    assert reply==(200,fixture)
                timings.append({'image':label,'transport':transport,'image_bytes':len(data),
                    'samples_ms':durations,'median_ms':statistics.median(durations),
                    'average_ms':statistics.mean(durations),'range_ms':[min(durations),max(durations)]})
        state['expected']=None
        check('five warm local round trips per transport preserve full fixture JSON (mock, not OCR accuracy)')
    finally:
        release.set();server.shutdown();server.server_close()
    assert api('POST','/api/store/ocr/recognize',body,owner)[0]==503
    assert request()[0]==503
    check('unavailable loopback service fails without inventory writes or fallback')
    report={'pocketbase':'0.40.4','proxy':'passed','count':len(passed),'tests':passed,
        'engine':'contract mock with real supplied JSON; native Paddle not rerun','production_contacted':False,
        'local_prepare_and_http_round_trips':timings,
        'transport_gates':gates,
        'byte_equivalence':state['byte_equivalence'],
        'source_sha256':{name:hashlib.sha256((root/name).read_bytes()).hexdigest() for name in [
            'backend/catalog_v3/pb_hooks/ocr_v3.pb.js','backend/catalog_v3/pb_hooks/lib/paddle_proxy.js']}}
    (root/'build/backend-v3/ocr-proxy-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
