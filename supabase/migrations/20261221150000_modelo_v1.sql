-- Modelo da v1: pessoas cuidadas, cuidadores, convites, medicamentos, doses, ações (histórico), estoque, receitas
-- e compromissos (consultas e exames). Nomenclatura descrita em 20261221120000_base.sql.
--
-- Regras de acesso: cada usuário só enxerga e altera as pessoas que cuida. Só o admin apaga a pessoa ou remove
-- cuidadores. O histórico (tbl_acoes) não pode ser alterado nem apagado pelo app.
--
-- Fuso horário do app: America/Sao_Paulo.

------------------------------------------------------------------------------------------------------------------------
-- Tipos
------------------------------------------------------------------------------------------------------------------------

create type public.tp_papel as enum ('admin', 'membro');

create type public.tp_periodo as enum ('jejum', 'manha', 'almoco', 'tarde', 'noite', 'ao_deitar');

create type public.tp_unidade as enum (
  'comprimido', 'capsula', 'gota', 'ml', 'sache', 'ampola', 'adesivo', 'aplicacao', 'unidade'
);

create type public.tp_acao as enum (
  'enchimento',
  'compra',
  'ajuste_estoque',
  'medicamento_cadastrado',
  'medicamento_alterado',
  'medicamento_suspenso',
  'receita_cadastrada',
  'compromisso_agendado',
  'compromisso_alterado',
  'cuidador_entrou'
);

create type public.tp_compromisso as enum ('consulta', 'exame');

create type public.tp_situacao_compromisso as enum ('agendado', 'realizado', 'cancelado');

------------------------------------------------------------------------------------------------------------------------
-- Tabelas
------------------------------------------------------------------------------------------------------------------------

