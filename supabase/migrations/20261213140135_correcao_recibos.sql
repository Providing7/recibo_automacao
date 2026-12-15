alter table public.recibos
    add column if not exists deleted_at timestamptz;

comment on column public.recibos.deleted_at is
    'Preenchido = excluido logicamente. O numero nunca é reutilizado.';

drop policy if exists "recibos_delete_own" on public.recibos;

-- indices só para recibos ativos
drop index if exists public.recibos_user_data_idx;

create index if not exists recibos_ativos_idx
    on public.recibos (user_id, data desc, numero desc)
    where deleted_at is null;

-- view usada pelo app
create or replace view public.recibos_ativos 
with (security_invoker = true)
as
select 
    id, user_id, numero, data, valor, descricao, paciente, cpf,
    protetico, dentista, created_at, updated_at
from public.recibos
where deleted_at is null;

revoke all on public.recibos_ativos from anon;
grant select on public.recibos_ativos to authenticated;

-- numeracao automatica
create or replace function public.recibos_set_numero_fn()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    perform pg_catalog.pg_advisory_xact_lock(
        pg_catalog.hashtextextended(new.user_id::text, 0)
    );

    select coalesce(max(r.numero), 0) + 1
      into new.numero
      from public.recibos r
    where r.user_id = new.user_id;

    return new;
end;
$$;

drop trigger if exists recibos_set_numero on public.recibos;
create trigger recibos_set_numero
    before insert on public.recibos
    for each row execute function public.recibos_set_numero_fn();

-- campos imutaveis
create or replace function public.recibos_lock_imutavel_fn()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.numero is distinct from old.numero then
        raise exception 'o numero do recibo nao pode ser alterado'
            using errcode = '42501';
    end if;

    if new.user_id is distinct from old.user_id then
        raise exception 'o user_id do recibo nao pode ser alterado'
            using errcode = '42501';
    end if;

    if new.deleted_at is null and old.deleted_at is not null then
        raise exception 'recibo excluido nao pode ser restaurado'
            using errcode = '42501';
    end if;

    return new;
end;
$$;

drop trigger if exists recibos_lock_imutavel on public.recibos;
create trigger recibos_lock_imutavel
    before update on public.recibos
    for each row execute function public.recibos_lock_imutavel_fn();

-- update_at com search_path fixo e nome especifico
create or replace function public.recibos_update_at_fn()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.updated_at = pg_catalog.now();
    return new;
end;
$$;

drop trigger if exists recibos_set_updated_at on public.recibos;
create trigger recibos_set_updated_at
    before update on public.recibos
    for each row execute function public.recibos_update_at_fn();

-- remove function generica criada no schema inicial
drop function if exists public.set_updated_at();

-- grant explicitos
grant select, insert, update on public.recibos to authenticated;
revoke insert, update, delete on public.recibos from anon;
revoke delete on public.recibos from authenticated;

-- criar_recibo deixa de calcular numero (o trigger cuida)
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
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_recibo public.recibos;
begin
  if v_user is null then
    raise exception 'não autenticado' using errcode = '28000';
  end if;

  insert into public.recibos
    (user_id, data, valor, descricao, paciente, cpf, protetico, dentista)
  values
    (v_user, p_data, p_valor, btrim(p_descricao), btrim(p_paciente),
     nullif(btrim(coalesce(p_cpf, '')), ''), btrim(p_protetico), btrim(p_dentista))
  returning * into v_recibo;

  return v_recibo;
end;
$$;

-- recarrega o cache do PostgREST para a view aparecer na API
notify pgrst, 'reload schema';