-- Modelo da v1: usuários, pessoas cuidadas, cuidadores, convites, medicamentos, doses, ações (histórico),
-- estoque, receitas e compromissos (consultas e exames).
--
-- Regras de acesso: cada usuário só enxerga e altera as pessoas que cuida. Só o admin apaga a pessoa ou remove
-- cuidadores. O histórico (tabela acao) não pode ser alterado nem apagado pelo app.
--
-- Fuso horário do app: America/Sao_Paulo.

------------------------------------------------------------------------------------------------------------------------
-- Tipos
------------------------------------------------------------------------------------------------------------------------

create type public.papel_cuidador as enum ('admin', 'membro');

create type public.periodo as enum ('jejum', 'manha', 'almoco', 'tarde', 'noite', 'ao_deitar');

create type public.unidade_medicamento as enum (
  'comprimido', 'capsula', 'gota', 'ml', 'sache', 'ampola', 'adesivo', 'aplicacao', 'unidade'
);

create type public.tipo_acao as enum (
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

create type public.tipo_compromisso as enum ('consulta', 'exame');

create type public.situacao_compromisso as enum ('agendado', 'realizado', 'cancelado');

------------------------------------------------------------------------------------------------------------------------
-- Tabelas
------------------------------------------------------------------------------------------------------------------------

-- E-mail e senha ficam no login do Supabase (auth.users). Aqui fica o que o app mostra.
create table public.usuario (
  id        uuid primary key references auth.users (id) on delete cascade,
  nome      text not null,
  email     text,
  criado_em timestamptz not null default now()
);

create table public.pessoa_cuidada (
  id          uuid primary key default gen_random_uuid(),
  nome        text not null,
  observacoes text,
  criado_por  uuid references public.usuario (id) on delete set null default auth.uid(),
  criado_em   timestamptz not null default now()
);

create table public.cuidador (
  pessoa_cuidada_id uuid not null references public.pessoa_cuidada (id) on delete cascade,
  usuario_id        uuid not null references public.usuario (id) on delete cascade,
  papel             public.papel_cuidador not null default 'membro',
  entrou_em         timestamptz not null default now(),
  primary key (pessoa_cuidada_id, usuario_id)
);

create index cuidador_usuario_idx on public.cuidador (usuario_id);

-- Link de convite: vale 7 dias e só pode ser usado uma vez.
create table public.convite (
  id                uuid primary key default gen_random_uuid(),
  pessoa_cuidada_id uuid not null references public.pessoa_cuidada (id) on delete cascade,
  codigo            text not null unique default replace(gen_random_uuid()::text, '-', ''),
  criado_por        uuid references public.usuario (id) on delete set null default auth.uid(),
  criado_em         timestamptz not null default now(),
  expira_em         timestamptz not null default now() + interval '7 days',
  usado_por         uuid references public.usuario (id) on delete set null,
  usado_em          timestamptz
);

create table public.medicamento (
  id                   uuid primary key default gen_random_uuid(),
  pessoa_cuidada_id    uuid not null references public.pessoa_cuidada (id) on delete cascade,
  nome                 text not null,
  principio_ativo      text,
  apresentacao         text,
  unidade              public.unidade_medicamento not null default 'comprimido',
  quantidade_por_caixa numeric(10, 2) check (quantidade_por_caixa > 0),
  codigo_ggrem         text,    -- cópia do código da tabela da ANVISA (medicamento_cmed), sem chave estrangeira
  foto_path            text,    -- caminho da foto no Storage
  ativo                boolean not null default true,
  observacoes          text,
  criado_em            timestamptz not null default now()
);

create index medicamento_pessoa_idx on public.medicamento (pessoa_cuidada_id);

-- Quanto tomar em cada período, em quais dias da semana (0 = domingo ... 6 = sábado).
-- Medicamento sem dose é de uso "se necessário".
create table public.dose (
  id             uuid primary key default gen_random_uuid(),
  medicamento_id uuid not null references public.medicamento (id) on delete cascade,
  periodo        public.periodo not null,
  quantidade     numeric(6, 2) not null check (quantidade > 0),   -- na unidade do medicamento; aceita 0,5
  dias_semana    smallint[] not null default '{0,1,2,3,4,5,6}'
                 check (cardinality(dias_semana) between 1 and 7 and dias_semana <@ '{0,1,2,3,4,5,6}')
);

create index dose_medicamento_idx on public.dose (medicamento_id);

-- Tudo o que alguém fez. É também o histórico do app.
create table public.acao (
  id                uuid primary key default gen_random_uuid(),
  pessoa_cuidada_id uuid not null references public.pessoa_cuidada (id) on delete cascade,
  tipo              public.tipo_acao not null,
  feita_por         uuid references public.usuario (id) on delete set null default auth.uid(),
  feita_em          timestamptz not null default now(),
  medicamento_id    uuid references public.medicamento (id) on delete set null,
  dias              smallint check (dias > 0),                 -- enchimento: para quantos dias
  valor             numeric(10, 2) check (valor >= 0),         -- compra: quanto custou
  pago_por          uuid references public.usuario (id) on delete set null,   -- compra: cuidador que pagou
  pago_pela_pessoa  boolean not null default false,            -- compra: a própria pessoa cuidada pagou
  detalhes          jsonb,                                     -- antes e depois de uma alteração, observações
  check (not (pago_pela_pessoa and pago_por is not null))
);

create index acao_pessoa_idx on public.acao (pessoa_cuidada_id, feita_em desc);

-- Quanto cada ação mexeu no estoque de cada medicamento: positivo entra, negativo sai.
create table public.movimento_estoque (
  id             uuid primary key default gen_random_uuid(),
  acao_id        uuid not null references public.acao (id) on delete cascade,
  medicamento_id uuid not null references public.medicamento (id) on delete cascade,
  quantidade     numeric(10, 2) not null check (quantidade <> 0)
);

create index movimento_estoque_medicamento_idx on public.movimento_estoque (medicamento_id);
create index movimento_estoque_acao_idx on public.movimento_estoque (acao_id);

create table public.receita (
  id                uuid primary key default gen_random_uuid(),
  pessoa_cuidada_id uuid not null references public.pessoa_cuidada (id) on delete cascade,
  medico            text,
  emitida_em        date,
  valida_ate        date,
  foto_path         text,
  observacoes       text,
  criado_em         timestamptz not null default now(),
  check (valida_ate is null or emitida_em is null or valida_ate >= emitida_em)
);

create index receita_pessoa_idx on public.receita (pessoa_cuidada_id);

create table public.receita_medicamento (
  receita_id     uuid not null references public.receita (id) on delete cascade,
  medicamento_id uuid not null references public.medicamento (id) on delete cascade,
  primary key (receita_id, medicamento_id)
);

create index receita_medicamento_medicamento_idx on public.receita_medicamento (medicamento_id);

-- Consultas e exames.
create table public.compromisso (
  id                uuid primary key default gen_random_uuid(),
  pessoa_cuidada_id uuid not null references public.pessoa_cuidada (id) on delete cascade,
  tipo              public.tipo_compromisso not null,
  titulo            text not null,            -- ex.: "Cardiologista", "Hemograma"
  local             text,
  data_hora         timestamptz not null,
  acompanhante_id   uuid references public.usuario (id) on delete set null,
  situacao          public.situacao_compromisso not null default 'agendado',
  observacoes       text,
  criado_em         timestamptz not null default now()
);

create index compromisso_pessoa_idx on public.compromisso (pessoa_cuidada_id, data_hora);

------------------------------------------------------------------------------------------------------------------------
-- Funções de apoio às regras de acesso
------------------------------------------------------------------------------------------------------------------------

create function public.eh_cuidador(p_pessoa_cuidada_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.cuidador c
    where c.pessoa_cuidada_id = p_pessoa_cuidada_id and c.usuario_id = auth.uid()
  );
$$;

create function public.eh_admin(p_pessoa_cuidada_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.cuidador c
    where c.pessoa_cuidada_id = p_pessoa_cuidada_id and c.usuario_id = auth.uid() and c.papel = 'admin'
  );
$$;

-- O usuário logado e o outro usuário cuidam de pelo menos uma pessoa em comum.
create function public.cuida_junto_com(p_usuario_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.cuidador eu
    join public.cuidador outro on outro.pessoa_cuidada_id = eu.pessoa_cuidada_id
    where eu.usuario_id = auth.uid() and outro.usuario_id = p_usuario_id
  );
$$;

------------------------------------------------------------------------------------------------------------------------
-- Gatilhos
------------------------------------------------------------------------------------------------------------------------

-- Cria o usuário do app quando alguém se cadastra no login do Supabase.
create function public.cria_usuario()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.usuario (id, nome, email)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'nome'), ''), split_part(new.email, '@', 1), 'Sem nome'),
    new.email
  );
  return new;
