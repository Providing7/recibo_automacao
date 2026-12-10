create table if not exists public.recibos (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  numero     integer not null check (numero > 0),
  data       date not null,
  valor      numeric(12,2) not null check (valor > 0),
  descricao  text not null check (length(btrim(descricao)) > 0),
  paciente   text not null check (length(btrim(paciente)) > 0),
  cpf        text check (cpf is null or length(btrim(cpf)) > 0),
  protetico  text not null check (length(btrim(protetico)) > 0),
  dentista   text not null check (length(btrim(dentista)) > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint recibos_numero_por_usuario unique (user_id, numero)
);

create index if not exists recibos_user_data_idx
  on public.recibos (user_id, data desc, numero desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger recibos_set_updated_at
  before update on public.recibos
  for each row execute function public.set_updated_at();

alter table public.recibos enable row level security;
alter table public.recibos force row level security;

create policy "recibos_select_own" on public.recibos
  for select using (user_id = (select auth.uid()));

create policy "recibos_insert_own" on public.recibos
  for insert with check (user_id = (select auth.uid()));

create policy "recibos_update_own" on public.recibos
  for update using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "recibos_delete_own" on public.recibos
  for delete using (user_id = (select auth.uid()));

create or replace function public.criar_recibo(
  p_data date,
  p_valor numeric,
  p_descricao text,
  p_paciente text,
  p_cpf text,
  p_protetico text,
  p_dentista text
) returns public.recibos
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_numero integer;
  v_recibo public.recibos;
begin
  if v_user is null then
    raise exception 'não autenticado' using errcode = '28000';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_user::text, 0));

  select coalesce(max(numero), 0) + 1
    into v_numero
    from public.recibos
   where user_id = v_user;

  insert into public.recibos
    (user_id, numero, data, valor, descricao, paciente, cpf, protetico, dentista)
  values
    (v_user, v_numero, p_data, p_valor, btrim(p_descricao), btrim(p_paciente),
     nullif(btrim(coalesce(p_cpf, '')), ''), btrim(p_protetico), btrim(p_dentista))
  returning * into v_recibo;

  return v_recibo;
end;
$$;

revoke all on function public.criar_recibo(date, numeric, text, text, text, text, text) from public;
revoke all on function public.criar_recibo(date, numeric, text, text, text, text, text) from anon;
grant execute on function public.criar_recibo(date, numeric, text, text, text, text, text) to authenticated;