create table public.tbl_pessoas_cuidadas (
  id                uuid primary key default gen_random_uuid(),
  nm_pessoa_cuidada text not null,
  ds_observacao     text,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create table public.tbl_cuidadores (
  id                uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  id_usuario        uuid not null references public.tbl_usuarios (id) on delete cascade,
  tp_papel          public.tp_papel not null default 'membro',
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null,
  unique (id_pessoa_cuidada, id_usuario)
);

create index tbl_cuidadores_id_usuario_idx on public.tbl_cuidadores (id_usuario);

-- Link de convite: vale 7 dias e só pode ser usado uma vez.
create table public.tbl_convites (
  id                uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  cd_convite        text not null unique default replace(gen_random_uuid()::text, '-', ''),
  dt_expiracao      timestamptz not null default now() + interval '7 days',
  id_usado_por      uuid references public.tbl_usuarios (id) on delete set null,
  dt_uso            timestamptz,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_convites_id_pessoa_cuidada_idx on public.tbl_convites (id_pessoa_cuidada);

create table public.tbl_medicamentos (
  id                 uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada  uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  ds_medicamento     text not null,
  ds_principio_ativo text,
  ds_apresentacao    text,
  tp_unidade         public.tp_unidade not null default 'comprimido',
  qt_por_caixa       numeric(10, 2) check (qt_por_caixa > 0),
  cd_ggrem           text,    -- cópia do código da tabela da ANVISA (tbl_medicamentos_cmed), sem chave estrangeira
  ds_caminho_foto    text,    -- caminho da foto no Storage
  fl_ativo           boolean not null default true,
  ds_observacao      text,
  dt_criado_em       timestamptz not null default now(),
  id_criado_por      uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em   timestamptz not null default now(),
  id_atualizado_por  uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_medicamentos_id_pessoa_cuidada_idx on public.tbl_medicamentos (id_pessoa_cuidada);

-- Quanto tomar em cada período, em quais dias da semana (0 = domingo ... 6 = sábado).
-- Medicamento sem dose é de uso "se necessário".
create table public.tbl_doses (
  id                uuid primary key default gen_random_uuid(),
  id_medicamento    uuid not null references public.tbl_medicamentos (id) on delete cascade,
  tp_periodo        public.tp_periodo not null,
  qt_dose           numeric(6, 2) not null check (qt_dose > 0),   -- na unidade do medicamento; aceita 0,5
  nr_dia_semana     smallint[] not null default '{0,1,2,3,4,5,6}'
                    check (cardinality(nr_dia_semana) between 1 and 7 and nr_dia_semana <@ '{0,1,2,3,4,5,6}'),
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_doses_id_medicamento_idx on public.tbl_doses (id_medicamento);

-- Tudo o que alguém fez. É também o histórico do app: quem fez é id_criado_por, quando é dt_criado_em.
create table public.tbl_acoes (
  id                  uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada   uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  tp_acao             public.tp_acao not null,
  id_medicamento      uuid references public.tbl_medicamentos (id) on delete set null,
  nr_dias             smallint check (nr_dias > 0),                -- enchimento: para quantos dias
  vl_compra           numeric(10, 2) check (vl_compra >= 0),       -- compra: quanto custou
  id_pago_por         uuid references public.tbl_usuarios (id) on delete set null,   -- compra: cuidador que pagou
  fl_pago_pela_pessoa boolean not null default false,              -- compra: a própria pessoa cuidada pagou
  js_detalhe          jsonb,                                       -- antes e depois de uma alteração, observações
  dt_criado_em        timestamptz not null default now(),
  id_criado_por       uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em    timestamptz not null default now(),
  id_atualizado_por   uuid references public.tbl_usuarios (id) on delete set null,
  check (not (fl_pago_pela_pessoa and id_pago_por is not null))
);

create index tbl_acoes_id_pessoa_cuidada_idx on public.tbl_acoes (id_pessoa_cuidada, dt_criado_em desc);

-- Quanto cada ação mexeu no estoque de cada medicamento: positivo entra, negativo sai.
create table public.tbl_movimentos_estoque (
  id                uuid primary key default gen_random_uuid(),
  id_acao           uuid not null references public.tbl_acoes (id) on delete cascade,
  id_medicamento    uuid not null references public.tbl_medicamentos (id) on delete cascade,
  qt_movimento      numeric(10, 2) not null check (qt_movimento <> 0),
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_movimentos_estoque_id_medicamento_idx on public.tbl_movimentos_estoque (id_medicamento);
create index tbl_movimentos_estoque_id_acao_idx on public.tbl_movimentos_estoque (id_acao);

create table public.tbl_receitas (
  id                uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  nm_medico         text,
  dt_emissao        date,
  dt_validade       date,
  ds_caminho_foto   text,
  ds_observacao     text,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null,
  check (dt_validade is null or dt_emissao is null or dt_validade >= dt_emissao)
);

create index tbl_receitas_id_pessoa_cuidada_idx on public.tbl_receitas (id_pessoa_cuidada);

-- Uma receita cobre vários medicamentos.
create table public.crz_receitas_medicamentos (
  id                uuid primary key default gen_random_uuid(),
  id_receita        uuid not null references public.tbl_receitas (id) on delete cascade,
  id_medicamento    uuid not null references public.tbl_medicamentos (id) on delete cascade,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null,
  unique (id_receita, id_medicamento)
);

create index crz_receitas_medicamentos_id_medicamento_idx on public.crz_receitas_medicamentos (id_medicamento);

-- Consultas e exames.
create table public.tbl_compromissos (
  id                uuid primary key default gen_random_uuid(),
  id_pessoa_cuidada uuid not null references public.tbl_pessoas_cuidadas (id) on delete cascade,
  tp_compromisso    public.tp_compromisso not null,
  ds_compromisso    text not null,            -- ex.: "Cardiologista", "Hemograma"
  ds_local          text,
  dt_compromisso    timestamptz not null,
  id_acompanhante   uuid references public.tbl_usuarios (id) on delete set null,
  tp_situacao       public.tp_situacao_compromisso not null default 'agendado',
  ds_observacao     text,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create index tbl_compromissos_id_pessoa_cuidada_idx on public.tbl_compromissos (id_pessoa_cuidada, dt_compromisso);

-- Auditoria em todas as tabelas.
create trigger trg_auditoria before insert or update on public.tbl_pessoas_cuidadas
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_cuidadores
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_convites
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_medicamentos
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_doses
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_acoes
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_movimentos_estoque
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_receitas
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.crz_receitas_medicamentos
  for each row execute function public.fn_auditoria();
create trigger trg_auditoria before insert or update on public.tbl_compromissos
  for each row execute function public.fn_auditoria();

------------------------------------------------------------------------------------------------------------------------
-- Funções de apoio às regras de acesso
------------------------------------------------------------------------------------------------------------------------

create function public.fn_eh_cuidador(p_id_pessoa_cuidada uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tbl_cuidadores c
    where c.id_pessoa_cuidada = p_id_pessoa_cuidada and c.id_usuario = auth.uid()
  );
$$;

create function public.fn_eh_admin(p_id_pessoa_cuidada uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tbl_cuidadores c
    where c.id_pessoa_cuidada = p_id_pessoa_cuidada and c.id_usuario = auth.uid() and c.tp_papel = 'admin'
  );
$$;

-- O usuário logado e o outro usuário cuidam de pelo menos uma pessoa em comum.
create function public.fn_cuida_junto_com(p_id_usuario uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.tbl_cuidadores eu
    join public.tbl_cuidadores outro on outro.id_pessoa_cuidada = eu.id_pessoa_cuidada
    where eu.id_usuario = auth.uid() and outro.id_usuario = p_id_usuario
  );
$$;

------------------------------------------------------------------------------------------------------------------------
-- Gatilhos de regra e de histórico
------------------------------------------------------------------------------------------------------------------------

-- Ordena os dias da semana e impede duas doses do mesmo medicamento no mesmo período e dia.
create function public.fn_validar_dose()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.nr_dia_semana := array(select distinct d from unnest(new.nr_dia_semana) as d order by d);

  if exists (
    select 1 from public.tbl_doses o
    where o.id_medicamento = new.id_medicamento
      and o.tp_periodo = new.tp_periodo
      and o.id <> new.id
      and o.nr_dia_semana && new.nr_dia_semana
  ) then
    raise exception 'Já existe dose desse medicamento nesse período em um dos dias escolhidos.'
      using errcode = 'unique_violation';
  end if;

  return new;
end;
$$;

create trigger trg_validar_dose
  before insert or update on public.tbl_doses
  for each row execute function public.fn_validar_dose();

-- Campos que mudaram entre duas versões de uma linha, sem as colunas de auditoria.
create function public.fn_diferenca(p_antes jsonb, p_depois jsonb)
returns jsonb
language sql immutable set search_path = ''
as $$
  select case when count(*) > 0
              then jsonb_build_object('antes', jsonb_object_agg(a.key, a.value),
                                      'depois', jsonb_object_agg(a.key, d.value))
         end
  from jsonb_each(p_antes - array['dt_criado_em', 'id_criado_por', 'dt_atualizado_em', 'id_atualizado_por']) a
  join jsonb_each(p_depois) d on d.key = a.key
  where a.value is distinct from d.value;
$$;

create function public.fn_registrar_acao_medicamento()
returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_diferenca jsonb;
begin
  if tg_op = 'INSERT' then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, js_detalhe)
    values (new.id_pessoa_cuidada, 'medicamento_cadastrado', new.id,
            jsonb_build_object('ds_medicamento', new.ds_medicamento));
    return new;
  end if;

  if old.fl_ativo and not new.fl_ativo then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, js_detalhe)
    values (new.id_pessoa_cuidada, 'medicamento_suspenso', new.id,
            jsonb_build_object('ds_medicamento', new.ds_medicamento));
    return new;
  end if;

  v_diferenca := public.fn_diferenca(to_jsonb(old), to_jsonb(new));
  if v_diferenca is not null then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, js_detalhe)
    values (new.id_pessoa_cuidada, 'medicamento_alterado', new.id,
            jsonb_build_object('ds_medicamento', new.ds_medicamento) || v_diferenca);
  end if;

  return new;
end;
$$;

create trigger trg_registrar_acao_medicamento
  after insert or update on public.tbl_medicamentos
  for each row execute function public.fn_registrar_acao_medicamento();

create function public.fn_registrar_acao_receita()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, js_detalhe)
  values (new.id_pessoa_cuidada, 'receita_cadastrada',
          jsonb_build_object('id_receita', new.id, 'nm_medico', new.nm_medico, 'dt_validade', new.dt_validade));
  return new;
end;
$$;

create trigger trg_registrar_acao_receita
  after insert on public.tbl_receitas
  for each row execute function public.fn_registrar_acao_receita();

create function public.fn_registrar_acao_compromisso()
returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_diferenca jsonb;
begin
  if tg_op = 'INSERT' then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, js_detalhe)
    values (new.id_pessoa_cuidada, 'compromisso_agendado',
            jsonb_build_object('id_compromisso', new.id, 'tp_compromisso', new.tp_compromisso,
                               'ds_compromisso', new.ds_compromisso, 'dt_compromisso', new.dt_compromisso));
    return new;
  end if;

  v_diferenca := public.fn_diferenca(to_jsonb(old), to_jsonb(new));
  if v_diferenca is not null then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, js_detalhe)
    values (new.id_pessoa_cuidada, 'compromisso_alterado',
            jsonb_build_object('id_compromisso', new.id, 'ds_compromisso', new.ds_compromisso) || v_diferenca);
  end if;

  return new;
