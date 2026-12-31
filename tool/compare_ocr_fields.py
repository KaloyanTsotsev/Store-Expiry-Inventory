"""Offline exact OCR JSON comparison. No network, normalization or OCR execution.

Detailed output can contain business fields: keep it in ignored local build/.
Console output contains counts only. Exit 1 means differences require review.
"""
import argparse
import json
import pathlib
import math

EXPECTED = {'document3': (41, 409, 2), 'document4': (43, 2082, 5)}
CRITICAL = {'article_code', 'requested_quantity', 'expiry_date', 'batch_number', 'requires_review', 'raw_expiry_batch'}
MISSING = object()


def differences(before, after, path=''):
    if before is MISSING or after is MISSING:
        return [{'path': path, 'before_missing': before is MISSING,
                 'after_missing': after is MISSING,
                 'before': None if before is MISSING else before,
                 'after': None if after is MISSING else after}]
    if type(before) is not type(after):
        return [{'path': path, 'before': before, 'after': after,
                 'before_type': type(before).__name__, 'after_type': type(after).__name__}]
    if isinstance(before, dict):
        return [entry for key in sorted(before.keys() | after.keys())
                for entry in differences(before.get(key, MISSING), after.get(key, MISSING),
                                         f'{path}/{key.replace("~", "~0").replace("/", "~1")}')]
    if isinstance(before, list):
        return [entry for i in range(max(len(before), len(after)))
                for entry in differences(before[i] if i < len(before) else MISSING,
                                         after[i] if i < len(after) else MISSING, f'{path}/{i}')]
    return [] if before == after else [{'path': path, 'before': before, 'after': after}]


def aggregate(value):
    rows = value.get('products', []) if isinstance(value,dict) else []
    if not isinstance(rows,list) or any(not isinstance(row,dict) for row in rows):
        return {'products': None,'requested_quantity':None,'review_count':None}
    quantities=[row.get('requested_quantity') for row in rows]
    valid=all(v is None or (type(v) in [int,float] and math.isfinite(v)) for v in quantities)
    return {'products': len(rows),
            'requested_quantity': sum(v or 0 for v in quantities) if valid else None,
            'review_count': sum(row.get('requires_review') is True for row in rows)}


def compare(before, after):
    delta = differences(before, after)
    critical = [entry for entry in delta if entry['path']=='/products' or
                (entry['path'].startswith('/products/') and
                 (len(entry['path'].split('/')) == 3 or entry['path'].split('/')[3] in CRITICAL))]
    schema_valid=isinstance(after,dict) and isinstance(after.get('products'),list) and all(isinstance(row,dict) for row in after['products'])
    return {'baseline_aggregate': aggregate(before), 'candidate_aggregate': aggregate(after),
            'row_alignment': 'exact array position; insertions/deletions reported; no article-code joins',
            'normalizations': [], 'candidate_products_schema_valid':schema_valid,
            'critical_fields_equal': not critical and schema_valid,
            'all_fields_equal': not delta and schema_valid, 'difference_count': len(delta),
            'critical_difference_count': len(critical), 'differences': delta}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--document', choices=EXPECTED, required=True)
    parser.add_argument('--baseline', type=pathlib.Path, required=True)
    parser.add_argument('--candidate', type=pathlib.Path, required=True)
    parser.add_argument('--output', type=pathlib.Path, required=True)
    args = parser.parse_args()
    before=json.loads(args.baseline.read_text(encoding='utf-8-sig'))
    after=json.loads(args.candidate.read_text(encoding='utf-8-sig'))
    expected=EXPECTED[args.document]
    if tuple(aggregate(before).values()) != expected:
        parser.error('Unexpected baseline aggregates')
    report=compare(before, after)
    report.update(document=args.document, baseline=str(args.baseline), candidate=str(args.candidate), ocr_executed=False)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps({key: report[key] for key in ['document','difference_count','critical_difference_count','critical_fields_equal','all_fields_equal','ocr_executed']}))
    return 0 if report['all_fields_equal'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
