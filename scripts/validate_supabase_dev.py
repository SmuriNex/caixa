"""Valida DEV sem registrar credenciais e sem tocar no SQLite original."""
from __future__ import annotations

import json
import os
import secrets
import sys
import uuid
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import Request, urlopen


JUNIOR = '0984066c-a1ec-4619-8da6-5c4a8fbf2b51'
NILDA = '08c5895a-c1ee-434a-9a4b-0b99f11195ac'


def load_env(path: Path) -> None:
    for line in path.read_text(encoding='utf-8').splitlines():
        line = line.strip()
        if line and not line.startswith('#') and '=' in line:
            key, value = line.split('=', 1)
            os.environ.setdefault(key.strip(), value.strip())


def request(url: str, headers: dict[str, str], method='GET', payload=None):
    body = json.dumps(payload).encode() if payload is not None else None
    try:
        with urlopen(Request(url, data=body, headers=headers, method=method), timeout=30) as response:
            return response.status, json.loads(response.read().decode() or 'null')
    except HTTPError as error:
        return error.code, json.loads(error.read().decode() or 'null')


def authenticated_token(url: str, key: str, email: str, password: str) -> str:
    status, response = request(f'{url}/auth/v1/token?grant_type=password', {'apikey': key, 'Content-Type': 'application/json'}, 'POST', {'email': email, 'password': password})
    if status != 200 or not response.get('access_token'):
        raise RuntimeError('Falha no login DEV de usuário autorizado.')
    return response['access_token']


def main() -> int:
    load_env(Path('.env.dev'))
    url = os.environ['SUPABASE_DEV_URL'].rstrip('/')
    public = os.environ['SUPABASE_DEV_PUBLISHABLE_KEY']
    secret = os.environ['SUPABASE_DEV_SECRET_KEY']
    # New sb_secret_* keys are opaque API keys, not JWT bearer tokens.
    service = {'apikey': secret, 'User-Agent': 'nil-lav-release-admin/1.0', 'Content-Type': 'application/json', 'Prefer': 'resolution=merge-duplicates,return=representation'}
    anonymous = {'apikey': public, 'Content-Type': 'application/json'}
    authorized = [{'user_id': JUNIOR, 'display_name': 'Junior'}, {'user_id': NILDA, 'display_name': 'Nilda'}]
    status, rows = request(f'{url}/rest/v1/app_users?on_conflict=user_id', service, 'POST', authorized)
    if status not in (200, 201) or {row['user_id'] for row in rows} != {JUNIOR, NILDA}:
        raise RuntimeError('Não foi possível autorizar corretamente Junior e Nilda.')

    probe_id = str(uuid.uuid4())
    probe = {'id': probe_id, 'movement_date': '2026-08-22', 'kind': 'entrada', 'category': 'outro', 'description': 'RLS PROBE TEMPORARIO', 'amount': '0.01'}
    status, _ = request(f'{url}/rest/v1/movements', service, 'POST', probe)
    if status not in (200, 201):
        raise RuntimeError('Não foi possível preparar a sonda RLS DEV.')

    result = {'authorized_users': ['Junior', 'Nilda'], 'anonymous': {}, 'unauthorized_user': {}, 'junior': {}, 'nilda': {}}
    try:
        status, body = request(f'{url}/rest/v1/movements?select=id&id=eq.{probe_id}', anonymous)
        result['anonymous']['select'] = 'blocked' if status in (401, 403) or body == [] else 'FAILED'
        status, _ = request(f'{url}/rest/v1/movements', anonymous, 'POST', {**probe, 'id': str(uuid.uuid4()), 'description': 'RLS MUST BLOCK'})
        result['anonymous']['insert'] = 'blocked' if status >= 400 else 'FAILED'
        for action, method in [('update', 'PATCH'), ('delete', 'DELETE')]:
            status, _ = request(f'{url}/rest/v1/movements?id=eq.{probe_id}', anonymous, method, {'description': 'RLS MUST BLOCK'} if method == 'PATCH' else None)
            _, verify = request(f'{url}/rest/v1/movements?select=description&id=eq.{probe_id}', service)
            unchanged = bool(verify) and verify[0]['description'] == 'RLS PROBE TEMPORARIO'
            result['anonymous'][action] = 'blocked' if unchanged else 'FAILED'

        probe_email = f'rls-probe-{uuid.uuid4()}@example.invalid'
        probe_password = secrets.token_urlsafe(24)
        status, created = request(f'{url}/auth/v1/admin/users', service, 'POST', {'email': probe_email, 'password': probe_password, 'email_confirm': True})
        if status not in (200, 201):
            raise RuntimeError('Não foi possível criar sonda de usuário não autorizado.')
        try:
            token = authenticated_token(url, public, probe_email, probe_password)
            user_headers = {'apikey': public, 'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
            status, body = request(f'{url}/rest/v1/movements?select=id&id=eq.{probe_id}', user_headers)
            result['unauthorized_user']['select'] = 'blocked' if status in (401, 403) or body == [] else 'FAILED'
            status, _ = request(f'{url}/rest/v1/movements', user_headers, 'POST', {**probe, 'id': str(uuid.uuid4()), 'description': 'RLS MUST BLOCK'})
            result['unauthorized_user']['insert'] = 'blocked' if status >= 400 else 'FAILED'
            for action, method in [('update', 'PATCH'), ('delete', 'DELETE')]:
                request(f'{url}/rest/v1/movements?id=eq.{probe_id}', user_headers, method, {'description': 'RLS MUST BLOCK'} if method == 'PATCH' else None)
                _, verify = request(f'{url}/rest/v1/movements?select=description&id=eq.{probe_id}', service)
                result['unauthorized_user'][action] = 'blocked' if bool(verify) and verify[0]['description'] == 'RLS PROBE TEMPORARIO' else 'FAILED'
        finally:
            request(f"{url}/auth/v1/admin/users/{created['id']}", service, 'DELETE')

        for name in ('junior', 'nilda'):
            token = authenticated_token(url, public, os.environ[f'SUPABASE_DEV_{name.upper()}_EMAIL'], os.environ[f'SUPABASE_DEV_{name.upper()}_PASSWORD'])
            status, _ = request(f'{url}/rest/v1/movements?select=id&limit=1', {'apikey': public, 'Authorization': f'Bearer {token}'})
            result[name]['select'] = 'allowed' if status == 200 else 'FAILED'
            status, _ = request(f'{url}/rest/v1/rpc/cash_book_summary', {'apikey': public, 'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}, 'POST', {'period_start': '2026-08-01', 'period_end': '2026-08-22'})
            result[name]['summary'] = 'allowed' if status == 200 else 'FAILED'
    finally:
        request(f'{url}/rest/v1/movements?id=eq.{probe_id}', service, 'DELETE')
    if any(value == 'FAILED' for section in result.values() if isinstance(section, dict) for value in section.values()):
        raise RuntimeError(f'RLS não aprovado: {json.dumps(result)}')
    print(json.dumps(result, indent=2))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f'ERRO: {error}', file=sys.stderr)
        raise SystemExit(1)
