-- Regras para mudar papel, remover cuidador e sair.
-- 1) Toda pessoa cuidada precisa de pelo menos um admin.
-- 2) Em tbl_cuidadores só o papel pode mudar: entrar é só por convite.
create function public.fn_validar_cuidador()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and (new.id_usuario <> old.id_usuario or new.id_pessoa_cuidada <> old.id_pessoa_cuidada) then
    raise exception 'Só o papel do cuidador pode ser alterado.';
  end if;

  -- Sem usuário logado é o sistema (ex.: conta apagada). Tirar um admin do posto é o único caso a conferir.
  if auth.uid() is not null and old.tp_papel = 'admin' and (tg_op = 'DELETE' or new.tp_papel <> 'admin') then
    -- Trava a pessoa para dois admins não saírem ao mesmo tempo. Se ela já foi apagada, não há o que conferir.
    perform 1 from public.tbl_pessoas_cuidadas where id = old.id_pessoa_cuidada for update;
    if found and not exists (
      select 1 from public.tbl_cuidadores c
      where c.id_pessoa_cuidada = old.id_pessoa_cuidada and c.tp_papel = 'admin' and c.id <> old.id
    ) then
      raise exception 'É preciso ter alguém na administração. Passe a administração para outra pessoa antes.';
    end if;
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create trigger trg_validar_cuidador
  before update or delete on public.tbl_cuidadores
  for each row execute function public.fn_validar_cuidador();

-- Quem deixou de cuidar não acompanha mais os próximos compromissos.
create function public.fn_liberar_compromissos()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.tbl_pessoas_cuidadas where id = old.id_pessoa_cuidada) then
    update public.tbl_compromissos
    set id_acompanhante = null
    where id_pessoa_cuidada = old.id_pessoa_cuidada
      and id_acompanhante = old.id_usuario
      and tp_situacao = 'agendado'
      and dt_compromisso >= now();
  end if;
  return old;
end;
$$;

create trigger trg_liberar_compromissos
  after delete on public.tbl_cuidadores
  for each row execute function public.fn_liberar_compromissos();

revoke execute on function public.fn_validar_cuidador(), public.fn_liberar_compromissos()
from public, anon, authenticated;
