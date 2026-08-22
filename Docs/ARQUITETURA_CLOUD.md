# Arquitetura de nuvem planejada

## Separação de ambientes

- **DEV:** projeto Supabase independente, dados de teste e variáveis `SUPABASE_DEV_*`.
- **PROD:** projeto Supabase da lavanderia, dados reais e variáveis `SUPABASE_PROD_*`.
- Aplicativos Flutter usam exclusivamente URL e **publishable key** do ambiente escolhido. A chave `SECRET_KEY` só é lida localmente pelo script administrativo de migração e jamais entra no app, instalador, APK ou Git.

## Segurança

O Supabase Auth não terá cadastro público habilitado. Usuários são criados por administração. Além da autenticação, a tabela `app_users` autoriza explicitamente os IDs permitidos. RLS bloqueia leituras e alterações de quem não tiver autorização.

## Dados e atualização

O SQLite legado permanece como rollback local. O aplicativo Flutter falará com o Supabase por HTTPS; atualizações do app não incluem, copiam ou sobrescrevem banco financeiro. O schema usa `numeric(14,2)` para valores financeiros e identificação de origem (`legacy_source`, `legacy_id`) para importação idempotente.

## Clientes

O mesmo projeto Flutter deverá gerar aplicativo Windows e APK Android; iOS requer macOS/Xcode para assinar IPA. A navegação permanece: Resumo, Novo lançamento e Histórico.

O cliente está em `client_flutter/`. Para configurar DEV sem salvar segredos no projeto, use somente na execução/build:

```text
--dart-define=SUPABASE_URL=https://SEU-PROJETO.supabase.co
--dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

O aplicativo não inicia conexão caso esses valores não estejam presentes. A chave secreta é exclusiva do script local `scripts/migrate_sqlite_to_supabase.py`.

## Estado dos builds locais

- Flutter 3.47.1 instalado em `D:\tools\flutter`.
- Build Windows debug validado em 22/08/2026.
- Android Studio foi instalado em 22/08/2026; ainda é necessário concluir o primeiro assistente para instalar Android SDK, platform-tools e aceitar as licenças. Por isso nenhum APK foi gerado ainda.
