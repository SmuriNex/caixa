# Validação de migração DEV

Status: **não executada**.

Origem candidata validada para a simulação: `backups/pre_cloud_migration_20260822_130340/rar_extraido/data/nil_lav_caixa.db`.

Totais SQLite capturados: 84 movimentações; entradas R$ 7.250,97; saídas R$ 7.028,27; saldo R$ 222,70; primeira data 01/08/2026; última data 22/08/2026.

Pré-requisito: criar/configurar o projeto Supabase DEV e aplicar `supabase/migrations/0001_cash_book.sql`.

Após executar a importação DEV, registrar aqui quantidade de movimentações, entradas, saídas, saldo, primeira data e última data da origem e do Supabase. Qualquer diferença reprova a migração.