end;
$$;

create trigger cria_usuario
  after insert on auth.users
  for each row execute function public.cria_usuario();

create function public.atualiza_email_usuario()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.usuario set email = new.email where id = new.id;
  return new;
end;
$$;

create trigger atualiza_email_usuario
  after update of email on auth.users
  for each row execute function public.atualiza_email_usuario();

-- Ordena os dias da semana e impede duas doses do mesmo medicamento no mesmo período e dia.
create function public.valida_dose()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.dias_semana := array(select distinct d from unnest(new.dias_semana) as d order by d);

  if exists (
    select 1 from public.dose o
    where o.medicamento_id = new.medicamento_id
      and o.periodo = new.periodo
      and o.id <> new.id
      and o.dias_semana && new.dias_semana
  ) then
    raise exception 'Já existe dose desse medicamento nesse período em um dos dias escolhidos.'
      using errcode = 'unique_violation';
  end if;

  return new;
end;
$$;

create trigger valida_dose
  before insert or update on public.dose
  for each row execute function public.valida_dose();

-- Histórico automático de medicamentos.
create function public.registra_acao_medicamento()
returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_antes  jsonb;
  v_depois jsonb;
begin
  if tg_op = 'INSERT' then
    insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, detalhes)
    values (new.pessoa_cuidada_id, 'medicamento_cadastrado', new.id, jsonb_build_object('nome', new.nome));
    return new;
  end if;

  if old.ativo and not new.ativo then
    insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, detalhes)
    values (new.pessoa_cuidada_id, 'medicamento_suspenso', new.id, jsonb_build_object('nome', new.nome));
    return new;
  end if;

  -- Só os campos que mudaram.
  select jsonb_object_agg(a.key, a.value), jsonb_object_agg(a.key, d.value)
    into v_antes, v_depois
  from jsonb_each(to_jsonb(old) - 'criado_em') a
  join jsonb_each(to_jsonb(new) - 'criado_em') d on d.key = a.key
  where a.value is distinct from d.value;

  if v_antes is not null then
    insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, detalhes)
    values (new.pessoa_cuidada_id, 'medicamento_alterado', new.id,
            jsonb_build_object('nome', new.nome, 'antes', v_antes, 'depois', v_depois));
  end if;

  return new;
