-- Foto da caixa do medicamento, para reconhecer a caixa certa na hora de encher a caixinha.
-- Bucket privado "medicamentos", com a mesma regra das receitas: <id da pessoa cuidada>/<arquivo>, e só quem cuida
-- da pessoa vê, envia ou apaga. O caminho fica em tbl_medicamentos.ds_caminho_foto.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('medicamentos', 'medicamentos', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do nothing;

create policy "medicamentos: ver" on storage.objects for select to authenticated
  using (bucket_id = 'medicamentos' and privado.fn_pode_usar_arquivo(name));
create policy "medicamentos: enviar" on storage.objects for insert to authenticated
  with check (bucket_id = 'medicamentos' and privado.fn_pode_usar_arquivo(name));
create policy "medicamentos: apagar" on storage.objects for delete to authenticated
  using (bucket_id = 'medicamentos' and privado.fn_pode_usar_arquivo(name));
