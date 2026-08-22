# Validação de migração DEV

Status: **APROVADA em 22/08/2026**. Ambiente validado: Supabase DEV somente.

Origem imutável usada: `backups/pre_cloud_migration_20260822_130340/rar_extraido/data/nil_lav_caixa.db`.

| Indicador | SQLite | Supabase DEV |
| --- | ---: | ---: |
| Movimentações | 84 | 84 |
| Entradas | R$ 7.250,97 | R$ 7.250,97 |
| Saídas | R$ 7.028,27 | R$ 7.028,27 |
| Saldo | R$ 222,70 | R$ 222,70 |
| Primeira movimentação | 01/08/2026 | 01/08/2026 |
| Última movimentação | 22/08/2026 | 22/08/2026 |

## Execuções

- Primeira importação: 84 registros de origem; 0 existentes; 84 inseridos; 84 no destino.
- Segunda importação: 84 registros de origem; 84 existentes; 0 inseridos; 84 no destino.
- Idempotência: **APROVADA**. A chave única `(legacy_source, legacy_id)` impediu duplicações.

## RLS DEV

- Sem autenticação: SELECT, INSERT, UPDATE e DELETE bloqueados.
- Usuário autenticado não autorizado: SELECT, INSERT, UPDATE e DELETE bloqueados.
- Junior e Nilda autorizados em `app_users`: SELECT e resumo permitidos.

Não houve acesso a PROD nem alteração do SQLite original.
