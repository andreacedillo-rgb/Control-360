-- 013 · COMPRAS PUEDE ASIGNAR TAREAS
-- Solo reemplaza la función que define quién puede asignar tareas (antes: Auditor y las cuentas listadas; ahora también el perfil Compras).
-- No modifica ni mueve datos: no toca ninguna tabla ni documento existente. Es seguro repetirla.
-- Ejecutar en Supabase → SQL Editor (después de 001–012), en el MISMO proyecto que usa Vercel.
create or replace function public.c360_asigna_tareas() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.c360_perfil() in ('auditor','compras'), false)
      or lower(coalesce(auth.jwt()->>'email','')) in ('julio.estrada@catraar.com')
$$;