end;
$$;

create trigger registra_acao_medicamento
  after insert or update on public.medicamento
  for each row execute function public.registra_acao_medicamento();

create function public.registra_acao_receita()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  insert into public.acao (pessoa_cuidada_id, tipo, detalhes)
  values (new.pessoa_cuidada_id, 'receita_cadastrada',
          jsonb_build_object('receita_id', new.id, 'medico', new.medico, 'valida_ate', new.valida_ate));
  return new;
end;
$$;

create trigger registra_acao_receita
  after insert on public.receita
  for each row execute function public.registra_acao_receita();

create function public.registra_acao_compromisso()
returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_antes  jsonb;
  v_depois jsonb;
begin
  if tg_op = 'INSERT' then
    insert into public.acao (pessoa_cuidada_id, tipo, detalhes)
    values (new.pessoa_cuidada_id, 'compromisso_agendado',
            jsonb_build_object('compromisso_id', new.id, 'tipo', new.tipo, 'titulo', new.titulo,
                               'data_hora', new.data_hora));
    return new;
  end if;

  select jsonb_object_agg(a.key, a.value), jsonb_object_agg(a.key, d.value)
    into v_antes, v_depois
  from jsonb_each(to_jsonb(old) - 'criado_em') a
  join jsonb_each(to_jsonb(new) - 'criado_em') d on d.key = a.key
  where a.value is distinct from d.value;

  if v_antes is not null then
    insert into public.acao (pessoa_cuidada_id, tipo, detalhes)
    values (new.pessoa_cuidada_id, 'compromisso_alterado',
            jsonb_build_object('compromisso_id', new.id, 'titulo', new.titulo,
                               'antes', v_antes, 'depois', v_depois));
  end if;

  return new;
