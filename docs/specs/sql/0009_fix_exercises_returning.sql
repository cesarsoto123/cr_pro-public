-- CRpro · 0009_fix_exercises_returning.sql
-- Corrige la creación de ejercicios personalizados con INSERT ... RETURNING.
--
-- La política SELECT de exercises usaba solo public.is_exercise_visible(id).
-- Al insertar con RETURNING, PostgreSQL aplica también la política SELECT a la
-- fila nueva. La función es STABLE y consulta la misma tabla, por lo que no ve
-- la fila recién creada dentro del snapshot del statement y el INSERT falla con
-- 42501 ("new row violates row-level security policy").
--
-- Se añaden comprobaciones directas para dueño, ejercicio global y Admin antes
-- de delegar en el helper para los ejercicios visibles por historial.

drop policy if exists exercises_select on public.exercises;
create policy exercises_select on public.exercises
  for select to authenticated
  using (
    created_by is null
    or created_by = auth.uid()
    or public.is_admin()
    or public.is_exercise_visible(id)
  );
