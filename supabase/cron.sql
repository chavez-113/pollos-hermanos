-- Pollos Hermanos — tareas programadas
-- Ejecutar DESPUÉS de desplegar las Edge Functions actualizar-guerras y actualizar-miembros.
-- Idempotente: se puede correr varias veces (cron.schedule con un nombre existente lo reemplaza).
-- La service_role_key va en Vault, nunca escrita aquí. Crear o actualizar los secretos aparte:
--   select vault.create_secret('<service_role_key>', 'service_role_key');
--   select vault.create_secret('https://<proyecto>.supabase.co', 'project_url');
--   (si ya existen: select vault.update_secret(id, '<nuevo valor>') con el id de vault.secrets)

create extension if not exists pg_cron;
create extension if not exists pg_net;

create or replace function llamar_funcion(nombre text) returns void
language sql security definer set search_path = public as $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/' || nombre,
    headers := jsonb_build_object('Authorization', 'Bearer ' ||
      (select decrypted_secret from vault.decrypted_secrets where name = 'service_role_key')));
$$;
revoke execute on function llamar_funcion(text) from public, anon, authenticated;

select cron.schedule('actualizar-guerras',  '*/15 * * * *', $$ select llamar_funcion('actualizar-guerras') $$);
select cron.schedule('actualizar-miembros', '0 * * * *',    $$ select llamar_funcion('actualizar-miembros') $$);

-- Novedades: se guardan 90 días
select cron.schedule('limpiar-novedades', '30 4 * * *',
  $$ delete from novedades where fecha < now() - interval '90 days' $$);
