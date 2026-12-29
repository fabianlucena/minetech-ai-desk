create schema if not exists auth;

do $$ -- users table
begin
  create table if not exists auth.users(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    username varchar(64) not null,
    display_name varchar(128) not null,
    is_active boolean not null,
    can_login boolean not null,
    last_login_at timestamp null,
    email varchar(255) null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,

    constraint uk_auth_users_uuid unique (uuid),
    constraint uk_auth_users_username unique (username),
    constraint uk_auth_users_email unique (email)
  );

  if not exists (
    select 1
    from auth.users
    where username = 'system'
  ) then
    insert into auth.users (
      uuid,
      username, display_name,
      is_active, can_login, last_login_at,
      created_at, created_by_id, 
      updated_at, updated_by_id, 
      deleted_at, deleted_by_id
    )
    values (
      gen_random_uuid(),
      'system', 'System',
      true, true, null,
      now(), 1,
      now(), 1,
      null, null
    )
    on conflict (username) do nothing;
  end if;

  with sys as (select id from auth.users where username = 'system')
  update auth.users u
  set created_by_id = sys.id,
      updated_by_id = sys.id
  from sys
  where u.id = sys.id;
  
  if not exists (
    select 1
    from pg_constraint
    where conname = 'fk_auth_users_created_by_id'
  ) then
    alter table auth.users
      add constraint fk_auth_users_created_by_id
        foreign key (created_by_id)
        references auth.users(id)
        on delete restrict;
  end if;
  
  if not exists (
    select 1
    from pg_constraint
    where conname = 'fk_auth_users_updated_by_id'
  ) then
    alter table auth.users
      add constraint fk_auth_users_updated_by_id
        foreign key (updated_by_id)
        references auth.users(id)
        on delete restrict;
  end if;
  
  if not exists (
    select 1
    from pg_constraint
    where conname = 'fk_auth_users_deleted_by_id'
  ) then
    alter table auth.users
      add constraint fk_auth_users_deleted_by_id
        foreign key (deleted_by_id)
        references auth.users(id)
        on delete restrict;
  end if;
end $$;

-- user_passwords table
create table if not exists auth.user_passwords (
  id bigint not null primary key,

  password_hash varchar(256) not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  updated_at timestamp not null default now(),
  updated_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint uk_auth_users_passwords_id unique (id),

  constraint fk_auth_user_passwords_id
    foreign key (id) references auth.users(id) on delete restrict,

  constraint fk_auth_user_passwords_created_by_id
    foreign key (created_by_id) references auth.users(id) on delete restrict,

  constraint fk_auth_user_passwords_updated_by_id
    foreign key (updated_by_id) references auth.users(id) on delete restrict,

  constraint fk_auth_user_passwords_deleted_by_id
    foreign key (deleted_by_id) references auth.users(id) on delete restrict
);

do $$ -- Check system user
begin
  if not exists (select 1 from auth.users where username = 'system') then
    raise exception 'El usuario system no existe.';
  end if;
end $$;

do $$ -- Insert default admin user
begin
  if not exists (
    select 1
    from auth.users
    where username = 'admin'
  ) then
    insert into auth.users (
      uuid,
      username, display_name,
      is_active, can_login, last_login_at,
      created_at, created_by_id,
      updated_at, updated_by_id
    )
    values (
      gen_random_uuid(),
      'admin', 'Administrator',
      true, true, null,
      now(), 1,
      now(), 1
    )
    on conflict (username) do nothing;
  end if;
end $$;

-- Insert default admin user password (only if admin does not have password) 1234
insert into auth.user_passwords (
  id,
  password_hash,
  created_at, created_by_id,
  updated_at, updated_by_id,
  deleted_at, deleted_by_id
)
select admin.id, 
  '$argon2id$v=19$m=65536,t=3,p=1$hN9eEqA0ugalPrBh8RljeQ$zaQ96ZcE+UCW/BPWnpnf+2/ZKy6y0/RYo6skrg/KKH0',
  now(), system.id,
  now(), system.id,
  null, null
