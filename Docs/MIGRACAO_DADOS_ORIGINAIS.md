# Inventário de dados originais — 22/08/2026

## Proteção criada antes de alterações

- Cópia somente leitura: `backups/pre_cloud_migration_20260822_130340/dados salvos/`
- ZIP somente leitura: `backups/pre_cloud_migration_20260822_130340.zip`
- A origem `dados salvos/` não foi movida, renomeada nem alterada.
- O diretório solicitado `D:\caixa` é uma junction para `D:\NexStudio\caixa`; portanto ambos apontam para o mesmo projeto oficial.

## Arquivo preservado e inspecionado sem alteração

`dados salvos/NIL LAV Caixa.rar` — 22.177.754 bytes, modificado em 22/08/2026 12:37:57.

O conteúdo foi apenas listado e o banco interno foi extraído exclusivamente para `backups/pre_cloud_migration_20260822_130340/rar_extraido/`. O RAR original não foi modificado. Ele contém um pacote do aplicativo e `data/nil_lav_caixa.db`.

## Bancos SQLite visíveis

| Caminho | SHA-256 | Tabelas | Movimentos | Período | Entradas | Saídas | Saldo |
| --- | --- | --- | ---: | --- | ---: | ---: | ---: |
| `data/nil_lav_caixa.db` | `3340076bd89a3c1c58e7251d5963a8f6a776aeae2e93fa61c81f521bf8435736` | movements | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `instalador/NIL LAV Caixa/data/nil_lav_caixa.db` | `3340076bd89a3c1c58e7251d5963a8f6a776aeae2e93fa61c81f521bf8435736` | movements | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `backups/antes_migracao_20260812_203412.db` | `3340076bd89a3c1c58e7251d5963a8f6a776aeae2e93fa61c81f521bf8435736` | movements | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `dist/NIL LAV Caixa/data/nil_lav_caixa.db` | `e6b149bd0ec73c4dae7b7729d4f86200a31375aec53e2ee962e1ab477639bb06` | movements | 0 | — | R$ 0,00 | R$ 0,00 | R$ 0,00 |
| `backups/antes_migracao_20260812_203520.db` | `4bdb24f8042e109eec3f8611fa45cb513be9076ffbde495c6e65a60d05797673` | audit_logs, card_fees, movements, schema_migrations, settings, users | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `backups/antes_migracao_20260812_203526.db` | `4bdb24f8042e109eec3f8611fa45cb513be9076ffbde495c6e65a60d05797673` | audit_logs, card_fees, movements, schema_migrations, settings, users | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `backups/antes_migracao_20260812_203946.db` | `4bdb24f8042e109eec3f8611fa45cb513be9076ffbde495c6e65a60d05797673` | audit_logs, card_fees, movements, schema_migrations, settings, users | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `backups/antes_retorno_v1_20260816_161106.db` | `8df5b1c6a90c6c2556f6b4a66bb9aadedd33a2a727be163edc806c7f2ba8dadd` | audit_logs, card_fees, movements, schema_migrations, settings, users | 1 | 01/08/2026 a 01/08/2026 | R$ 350,00 | R$ 0,00 | R$ 350,00 |
| `backups/pre_cloud_migration_20260822_130340/rar_extraido/data/nil_lav_caixa.db` | `14ac28f7dc9e36ce890fd51fbdf3d53867aa723eb6e028e9a56765f91235d604` | movements | 84 | 01/08/2026 a 22/08/2026 | R$ 7.250,97 | R$ 7.028,27 | R$ 222,70 |

## Banco candidato escolhido para DEV

`backups/pre_cloud_migration_20260822_130340/rar_extraido/data/nil_lav_caixa.db` é o único banco com 84 movimentações, datas até 22/08/2026 e totais financeiros completos. Os outros arquivos visíveis contêm zero ou uma movimentação e são subconjuntos/artefatos de instalação. Portanto, a cópia extraída do RAR é a candidata para a **migração DEV**, nunca o RAR nem o SQLite original diretamente.

Não foram encontrados dois bancos completos divergentes com registros exclusivos. A migração para PROD continua proibida até DEV ser importado e validado integralmente.

## Estado do Git

Branch criada para o trabalho: `feature/cloud-flutter-migration`.

O histórico Git contém bancos SQLite e arquivos de distribuição. Eles foram protegidos no `.gitignore` para não entrarem em novos commits, mas continuam no histórico. A limpeza definitiva exigirá procedimento separado com `git filter-repo` e autorização explícita; não foi executada.
