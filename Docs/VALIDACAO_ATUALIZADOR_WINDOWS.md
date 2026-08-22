# Validação do atualizador Windows

Data: 22/08/2026  
Ambiente: canal DEV isolado para o teste e canal `stable` para a entrega oficial.

## Teste de ponta a ponta

1. O instalador real `1.0.0`, compilado com `UPDATE_CHANNEL=dev`, foi instalado em uma pasta isolada.
2. A release obrigatória `1.0.1-test` foi publicada no canal DEV somente depois do upload e da confirmação do SHA-256 remoto.
3. O aplicativo `1.0.0` abriu com a sessão existente e exibiu o bloqueio obrigatório de atualização.
4. O botão **ATUALIZAR AGORA** realizou o download privado, validou o pacote, encerrou o processo antigo e executou o instalador auxiliar.
5. O registro do Windows mudou de `1.0.0` para `1.0.1-test` e um novo processo do NIL LAV foi aberto automaticamente na mesma pasta.
6. A sessão permaneceu autenticada. Resumo e Histórico carregaram sem reiniciar manualmente o computador.
7. Antes e depois do update, os 86 registros então existentes apresentaram o mesmo hash de conteúdo `e4d17cb18bb4fae8b126b35dd29307a1ced42f76a37dac5627a9e2dc4a292538`; nenhuma movimentação foi alterada pelo atualizador.
8. A release DEV e seu único artefato foram removidos. O canal DEV terminou com zero releases.

## Limpeza dos lançamentos de teste

Após o teste do atualizador, foram identificados exatamente dois registros sem origem legada:

- entrada `teste`, R$ 500,00;
- saída `teste saida`, R$ 200,00.

Somente esses dois UUIDs foram removidos. A base voltou ao estado validado:

| Indicador | Resultado final |
|---|---:|
| Movimentações | 84 |
| Entradas | R$ 7.250,97 |
| Saídas | R$ 7.028,27 |
| Saldo | R$ 222,70 |
| Primeira data | 01/08/2026 |
| Última data | 22/08/2026 |
| Registros sem origem legada | 0 |

## Release e instalador finais

- Release ativa: Windows `stable` `1.0.0`, não obrigatória.
- SHA-256: `73adad8c90be57bb71047bc8cd1e6027277b08e06a27b20400b8bd793073143e`.
- O hash do artefato publicado, do download do Storage privado e do instalador entregue foi comparado e corresponde.
- Instalação limpa executada fora do diretório do projeto.
- A versão instalada abriu sem navegador ou terminal, manteve a sessão e mostrou Resumo/Histórico com saldo de R$ 222,70.
- Atalhos da Área de Trabalho e do Menu Iniciar foram confirmados.
- A entrega contém somente `Instalar NIL LAV.exe` e `LEIA-ME.txt`.
- A varredura não encontrou o valor da Secret Key, senhas, `.env`, SQLite, código-fonte ou caminhos absolutos de desenvolvimento.