end;
$$;

create trigger trg_registrar_acao_compromisso
  after insert or update on public.tbl_compromissos
  for each row execute function public.fn_registrar_acao_compromisso();

------------------------------------------------------------------------------------------------------------------------
-- Funções chamadas pelo app
------------------------------------------------------------------------------------------------------------------------

-- Cadastra a pessoa cuidada e torna quem cadastrou admin dela.
create function public.fn_criar_pessoa_cuidada(p_nm_pessoa_cuidada text, p_ds_observacao text default null)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'É preciso estar logado.';
  end if;

  insert into public.tbl_pessoas_cuidadas (nm_pessoa_cuidada, ds_observacao)
  values (p_nm_pessoa_cuidada, p_ds_observacao)
  returning id into v_id;

  insert into public.tbl_cuidadores (id_pessoa_cuidada, id_usuario, tp_papel)
  values (v_id, auth.uid(), 'admin');

  return v_id;
end;
$$;

-- Usa o link de convite e passa a cuidar da pessoa. Devolve o id da pessoa cuidada.
create function public.fn_aceitar_convite(p_cd_convite text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_convite public.tbl_convites;
begin
  if auth.uid() is null then
    raise exception 'É preciso estar logado.';
  end if;

  select * into v_convite from public.tbl_convites where cd_convite = p_cd_convite for update;

  if not found or v_convite.dt_uso is not null or v_convite.dt_expiracao < now() then
    raise exception 'Convite inválido, já usado ou expirado.';
  end if;

  if public.fn_eh_cuidador(v_convite.id_pessoa_cuidada) then
    return v_convite.id_pessoa_cuidada;   -- já cuida: não gasta o convite
  end if;

  insert into public.tbl_cuidadores (id_pessoa_cuidada, id_usuario, tp_papel)
  values (v_convite.id_pessoa_cuidada, auth.uid(), 'membro');

  update public.tbl_convites set id_usado_por = auth.uid(), dt_uso = now() where id = v_convite.id;

  insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao)
  values (v_convite.id_pessoa_cuidada, 'cuidador_entrou');

  return v_convite.id_pessoa_cuidada;
