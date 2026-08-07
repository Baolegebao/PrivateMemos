alter table public.private_memos_snapshots
  drop constraint if exists private_memos_snapshots_user_id_fkey;

alter table public.private_memos_records
  drop constraint if exists private_memos_records_user_id_fkey;

create table if not exists public.private_memos_transfers (
  id uuid primary key default gen_random_uuid(),
  sync_id text not null,
  type text not null check (type in ('text', 'image', 'file')),
  title text not null default '',
  text_payload jsonb,
  storage_path text,
  file_name text,
  mime_type text,
  file_size bigint,
  device_id text,
  deleted boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.private_memos_transfers
  add column if not exists sync_id text;

do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'private_memos_transfers'
      and column_name = 'user_id'
  ) then
    update public.private_memos_transfers
    set sync_id = user_id::text
    where sync_id is null and user_id is not null;
  end if;
end;
$$;

alter table public.private_memos_transfers
  alter column sync_id set not null;

drop index if exists public.private_memos_records_user_updated_idx;
drop index if exists public.private_memos_records_user_entity_idx;
drop index if exists public.private_memos_transfers_user_created_idx;

create index if not exists private_memos_transfers_sync_created_idx
  on public.private_memos_transfers (sync_id, created_at desc);

alter table public.private_memos_snapshots
  drop column if exists user_id;

alter table public.private_memos_records
  drop column if exists user_id;

alter table public.private_memos_transfers
  drop column if exists user_id;

alter table public.private_memos_transfers enable row level security;

grant select, insert, update, delete on table public.private_memos_transfers to anon, authenticated;

drop policy if exists "private_memos_transfers_select_own" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_insert_own" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_update_own" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_delete_own" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_select_by_sync_id" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_insert_by_sync_id" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_update_by_sync_id" on public.private_memos_transfers;
drop policy if exists "private_memos_transfers_delete_by_sync_id" on public.private_memos_transfers;

create policy "private_memos_transfers_select_by_sync_id"
  on public.private_memos_transfers for select
  to anon, authenticated
  using (sync_id is not null);

create policy "private_memos_transfers_insert_by_sync_id"
  on public.private_memos_transfers for insert
  to anon, authenticated
  with check (sync_id is not null);

create policy "private_memos_transfers_update_by_sync_id"
  on public.private_memos_transfers for update
  to anon, authenticated
  using (sync_id is not null)
  with check (sync_id is not null);

create policy "private_memos_transfers_delete_by_sync_id"
  on public.private_memos_transfers for delete
  to anon, authenticated
  using (sync_id is not null);

create or replace function public.set_private_memos_snapshot_updated_at()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.set_private_memos_records_updated_at()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