from auth.users admin, auth.users system
where admin.username = 'admin'
  and system.username = 'system'
on conflict (id) do nothing;

-- devices table
create table if not exists auth.devices (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),

  token varchar(64) not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  constraint uk_auth_devices_token unique (token),

  constraint uk_auth_devices_uuid unique (uuid),

  constraint fk_auth_devices_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict
);

-- sessions table
create table if not exists auth.sessions (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),

  authorization_token varchar(64) not null,
  expires_at timestamp not null,
  auto_login_token varchar(64) not null,
  last_used_at timestamp not null,
  closed_at timestamp null,

  user_id bigint not null,
  device_id bigint not null,
  data_json text null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  constraint uk_auth_sessions_authorization_token unique (authorization_token),

  constraint uk_auth_sessions_auto_login_token unique (auto_login_token),

  constraint uk_auth_sessions_uuid unique (uuid),

  constraint fk_auth_sessions_User foreign key (user_id)
    references auth.users(id) on delete restrict,
    
  constraint fk_auth_sessions_Device foreign key (device_id)
    references auth.devices(id) on delete restrict,

  constraint fk_auth_sessions_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict
);

-- roles table
create table if not exists auth.roles (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),

  name varchar(256) not null,
  title text null,
  description text null,
  is_asignable boolean not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  updated_at timestamp not null default now(),
  updated_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint uk_auth_roles_name unique (name),

  constraint uk_auth_roles_uuid unique (uuid),

  constraint fk_auth_roles_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_updated_by_id foreign key (updated_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_deleted_by_id foreign key (deleted_by_id)
    references auth.users(id) on delete restrict
);

-- Insert default admin role
insert into auth.roles (
  uuid,
  name, title, description,
  is_asignable,
  created_at, created_by_id,
  updated_at, updated_by_id,
  deleted_at, deleted_by_id
) select 
    gen_random_uuid(),
    r.name, r.title, r.description,
    true,
    now(), system.id,
    now(), system.id,
    null, null
  from auth.users system
  cross join (values
    ('admin', 'Administrador', 'Administrador de sistema con privilegios completos'),
    ('technician', 'Técnico', 'Técnico para atender solicitudes de clientes')
  ) as r(name, title, description)
  where system.username = 'system'
on conflict (name) do nothing;