end;
$$;

create trigger registra_acao_compromisso
  after insert or update on public.compromisso
  for each row execute function public.registra_acao_compromisso();

------------------------------------------------------------------------------------------------------------------------
-- Funções chamadas pelo app
------------------------------------------------------------------------------------------------------------------------

-- Cadastra a pessoa cuidada e torna quem cadastrou admin dela.
create function public.criar_pessoa_cuidada(p_nome text, p_observacoes text default null)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'É preciso estar logado.';
  end if;

  insert into public.pessoa_cuidada (nome, observacoes, criado_por)
  values (p_nome, p_observacoes, auth.uid())
  returning id into v_id;

  insert into public.cuidador (pessoa_cuidada_id, usuario_id, papel)
  values (v_id, auth.uid(), 'admin');

  return v_id;
end;
$$;

-- Usa o link de convite e passa a cuidar da pessoa. Devolve o id da pessoa cuidada.
create function public.aceitar_convite(p_codigo text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_convite public.convite;
begin
  if auth.uid() is null then
    raise exception 'É preciso estar logado.';
  end if;

  select * into v_convite from public.convite where codigo = p_codigo for update;

  if not found or v_convite.usado_em is not null or v_convite.expira_em < now() then
    raise exception 'Convite inválido, já usado ou expirado.';
  end if;

  if public.eh_cuidador(v_convite.pessoa_cuidada_id) then
    return v_convite.pessoa_cuidada_id;   -- já cuida: não gasta o convite
  end if;

  insert into public.cuidador (pessoa_cuidada_id, usuario_id, papel)
  values (v_convite.pessoa_cuidada_id, auth.uid(), 'membro');

  update public.convite set usado_por = auth.uid(), usado_em = now() where id = v_convite.id;

  insert into public.acao (pessoa_cuidada_id, tipo)
  values (v_convite.pessoa_cuidada_id, 'cuidador_entrou');

  return v_convite.pessoa_cuidada_id;
end;
$$;

-- Troca todas as doses do medicamento. p_doses: [{"periodo": "manha", "quantidade": 1, "dias_semana": [1,3,5]}]
-- Sem "dias_semana", vale todo dia. Lista vazia deixa o medicamento como "se necessário".
create function public.salvar_doses(p_medicamento_id uuid, p_doses jsonb)
returns void
language plpgsql set search_path = ''
as $$
declare
  v_medicamento public.medicamento;
  v_antes       jsonb;
  v_depois      jsonb;
begin
  select * into v_medicamento from public.medicamento where id = p_medicamento_id;
  if not found then
    raise exception 'Medicamento não encontrado.';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('periodo', periodo, 'quantidade', quantidade,
                                               'dias_semana', dias_semana) order by periodo, dias_semana), '[]')
    into v_antes
  from public.dose where medicamento_id = p_medicamento_id;

  delete from public.dose where medicamento_id = p_medicamento_id;

  insert into public.dose (medicamento_id, periodo, quantidade, dias_semana)
  select p_medicamento_id,
         (d ->> 'periodo')::public.periodo,
         (d ->> 'quantidade')::numeric,
         case when jsonb_typeof(d -> 'dias_semana') = 'array'
              then array(select jsonb_array_elements_text(d -> 'dias_semana')::smallint)
              else '{0,1,2,3,4,5,6}'::smallint[]
         end
  from jsonb_array_elements(coalesce(p_doses, '[]')) as d;

  select coalesce(jsonb_agg(jsonb_build_object('periodo', periodo, 'quantidade', quantidade,
                                               'dias_semana', dias_semana) order by periodo, dias_semana), '[]')
    into v_depois
  from public.dose where medicamento_id = p_medicamento_id;

  -- Na primeira vez (logo após o cadastro) não registra: o cadastro já está no histórico.
  if v_antes <> '[]' and v_antes is distinct from v_depois then
    insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, detalhes)
    values (v_medicamento.pessoa_cuidada_id, 'medicamento_alterado', p_medicamento_id,
            jsonb_build_object('nome', v_medicamento.nome,
                               'antes', jsonb_build_object('doses', v_antes),
                               'depois', jsonb_build_object('doses', v_depois)));
  end if;
