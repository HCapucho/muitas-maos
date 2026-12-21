-- Tabela de medicamentos da CMED/ANVISA (dados abertos), usada para achar o remédio pelo código de barras.
-- Fonte: https://dados.anvisa.gov.br/dados/TA_PRECO_MEDICAMENTO.csv
-- Preenchida 1x por mês pelo importador em tools/ImportaCmed (GitHub Actions). Não editar à mão.

create table public.medicamento_cmed (
  codigo_ggrem         text primary key,             -- código único da apresentação na CMED
  eans                 text[] not null default '{}', -- códigos de barras (EAN 1, 2 e 3); um EAN pode aparecer em mais de uma linha
  produto              text not null,                -- nome comercial (no genérico, é o próprio princípio ativo)
  substancia           text not null,                -- princípio ativo
  apresentacao         text not null,                -- forma, dose e quantidade, abreviadas (ex.: "50 MG COM CT BL AL X 30")
  laboratorio          text not null,
  registro             text,
  classe_terapeutica   text,
  tipo_produto         text,                         -- Genérico, Similar, Novo...
  tarja                text,
  restricao_hospitalar boolean not null default false,
  atualizado_em        timestamptz not null default now()
);

create index medicamento_cmed_eans_idx on public.medicamento_cmed using gin (eans);

-- Só leitura para quem está logado no app. Quem grava é o importador, com o usuário do banco.
alter table public.medicamento_cmed enable row level security;

create policy "medicamento_cmed: leitura para usuarios logados"
  on public.medicamento_cmed for select
  to authenticated
  using (true);
