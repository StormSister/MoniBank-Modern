#!/usr/bin/env python3
"""Offline check that the operator frontend mirrors the bundled z/OS Connect Swagger.

Run from anywhere: python tools/verify_modern_contract.py
No external dependencies.  Does not contact the mainframe or change its data.
"""
import ast
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
swagger_path = root / 'monibank-backend/src/main/resources/zos/monibank-swagger.json'
frontend_path = root / 'monibank-frontend/src/modern/contract.json'
spec = json.loads(swagger_path.read_text(encoding='utf-8'))
frontend = json.loads(frontend_path.read_text(encoding='utf-8'))

expected = {}
for route, methods in spec['paths'].items():
    for method, operation in methods.items():
        if 'operationId' not in operation:
            continue  # Placeholder verbs in exported Swagger are NOT callable.
        op_id = operation['operationId']
        assert op_id not in expected, f'duplicate operationId: {op_id}'
        parameters = {
            p['name']: {'required': p.get('required', False), 'maxLength': p.get('maxLength')}
            for p in operation.get('parameters', []) if p.get('in') == 'query'
        }
        body = next((p for p in operation.get('parameters', []) if p.get('in') == 'body'), None)
        body_info = None
        if body:
            body_name = body['schema']['$ref'].split('/')[-1]
            body_props = spec['definitions'][body_name]['properties']
            assert len(body_props) == 1, f'expected one body wrapper for {op_id}'
            wrapper, wrapped = next(iter(body_props.items()))
            body_info = {'envelope': wrapper, 'fields': {
                name: {key: val for key, val in prop.items() if key in ('type', 'maxLength', 'minimum', 'maximum')}
                for name, prop in wrapped['properties'].items()
            }}
        response_ref = operation['responses']['200']['schema']['$ref'].split('/')[-1]
        response_props = spec['definitions'][response_ref]['properties']
        assert len(response_props) == 1, f'expected one response wrapper for {op_id}'
        response_wrapper, response_schema = next(iter(response_props.items()))
        expected[op_id] = {
            'method': method.upper(), 'path': route, 'parameters': parameters,
            'body': body_info, 'response': {
                'envelope': response_wrapper, 'fields': list(response_schema['properties'])
            }
        }

assert set(expected) == set(frontend), (f'Missing: {set(expected) - set(frontend)}; '
                                       f'Extra: {set(frontend) - set(expected)}')
for op_id, contract in expected.items():
    assert contract == frontend[op_id], f'Frontend mismatches Swagger for {op_id}\nExpected {contract}\nActual {frontend[op_id]}'

# Check every implemented operation is reachable in one of the Modern operator pages.
page_source = (root / 'monibank-frontend/src/modern/ModernResourcePage.jsx').read_text(encoding='utf-8')
referenced = set(re.findall(r"(?:list:\s*|actions:\s*\[|,\s*)'(getCustomer|(?:get|post|put|patch)MoniBank_[A-Z0-9]+)'", page_source))
assert referenced == set(expected), (f'Unreachable operations: {set(expected) - referenced}; '
                                   f'Unknown operations in UI: {referenced - set(expected)}')

# Every explicitly chosen registry/table column must exist within the nested
# Swagger response schemas (including MBLISTCA.ML_CUSTOMERS.ML_CUSTOMER).
def row_columns(schema):
    result = set()
    if schema.get('type') == 'array':
        items = schema.get('items', {})
        if items.get('type') == 'object':
            result.update(items.get('properties', {}))
    for nested in schema.get('properties', {}).values():
        if isinstance(nested, dict):
            result.update(row_columns(nested))
    return result

for page in re.finditer(r"list:\s*'([^']+)'[\s\S]*?columns:\s*\[([^\]]+)\]", page_source):
    operation_id = page.group(1)
    columns = ast.literal_eval('[' + page.group(2) + ']')
    wrapper = expected[operation_id]['response']['envelope']
    response_schema_name = next(op['responses']['200']['schema']['$ref'].split('/')[-1]
        for methods in spec['paths'].values() for op in methods.values()
        if op.get('operationId') == operation_id)
    response_schema = spec['definitions'][response_schema_name]['properties'][wrapper]
    valid = row_columns(response_schema)
    assert set(columns) <= valid, f'Invalid {operation_id} registry columns: {set(columns) - valid}'

print(f'PASS — {len(spec["paths"])} Swagger paths, {len(expected)} implemented operations; '
      'methods, paths, query parameters, envelopes, input field names/types/lengths, '
      'and response fields all match.')
print('NOTE — Swagger has no declared input enums; UI dropdown values require a Modern COBOL check.')
print('NOTE — GET /transactions declares a required JSON body; confirm behavior against live z/OS Connect.')
