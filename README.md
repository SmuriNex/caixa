# NIL LAV Caixa

Sistema simples de caixa da NIL LAV Lavanderia, feito em Python para uso inicial como aplicativo de janela no computador principal.

## O que o sistema faz

- registra entradas por Pix, crédito, débito, dinheiro ou investimento;
- registra saídas de salário, despesas, contas, investimentos ou marketing;
- mostra entradas, saídas e saldo do mês;
- indica claramente se o caixa está positivo ou negativo;
- permite pesquisar por descrição, nome, nota ou referência;
- mantém os dados localmente em SQLite;
- usa a identidade visual da NIL LAV;
- possui estrutura responsiva preparada para adaptação ao celular.

## Instalação no Windows

No Prompt de Comando:

```bat
cd /d D:\caixa
python -m venv .venv
.venv\Scripts\activate.bat
python -m pip install -r requirements.txt
python run.py
```

Depois da primeira instalação, dê dois cliques em `Iniciar NIL LAV.vbs`. O sistema abrirá em uma janela própria, sem navegador. Para desligar uma instância que tenha ficado aberta, use `Encerrar NIL LAV.vbs`.

## Pacote para outro computador

A pasta `instalador` contém o gerador do pacote. Execute `instalador\criar_pacote.bat` para produzir `NIL-LAV-Caixa-Windows.zip`. No outro computador, extraia o ZIP inteiro e execute `NIL LAV Caixa.exe`. Python não será necessário nesse computador.

## Dados

O banco fica em `data/nil_lav_caixa.db`. Não existe login nesta versão. Qualquer pessoa com acesso ao computador — ou futuramente ao endereço da rede — poderá registrar e excluir movimentações.

## Celular futuramente

O servidor já aceita conexões em `0.0.0.0:8000` e a interface já se reorganiza em telas pequenas. Inicialmente o uso e os testes são focados no PC. Quando o acesso por celular for habilitado de forma definitiva, deverão ser adicionados autenticação, permissões e regras de segurança da rede.

## Testes

```bat
.venv\Scripts\python.exe -m pytest -q
```
