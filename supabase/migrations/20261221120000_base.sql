-- Base do banco: auditoria padrão e usuários.
--
-- Nomenclatura:
--   tabelas no plural: tbl_ (com dados) e crz_ (cruzamento, só id e chaves estrangeiras)
--   colunas no singular, com prefixo de tipo:
--     id_ chave, nm_ nome, ds_ descrição/texto, cd_ código, tp_ enum, fl_ booleano, dt_ data/hora,
--     nr_ número, qt_ quantidade, vl_ valor (não inteiro, ex.: dinheiro), js_ JSON
--   tipos enum: tp_; views: vw_; funções: fn_; gatilhos: trg_
--
-- Toda tabela tem dt_criado_em, id_criado_por, dt_atualizado_em e id_atualizado_por, preenchidos pelo gatilho
-- trg_auditoria. id_criado_por e id_atualizado_por ficam nulos quando quem grava é o sistema (ex.: importador).

-- Preenche as colunas de auditoria. O usuário vem do login (auth.uid()); o app não consegue forjar.
create function public.fn_auditoria()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.dt_criado_em := now();
    new.id_criado_por := coalesce(auth.uid(), new.id_criado_por);
    new.id_atualizado_por := new.id_criado_por;
  else
    new.dt_criado_em := old.dt_criado_em;
    new.id_criado_por := old.id_criado_por;
    new.id_atualizado_por := auth.uid();
  end if;

  new.dt_atualizado_em := now();
  return new;
end;
$$;

-- E-mail e senha ficam no login do Supabase (auth.users). Aqui fica o que o app mostra.
create table public.tbl_usuarios (
  id                uuid primary key references auth.users (id) on delete cascade,
  nm_usuario        text not null,
  ds_email          text,
  dt_criado_em      timestamptz not null default now(),
  id_criado_por     uuid references public.tbl_usuarios (id) on delete set null,
  dt_atualizado_em  timestamptz not null default now(),
  id_atualizado_por uuid references public.tbl_usuarios (id) on delete set null
);

create trigger trg_auditoria
  before insert or update on public.tbl_usuarios
  for each row execute function public.fn_auditoria();

-- Cria o usuário do app quando alguém se cadastra no login do Supabase.
create function public.fn_criar_usuario()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.tbl_usuarios (id, nm_usuario, ds_email, id_criado_por)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'nm_usuario'), ''), split_part(new.email, '@', 1), 'Sem nome'),
    new.email,
    new.id
  );
  return new;
end;
$$;

create trigger trg_criar_usuario
  after insert on auth.users
  for each row execute function public.fn_criar_usuario();

create function public.fn_atualizar_email_usuario()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.tbl_usuarios set ds_email = new.email where id = new.id;
  return new;
end;
$$;

create trigger trg_atualizar_email_usuario
  after update of email on auth.users
  for each row execute function public.fn_atualizar_email_usuario();

revoke execute on function
  public.fn_auditoria(),
  public.fn_criar_usuario(),
  public.fn_atualizar_email_usuario()
from public, anon, authenticated;
