# +Financeiro

Aplicativo Flutter para controle pessoal de contas e transações. O login fica no Neon Auth. Bancos, transações e convites ficam no Postgres do Neon, acessados pela Data API. O premium vitalício é vendido pelo RevenueCat.

## O que o app faz

- Cadastro, login e pedido de redefinição de senha.
- Contas com nome, saldo inicial, tipo físico ou digital, e exclusão.
- Lançamentos de entrada e saída, com extrato.
- Convite familiar por e-mail. O convidado aceita ou recusa. Com o convite aceito, ele lê as contas e os lançamentos do dono e pode incluir os próprios lançamentos.
- Paywall do plano vitalício. O compartilhamento só é gravado para quem está marcado como premium no banco.
- Exclusão da conta, com senha, pelo menu da tela inicial.

Valores são centavos inteiros. `123456` é R$ 1.234,56. O saldo inicial da conta não entra de novo como lançamento: o saldo atual soma o inicial com as transações, usando o tipo entrada ou saída.

## Como rodar

Requisitos: Flutter 3.47 ou compatível, e um projeto Neon com Auth e Data API ligados na branch.

```sh
flutter pub get
flutter run
```

As URLs padrão estão em `lib/config/neon_config.dart`. Para outro projeto:

```sh
flutter run ^
  --dart-define=NEON_AUTH_URL=https://SEU-PROJETO.neonauth.../neondb/auth ^
  --dart-define=NEON_DATA_API_URL=https://SEU-PROJETO.apirest.../neondb/rest/v1 ^
  --dart-define=NEON_ORIGIN=http://localhost:3000 ^
  --dart-define=NEON_RESET_REDIRECT=https://seu-site/reset-password
```

`NEON_ORIGIN` precisa estar nos trusted origins do Neon Auth. O app envia esse valor no header `Origin`. A URL da Data API pode vir com ou sem `/rest/v1`.

No Android de release, `android/app/build.gradle` assina com `android/key.properties`. A chave da App Store em `lib/services/purchase_service.dart` ainda é um placeholder. O entitlement do RevenueCat é `financeiro_premium_lifetime`.

## Banco

Rode `neon/001_schema.sql` no SQL Editor depois de ativar o Neon Auth e a Data API. O script pode ser executado de novo. Ele cria ou renomeia as tabelas antigas em português, liga RLS e recria as políticas. Em seguida rode `neon/003_suggestions.sql` e `neon/004_delete_account.sql`.

Tabelas em `public`:

| Tabela | Papel |
|---|---|
| `banks` | Conta. `balance` é o saldo inicial em centavos. |
| `transactions` | Lançamento. `amount` é o valor em centavos. `is_income` define entrada ou saída. |
| `shares` | Convite. Status `pending`, `accepted` ou `declined`. Um par dono + e-mail é único. |

`private.entitlements` guarda o premium. O app não escreve nessa tabela. Quem compra no RevenueCat só passa a convidar depois deste insert:

```sql
insert into private.entitlements (user_id, premium)
values ('USER_ID', true)
on conflict (user_id) do update
set premium = true, updated_at = now();
```

Regras de acesso:

- Cada usuário lê e altera as próprias contas.
- Um lançamento só entra numa conta do próprio usuário, ou numa conta cujo dono o convidou e ele aceitou.
- O dono do convite não muda. O convidado só altera um convite `pending` para `accepted` ou `declined`.
- Inserir ou reabrir um convite exige premium.

Se o banco ainda tiver `balance` ou `amount` como `double precision`, rode o script antes de abrir esta versão do app. A conversão multiplica o valor antigo por 100 uma única vez. Rodar o script depois que o app novo já gravou centavos na coluna antiga multiplica esses centavos de novo.

Excluir a conta confere a senha no login e chama `delete_my_account()`. A função apaga convites, lançamentos, contas, sugestões e o usuário em `neon_auth`. O `POST /delete-user` do Neon Auth responde 404 porque essa rota vem desligada, então a exclusão não depende dela.

A sessão (JWT, cookie e usuário) fica no armazenamento criptografado do aparelho. Uma sessão antiga do `SharedPreferences` é copiada para lá no próximo acesso.

## Código

```
lib/
├── config/neon_config.dart          URLs e origem
├── models/                          Bank, Transaction, Share, AppUser
├── money.dart                       centavos e formato R$
├── repositories/                    Data API
├── services/                        Neon Auth, compras, sessão
├── screens/login/                   entrada, cadastro e sessão salva
├── screens/home/                    contas, lançamentos e extrato
├── screens/settings/                convites e paywall
└── main.dart                        rotas /  /login  /home  /sharing
```

`AuthWrapper` restaura a sessão e abre a home ou o login. A home carrega as contas ativas e os convites recebidos.

## Testes

```sh
flutter test
```

Os testes cobrem centavos, saldo, decisão de convite, e-mail, senha, expiração do JWT, formato da URL do Neon e o login com campos vazios.
