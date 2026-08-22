-- NIL LAV: catálogo de versões oficiais e Storage privado para atualizações.
-- Aplicar somente no projeto cloud oficial depois de revisar em ambiente separado.
create table if not exists public.app_releases (
  id uuid primary key default gen_random_uuid(),
  platform text not null check (platform in ('windows', 'web')),
  channel text not null check (channel in ('stable', 'dev')),
  version text not null check (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?$'),
  build_number integer not null check (build_number > 0),
  artifact_path text not null check (char_length(artifact_path) between 1 and 500),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  mandatory boolean not null default false,
  release_notes text,
  min_supported_version text check (min_supported_version is null or min_supported_version ~ '^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?$'),
  published_at timestamptz not null default now(),
  is_active boolean not null default false,
  constraint app_releases_version_unique unique (platform, channel, version, build_number),
  constraint app_releases_artifact_unique unique (artifact_path)
);

create unique index if not exists app_releases_one_active_idx
  on public.app_releases (platform, channel) where is_active;
create index if not exists app_releases_lookup_idx
  on public.app_releases (platform, channel, is_active, published_at desc);

alter table public.app_releases enable row level security;

drop policy if exists app_releases_authorized_read on public.app_releases;
create policy app_releases_authorized_read on public.app_releases
for select to authenticated using (public.is_cash_book_user());

revoke all on table public.app_releases from anon, authenticated;
grant select on table public.app_releases to authenticated;
grant all on table public.app_releases to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('app-updates', 'app-updates', false, 262144000, array['application/vnd.microsoft.portable-executable', 'application/octet-stream'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists app_updates_authorized_download on storage.objects;
create policy app_updates_authorized_download on storage.objects
for select to authenticated
using (bucket_id = 'app-updates' and public.is_cash_book_user());

-- O cliente não recebe políticas de INSERT/UPDATE/DELETE. Upload e ativação
-- são feitos exclusivamente pelo script administrativo com Secret Key local.
