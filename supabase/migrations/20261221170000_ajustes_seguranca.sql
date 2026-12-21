-- Ajustes apontados pela checagem do Supabase (supabase db advisors).

-- 1) As funções usadas nas regras de acesso não precisam ficar expostas na API (/rest/v1/rpc).
--    Vão para o schema "privado", que a API não publica. As regras de acesso continuam usando as mesmas funções.
create schema privado;
grant usage on schema privado to authenticated;

alter function public.fn_eh_cuidador(uuid) set schema privado;
alter function public.fn_eh_admin(uuid) set schema privado;
alter function public.fn_cuida_junto_com(uuid) set schema privado;

-- fn_aceitar_convite chama fn_eh_cuidador pelo nome: recriada apontando para o schema novo.
create or replace function public.fn_aceitar_convite(p_cd_convite text)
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

  if privado.fn_eh_cuidador(v_convite.id_pessoa_cuidada) then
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

-- 2) auth.uid() dentro de (select ...) é calculado uma vez por consulta, e não uma vez por linha.
alter policy "tbl_usuarios: ver" on public.tbl_usuarios
  using (id = (select auth.uid()) or privado.fn_cuida_junto_com(id));

alter policy "tbl_usuarios: alterar o proprio" on public.tbl_usuarios
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

alter policy "tbl_cuidadores: remover ou sair" on public.tbl_cuidadores
  using (privado.fn_eh_admin(id_pessoa_cuidada) or id_usuario = (select auth.uid()));