end;
$$;

-- "Enchi a caixinha": desconta do estoque o que vai ser tomado nos próximos p_dias, a partir de p_inicio (hoje).
create function public.registrar_enchimento(p_pessoa_cuidada_id uuid, p_dias integer, p_inicio date default null)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_inicio date := coalesce(p_inicio, (now() at time zone 'America/Sao_Paulo')::date);
  v_acao   uuid;
begin
  if p_dias is null or p_dias not between 1 and 31 then
    raise exception 'Informe de 1 a 31 dias.';
  end if;

  insert into public.acao (pessoa_cuidada_id, tipo, dias, detalhes)
  values (p_pessoa_cuidada_id, 'enchimento', p_dias, jsonb_build_object('inicio', v_inicio))
  returning id into v_acao;

  insert into public.movimento_estoque (acao_id, medicamento_id, quantidade)
  select v_acao, d.medicamento_id, -sum(d.quantidade)
  from generate_series(0, p_dias - 1) as i
  join public.dose d on extract(dow from v_inicio + i)::smallint = any (d.dias_semana)
  join public.medicamento m on m.id = d.medicamento_id
  where m.pessoa_cuidada_id = p_pessoa_cuidada_id and m.ativo
  group by d.medicamento_id;

  return v_acao;
end;
$$;

-- "Comprei": p_quantidade na unidade do medicamento (ex.: 2 caixas de 30 comprimidos = 60).
create function public.registrar_compra(
  p_medicamento_id   uuid,
  p_quantidade       numeric,
  p_valor            numeric default null,
  p_pago_por         uuid default null,
  p_pago_pela_pessoa boolean default false
)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_pessoa uuid;
  v_acao   uuid;
begin
  if p_quantidade is null or p_quantidade <= 0 then
    raise exception 'Informe a quantidade comprada.';
  end if;

  select pessoa_cuidada_id into v_pessoa from public.medicamento where id = p_medicamento_id;
  if v_pessoa is null then
    raise exception 'Medicamento não encontrado.';
  end if;

  insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, valor, pago_por, pago_pela_pessoa)
  values (v_pessoa, 'compra', p_medicamento_id, p_valor, p_pago_por, coalesce(p_pago_pela_pessoa, false))
  returning id into v_acao;

  insert into public.movimento_estoque (acao_id, medicamento_id, quantidade)
  values (v_acao, p_medicamento_id, p_quantidade);

  return v_acao;
end;
$$;

-- Contou o que tem em casa: acerta o estoque para p_quantidade_atual.
create function public.ajustar_estoque(p_medicamento_id uuid, p_quantidade_atual numeric)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_pessoa  uuid;
  v_estoque numeric;
  v_acao    uuid;
begin
  if p_quantidade_atual is null or p_quantidade_atual < 0 then
    raise exception 'Informe a quantidade que tem em casa.';
  end if;

  select pessoa_cuidada_id into v_pessoa from public.medicamento where id = p_medicamento_id;
  if v_pessoa is null then
    raise exception 'Medicamento não encontrado.';
  end if;

  select coalesce(sum(quantidade), 0) into v_estoque
  from public.movimento_estoque where medicamento_id = p_medicamento_id;

  if v_estoque = p_quantidade_atual then
    return null;   -- nada a acertar
  end if;

  insert into public.acao (pessoa_cuidada_id, tipo, medicamento_id, detalhes)
  values (v_pessoa, 'ajuste_estoque', p_medicamento_id,
          jsonb_build_object('antes', v_estoque, 'depois', p_quantidade_atual))
  returning id into v_acao;

  insert into public.movimento_estoque (acao_id, medicamento_id, quantidade)
  values (v_acao, p_medicamento_id, p_quantidade_atual - v_estoque);

  return v_acao;
