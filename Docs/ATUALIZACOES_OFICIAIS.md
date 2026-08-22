# Atualizações oficiais do NIL LAV

Status: migration aplicada, atualizador validado de ponta a ponta e release Windows `1.0.0` ativa no canal `stable`.

## Separação dos ambientes

- Alterar ou compilar código local não publica atualização.
- O canal `dev` serve exclusivamente para validar o atualizador localmente.
- O canal `stable` só pode ser publicado com versão explícita e `-ConfirmStable`.
- O cliente nunca recebe Secret Key, senha ou permissão de publicação.

## Preparação única do Supabase

Aplicar `supabase/migrations/0002_app_updates.sql` no projeto cloud oficial usando o SQL Editor ou uma credencial PAT com `database_write`. A Secret Key da Data API não executa DDL.

A migration cria:

- `public.app_releases`, com apenas leitura para usuários autorizados;
- bucket privado `app-updates`;
- política de download para usuários autenticados presentes em `app_users`;
- nenhuma política de upload/alteração para o aplicativo comum.

## Publicação explícita

Exemplo DEV:

```powershell
.\scripts\publish_official_release.ps1 -Version 1.0.1-test -Channel dev -ReleaseNotes "Teste local do atualizador"
```

Exemplo stable:

```powershell
.\scripts\publish_official_release.ps1 -Version 1.1.0 -Channel stable -ConfirmStable -ReleaseNotes "Atualização aprovada"
```

O script executa análise, testes, build, instalador, SHA-256, upload, verificação por download e somente então ativa o release. Uma publicação stable bem-sucedida recria `instalar aqui`.

As chaves administrativas novas `sb_secret_*` são enviadas somente no cabeçalho `apikey`, nunca como token Bearer. Artefatos publicados são imutáveis: uma tentativa de reutilizar o mesmo caminho de versão é recusada.

## Rollback

```powershell
.\scripts\activate_official_release.ps1 -Channel stable -Version 1.0.0 -ConfirmStable
```

O rollback valida novamente a existência e o SHA-256 do pacote antes de ativá-lo. Movimentações financeiras nunca são modificadas.
