-- Permissões da API (Data API) para usuários logados.
--
-- Nos projetos novos, o Supabase não expõe tabelas à API automaticamente: cada uma precisa de GRANT.
-- O GRANT só libera o tipo de operação; as regras de acesso (RLS) continuam decidindo quais linhas cada
-- usuário vê e altera. Operações feitas só por funções (ex.: criar pessoa, aceitar convite) não são liberadas.
-- Usuário anônimo (anon) não recebe nada.

grant select, update                 on public.tbl_usuarios              to authenticated;
grant select, update, delete         on public.tbl_pessoas_cuidadas      to authenticated;
grant select, update, delete         on public.tbl_cuidadores            to authenticated;
grant select, insert, delete         on public.tbl_convites              to authenticated;
grant select, insert, update, delete on public.tbl_medicamentos          to authenticated;
grant select, insert, update, delete on public.tbl_doses                 to authenticated;
grant select, insert                 on public.tbl_acoes                 to authenticated;
grant select, insert                 on public.tbl_movimentos_estoque    to authenticated;
grant select, insert, update, delete on public.tbl_receitas              to authenticated;
grant select, insert, update, delete on public.crz_receitas_medicamentos to authenticated;
grant select, insert, update, delete on public.tbl_compromissos          to authenticated;
grant select                         on public.tbl_medicamentos_cmed     to authenticated;

grant select on public.vw_estoques_medicamentos to authenticated;
grant select on public.vw_caixinhas             to authenticated;
