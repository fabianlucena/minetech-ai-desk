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


create table if not exists ia_desk.rag_chunks (
    id bigserial primary key,
    uuid uuid not null default gen_random_uuid(),

    document_id bigint not null,
    index int not null,
    content text not null,
    embedding vector(384),
    metadata jsonb default '{}'::jsonb,

    created_at timestamp not null default current_timestamp,
    
    constraint fk_ia_desk_rag_chunks_document_id foreign key (document_id)
      references ia_desk.rag_documents(id) on delete cascade
);

create index if not exists ix_ia_desk_rag_chunks_embedding_hnsw
  on ia_desk.rag_chunks
  using hnsw (embedding vector_cosine_ops);

create index if not exists ix_ia_desk_rag_chunks_document_id
  on ia_desk.rag_chunks (document_id);