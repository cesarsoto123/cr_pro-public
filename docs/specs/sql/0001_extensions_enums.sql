-- CRpro · 0001_extensions_enums.sql
-- Extensiones y tipos base.

create extension if not exists pgcrypto;

do $$
begin
  create type public.weight_unit_enum as enum ('kg', 'lb');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.user_role_enum as enum ('admin', 'coach', 'client');
exception
  when duplicate_object then null;
end $$;