end;
$$;

-- Troca todas as doses do medicamento.
-- p_doses: [{"tp_periodo": "manha", "qt_dose": 1, "nr_dia_semana": [1,3,5]}]
-- Sem "nr_dia_semana", vale todo dia. Lista vazia deixa o medicamento como "se necessário".
create function public.fn_salvar_doses(p_id_medicamento uuid, p_doses jsonb)
returns void
language plpgsql set search_path = ''
as $$
declare
  v_medicamento public.tbl_medicamentos;
  v_antes       jsonb;
  v_depois      jsonb;
begin
  select * into v_medicamento from public.tbl_medicamentos where id = p_id_medicamento;
  if not found then
    raise exception 'Medicamento não encontrado.';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('tp_periodo', tp_periodo, 'qt_dose', qt_dose,
                                               'nr_dia_semana', nr_dia_semana)
                            order by tp_periodo, nr_dia_semana), '[]')
    into v_antes
  from public.tbl_doses where id_medicamento = p_id_medicamento;

  delete from public.tbl_doses where id_medicamento = p_id_medicamento;

  insert into public.tbl_doses (id_medicamento, tp_periodo, qt_dose, nr_dia_semana)
  select p_id_medicamento,
         (d ->> 'tp_periodo')::public.tp_periodo,
         (d ->> 'qt_dose')::numeric,
         case when jsonb_typeof(d -> 'nr_dia_semana') = 'array'
              then array(select jsonb_array_elements_text(d -> 'nr_dia_semana')::smallint)
              else '{0,1,2,3,4,5,6}'::smallint[]
         end
  from jsonb_array_elements(coalesce(p_doses, '[]')) as d;

  select coalesce(jsonb_agg(jsonb_build_object('tp_periodo', tp_periodo, 'qt_dose', qt_dose,
                                               'nr_dia_semana', nr_dia_semana)
                            order by tp_periodo, nr_dia_semana), '[]')
    into v_depois
  from public.tbl_doses where id_medicamento = p_id_medicamento;

  -- Na primeira vez (logo após o cadastro) não registra: o cadastro já está no histórico.
  if v_antes <> '[]' and v_antes is distinct from v_depois then
    insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, js_detalhe)
    values (v_medicamento.id_pessoa_cuidada, 'medicamento_alterado', p_id_medicamento,
            jsonb_build_object('ds_medicamento', v_medicamento.ds_medicamento,
                               'antes', jsonb_build_object('doses', v_antes),
                               'depois', jsonb_build_object('doses', v_depois)));
  end if;
