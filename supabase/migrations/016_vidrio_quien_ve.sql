-- 016 · VIDRIO: quién recibe y quién ve
-- Auditores y Julio Estrada ven TODOS los pedidos de vidrio (solo consulta); además, cada pedido puede tener personas "que ven" (campo veEmails),
-- por ejemplo el residente de la obra cuando el vidrio lo recibe Talleres. Quien solo ve NO puede registrar recepciones (la escritura no cambia: sigue siendo solo de quien recibe, Compras y Sistemas).
-- Es ADITIVA y NO modifica ningún dato: solo vuelve a definir la regla de lectura c360_can_read copiando íntegra la vigente (015) y ampliando únicamente la línea de 'vidrio_recep'.
-- Ejecutar UNA VEZ en Supabase → SQL Editor (después de la 015), en el MISMO proyecto que usa Vercel. Es seguro repetirla.

create or replace function public.c360_can_read(c text, d jsonb) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare p text := public.c360_perfil(); me text := auth.uid()::text; em text := lower(coalesce(auth.jwt()->>'email',''));
begin
  if auth.uid() is null then return false; end if;
  return case c
    when 'usuarios'           then p in ('sistemas','direccion','administracion','compras','auditor') or public.c360_asigna_tareas() or lower(d->>'email') = em
    when 'bitacora_seguridad' then p = 'sistemas'
    when 'requisiciones'      then p in ('direccion','administracion','compras','sistemas') or (p='residente' and d->>'creatorId' = me)
      or (p='auditor' and (d->>'estado' <> 'elaboracion' or d->>'creatorId' = me))
    when 'nominas'            then p in ('direccion','administracion','sistemas') or (p='residente' and d->>'creatorId' = me)
    when 'proveedores'        then p in ('direccion','administracion','compras','residente','sistemas')
    when 'empleados'          then p in ('direccion','administracion','residente','sistemas')
    when 'proyectos'          then p in ('administracion','sistemas')
    when 'anuncios'           then p is not null
    when 'vanos'              then p is not null and d->>'uid' = me
    when 'vanos_cfg'          then p is not null and d->>'uid' = me
    when 'plan_obra'          then p in ('auditor','direccion','sistemas') or (p='residente' and d->>'creatorId' = me)
      or (p='residente' and lower(coalesce(auth.jwt()->>'email','')) in ('julio.estrada@catraar.com'))
    when 'plan_cfg'           then p is not null
    when 'proy_reg'           then p in ('proyectos','direccion')
    when 'proy_mat'           then p in ('proyectos','direccion')
    when 'tareas'             then p in ('auditor','direccion','sistemas') or public.c360_asigna_tareas() or (p is not null and lower(d->>'asigEmail') = em)
    when 'anuncios_enterados' then p = 'sistemas' or d->>'uid' = me or d->>'uid' like me || ':%'
    when 'altas_trabajadores' then p in ('direccion','administracion','sistemas') or (p='residente' and d->>'creatorId' = me)
    when 'expedientes_trabajadores' then p in ('direccion','administracion')
    when 'auditoria_reportes' then p in ('direccion','administracion','compras','sistemas')
    -- Documentos adjuntos: Dirección, Administración y Compras ven todos; el residente solo los de sus requisiciones; Sistemas ninguno
    when 'documentos'         then p in ('direccion','administracion','compras','auditor') or (p='residente' and d->>'creatorReqId' = me)
    -- Notificaciones: Sistemas solo las del módulo Sistemas; el resto nunca las de Sistemas, solo las dirigidas a su usuario o a su perfil
    when 'notificaciones'     then case
        when p = 'sistemas'            then d->>'mod' = 'Sistemas'
        when d->>'mod' = 'Sistemas'    then false
        when p = 'residente'           then d->>'uid' = me
        else coalesce(d->>'uid','') = me or (coalesce(d->>'uid','') = '' and coalesce(d->'roles','[]'::jsonb) ? p)
      end
    when 'notif_lecturas'     then d->>'uid' = me
    -- Reposiciones: el residente solo las suyas; borradores solo del autor; Compras/Administración las de su flujo; Dirección todas; Sistemas (depuración)
    -- Recepción de vidrio: Compras y Sistemas ven todo; el residente solo el vidrio que Compras le asignó
    when 'vidrio_recep'       then p in ('compras','sistemas','direccion','auditor')
      or (p='residente' and (lower(d->>'asigEmail') = em
           or coalesce(d->'veEmails','[]'::jsonb) ? em
           or em in ('julio.estrada@catraar.com')))
    when 'reposiciones'       then case
        when p = 'sistemas'            then true
        when p = 'residente'           then d->>'creatorId' = me
        when d->>'creatorId' = me      then true
        when d->>'estado' in ('borrador','incompleta') then false
        when p = 'direccion'           then true
        when p = 'compras'             then d->>'destino' = 'compras'
        when p = 'administracion'      then d->>'destino' = 'administracion' or d->>'estado' in ('autorizada','programada','pagada')
        else false end
    else false end;
end $$;

