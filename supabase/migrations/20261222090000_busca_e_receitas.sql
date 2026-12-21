-- 1) Busca de medicamentos da CMED pelo nome, sem diferença de acento e de maiúsculas.
--    ds_busca junta produto, princípio ativo e laboratório, já sem acento e em minúsculas.
--    O índice de trigramas deixa rápido o "contém" (ilike '%termo%').
create extension if not exists unaccent with schema extensions;
create extension if not exists pg_trgm with schema extensions;

create function privado.fn_texto_busca(p_texto text)
returns text
language sql immutable parallel safe set search_path = ''
as $$
  select lower(extensions.unaccent('extensions.unaccent'::regdictionary, coalesce(p_texto, '')));
$$;

alter table public.tbl_medicamentos_cmed add column ds_busca text;

create function public.fn_preencher_busca_cmed()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.ds_busca := privado.fn_texto_busca(new.ds_produto || ' ' || new.ds_substancia || ' ' || new.nm_laboratorio);
  return new;
end;
$$;

create trigger trg_preencher_busca_cmed
  before insert or update on public.tbl_medicamentos_cmed
  for each row execute function public.fn_preencher_busca_cmed();

update public.tbl_medicamentos_cmed
set ds_busca = privado.fn_texto_busca(ds_produto || ' ' || ds_substancia || ' ' || nm_laboratorio);

create index tbl_medicamentos_cmed_ds_busca_idx
  on public.tbl_medicamentos_cmed using gin (ds_busca extensions.gin_trgm_ops);

revoke execute on function public.fn_preencher_busca_cmed() from public, anon, authenticated;

-- 2) Salvar receita e os medicamentos que ela cobre numa operação só.
--    Sem p_id_receita, cadastra; com, altera e troca a lista de medicamentos.
create function public.fn_salvar_receita(
  p_id_pessoa_cuidada uuid,
  p_id_receita        uuid default null,
  p_nm_medico         text default null,
  p_dt_emissao        date default null,
  p_dt_validade       date default null,
  p_ds_observacao     text default null,
  p_id_medicamentos   uuid[] default '{}'
)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_id uuid := p_id_receita;
begin
  if v_id is null then
    insert into public.tbl_receitas (id_pessoa_cuidada, nm_medico, dt_emissao, dt_validade, ds_observacao)
    values (p_id_pessoa_cuidada, p_nm_medico, p_dt_emissao, p_dt_validade, p_ds_observacao)
    returning id into v_id;
  else
    update public.tbl_receitas
    set nm_medico = p_nm_medico,
        dt_emissao = p_dt_emissao,
        dt_validade = p_dt_validade,
        ds_observacao = p_ds_observacao
    where id = v_id and id_pessoa_cuidada = p_id_pessoa_cuidada;

    if not found then
      raise exception 'Receita não encontrada.';
    end if;

    delete from public.crz_receitas_medicamentos
    where id_receita = v_id and not (id_medicamento = any (coalesce(p_id_medicamentos, '{}')));
  end if;

  insert into public.crz_receitas_medicamentos (id_receita, id_medicamento)
  select v_id, m from unnest(coalesce(p_id_medicamentos, '{}')) as m
  on conflict (id_receita, id_medicamento) do nothing;

  return v_id;
end;
$$;

revoke execute on function public.fn_salvar_receita(uuid, uuid, text, date, date, text, uuid[]) from public, anon;
grant execute on function public.fn_salvar_receita(uuid, uuid, text, date, date, text, uuid[]) to authenticated;
