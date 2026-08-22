# NIL LAV Caixa — Flutter

Aplicativo instalado para Windows e Android. Ele substitui gradualmente o cliente Python, que continua preservado como fallback até o cutover ser aprovado.

## Telas disponíveis

- Login por e-mail e senha do Supabase, com sessão persistente marcada por padrão.
- Resumo da semana atual.
- Novo lançamento simples: entrada, saída, Boleto, data, descrição, valor e observação.
- Histórico iniciado na segunda-feira da semana atual, com atalhos Hoje, Esta semana, Este mês e Este ano, além de intervalo personalizado.

## Rodar em DEV

```powershell
D:\tools\flutter\bin\flutter.bat run -d windows --dart-define=SUPABASE_URL=https://SEU-DEV.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

Jamais coloque `SUPABASE_*_SECRET_KEY` neste aplicativo. A chave secreta é usada somente pelo script administrativo de migração no projeto raiz.

## Build

Windows:

```powershell
D:\tools\flutter\bin\flutter.bat build windows --release
```

Android exige a instalação prévia do Android SDK/Android Studio. iOS exige macOS/Xcode para gerar um IPA assinado.

Neste computador o Android Studio já está instalado. Abra-o uma vez e conclua o assistente inicial para instalar o Android SDK e aceitar suas licenças; depois execute `flutter doctor --android-licenses`.