end;
$$;

-- "Enchi a caixinha": desconta do estoque o que vai ser tomado nos próximos p_nr_dias, a partir de p_dt_inicio (hoje).
create function public.fn_registrar_enchimento(
  p_id_pessoa_cuidada uuid,
  p_nr_dias           integer,
  p_dt_inicio         date default null
)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_dt_inicio date := coalesce(p_dt_inicio, (now() at time zone 'America/Sao_Paulo')::date);
  v_id_acao   uuid;
begin
  if p_nr_dias is null or p_nr_dias not between 1 and 31 then
    raise exception 'Informe de 1 a 31 dias.';
  end if;

  insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, nr_dias, js_detalhe)
  values (p_id_pessoa_cuidada, 'enchimento', p_nr_dias, jsonb_build_object('dt_inicio', v_dt_inicio))
  returning id into v_id_acao;

  insert into public.tbl_movimentos_estoque (id_acao, id_medicamento, qt_movimento)
  select v_id_acao, d.id_medicamento, -sum(d.qt_dose)
  from generate_series(0, p_nr_dias - 1) as i
  join public.tbl_doses d on extract(dow from v_dt_inicio + i)::smallint = any (d.nr_dia_semana)
  join public.tbl_medicamentos m on m.id = d.id_medicamento
  where m.id_pessoa_cuidada = p_id_pessoa_cuidada and m.fl_ativo
  group by d.id_medicamento;

  return v_id_acao;
end;
$$;

-- "Comprei": p_qt_compra na unidade do medicamento (ex.: 2 caixas de 30 comprimidos = 60).
create function public.fn_registrar_compra(
  p_id_medicamento      uuid,
  p_qt_compra           numeric,
  p_vl_compra           numeric default null,
  p_id_pago_por         uuid default null,
  p_fl_pago_pela_pessoa boolean default false
)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_id_pessoa_cuidada uuid;
  v_id_acao           uuid;
