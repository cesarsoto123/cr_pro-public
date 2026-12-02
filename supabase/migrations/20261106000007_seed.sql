-- CRpro · 0007_seed.sql
-- Semilla de 20 ejercicios base globales.
-- Los ejercicios globales tienen created_by = NULL e is_custom = false.

insert into public.exercises (created_by, name, muscle_group, is_custom, is_active)
values
  (null, 'Press de banca', 'Pecho', false, true),
  (null, 'Press inclinado con mancuernas', 'Pecho', false, true),
  (null, 'Aperturas en polea', 'Pecho', false, true),
  (null, 'Fondos en paralelas', 'Pecho', false, true),
  (null, 'Press militar', 'Hombros', false, true),
  (null, 'Elevaciones laterales', 'Hombros', false, true),
  (null, 'Pájaros', 'Hombros', false, true),
  (null, 'Jalón al pecho', 'Espalda', false, true),
  (null, 'Remo con barra', 'Espalda', false, true),
  (null, 'Remo con mancuerna', 'Espalda', false, true),
  (null, 'Curl con barra', 'Bíceps', false, true),
  (null, 'Curl martillo', 'Bíceps', false, true),
  (null, 'Extensión de tríceps en polea', 'Tríceps', false, true),
  (null, 'Press francés', 'Tríceps', false, true),
  (null, 'Sentadilla libre', 'Cuádriceps', false, true),
  (null, 'Prensa de piernas', 'Cuádriceps', false, true),
  (null, 'Peso muerto rumano', 'Isquiotibiales', false, true),
  (null, 'Zancadas', 'Glúteos', false, true),
  (null, 'Elevación de talones', 'Pantorrillas', false, true),
  (null, 'Crunch abdominal', 'Core', false, true)
on conflict do nothing;
