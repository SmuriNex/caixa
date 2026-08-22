"""Exercita o mesmo Supabase REST usado pelo cliente Flutter DEV, sem chave secreta."""
from __future__ import annotations

import json
import os
import sys
import uuid
from decimal import Decimal
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen


def load_env(path: Path) -> None:
    for raw_line in path.read_text(encoding='utf-8').splitlines():
        line = raw_line.strip()
        if line and not line.startswith('#') and '=' in line:
            key, value = line.split('=', 1)
            os.environ.setdefault(key.strip(), value.strip())


def request(url: str, headers: dict[str, str], method: str = 'GET', payload=None):
    data = json.dumps(payload).encode() if payload is not None else None
    try:
        with urlopen(Request(url, data=data, headers=headers, method=method), timeout=30) as response:
            return response.status, json.loads(response.read().decode() or 'null')
    except HTTPError as error:
        return error.code, json.loads(error.read().decode() or 'null')


def main() -> int:
    load_env(Path('.env.dev'))
    url = os.environ['SUPABASE_DEV_URL'].rstrip('/')
    key = os.environ['SUPABASE_DEV_PUBLISHABLE_KEY']
    email = os.environ['SUPABASE_DEV_JUNIOR_EMAIL']
    password = os.environ['SUPABASE_DEV_JUNIOR_PASSWORD']
    status, login = request(f'{url}/auth/v1/token?grant_type=password', {'apikey': key, 'Content-Type': 'application/json'}, 'POST', {'email': email, 'password': password})
    if status != 200 or not login.get('access_token') or not login.get('user', {}).get('id'):
        raise RuntimeError('Login DEV do Junior falhou.')
    headers = {'apikey': key, 'Authorization': f"Bearer {login['access_token']}", 'Content-Type': 'application/json', 'Prefer': 'return=representation'}
    test_id = str(uuid.uuid4())
    movement = {'id': test_id, 'movement_date': '2026-08-22', 'kind': 'entrada', 'category': 'boleto', 'description': 'TESTE DEV', 'amount': '1.23', 'created_by': login['user']['id']}
    try:
        status, inserted = request(f'{url}/rest/v1/movements', headers, 'POST', movement)
        if status not in (200, 201) or not inserted:
            raise RuntimeError('Lançamento TESTE DEV não foi inserido.')
        status, rows = request(f'{url}/rest/v1/movements?select=id,category,description,amount&id=eq.{test_id}', headers)
        if status != 200 or len(rows) != 1 or rows[0]['category'] != 'boleto' or rows[0]['description'] != 'TESTE DEV' or str(rows[0]['amount']) != '1.23':
            raise RuntimeError('Lançamento TESTE DEV não foi confirmado.')
    finally:
        status, _ = request(f'{url}/rest/v1/movements?id=eq.{test_id}', headers, 'DELETE')
        if status not in (200, 204):
            raise RuntimeError('Não foi possível excluir o lançamento TESTE DEV.')
    status, rows = request(f'{url}/rest/v1/movements?select=id&id=eq.{test_id}', headers)
    if status != 200 or rows:
        raise RuntimeError('Lançamento TESTE DEV permaneceu no DEV.')
    status, rows = request(f'{url}/rest/v1/movements?select=movement_date,kind,amount&order=movement_date.asc', headers)
    entries = sum((Decimal(str(row['amount'])) for row in rows if row['kind'] == 'entrada'), Decimal('0'))
    exits = sum((Decimal(str(row['amount'])) for row in rows if row['kind'] == 'saida'), Decimal('0'))
    if status != 200 or len(rows) != 84 or entries != Decimal('7250.97') or exits != Decimal('7028.27'):
        raise RuntimeError('Os 84 lançamentos migrados não permaneceram intactos após o teste.')
    ranges = {'today': ('2026-08-22', '2026-08-22'), 'week': ('2026-08-17', '2026-08-23'), 'month': ('2026-08-01', '2026-08-31'), 'year': ('2026-01-01', '2026-12-31'), 'custom': ('2026-08-01', '2026-08-22')}
    for label, (start, end) in ranges.items():
        status, _ = request(f'{url}/rest/v1/movements?select=id&movement_date=gte.{start}&movement_date=lte.{end}', headers)
        if status != 200:
            raise RuntimeError(f'Filtro DEV falhou: {label}.')
    print(json.dumps({'junior_login': True, 'boleto_test_inserted': True, 'boleto_test_confirmed': True, 'boleto_test_deleted': True, 'migrated_records_preserved': 84, 'filters': list(ranges)}))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f'ERRO: {error}', file=sys.stderr)
        raise SystemExit(1)
