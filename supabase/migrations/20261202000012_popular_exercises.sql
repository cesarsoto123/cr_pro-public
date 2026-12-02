-- CRpro -> 0012_popular_exercises.sql
-- Amplía la biblioteca base con 24 ejercicios populares.
-- Los ejercicios globales siguen siendo created_by = NULL e is_custom = false.
-- La migración es idempotente: on conflict do nothing.

insert into public.exercises (created_by, name, muscle_group, is_custom, is_active)
values
  (null, 'Sentadilla frontal', 'Cuádriceps', false, true),
  (null, 'Sentadilla goblet', 'Cuádriceps', false, true),
  (null, 'Sentadilla búlgara', 'Glúteos', false, true),
  (null, 'Peso muerto convencional', 'Isquiotibiales', false, true),
  (null, 'Peso muerto sumo', 'Glúteos', false, true),
  (null, 'Hip thrust', 'Glúteos', false, true),
  (null, 'Curl femoral', 'Isquiotibiales', false, true),
  (null, 'Press con mancuernas plano', 'Pecho', false, true),
  (null, 'Flexiones', 'Pecho', false, true),
  (null, 'Press militar con mancuernas', 'Hombros', false, true),
  (null, 'Press Arnold', 'Hombros', false, true),
  (null, 'Press en máquina', 'Hombros', false, true),
  (null, 'Remo en polea baja', 'Espalda', false, true),
  (null, 'Remo invertido', 'Espalda', false, true),
  (null, 'Face pull', 'Hombros', false, true),
  (null, 'Dominadas', 'Espalda', false, true),
  (null, 'Jalón agarre neutro', 'Espalda', false, true),
  (null, 'Pullover en polea', 'Espalda', false, true),
  (null, 'Curl con mancuernas', 'Bíceps', false, true),
  (null, 'Plancha', 'Core', false, true),
  (null, 'Plancha lateral', 'Core', false, true),
  (null, 'Dead bug', 'Core', false, true),
  (null, 'Crunch en polea', 'Core', false, true),
  (null, 'Gemelo sentado', 'Pantorrillas', false, true)
on conflict do nothing;
