-- "Comprei" e "Contei" de vários medicamentos de uma vez. Tudo ou nada: se um item falhar, nenhum é gravado.
-- Cada medicamento continua com a sua própria linha no histórico.

-- p_compras: [{"id_medicamento": "...", "qt_compra": 60, "vl_compra": 23.90}]   (vl_compra é opcional)
create function public.fn_registrar_compras(
  p_compras             jsonb,
  p_id_pago_por         uuid default null,
  p_fl_pago_pela_pessoa boolean default false
)
returns void
language plpgsql set search_path = ''
as $$
declare
  v_item jsonb;
begin
  for v_item in select * from jsonb_array_elements(p_compras) loop
    perform public.fn_registrar_compra(
      (v_item ->> 'id_medicamento')::uuid,
      (v_item ->> 'qt_compra')::numeric,
      (v_item ->> 'vl_compra')::numeric,
      p_id_pago_por,
      p_fl_pago_pela_pessoa
    );
  end loop;
end;
$$;

-- p_contagens: [{"id_medicamento": "...", "qt_atual": 12}]
create function public.fn_ajustar_estoques(p_contagens jsonb)
returns void
language plpgsql set search_path = ''
as $$
declare
  v_item jsonb;
begin
  for v_item in select * from jsonb_array_elements(p_contagens) loop
    perform public.fn_ajustar_estoque((v_item ->> 'id_medicamento')::uuid, (v_item ->> 'qt_atual')::numeric);
  end loop;
end;
$$;

revoke execute on function public.fn_registrar_compras(jsonb, uuid, boolean), public.fn_ajustar_estoques(jsonb)
from public, anon;
grant execute on function public.fn_registrar_compras(jsonb, uuid, boolean), public.fn_ajustar_estoques(jsonb)
to authenticated;