-- roles_x_users table
create table if not exists auth.roles_x_users (
  role_id bigint not null,
  user_id bigint not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,
  
  updated_at timestamp not null,
  updated_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint pk_auth_roles_x_users primary key (role_id,user_id),

  constraint fk_auth_roles_x_users_role foreign key (role_id)
    references auth.roles(id) on delete restrict,

  constraint fk_auth_roles_x_users_User foreign key (user_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_x_users_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_x_users_updated_by_id foreign key (updated_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_x_users_deleted_by_id foreign key (deleted_by_id)
    references auth.users(id) on delete restrict
);

-- Insert default admin user's role
insert into auth.roles_x_users (
  role_id, user_id,
  created_at, created_by_id,
  updated_at, updated_by_id,
  deleted_at, deleted_by_id
) select 
    role_admin.id, user_admin.id,
    now(), user_system.id,
    now(), user_system.id,
    null, null
  from auth.roles role_admin,
    auth.users user_admin,
    auth.users user_system
  where role_admin.name = 'admin' 
    and user_admin.username = 'admin' 
    and user_system.username = 'system'
on conflict (role_id, user_id) do nothing;

-- roles_includes table
create table if not exists auth.roles_includes (
  role_id bigint not null,
  include_id bigint not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint pk_auth_roles_includes primary key (role_id,include_id),

  constraint fk_auth_roles_includes_role foreign key (role_id)
    references auth.roles(id) on delete restrict,

  constraint fk_auth_roles_includes_include foreign key (include_id)
    references auth.roles(id) on delete restrict,

  constraint fk_auth_roles_includes_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_roles_includes_deleted_by_id foreign key (deleted_by_id)
    references auth.users(id) on delete restrict
);

-- permissions table
create table if not exists auth.permissions (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),

  name varchar(255) not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint uk_auth_permissions_name unique (name),

  constraint fk_auth_permissions_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_permissions_deleted_by_id foreign key (deleted_by_id)
    references auth.users(id) on delete restrict
);

-- permissions_x_roles table
create table if not exists auth.permissions_x_roles (
  permission_id bigint not null,
  role_id bigint not null,

  created_at timestamp not null default now(),
  created_by_id bigint not null,

  deleted_at timestamp null,
  deleted_by_id bigint null,

  constraint pk_auth_permissions_x_roles primary key (permission_id,role_id),

  constraint fk_auth_permissions_x_roles_Permission foreign key (permission_id)
    references auth.permissions(id) on delete restrict,

  constraint fk_auth_permissions_x_roles_role foreign key (role_id)
    references auth.roles(id) on delete restrict,

  constraint fk_auth_permissions_x_roles_created_by_id foreign key (created_by_id)
    references auth.users(id) on delete restrict,

  constraint fk_auth_permissions_x_roles_deleted_by_id foreign key (deleted_by_id)
    references auth.users(id) on delete restrict
);

-- Insert permissions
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
    ('users.create'),('users.delete'),('users.update'),('users.list'),('users.read'),('users.restore'),
    ('technicians.create'),('technicians.delete'),('technicians.update'),('technicians.list'),('technicians.read'),('technicians.restore'),
    ('clients.create'),('clients.delete'),('clients.update'),('clients.list'),('clients.read'),('clients.restore'),
    ('requesters.create'),('requesters.delete'),('requesters.update'),('requesters.list'),('requesters.read'),('requesters.restore'),('requesters.ban'),('requesters.unban'),
    ('shifts.create'),('shifts.delete'),('shifts.update'),('shifts.list'),('shifts.read'),('shifts.restore'),
    ('settings.create'),('settings.delete'),('settings.update'),('settings.list'),('settings.read'),('settings.restore'),
    ('conversations.list'),('conversations.read'),('conversations.delete'),('conversations.restore'),('conversations.close'),('conversations.viewChat'),('conversations.chat'),
    ('conversationMessages.list'),('conversationMessages.read'),
    ('tickets.create'),('tickets.delete'),('tickets.update'),('tickets.list'),('tickets.read'),('tickets.restore'),
    ('ragDocuments.create'),('ragDocuments.delete'),('ragDocuments.update'),('ragDocuments.list'),('ragDocuments.read'),('ragDocuments.restore'),('ragDocuments.download'),('ragDocuments.reindex')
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
on conflict (permission_id, role_id) do nothing;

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
  join auth.roles r on r.name = 'technician'
  where p.name in(
    'conversations.list','conversations.read','conversations.chat','conversationMessages.read',
    'ragDocuments.create','ragDocuments.delete','ragDocuments.update','ragDocuments.list','ragDocuments.read','ragDocuments.restore','ragDocuments.download'
  )
on conflict (permission_id, role_id) do nothing;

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

---------------------------------------------------------------------------

-- Schema  ia_desk
create schema if not exists ia_desk;

-- Table settings
create table if not exists ia_desk.settings(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    key text not null,
    value jsonb null,
    description text null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_settings_uuid unique (uuid),
    constraint uk_ia_desk_settings_key unique (key),
    
    constraint fk_ia_desk_settings_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_settings_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_settings_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

insert into ia_desk.settings (created_by_id,updated_by_id,"key","description",value)
	values 
    (1,1,'failedAuthBlockedTime','Tiempo de bloqueo (hh:mm:ss) para un solicitante que falló en la autentificación','"1:00:00"'::jsonb),
    (1,1,'maxFailedAuthAttempts','Número máximo de intentos de autentificación permitidos al solicitante, antes de bloquearlo','3'::jsonb),
    (1,1,'authenticationExpirationDays','Tiempo (dd hh:mm:ss) en que un solicitante puede realizar consultas antes de solicitar su autentificación nuevamente','"60 00:00:00"'::jsonb)
on conflict ("key") do nothing;

-- Table technicians
create table if not exists ia_desk.technicians(
    id bigint primary key,
    uuid uuid not null default gen_random_uuid(),

    phone varchar(64) not null,
    is_active boolean not null,
    color varchar(10) null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
  
    constraint uk_ia_desk_technicians_id unique (id),
    constraint uk_ia_desk_technicians_uuid unique (uuid),
    
    constraint fk_ia_desk_technicians_user_id foreign key (id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_technicians_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_technicians_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_technicians_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

-- Table clients
create table if not exists ia_desk.clients(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    name varchar(128) not null,
    code varchar(128) not null,
    access_code varchar(64) not null,
    is_active boolean not null,
    status varchar(64) not null,
    next_ticket_number int default 1 not null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_clients_uuid unique (uuid),
    constraint uk_ia_desk_clients_name unique (name),
    constraint uk_ia_desk_clients_access_code unique (access_code),
    
    constraint fk_ia_desk_clients_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_clients_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_clients_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

-- Table requester
create table if not exists ia_desk.requesters(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),
    
    client_id bigint null,

    display_name varchar(128) null,
    phone varchar(64) not null,
    email varchar(64) null,
    type varchar(64) not null,

    banned_at timestamp null,
    banned_by_id bigint null,
    ban_reason text null,
    authenticated_at timestamp null,
    auth_state varchar(64) null,
    failed_auth_attempts int null,
    last_failed_auth_attempt_at timestamp null,
    authentication_expires_at timestamp null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_requesters_uuid unique (uuid),
    constraint uk_ia_desk_requesters_phone unique (phone),
    
    constraint fk_ia_desk_requesters_client_id foreign key (client_id)
      references ia_desk.clients(id) on delete restrict,
    
    constraint fk_ia_desk_requesters_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_requesters_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_requesters_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_requesters_banned_by_id foreign key (banned_by_id)
      references auth.users(id) on delete restrict
);

-- Table shifts
create table if not exists ia_desk.shifts(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),
    
    technician_id bigint not null,

    type varchar(64) not null,
    start timestamp not null,
    "end" timestamp not null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_shifts_uuid unique (uuid),
    
    constraint fk_ia_desk_shifts_technician_id foreign key (technician_id)
      references ia_desk.technicians(id) on delete restrict,
    
    constraint fk_ia_desk_shifts_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_shifts_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_shifts_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

-- Table conversations
create table if not exists ia_desk.conversations(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    created_at timestamp null,
    requester_id bigint not null,
    client_id bigint null,
    last_message_at timestamp null,

    closed_at timestamp null,
    closed_by_id bigint null,

    deleted_at timestamp null,
    deleted_by_id bigint null,

    constraint uk_ia_desk_conversations_uuid unique (uuid),
    
    constraint fk_ia_desk_conversations_requester_id foreign key (requester_id)
      references ia_desk.requesters(id) on delete restrict,
    
    constraint fk_ia_desk_conversations_client_id foreign key (client_id)
      references ia_desk.clients(id) on delete restrict,
    
    constraint fk_ia_desk_conversations_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_conversations_closed_by_id foreign key (closed_by_id)
      references auth.users(id) on delete restrict
);

-- Table conversation_messages
create table if not exists ia_desk.conversation_messages(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    created_at timestamp not null default now(),

    conversation_id bigint not null,
    "text" text null,
    media bytea null,
    external_message_id varchar(255) null,

    sender_type varchar(64) not null,
    sender_id bigint null,
    receiver_type varchar(64) null,
    receiver_id bigint null,

    received_at timestamp not null default now(),
    sent_at timestamp null,
    delivered_at timestamp null,
    read_at timestamp null,
    failed_at timestamp null,
    failure_reason text null,
    reply_to_id bigint NULL,

    updated_at timestamp null,
    updated_by_id bigint null,
    deleted_at timestamp null,
    deleted_by_id bigint null,

    constraint uk_ia_desk_conversation_messages_uuid unique (uuid),
    
    constraint fk_ia_desk_conversation_messages_conversation_id foreign key (conversation_id)
      references ia_desk.conversations(id) on delete restrict,

    constraint fk_ia_desk_conversation_messages_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,

    constraint fk_ia_desk_conversation_messages_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict,

    constraint fk_ia_desk_conversation_messages_reply_to_id foreign key (reply_to_id)
      references  ia_desk.conversation_messages(id)
);

-- Table tickets
create table if not exists ia_desk.tickets(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),
    
    code varchar(16) not null,
    conversation_id bigint null,
    client_id bigint null,
    requester_id bigint not null,
    technician_id bigint null,
    shift_id bigint null,
    status varchar(64) not null,
    parent_ticket_id bigint null,
    resolved_at timestamp null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_tickets_code unique (code),
    constraint uk_ia_desk_tickets_uuid unique (uuid),
    
    constraint fk_ia_desk_tickets_conversation_id foreign key (conversation_id)
      references ia_desk.conversations(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_client_id foreign key (client_id)
      references ia_desk.clients(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_requester_id foreign key (requester_id)
      references ia_desk.requesters(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_technician_id foreign key (technician_id)
      references ia_desk.technicians(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_shift_id foreign key (shift_id)
      references ia_desk.shifts(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_parent_ticket_id foreign key (parent_ticket_id)
      references ia_desk.tickets(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_tickets_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

-- Table technician_devices
create table if not exists ia_desk.technician_devices(
    id bigint generated always as identity primary key,
    uuid uuid not null default gen_random_uuid(),

    is_active boolean not null default true,
    technician_id bigint not null,
    device_id bigint not null,
    token text not null,
    type text not null,

    created_at timestamp not null default now(),
    created_by_id bigint not null,

    updated_at timestamp not null default now(),
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,
    
    constraint uk_ia_desk_technician_devices_uuid unique (uuid),
    constraint uk_ia_desk_technician_devices_token unique (token),
    
    constraint fk_ia_desk_technician_devices_technician_id foreign key (technician_id)
      references ia_desk.technicians(id) on delete restrict,
    
    constraint fk_ia_desk_technician_devices_device_id foreign key (device_id)
      references auth.devices(id) on delete restrict,
    
    constraint fk_ia_desk_technician_devices_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_technician_devices_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_technician_devices_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

create table if not exists ia_desk.rag_documents (
    id bigserial primary key,
    uuid uuid not null default gen_random_uuid(),

    is_active boolean not null,

    file_name varchar(255) not null,
    file_path text not null,
    mime_type varchar(100) not null,
    file_size bigint not null,
    checksum varchar(128) not null,
    status varchar(50) not null,
    error text null,

    created_at timestamp not null default current_timestamp,
    created_by_id bigint not null,

    updated_at timestamp not null default current_timestamp,
    updated_by_id bigint not null,

    deleted_at timestamp null,
    deleted_by_id bigint null,

    constraint uk_ia_desk_rag_documents_uuid unique (uuid),
    constraint uk_ia_desk_rag_documents_checksum unique (checksum),

    constraint fk_ia_desk_rag_documents_created_by_id foreign key (created_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_rag_documents_updated_by_id foreign key (updated_by_id)
      references auth.users(id) on delete restrict,
    
    constraint fk_ia_desk_rag_documents_deleted_by_id foreign key (deleted_by_id)
      references auth.users(id) on delete restrict
);

create index if not exists ix_ia_desk_rag_documents_status
  on ia_desk.rag_documents(status);

create extension if not exists vector;

create table if not exists ia_desk.rag_chunks (
    id bigserial primary key,
    uuid uuid not null default gen_random_uuid(),

    document_id bigint not null,
    index int not null,
    content text not null,
    embedding vector(768),
    metadata jsonb default '{}'::jsonb,

    created_at timestamp not null default current_timestamp,
    
    constraint fk_ia_desk_rag_chunks_document_id foreign key (document_id)
      references ia_desk.rag_documents(id) on delete cascade
);

create index if not exists ix_ia_desk_rag_chunks_embedding_hnsw
  on ia_desk.rag_chunks
  using hnsw (embedding vector_cosine_ops);

create index if not exists ix_ia_desk_rag_chunks_document_id
  on ia_desk.rag_chunks(document_id);