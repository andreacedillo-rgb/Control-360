-- 017 · PLAN DE OBRA: Julio Estrada también puede autorizar / devolver metas
-- Es ADITIVA y NO modifica ningún dato: solo vuelve a definir la regla de escritura c360_can_write copiando íntegra la vigente (015)
-- y ampliando únicamente la línea de 'plan_obra' para que el usuario julio.estrada@catraar.com (perfil residente) pueda guardar cambios en metas de otros residentes (autorizar/devolver).
-- La lectura ya lo permitía (016). Ejecutar UNA VEZ en Supabase → SQL Editor (después de la 015 y 016), en el MISMO proyecto que usa Vercel. Es seguro repetirla.

create or replace function public.c360_can_write(c text, d jsonb) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare p text := public.c360_perfil(); me text := auth.uid()::text; em text := lower(coalesce(auth.jwt()->>'email',''));
begin
  if auth.uid() is null then return false; end if;
  return case c
    when 'usuarios'           then p = 'sistemas' or lower(d->>'email') = em
    when 'bitacora_seguridad' then false
    when 'requisiciones'      then p in ('direccion','administracion','compras','sistemas') or (p='residente' and d->>'creatorId' = me)
      or (p='auditor' and (d->>'estado'='auditoria' or (d->'revision') ? 'auditor' or d->>'creatorId' = me))
    when 'nominas'            then p in ('direccion','administracion') or (p='residente' and d->>'creatorId' = me)
    when 'proveedores'        then p in ('direccion','administracion','compras','residente')
    when 'empleados'          then p in ('direccion','administracion')
    when 'proyectos'          then p = 'administracion'
    when 'anuncios'           then p = 'sistemas'
    when 'vanos'              then p is not null and d->>'uid' = me
    when 'vanos_cfg'          then p is not null and d->>'uid' = me
    when 'plan_obra'          then p = 'direccion' or (p='residente' and (d->>'creatorId' = me or em in ('julio.estrada@catraar.com')))
    when 'plan_cfg'           then p = 'direccion'
    when 'proy_reg'           then p = 'proyectos'
    when 'proy_mat'           then p = 'proyectos'
    when 'tareas'             then public.c360_asigna_tareas() or (p is not null and lower(d->>'asigEmail') = em)
    when 'anuncios_enterados' then p is not null and (d->>'uid' = me or d->>'uid' like me || ':%')
    when 'altas_trabajadores' then p = 'administracion' or (p='residente' and d->>'creatorId' = me and d->>'estado' <> 'aceptada')
    when 'expedientes_trabajadores' then p = 'administracion'
    when 'auditoria_reportes' then p in ('direccion','administracion','compras')
    -- Adjuntan Compras, Administración y el residente (solo en sus requisiciones). Dirección solo consulta.
    when 'documentos'         then p in ('administracion','compras') or (p='residente' and d->>'creatorReqId' = me)
    when 'notificaciones'     then p is not null and ((p = 'sistemas') = (d->>'mod' = 'Sistemas'))
    when 'notif_lecturas'     then p is not null and d->>'uid' = me
    when 'vidrio_recep'       then p in ('compras','sistemas') or (p='residente' and lower(d->>'asigEmail') = em)
    when 'reposiciones'       then case
        when p = 'residente'           then d->>'creatorId' = me
        when p = 'auditor'             then d->>'creatorId' = me
        when p = 'administracion'      then d->>'destino' = 'administracion' or d->>'estado' in ('autorizada','programada','pagada') or d->>'creatorId' = me
        when p = 'compras'             then d->>'destino' = 'compras'
        when p = 'direccion'           then true
        else false end
    else false end;
end $$;
