"""Local-only B/C contract comparisons and observed Go multipart spill cleanup."""
import base64
import concurrent.futures
import json
import time
import urllib.parse


def execute_transport_gates(api, owner, work, request, fixture, image, state, started, release):
    baseline = '/api/test/ocr/production-b'
    target = '/api/store/ocr/recognize'
    temp = work / 'request-temp'
    (temp / 'keep.canary').write_text('must survive every request', encoding='ascii')
    observations, contracts = [], []

    def snapshot():
        result={}
        for p in temp.rglob('*'):
            try:
                if p.is_file():result[str(p.relative_to(temp))]=p.stat().st_size
            except FileNotFoundError:pass  # request cleanup can finish during a scan
        return result

    def observe(label, action, expected):
        before = snapshot()
        reply = action()
        deadline = time.monotonic() + 3
        after = snapshot()
        while after != before and time.monotonic() < deadline:
            time.sleep(.02)
            after = snapshot()
        entry = {'scenario': label, 'before': before, 'after': after,
                 'status': reply[0], 'unchanged': before == after}
        observations.append(entry)
        assert reply[0] == expected, (label, reply[0], expected)
        assert before == after, (label, 'unexpected temp residue', entry)
        return reply

    def compare(label, options, expected=None):
        old = request(path=baseline, **options)
        new = request(path=target, **options)
        # Exact response equality: no status, messages or fields normalized.
        assert old == new, (label, 'production B and candidate differ',
                            old[0], new[0], list(old[1]), list(new[1]))
        if expected is not None:
            assert new == expected, label
        contracts.append({'scenario': label, 'status': new[0],
                          'response_keys': sorted(new[1]), 'exact_response_match': True})

    try:
        state.update(mode='ok', status=200, expected=None)
        encoded = base64.b64encode(image).decode()
        for label, raw in [('truncated_json', b'{"image_base64":'),
                           ('invalid_json', b'{broken'),
                           ('wrong_json_shape', b'[]')]:
            compare(label, {'raw': raw, 'content_type': 'application/json'})
        compare('valid_json', {'raw': json.dumps({'image_base64': encoded}).encode(),
                              'content_type': 'application/json'}, (200, fixture))
        compare('form_urlencoded_base64', {
            'raw': urllib.parse.urlencode({'image_base64': encoded}).encode(),
            'content_type': 'application/x-www-form-urlencoded'}, (200, fixture))
        compare('multipart_text_base64', {'parts': [], 'fields': {'image_base64': encoded}}, (200, fixture))
        compare('multipart_sdk_json_base64', {'parts': [], 'fields': {
            '@jsonPayload': json.dumps({'image_base64': encoded})}}, (200, fixture))
        compare('unsupported_plain_text', {'raw': b'{}', 'content_type': 'text/plain'})
        compare('malformed_xml', {'raw': b'<broken', 'content_type': 'application/xml'})
        compare('wellformed_xml_probe', {'raw': b'<request><image_base64>aGVsbG8=</image_base64></request>',
                                        'content_type': 'application/xml'})
        for label, payload in [('missing_image', {}), ('invalid_base64', {'image_base64': 'invalid'}),
                               ('unknown_field', {'image_base64': encoded, 'url': 'untrusted'})]:
            compare(label, {'raw': json.dumps(payload).encode(), 'content_type': 'application/json'})
        # Preserve the largest valid legacy multipart text form too. Go's
        # field allowance must not be reduced by the new file-spill threshold.
        padded = image + b'\0' * (9437184 - len(image))
        state['expected'] = padded
        compare('multipart_base64_at_9MiB', {'parts': [], 'fields': {
            'image_base64': base64.b64encode(padded).decode()}}, (200, fixture))

        spill = image + b'\0' * (4 * 1024 * 1024 - len(image))
        state['expected'] = spill
        state['mode'] = 'hold'
        started.clear(); release.clear()

        def held_success():
            with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
                future = pool.submit(request, payload=spill)
                try:
                    assert started.wait(5), 'mock upstream did not receive request'
                    during = snapshot()
                    assert any(name.startswith('multipart-') for name in during), 'positive spill control not observed'
                    observations.append({'scenario': 'positive_inflight_spill_control', 'during': during,
                                         'spill_observed': True})
                finally: release.set()
                return future.result()
        observe('successful_multipart', held_success, 200)
        state['mode'] = 'ok'
        observe('duplicate_image_parts', lambda: request(parts=[('image','document.jpg','image/jpeg',spill)]*2), 400)
        prefix = (b'--storeflow-local-contract-boundary\r\n'
                  b'Content-Disposition: form-data; name="image"; filename="document.jpg"\r\n'
                  b'Content-Type: image/jpeg\r\n\r\n')
        observe('malformed_multipart_after_spill', lambda: request(raw=prefix+spill), 400)
        observe('oversized_file', lambda: request(payload=b'x'*9437185), 413)
        oversized = prefix + b'x'*(12587009-len(prefix))
        observe('oversized_chunked_body', lambda: request(raw=oversized,chunked=True), 413)
        for multipart_holder in [False, True]:
            state.update(mode='hold', expected=spill if multipart_holder else image)
            started.clear(); release.clear()
            before = snapshot()
            with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
                first = pool.submit(request, payload=spill) if multipart_holder else pool.submit(
                    api, 'POST', target, {'image_base64': encoded}, owner)
                try:
                    assert started.wait(5)
                    observe('mixed_busy_multipart_holder' if multipart_holder else 'mixed_busy_legacy_holder',
                            lambda: request(payload=spill), 429)
                    assert api('POST', target, {'image_base64': encoded}, owner)[0] == 429
                finally: release.set()
                assert first.result()[0] == 200
            deadline=time.monotonic()+3
            while snapshot()!=before and time.monotonic()<deadline: time.sleep(.02)
            after=snapshot()
            observations.append({'scenario':'mixed_holder_completed_'+str(multipart_holder),
                                 'before':before,'after':after,'unchanged':before==after})
            assert before==after
        state.update(mode='disconnect', expected=spill)
        observe('upstream_connection_failure', lambda: request(payload=spill), 503)
        state['mode']='timeout'
        observe('upstream_timeout', lambda: request(payload=spill), 503)
        state['mode']='ok'
        observe('success_following_failures', lambda: request(payload=spill), 200)
        return {'status': 'passed', 'legacy_contract_cases': len(contracts),
                'legacy_contracts': contracts, 'cleanup_observations': observations,
                'temporary_directory': str(temp), 'production_ocr_requests': 0}
    finally:
        release.set()
        state.update(mode='ok',status=200,expected=None)
        evidence={'legacy_contracts':contracts,'cleanup_observations':observations,
                  'final_temp_state':snapshot(),'temporary_directory':str(temp)}
        (work/'ocr-transport-gates.json').write_text(json.dumps(evidence,indent=2),encoding='utf-8')
