-- Fotos das receitas no Storage do Supabase.
-- Bucket privado "receitas". Cada arquivo fica em <id da pessoa cuidada>/<nome do arquivo>, e só quem cuida da
-- pessoa vê, envia ou apaga. O caminho do arquivo fica em tbl_receitas.ds_caminho_foto.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receitas', 'receitas', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do nothing;

-- A primeira pasta do caminho é o id da pessoa; vale se o usuário cuida dela.
create function privado.fn_pode_usar_arquivo(p_nome text)
returns boolean
language sql stable set search_path = ''
as $$
  select case
    when (storage.foldername(p_nome))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then privado.fn_eh_cuidador(((storage.foldername(p_nome))[1])::uuid)
    else false
  end;
$$;

grant execute on function privado.fn_pode_usar_arquivo(text) to authenticated;

create policy "receitas: ver" on storage.objects for select to authenticated
  using (bucket_id = 'receitas' and privado.fn_pode_usar_arquivo(name));
create policy "receitas: enviar" on storage.objects for insert to authenticated
  with check (bucket_id = 'receitas' and privado.fn_pode_usar_arquivo(name));
create policy "receitas: apagar" on storage.objects for delete to authenticated
  using (bucket_id = 'receitas' and privado.fn_pode_usar_arquivo(name));

-- fn_salvar_receita passa a gravar o caminho da foto (nulo tira a foto).
drop function public.fn_salvar_receita(uuid, uuid, text, date, date, text, uuid[]);

create function public.fn_salvar_receita(
  p_id_pessoa_cuidada uuid,
  p_id_receita        uuid default null,
  p_nm_medico         text default null,
  p_dt_emissao        date default null,
  p_dt_validade       date default null,
  p_ds_observacao     text default null,
  p_id_medicamentos   uuid[] default '{}',
  p_ds_caminho_foto   text default null
)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  v_id uuid := p_id_receita;
begin
  if v_id is null then
    insert into public.tbl_receitas (id_pessoa_cuidada, nm_medico, dt_emissao, dt_validade, ds_observacao, ds_caminho_foto)
    values (p_id_pessoa_cuidada, p_nm_medico, p_dt_emissao, p_dt_validade, p_ds_observacao, p_ds_caminho_foto)
    returning id into v_id;
  else
    update public.tbl_receitas
    set nm_medico = p_nm_medico,
        dt_emissao = p_dt_emissao,
        dt_validade = p_dt_validade,
        ds_observacao = p_ds_observacao,
        ds_caminho_foto = p_ds_caminho_foto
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

revoke execute on function public.fn_salvar_receita(uuid, uuid, text, date, date, text, uuid[], text) from public, anon;
grant execute on function public.fn_salvar_receita(uuid, uuid, text, date, date, text, uuid[], text) to authenticated;
