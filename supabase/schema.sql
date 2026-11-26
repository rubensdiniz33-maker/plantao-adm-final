-- Plantão ADM — esquema do Supabase (já aplicado ao projeto "plantao-adm"). Tabelas sem acesso direto; tudo passa por funções com código do hospital.
create table public.workspaces (id uuid primary key default gen_random_uuid(), name text not null, code_hash text not null unique, created_at timestamptz not null default now());
create table public.shifts (workspace_id uuid not null references public.workspaces(id) on delete cascade, id text not null, data jsonb not null, updated_at timestamptz not null default now(), primary key (workspace_id, id));
create index shifts_recent_idx on public.shifts (workspace_id, updated_at desc);
alter table public.workspaces enable row level security;
alter table public.shifts enable row level security;
revoke all on public.workspaces, public.shifts from anon, authenticated;
-- Funções: _plantao_ws (valida o código), plantao_check, plantao_push (último a gravar vence, por updatedAt), plantao_recent.
-- Novo código: insert into public.workspaces (name, code_hash) values ('Nome', encode(sha256(convert_to(upper('HC-XXXXXXXX'), 'utf8')), 'hex'));
-- Trocar o código: update public.workspaces set code_hash = encode(sha256(convert_to(upper('NOVO-CODIGO'), 'utf8')), 'hex') where name = '...';
-- v2.6.0: chave do ADM e formulário compartilhado
-- alter table public.workspaces add column admin_hash text unique, add column form_config jsonb not null default '{"version":1,"sectors":{}}';
-- Funções: _plantao_admin_ws, plantao_admin_check(p_admin), plantao_formconfig_get(p_code), plantao_formconfig_set(p_admin, p_config).
-- Trocar a chave do ADM: update public.workspaces set admin_hash = encode(sha256(convert_to(upper('ADM-NOVACHAVE'), 'utf8')), 'hex');
-- v2.8.0: tabelas auth_attempts (limite de tentativas) e members (identificação: workspace_id, device_id, full_name, display_name).
-- Funções novas/atualizadas: plantao_register(p_code, p_device, p_full, p_display); _plantao_ws/_plantao_admin_ws devolvem NULL em código inválido e bloqueiam após 60 falhas/10 min.
-- plantao_push: data limitada a now()+5min, teto de 500 plantões por grupo, 300 KB por plantão.