end;
$$;

------------------------------------------------------------------------------------------------------------------------
-- Visões calculadas (respeitam as regras de acesso de quem consulta)
------------------------------------------------------------------------------------------------------------------------

-- Estoque atual, consumo médio por dia e previsão de quando acaba.
create view public.estoque_medicamento with (security_invoker = true) as
select
  m.id as medicamento_id,
  m.pessoa_cuidada_id,
  m.nome,
  e.estoque,
  c.consumo_diario,
  case when c.consumo_diario > 0
       then (now() at time zone 'America/Sao_Paulo')::date + floor(greatest(e.estoque, 0) / c.consumo_diario)::integer
  end as acaba_em
from public.medicamento m
cross join lateral (
  select coalesce(sum(me.quantidade), 0) as estoque
  from public.movimento_estoque me where me.medicamento_id = m.id
) e
cross join lateral (
  select coalesce(sum(d.quantidade * cardinality(d.dias_semana)), 0) / 7.0 as consumo_diario
  from public.dose d where d.medicamento_id = m.id
) c
where m.ativo;

-- Último enchimento de cada pessoa e até quando a caixinha está cheia.
create view public.caixinha with (security_invoker = true) as
select distinct on (a.pessoa_cuidada_id)
  a.pessoa_cuidada_id,
  a.id as acao_id,
  a.feita_em as enchida_em,
  a.feita_por as enchida_por,
  a.dias,
  (a.detalhes ->> 'inicio')::date + a.dias - 1 as cheia_ate
from public.acao a
where a.tipo = 'enchimento'
order by a.pessoa_cuidada_id, a.feita_em desc;

------------------------------------------------------------------------------------------------------------------------
-- Regras de acesso (RLS)
------------------------------------------------------------------------------------------------------------------------

alter table public.usuario             enable row level security;
alter table public.pessoa_cuidada      enable row level security;
alter table public.cuidador            enable row level security;
alter table public.convite             enable row level security;
alter table public.medicamento         enable row level security;
alter table public.dose                enable row level security;
alter table public.acao                enable row level security;
alter table public.movimento_estoque   enable row level security;
alter table public.receita             enable row level security;
alter table public.receita_medicamento enable row level security;
alter table public.compromisso         enable row level security;

-- usuario: vê a si mesmo e quem cuida junto; altera só o próprio nome.
create policy "usuario: ver" on public.usuario for select to authenticated
  using (id = auth.uid() or public.cuida_junto_com(id));
create policy "usuario: alterar o proprio" on public.usuario for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- pessoa_cuidada: cadastro só por criar_pessoa_cuidada(); só o admin apaga.
create policy "pessoa_cuidada: ver" on public.pessoa_cuidada for select to authenticated
  using (public.eh_cuidador(id));
create policy "pessoa_cuidada: alterar" on public.pessoa_cuidada for update to authenticated
  using (public.eh_cuidador(id)) with check (public.eh_cuidador(id));
create policy "pessoa_cuidada: apagar" on public.pessoa_cuidada for delete to authenticated
  using (public.eh_admin(id));

-- cuidador: entrada só por criar_pessoa_cuidada() e aceitar_convite(); o admin muda papel e remove; cada um pode sair.
create policy "cuidador: ver" on public.cuidador for select to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id));
create policy "cuidador: mudar papel" on public.cuidador for update to authenticated
  using (public.eh_admin(pessoa_cuidada_id)) with check (public.eh_admin(pessoa_cuidada_id));
create policy "cuidador: remover ou sair" on public.cuidador for delete to authenticated
  using (public.eh_admin(pessoa_cuidada_id) or usuario_id = auth.uid());

-- convite: qualquer cuidador cria, vê e cancela convites da pessoa.
create policy "convite: ver" on public.convite for select to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id));
create policy "convite: criar" on public.convite for insert to authenticated
  with check (public.eh_cuidador(pessoa_cuidada_id) and criado_por = auth.uid());
create policy "convite: cancelar" on public.convite for delete to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id));

