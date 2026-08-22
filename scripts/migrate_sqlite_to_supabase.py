"""Importa uma COPIA SQLite para Supabase sem modificar o arquivo de origem.

Uso: python scripts/migrate_sqlite_to_supabase.py --source C:\backup\nil_lav_caixa.db --environment dev --dry-run
Para importar: remova --dry-run depois de validar as variáveis de ambiente e os totais.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sqlite3
import sys
from dataclasses import asdict, dataclass
from datetime import datetime
from decimal import Decimal
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen


@dataclass
class Summary:
    movements: int = 0
    entries: Decimal = Decimal("0")
    exits: Decimal = Decimal("0")
    balance: Decimal = Decimal("0")
    first_date: str | None = None
    last_date: str | None = None


def source_summary(connection: sqlite3.Connection) -> Summary:
    dates = connection.execute("select min(movement_date), max(movement_date) from movements").fetchone()
    rows = connection.execute("select kind, amount from movements").fetchall()
    entries = sum((Decimal(str(amount)) for kind, amount in rows if kind == 'entrada'), Decimal('0'))
    exits = sum((Decimal(str(amount)) for kind, amount in rows if kind == 'saida'), Decimal('0'))
    return Summary(len(rows), entries, exits, entries - exits, dates[0], dates[1])


def require_copy(path: Path) -> None:
    parts = {part.lower() for part in path.resolve().parts}
    if 'dados salvos' in parts or 'backups' not in parts:
        raise ValueError('Use uma cópia em backups/; a origem real nunca é importada diretamente.')


def request_json(url: str, headers: dict[str, str], method: str = 'GET', payload=None):
    data = json.dumps(payload, default=str).encode() if payload is not None else None
    request = Request(url, data=data, headers=headers, method=method)
    with urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode() or '[]')


def load_local_environment(path: Path) -> None:
    """Lê variáveis locais simples sem imprimi-las nem alterar arquivos."""
    if not path.is_file():
        return
    for line in path.read_text(encoding='utf-8').splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line:
            continue
        key, value = line.split('=', 1)
        os.environ.setdefault(key.strip(), value.strip())


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--environment', choices=('dev', 'prod'), required=True)
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--batch-size', type=int, default=100)
    parser.add_argument('--env-file', type=Path, default=Path('.env.dev'))
    args = parser.parse_args()
    load_local_environment(args.env_file)
    source = args.source.resolve()
    require_copy(source)
    if not source.is_file():
        raise FileNotFoundError(source)
    connection = sqlite3.connect(f'file:{source.as_posix()}?mode=ro', uri=True)
    tables = {row[0] for row in connection.execute("select name from sqlite_master where type='table'")}
    required = {'id', 'movement_date', 'kind', 'category', 'description', 'reference', 'amount', 'created_at'}
    columns = {row[1] for row in connection.execute('pragma table_info(movements)')}
    if 'movements' not in tables or not required.issubset(columns):
        raise ValueError('SQLite não tem o schema legado esperado.')
    summary = source_summary(connection)
    fingerprint = hashlib.sha256(source.read_bytes()).hexdigest()
    print(json.dumps({'source': str(source), 'sha256': fingerprint, 'summary': asdict(summary)}, default=str, indent=2))
    if args.dry_run:
        return 0
    prefix = f'SUPABASE_{args.environment.upper()}_'
    url, key = os.environ.get(prefix + 'URL'), os.environ.get(prefix + 'SECRET_KEY')
    if not url or not key:
        raise ValueError(f'Defina {prefix}URL e {prefix}SECRET_KEY somente neste computador administrativo.')
    headers = {'apikey': key, 'Authorization': f'Bearer {key}', 'Content-Type': 'application/json', 'Prefer': 'resolution=ignore-duplicates'}
    rows = connection.execute('select id, movement_date, kind, category, description, reference, amount, created_at from movements order by id').fetchall()
    endpoint = url.rstrip('/') + '/rest/v1/movements?' + urlencode({'on_conflict': 'legacy_source,legacy_id'})
    existing_url = url.rstrip('/') + '/rest/v1/movements?' + urlencode({'select': 'legacy_id', 'legacy_source': f'eq.{fingerprint}'})
    before = len(request_json(existing_url, headers))
    for offset in range(0, len(rows), args.batch_size):
        payload = []
        for legacy_id, movement_date, kind, category, description, reference, amount, created_at in rows[offset:offset + args.batch_size]:
            payload.append({'legacy_source': fingerprint, 'legacy_id': legacy_id, 'movement_date': movement_date, 'kind': kind, 'category': category, 'description': description, 'reference': reference, 'amount': str(Decimal(str(amount)).quantize(Decimal('0.01'))), 'created_at': created_at})
        request_json(endpoint, headers, 'POST', payload)
    after = len(request_json(existing_url, headers))
    if after != len(rows):
        raise RuntimeError(f'Importação incompleta: origem={len(rows)}, destino da origem={after}.')
    print(json.dumps({'source_records': len(rows), 'existing_before': before, 'inserted': after - before, 'ignored_existing': min(before, len(rows)), 'source_duplicates': 0, 'existing_after': after}, indent=2))
    print('IMPORTAÇÃO CONCLUÍDA. Execute a validação independente antes de aprovar DEV/PROD.')
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f'ERRO: {error}', file=sys.stderr)
        raise SystemExit(1)
