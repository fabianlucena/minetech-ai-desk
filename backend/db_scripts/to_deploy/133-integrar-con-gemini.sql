insert into auth.permissions (
  uuid,
  name,
  created_at, created_by_id,
  deleted_at, deleted_by_id
) select 
    gen_random_uuid(),
    p.name,
    now(), system.id,
    null, null
  from (values
    ('ragDocuments.reindex')
  ) as p(name)
  join auth.users system on system.username = 'system'
on conflict (name) do nothing;

insert into auth.permissions_x_roles (
  permission_id, role_id,
  created_at, created_by_id,
  deleted_at, deleted_by_id
) select
    p.id, r.id,
    now(), system.id,
    null, null
  from auth.permissions p
  join auth.users system on system.username = 'system'
  join auth.roles r on r.name = 'admin'
  where p.name in(
    'ragDocuments.reindex'
  )
on conflict (permission_id, role_id) do nothing;

do $$
declare
  v_type text;
  v_typmod int;
begin
  select format_type(a.atttypid, a.atttypmod), a.atttypmod
  into v_type, v_typmod
  from pg_attribute a
  join pg_class c on c.oid = a.attrelid
  join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'ia_desk'
    and c.relname = 'rag_chunks'
    and a.attname = 'embedding'
    and a.attnum > 0
    and not a.attisdropped;

  if v_typmod = 768 then
    return;
  end if;

  drop index if exists ia_desk.ix_ia_desk_rag_chunks_embedding_hnsw;

  truncate table ia_desk.rag_chunks;

  alter table ia_desk.rag_chunks
    alter column embedding type public.vector(768);

  create index ix_ia_desk_rag_chunks_embedding_hnsw
    on ia_desk.rag_chunks
    using hnsw (embedding vector_cosine_ops);
end
$$;

update ia_desk.rag_documents
  set status='pending'
  where 1=1;