begin
  if p_qt_compra is null or p_qt_compra <= 0 then
    raise exception 'Informe a quantidade comprada.';
  end if;

  select id_pessoa_cuidada into v_id_pessoa_cuidada from public.tbl_medicamentos where id = p_id_medicamento;
  if v_id_pessoa_cuidada is null then
    raise exception 'Medicamento não encontrado.';
  end if;

  insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, vl_compra, id_pago_por, fl_pago_pela_pessoa)
  values (v_id_pessoa_cuidada, 'compra', p_id_medicamento, p_vl_compra, p_id_pago_por,
          coalesce(p_fl_pago_pela_pessoa, false))
  returning id into v_id_acao;

  insert into public.tbl_movimentos_estoque (id_acao, id_medicamento, qt_movimento)
  values (v_id_acao, p_id_medicamento, p_qt_compra);

  return v_id_acao;
end;
$$;

-- Contou o que tem em casa: acerta o estoque para p_qt_atual.
create function public.fn_ajustar_estoque(p_id_medicamento uuid, p_qt_atual numeric)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_id_pessoa_cuidada uuid;
  v_qt_estoque        numeric;
  v_id_acao           uuid;
begin
  if p_qt_atual is null or p_qt_atual < 0 then
    raise exception 'Informe a quantidade que tem em casa.';
  end if;

  select id_pessoa_cuidada into v_id_pessoa_cuidada from public.tbl_medicamentos where id = p_id_medicamento;
  if v_id_pessoa_cuidada is null then
    raise exception 'Medicamento não encontrado.';
  end if;

  select coalesce(sum(qt_movimento), 0) into v_qt_estoque
  from public.tbl_movimentos_estoque where id_medicamento = p_id_medicamento;

  if v_qt_estoque = p_qt_atual then
    return null;   -- nada a acertar
  end if;

  insert into public.tbl_acoes (id_pessoa_cuidada, tp_acao, id_medicamento, js_detalhe)
  values (v_id_pessoa_cuidada, 'ajuste_estoque', p_id_medicamento,
          jsonb_build_object('antes', v_qt_estoque, 'depois', p_qt_atual))
  returning id into v_id_acao;

  insert into public.tbl_movimentos_estoque (id_acao, id_medicamento, qt_movimento)
  values (v_id_acao, p_id_medicamento, p_qt_atual - v_qt_estoque);

  return v_id_acao;
end;
$$;

------------------------------------------------------------------------------------------------------------------------
-- Views calculadas (respeitam as regras de acesso de quem consulta)
------------------------------------------------------------------------------------------------------------------------

-- Estoque atual, consumo médio por dia e previsão de quando acaba.
create view public.vw_estoques_medicamentos with (security_invoker = true) as
select
  m.id as id_medicamento,
  m.id_pessoa_cuidada,
  m.ds_medicamento,
  e.qt_estoque,
  c.qt_consumo_diario,
  case when c.qt_consumo_diario > 0
       then (now() at time zone 'America/Sao_Paulo')::date
            + floor(greatest(e.qt_estoque, 0) / c.qt_consumo_diario)::integer
  end as dt_previsao_fim
from public.tbl_medicamentos m
cross join lateral (
  select coalesce(sum(me.qt_movimento), 0) as qt_estoque
  from public.tbl_movimentos_estoque me where me.id_medicamento = m.id
) e
cross join lateral (
  select coalesce(sum(d.qt_dose * cardinality(d.nr_dia_semana)), 0) / 7.0 as qt_consumo_diario
  from public.tbl_doses d where d.id_medicamento = m.id
) c
where m.fl_ativo;

-- Último enchimento de cada pessoa e até quando a caixinha está cheia.
create view public.vw_caixinhas with (security_invoker = true) as
select distinct on (a.id_pessoa_cuidada)
  a.id_pessoa_cuidada,
  a.id as id_acao,
  a.dt_criado_em as dt_enchimento,
  a.id_criado_por as id_enchido_por,
  a.nr_dias,
  (a.js_detalhe ->> 'dt_inicio')::date + a.nr_dias - 1 as dt_cheia_ate
