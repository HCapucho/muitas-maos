# Muitas Mãos

> Cuidar fica leve quando é de muitas mãos.

Remédios, receitas, consultas e exames de quem você ama, organizados e divididos entre a família.

> **Status:** em construção. Ainda não existe versão para uso.

## O problema

Quando alguém da família precisa de cuidado contínuo, o trabalho se espalha entre várias pessoas: um irmão enche a
caixinha de remédios da semana, outro compra o que está acabando, outro leva na consulta. Ninguém sabe ao certo quando
o remédio acaba, se a receita ainda vale ou quem ficou de levar no exame. A conversa se perde no grupo da família.

O Muitas Mãos junta essas informações num lugar só, onde todos os cuidadores veem e registram o que fizeram.

## O que o app faz

- **Vários cuidadores** para a mesma pessoa, sem rodízio: qualquer um enche a caixinha ou compra o medicamento.
  Quem cuida chama os outros por um link de convite. Quem administra pode passar a administração, remover alguém ou
  apagar a pessoa; qualquer um pode parar de cuidar.
- **Medicamentos** com dose por período do dia (jejum, manhã, almoço, tarde, noite, ao deitar), em dias escolhidos da
  semana, inclusive meio comprimido. Sem horário fixo, fica como "só quando precisa". A foto da caixa ajuda a achar a
  caixa certa na hora de encher a caixinha.
- **Busca na lista da ANVISA** pelo nome, pelo princípio ativo ou pelo código de barras, lido com a câmera ou
  digitado, que preenche nome, dosagem e quantidade na caixa. Remédio manipulado se cadastra à mão.
- **Caixinha da semana**: o que vai em cada espaço, dia a dia, e o botão **"Enchi a caixinha"**, que tira do estoque
  de casa o que foi para a caixinha.
- **"Comprei"** em caixas, com o valor e quem pagou (um cuidador ou a própria pessoa), e **"Contei"**, para acertar o
  estoque com o que tem em casa. Os dois valem para um medicamento ou para vários de uma vez.
- **Previsão de quando o medicamento acaba**, contando o que já está na caixinha.
- **Receitas** com validade, foto, os medicamentos que cobrem e aviso quando estão perto de vencer. A foto fica
  num armazenamento privado: só quem cuida da pessoa consegue ver.
- **Consultas e exames**, com quem vai acompanhar ("Eu vou") e o que ficou combinado.
- **Histórico** de quem fez cada coisa: compras, caixinhas, contagens e mudanças de dose (antes e depois).
- **Resumo da pessoa**: caixinha, medicamentos acabando, próxima consulta e receitas vencendo, numa tela só.

Os avisos aparecem dentro do app. Notificação no celular fica para depois.

## Como o cadastro pelo código de barras funciona

A ANVISA publica, como dado aberto, a tabela de preços de medicamentos da CMED. Cada apresentação de remédio vem com o
código de barras (EAN), o nome comercial, o princípio ativo, o laboratório e a apresentação (forma, dose e quantidade).

Uma rotina agendada no GitHub Actions baixa essa tabela todo mês e atualiza o banco. Quando o cuidador lê o código de
barras da caixa (ou digita o nome), o app procura no banco e já preenche nome, princípio ativo, dosagem e quantidade
na caixa. A busca ignora acentos e maiúsculas. Não há custo por consulta nem serviço pago envolvido.

A câmera lê o código com o `mobile_scanner`. No navegador, ele usa o leitor de código de barras do próprio navegador
(Chrome, Edge, Safari 17+); onde não houver, baixa o leitor `zxing-wasm` (cerca de 2 MB) da CDN jsDelivr no primeiro
uso. No Android, a leitura é feita pelo ML Kit do Google, que vai junto com o app.

## Tecnologias

