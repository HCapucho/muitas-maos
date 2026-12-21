# Muitas Mãos

> Cuidar fica leve quando é de muitas mãos.

Remédios, receitas, consultas e exames de quem você ama, organizados e divididos entre a família.

> **Status:** em construção. Ainda não existe versão para uso.

## O problema

Quando alguém da família precisa de cuidado contínuo, o trabalho se espalha entre várias pessoas: um irmão enche a
caixinha de remédios da semana, outro compra o que está acabando, outro leva na consulta. Ninguém sabe ao certo quando
o remédio acaba, se a receita ainda vale ou quem ficou de levar no exame. A conversa se perde no grupo da família.

O Muitas Mãos junta essas informações num lugar só, onde todos os cuidadores veem e registram o que fizeram.

## O que a primeira versão vai fazer

- **Vários cuidadores** para a mesma pessoa, sem rodízio: qualquer um enche a caixinha ou compra o remédio.
- **Remédios** com dose por período (inclusive meio comprimido) e um guia de como montar a caixinha.
- **Cadastro pelo código de barras** da caixa, com confirmação antes de salvar e cadastro manual quando o remédio
  não for encontrado.
- **"Enchi a caixinha"**, que desconta do estoque, e **"Comprei"**, que registra quem pagou.
- **Previsão de quando o remédio acaba** e aviso de que está na hora de encher a caixinha.
- **Receitas** com data de validade.
- **Consultas e exames**, com quem vai levar ou acompanhar.
- **Histórico** de mudanças de dose e de quem fez cada ação.

Os avisos aparecem dentro do app. Notificação no celular fica para depois da primeira versão.

## Como o cadastro pelo código de barras funciona

A ANVISA publica, como dado aberto, a tabela de preços de medicamentos da CMED. Cada apresentação de remédio vem com o
código de barras (EAN), o nome comercial, o princípio ativo, o laboratório e a apresentação (forma, dose e quantidade).

Uma rotina agendada no GitHub Actions baixa essa tabela todo mês e atualiza o banco. Quando o cuidador lê o código de
barras da caixa, o app procura o código no banco e já preenche nome, princípio ativo e apresentação. Não há custo por
leitura nem serviço pago envolvido.

## Tecnologias

| Parte | Tecnologia | Situação |
|---|---|---|
| App (web, Android e iOS) | Flutter 3.50 (fixado com FVM), `material_ui`, `go_router`, `flutter_bloc` (Cubit), `flutter_svg`, `flutter_animate` | em construção |
| Banco, login e API | Supabase (Postgres) | em uso |
| Hospedagem do app | Cloudflare Pages | planejado |
| Importação da tabela da ANVISA | C# / .NET 10 com Npgsql | pronto |
| Automação | GitHub Actions | pronto |

## Estrutura do projeto

```
muitas-maos/
├── app/                      # app Flutter (web)
│   └── lib/
│       ├── app/              # MaterialApp, tema e rotas
│       ├── core/             # configuração, componentes visuais e itens comuns
│       ├── demo/             # dados de exemplo para o modo demonstração
│       └── features/         # uma pasta por funcionalidade: data/, cubit/, pages/, widgets/
│   └── assets/               # logo (brand/) e fonte Nunito (fonts/)
├── supabase/                 # configuração da Supabase CLI
│   └── migrations/           # scripts SQL do banco, aplicados em ordem com `supabase db push`
├── tools/
│   └── ImportaCmed/          # importador da tabela CMED/ANVISA (C#)
├── dados/                    # registro da última importação (gerado pelo workflow)
└── .github/
    └── workflows/
        └── importa-cmed.yml  # importação mensal, todo dia 10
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

### Padrões do código

- Código em inglês. Textos que o usuário lê, em português.
- Cada funcionalidade em `lib/features/<nome>/`, com `data/` (modelos e repositório), `cubit/` (estado), `pages/` e
  `widgets/`.
- O repositório é uma interface com uma implementação para o Supabase. Se um dia existir uma API própria, só a
  implementação muda.
- Estado com Cubit. Bloc com eventos só onde houver busca enquanto se digita.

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