from public.tbl_acoes a
where a.tp_acao = 'enchimento'
order by a.id_pessoa_cuidada, a.dt_criado_em desc;

------------------------------------------------------------------------------------------------------------------------
-- Regras de acesso (RLS)
------------------------------------------------------------------------------------------------------------------------

alter table public.tbl_usuarios              enable row level security;
alter table public.tbl_pessoas_cuidadas      enable row level security;
alter table public.tbl_cuidadores            enable row level security;
alter table public.tbl_convites              enable row level security;
alter table public.tbl_medicamentos          enable row level security;
alter table public.tbl_doses                 enable row level security;
alter table public.tbl_acoes                 enable row level security;
alter table public.tbl_movimentos_estoque    enable row level security;
alter table public.tbl_receitas              enable row level security;
alter table public.crz_receitas_medicamentos enable row level security;
alter table public.tbl_compromissos          enable row level security;

-- tbl_usuarios: vê a si mesmo e quem cuida junto; altera só o próprio nome.
create policy "tbl_usuarios: ver" on public.tbl_usuarios for select to authenticated
  using (id = auth.uid() or public.fn_cuida_junto_com(id));
create policy "tbl_usuarios: alterar o proprio" on public.tbl_usuarios for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- tbl_pessoas_cuidadas: cadastro só por fn_criar_pessoa_cuidada(); só o admin apaga.
create policy "tbl_pessoas_cuidadas: ver" on public.tbl_pessoas_cuidadas for select to authenticated
  using (public.fn_eh_cuidador(id));
create policy "tbl_pessoas_cuidadas: alterar" on public.tbl_pessoas_cuidadas for update to authenticated
  using (public.fn_eh_cuidador(id)) with check (public.fn_eh_cuidador(id));
create policy "tbl_pessoas_cuidadas: apagar" on public.tbl_pessoas_cuidadas for delete to authenticated
  using (public.fn_eh_admin(id));

-- tbl_cuidadores: entrada só por fn_criar_pessoa_cuidada() e fn_aceitar_convite(); o admin muda papel e remove;
-- cada um pode sair.
create policy "tbl_cuidadores: ver" on public.tbl_cuidadores for select to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_cuidadores: mudar papel" on public.tbl_cuidadores for update to authenticated
  using (public.fn_eh_admin(id_pessoa_cuidada)) with check (public.fn_eh_admin(id_pessoa_cuidada));
create policy "tbl_cuidadores: remover ou sair" on public.tbl_cuidadores for delete to authenticated
  using (public.fn_eh_admin(id_pessoa_cuidada) or id_usuario = auth.uid());

-- tbl_convites: qualquer cuidador cria, vê e cancela convites da pessoa.
create policy "tbl_convites: ver" on public.tbl_convites for select to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_convites: criar" on public.tbl_convites for insert to authenticated
  with check (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_convites: cancelar" on public.tbl_convites for delete to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada));

-- tbl_medicamentos: cuidadores cadastram e alteram; só o admin apaga (o normal é suspender).
create policy "tbl_medicamentos: ver" on public.tbl_medicamentos for select to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_medicamentos: cadastrar" on public.tbl_medicamentos for insert to authenticated
  with check (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_medicamentos: alterar" on public.tbl_medicamentos for update to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada)) with check (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_medicamentos: apagar" on public.tbl_medicamentos for delete to authenticated
  using (public.fn_eh_admin(id_pessoa_cuidada));

-- tbl_doses: segue o medicamento.
create policy "tbl_doses: tudo" on public.tbl_doses for all to authenticated
  using (exists (select 1 from public.tbl_medicamentos m
                 where m.id = tbl_doses.id_medicamento and public.fn_eh_cuidador(m.id_pessoa_cuidada)))
  with check (exists (select 1 from public.tbl_medicamentos m
                      where m.id = tbl_doses.id_medicamento and public.fn_eh_cuidador(m.id_pessoa_cuidada)));

-- tbl_acoes: cuidadores veem e registram; ninguém altera nem apaga.
create policy "tbl_acoes: ver" on public.tbl_acoes for select to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada));
create policy "tbl_acoes: registrar" on public.tbl_acoes for insert to authenticated
  with check (public.fn_eh_cuidador(id_pessoa_cuidada));

