-- Tabela de medicamentos da CMED/ANVISA (dados abertos), usada para achar o medicamento pelo código de barras.
-- Fonte: https://dados.anvisa.gov.br/dados/TA_PRECO_MEDICAMENTO.csv
-- Preenchida 1x por mês pelo importador em tools/ImportaCmed (GitHub Actions). Não editar à mão.

create table public.tbl_medicamentos_cmed (
  id                      uuid primary key default gen_random_uuid(),
  cd_ggrem                text not null unique,           -- código único da apresentação na CMED
  cd_ean                  text[] not null default '{}',   -- códigos de barras (EAN 1, 2 e 3); um EAN pode aparecer em mais de uma linha
  ds_produto              text not null,                  -- nome comercial (no genérico, é o próprio princípio ativo)
  ds_substancia           text not null,                  -- princípio ativo
  ds_apresentacao         text not null,                  -- forma, dose e quantidade, abreviadas (ex.: "50 MG COM CT BL AL X 30")
  nm_laboratorio          text not null,
  cd_registro             text,
  ds_classe_terapeutica   text,
  ds_tipo_produto         text,                           -- Genérico, Similar, Novo...
  ds_tarja                text,
  fl_restricao_hospitalar boolean not null default false,
  dt_criado_em            timestamptz not null default now(),
  id_criado_por           uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em        timestamptz not null default now(),
  id_atualizado_por       uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_medicamentos_cmed_cd_ean_idx on public.tbl_medicamentos_cmed using gin (cd_ean);

create trigger trg_auditoria
  before insert or update on public.tbl_medicamentos_cmed
  for each row execute function public.fn_auditoria();

-- Só leitura para quem está logado no app. Quem grava é o importador, com o usuário do banco.
alter table public.tbl_medicamentos_cmed enable row level security;

create policy "tbl_medicamentos_cmed: leitura para usuarios logados"
  on public.tbl_medicamentos_cmed for select
  to authenticated
  using (true);