| Parte | Tecnologia | Situação |
|---|---|---|
| App (web, Android e iOS) | Flutter 3.50 (fixado com FVM), `material_ui`, `go_router`, `flutter_bloc` (Cubit), `flutter_svg`, `flutter_animate` | em uso |
| Banco, login, API e fotos | Supabase (Postgres e Storage) | em uso |
| Câmera e fotos | `mobile_scanner` (código de barras), `image_picker` (fotos da caixa e da receita) | em uso |
| Hospedagem do app | Cloudflare Pages ([muitasmaos.pages.dev](https://muitasmaos.pages.dev)) | em uso |
| Importação da tabela da ANVISA | C# / .NET 10 com Npgsql | pronto |
| Automação | GitHub Actions | pronto |

## Estrutura do projeto

```
muitas-maos/
├── app/                      # app Flutter (web, Android e iOS)
│   └── lib/
│       ├── app/              # MaterialApp, tema e rotas
│       ├── core/             # configuração, componentes visuais e itens comuns
│       ├── demo/             # dados de exemplo para o modo demonstração
│       └── features/         # uma pasta por funcionalidade: data/, cubit/, pages/, widgets/
│           ├── auth/         # login, conta e senha
│           ├── care_recipients/  # pessoas cuidadas e o resumo de cada uma
│           ├── invites/      # convite por link
│           ├── medications/  # medicamentos, doses, estoque e caixinha
│           ├── appointments/ # consultas e exames
│           ├── prescriptions/    # receitas
│           └── history/      # histórico de quem fez o quê
│   └── assets/               # logo (brand/) e fonte Nunito (fonts/)
├── supabase/                 # configuração da Supabase CLI
│   └── migrations/           # scripts SQL do banco, aplicados em ordem com `supabase db push`
├── tools/
│   └── ImportaCmed/          # importador da tabela CMED/ANVISA (C#)
├── dados/                    # registro da última importação (gerado pelo workflow)
└── .github/
    └── workflows/
        ├── importa-cmed.yml  # importação mensal, todo dia 10
        └── publica-app.yml   # publica o app no Cloudflare Pages a cada mudança em app/
```

## Rodando o app na sua máquina

Pré-requisitos: [FVM](https://fvm.app) e um projeto Supabase com as migrações de `supabase/migrations` aplicadas.

```bash
cd app
fvm install
cp env.example.json env.json   # preencha com a URL e a chave publishable do seu projeto Supabase
fvm flutter run -d chrome --dart-define-from-file=env.json
```

O `env.json` fica fora do Git. A chave publishable é a chave pública do Supabase: quem protege os dados são as regras
de acesso do banco.

### Modo demonstração

Para ver as telas sem Supabase, com dados de exemplo (qualquer e-mail e senha entram):

```bash
cd app
fvm flutter run -d chrome -t lib/main_demo.dart
```

### Logo, ícones e tela de abertura

Os arquivos do logo ficam em `app/assets/brand/`. Se o logo mudar, gere de novo os PNGs, os ícones e a tela de
abertura:

```bash
cd app
fvm flutter test tool/render_brand_pngs_test.dart
fvm dart pub global activate flutter_launcher_icons
fvm dart pub global run flutter_launcher_icons
fvm dart run flutter_native_splash:create
```

### E-mails

Os e-mails do login (confirmar conta, nova senha, avisos de troca) saem de um layout só, em
`app/tool/build_emails.dart`. Depois de mudar um texto, dentro de `app/`:

```bash
fvm dart run tool/build_emails.dart
```

O logo deles é `app/web/email/logo.png`, gerado junto com os ícones. Os links abrem `/confirmar` no app, que espera um
toque antes de usar o link: assim ele funciona em outro aparelho e não é gasto por antivírus de e-mail.

O envio usa o [Resend](https://resend.com) por SMTP, configurado no painel do Supabase (Authentication > Emails > SMTP
Settings). Com o SMTP ligado, os modelos e assuntos são publicados com:

```bash
supabase config push
```

### Padrões do código

- Código em inglês. Textos que o usuário lê, em português.
- Cada funcionalidade em `lib/features/<nome>/`, com `data/` (modelos e repositório), `cubit/` (estado), `pages/` e
  `widgets/`.
- O repositório é uma interface com uma implementação para o Supabase. Se um dia existir uma API própria, só a
  implementação muda.
- Estado com Cubit. Bloc com eventos só onde houver busca enquanto se digita (busca na lista da ANVISA).
- As páginas de uma pessoa (`/pessoas/:id/...`) dividem os mesmos dados: a pessoa, os medicamentos, as consultas e as
  receitas carregam uma vez e se atualizam depois de cada mudança.

## Rodando o importador na sua máquina

Pré-requisitos: .NET 10 e um banco Postgres com as migrações `supabase/migrations/20261221120000_base.sql` e
`20261221120100_medicamentos_cmed.sql` já aplicadas.

```bash
export SUPABASE_DB_URL="Host=localhost;Database=muitas_maos;Username=postgres;Password=..."
dotnet run --project tools/ImportaCmed
```

O importador também aceita a conexão em formato URI (`postgresql://usuario:senha@host:5432/banco`) e um CSV já
baixado como argumento:

```bash
dotnet run --project tools/ImportaCmed -- caminho/TA_PRECO_MEDICAMENTO.csv
```

Se o arquivo vier com menos de 10.000 remédios válidos, o importador para com erro e não altera o banco.

No GitHub Actions, a conexão fica no secret `SUPABASE_DB_URL`. Use a conexão **Session pooler** do Supabase: pelo que
se sabe até aqui, a conexão direta funciona só por IPv6, e os runners do GitHub não têm IPv6.

## Fonte dos dados

Tabela de preços de medicamentos da CMED, publicada pela ANVISA como dado aberto:

- Arquivo: <https://dados.anvisa.gov.br/dados/TA_PRECO_MEDICAMENTO.csv>
- Dicionário de dados: <https://dados.anvisa.gov.br/dados/TA_PRECO_MEDICAMENTO%20-%20Dicionario%20de%20Dados.pdf>

O Muitas Mãos não substitui orientação médica nem a bula. A informação lida pelo código de barras sempre passa pela
confirmação de quem está cadastrando.

## Licença

[GNU AGPL-3.0](LICENSE). Você pode usar, estudar, modificar e distribuir o código. Quem oferecer uma versão modificada
para outras pessoas, inclusive como site ou serviço online, precisa publicar o código dessa versão sob a mesma licença.