-- tbl_movimentos_estoque: segue a ação; medicamento e ação da mesma pessoa.
create policy "tbl_movimentos_estoque: ver" on public.tbl_movimentos_estoque for select to authenticated
  using (exists (select 1 from public.tbl_acoes a
                 where a.id = tbl_movimentos_estoque.id_acao and public.fn_eh_cuidador(a.id_pessoa_cuidada)));
create policy "tbl_movimentos_estoque: registrar" on public.tbl_movimentos_estoque for insert to authenticated
  with check (exists (select 1 from public.tbl_acoes a
                      join public.tbl_medicamentos m on m.id_pessoa_cuidada = a.id_pessoa_cuidada
                      where a.id = tbl_movimentos_estoque.id_acao
                        and m.id = tbl_movimentos_estoque.id_medicamento
                        and public.fn_eh_cuidador(a.id_pessoa_cuidada)));

-- tbl_receitas
create policy "tbl_receitas: tudo" on public.tbl_receitas for all to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada)) with check (public.fn_eh_cuidador(id_pessoa_cuidada));

create policy "crz_receitas_medicamentos: tudo" on public.crz_receitas_medicamentos for all to authenticated
  using (exists (select 1 from public.tbl_receitas r
                 where r.id = crz_receitas_medicamentos.id_receita and public.fn_eh_cuidador(r.id_pessoa_cuidada)))
  with check (exists (select 1 from public.tbl_receitas r
                      join public.tbl_medicamentos m on m.id_pessoa_cuidada = r.id_pessoa_cuidada
                      where r.id = crz_receitas_medicamentos.id_receita
                        and m.id = crz_receitas_medicamentos.id_medicamento
                        and public.fn_eh_cuidador(r.id_pessoa_cuidada)));

-- tbl_compromissos
create policy "tbl_compromissos: tudo" on public.tbl_compromissos for all to authenticated
  using (public.fn_eh_cuidador(id_pessoa_cuidada)) with check (public.fn_eh_cuidador(id_pessoa_cuidada));

------------------------------------------------------------------------------------------------------------------------
-- Quem pode chamar as funções: só usuários logados
------------------------------------------------------------------------------------------------------------------------

revoke execute on function
  public.fn_eh_cuidador(uuid),
  public.fn_eh_admin(uuid),
  public.fn_cuida_junto_com(uuid),
  public.fn_criar_pessoa_cuidada(text, text),
  public.fn_aceitar_convite(text),
  public.fn_salvar_doses(uuid, jsonb),
  public.fn_registrar_enchimento(uuid, integer, date),
  public.fn_registrar_compra(uuid, numeric, numeric, uuid, boolean),
  public.fn_ajustar_estoque(uuid, numeric)
from public, anon;

grant execute on function
  public.fn_eh_cuidador(uuid),
  public.fn_eh_admin(uuid),
  public.fn_cuida_junto_com(uuid),
  public.fn_criar_pessoa_cuidada(text, text),
  public.fn_aceitar_convite(text),
  public.fn_salvar_doses(uuid, jsonb),
  public.fn_registrar_enchimento(uuid, integer, date),
  public.fn_registrar_compra(uuid, numeric, numeric, uuid, boolean),
  public.fn_ajustar_estoque(uuid, numeric)
to authenticated;

revoke execute on function
  public.fn_validar_dose(),
  public.fn_registrar_acao_medicamento(),
  public.fn_registrar_acao_receita(),
  public.fn_registrar_acao_compromisso()
from public, anon, authenticated;