-- medicamento: cuidadores cadastram e alteram; só o admin apaga (o normal é suspender).
create policy "medicamento: ver" on public.medicamento for select to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id));
create policy "medicamento: cadastrar" on public.medicamento for insert to authenticated
  with check (public.eh_cuidador(pessoa_cuidada_id));
create policy "medicamento: alterar" on public.medicamento for update to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id)) with check (public.eh_cuidador(pessoa_cuidada_id));
create policy "medicamento: apagar" on public.medicamento for delete to authenticated
  using (public.eh_admin(pessoa_cuidada_id));

-- dose: segue o medicamento.
create policy "dose: tudo" on public.dose for all to authenticated
  using (exists (select 1 from public.medicamento m
                 where m.id = dose.medicamento_id and public.eh_cuidador(m.pessoa_cuidada_id)))
  with check (exists (select 1 from public.medicamento m
                      where m.id = dose.medicamento_id and public.eh_cuidador(m.pessoa_cuidada_id)));

-- acao: cuidadores veem e registram em nome próprio; ninguém altera nem apaga.
create policy "acao: ver" on public.acao for select to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id));
create policy "acao: registrar" on public.acao for insert to authenticated
  with check (public.eh_cuidador(pessoa_cuidada_id) and feita_por = auth.uid());

-- movimento_estoque: segue a ação; medicamento e ação da mesma pessoa.
create policy "movimento_estoque: ver" on public.movimento_estoque for select to authenticated
  using (exists (select 1 from public.acao a where a.id = movimento_estoque.acao_id and public.eh_cuidador(a.pessoa_cuidada_id)));
create policy "movimento_estoque: registrar" on public.movimento_estoque for insert to authenticated
  with check (exists (select 1 from public.acao a
                      join public.medicamento m on m.pessoa_cuidada_id = a.pessoa_cuidada_id
                      where a.id = movimento_estoque.acao_id and m.id = movimento_estoque.medicamento_id and public.eh_cuidador(a.pessoa_cuidada_id)));

-- receita
create policy "receita: tudo" on public.receita for all to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id)) with check (public.eh_cuidador(pessoa_cuidada_id));

create policy "receita_medicamento: tudo" on public.receita_medicamento for all to authenticated
  using (exists (select 1 from public.receita r where r.id = receita_medicamento.receita_id and public.eh_cuidador(r.pessoa_cuidada_id)))
  with check (exists (select 1 from public.receita r
                      join public.medicamento m on m.pessoa_cuidada_id = r.pessoa_cuidada_id
                      where r.id = receita_medicamento.receita_id and m.id = receita_medicamento.medicamento_id and public.eh_cuidador(r.pessoa_cuidada_id)));

-- compromisso
create policy "compromisso: tudo" on public.compromisso for all to authenticated
  using (public.eh_cuidador(pessoa_cuidada_id)) with check (public.eh_cuidador(pessoa_cuidada_id));

------------------------------------------------------------------------------------------------------------------------
-- Quem pode chamar as funções: só usuários logados
------------------------------------------------------------------------------------------------------------------------

revoke execute on function
  public.eh_cuidador(uuid),
  public.eh_admin(uuid),
  public.cuida_junto_com(uuid),
  public.criar_pessoa_cuidada(text, text),
  public.aceitar_convite(text),
  public.salvar_doses(uuid, jsonb),
  public.registrar_enchimento(uuid, integer, date),
  public.registrar_compra(uuid, numeric, numeric, uuid, boolean),
  public.ajustar_estoque(uuid, numeric)
from public, anon;

grant execute on function
  public.eh_cuidador(uuid),
  public.eh_admin(uuid),
  public.cuida_junto_com(uuid),
  public.criar_pessoa_cuidada(text, text),
  public.aceitar_convite(text),
  public.salvar_doses(uuid, jsonb),
  public.registrar_enchimento(uuid, integer, date),
  public.registrar_compra(uuid, numeric, numeric, uuid, boolean),
  public.ajustar_estoque(uuid, numeric)
to authenticated;

revoke execute on function
  public.cria_usuario(),
  public.atualiza_email_usuario(),
  public.valida_dose(),
  public.registra_acao_medicamento(),
  public.registra_acao_receita(),
  public.registra_acao_compromisso()
from public, anon, authenticated;
