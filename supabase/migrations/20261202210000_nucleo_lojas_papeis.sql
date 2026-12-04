-- M1 · Fundação (tarefa #6)
-- Núcleo do banco: segmentos, configuração global da Jotta, perfis, papéis,
-- lojas e configurações da loja, com RLS.
--
-- Formatos: docs/CONTRATO-DADOS.md (seções 2 e 3). Nomes de tabela em inglês,
-- campos e valores fixos em português sem acento, dinheiro em centavos.

create extension if not exists postgis with schema extensions;

-- ---------------------------------------------------------------------------
-- Tipos fixos (enum)
-- ---------------------------------------------------------------------------

create type public.segmento as enum ('racao_pet');
create type public.status_loja as enum ('ativa', 'suspensa', 'cancelada');
create type public.papel as enum ('admin', 'dono', 'equipe');
create type public.taxa_entrega_modo as enum ('fixa', 'bairro');
create type public.quem_paga_taxa_cartao as enum ('loja', 'cliente');

-- ---------------------------------------------------------------------------
-- Função comum: atualizado_em
-- ---------------------------------------------------------------------------

create function public.tocar_atualizado_em()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.atualizado_em := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- segments: segmentos que o admin libera (só ração/pet no MVP)
-- ---------------------------------------------------------------------------

create table public.segments (
  codigo public.segmento primary key,
  nome text not null,
  ativo boolean not null default false,
  modulos jsonb not null default '{}'::jsonb
);

comment on table public.segments is
  'Segmentos de loja. O admin liga um segmento só quando o módulo dele estiver pronto.';

insert into public.segments (codigo, nome, ativo, modulos) values
  ('racao_pet', 'Ração e pet shop', true,
   '{"lembrete_recompra": true, "bloqueio_medicamento": true}'::jsonb);

-- ---------------------------------------------------------------------------
-- settings: configuração global da Jotta (uma linha só)
-- ---------------------------------------------------------------------------

create table public.settings (
  id boolean primary key default true check (id),
  taxa_conveniencia_cents integer not null default 199
    check (taxa_conveniencia_cents >= 0),
  atualizado_em timestamptz not null default now()
);

comment on table public.settings is
  'Configuração global, editável pelo admin. Sempre uma linha só (id = true).';
comment on column public.settings.taxa_conveniencia_cents is
  'Taxa de conveniência da Jotta por pedido. Copiada para orders no momento do pedido.';

insert into public.settings (id) values (true);

create trigger settings_atualizado_em
  before update on public.settings
  for each row execute function public.tocar_atualizado_em();

-- ---------------------------------------------------------------------------
-- profiles: dados de quem entra no sistema (lojista, equipe, admin)
-- O cliente da vitrine não tem conta no MVP.
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text,
  telefone text,
  email text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create trigger profiles_atualizado_em
  before update on public.profiles
  for each row execute function public.tocar_atualizado_em();

-- Cria o perfil sozinho quando alguém se cadastra no Supabase Auth.
create function public.criar_perfil_do_usuario()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nome, telefone, email)
  values (
    new.id,
    new.raw_user_meta_data ->> 'nome',
    new.phone,
    new.email
  );
  return new;
end;
$$;

create trigger ao_criar_usuario
  after insert on auth.users
  for each row execute function public.criar_perfil_do_usuario();

-- ---------------------------------------------------------------------------
-- stores (contrato, 3.1)
-- ---------------------------------------------------------------------------

create table public.stores (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) between 2 and 40),
  nome_fantasia text not null,
  razao_social text,
  cnpj text,
  endereco text,
  location extensions.geography(point, 4326),
  whatsapp text,
  logo_url text,
  segment public.segmento not null default 'racao_pet' references public.segments (codigo),
  status public.status_loja not null default 'ativa',
  delivery_aberto boolean not null default false,
  payment_account_id text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

comment on column public.stores.slug is 'Endereço da vitrine: /{slug}. Ex.: amigofiel';
comment on column public.stores.delivery_aberto is 'Botão "abrir/pausar delivery" do painel.';
comment on column public.stores.payment_account_id is
  'Conta da loja no gateway (Asaas). Não aparece para o público.';

create trigger stores_atualizado_em
  before update on public.stores
  for each row execute function public.tocar_atualizado_em();

-- ---------------------------------------------------------------------------
-- user_roles: uma pessoa pode ter mais de um papel (especificação v2, seção 3)
-- admin  = sócios da Jotta (store_id vazio)
-- dono   = proprietário da loja
-- equipe = funcionário da loja
-- ---------------------------------------------------------------------------

create table public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  papel public.papel not null,
  store_id uuid references public.stores (id) on delete cascade,
  criado_em timestamptz not null default now(),
  check ((papel = 'admin') = (store_id is null))
);

create unique index user_roles_unico
  on public.user_roles (user_id, papel, coalesce(store_id, '00000000-0000-0000-0000-000000000000'::uuid));
create index user_roles_store_id on public.user_roles (store_id);

-- ---------------------------------------------------------------------------
-- store_settings (contrato, 3.2): uma linha por loja, criada junto com a loja
-- ---------------------------------------------------------------------------

create table public.store_settings (
  store_id uuid primary key references public.stores (id) on delete cascade,
  horario jsonb not null default
    '{"dias": ["seg", "ter", "qua", "qui", "sex", "sab"], "abre": "08:00", "fecha": "18:00"}'::jsonb,
  pedido_minimo_cents integer not null default 0 check (pedido_minimo_cents >= 0),
  entrega_ativa boolean not null default true,
  retirada_ativa boolean not null default true,
  taxa_entrega_modo public.taxa_entrega_modo not null default 'fixa',
  taxa_entrega_cents integer not null default 0 check (taxa_entrega_cents >= 0),
  taxa_por_bairro jsonb not null default '[]'::jsonb,
  entrega_gratis_acima_cents integer not null default 0 check (entrega_gratis_acima_cents >= 0),
  aceita_pix boolean not null default true,
  aceita_cartao boolean not null default true,
  aceita_na_loja boolean not null default false,
  parcelas_max integer not null default 1 check (parcelas_max between 1 and 12),
  taxa_cartao_paga_por public.quem_paga_taxa_cartao not null default 'loja',
  sync_intervalo_min integer not null default 30 check (sync_intervalo_min in (15, 30, 60)),
  margem_estoque integer not null default 0 check (margem_estoque >= 0),
  busca_foto_automatica boolean not null default false,
  aviso_som boolean not null default true,
  aviso_push boolean not null default true,
  aviso_atendimento boolean not null default true,
  atualizado_em timestamptz not null default now()
);

create trigger store_settings_atualizado_em
  before update on public.store_settings
  for each row execute function public.tocar_atualizado_em();

create function public.criar_configuracao_da_loja()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.store_settings (store_id) values (new.id);
  return new;
end;
$$;

create trigger ao_criar_loja
  after insert on public.stores
  for each row execute function public.criar_configuracao_da_loja();

-- ---------------------------------------------------------------------------
-- Funções de acesso usadas nas regras de RLS
-- security definer para não cair em recursão no RLS de user_roles.
-- ---------------------------------------------------------------------------

create function public.eh_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid()) and papel = 'admin'
  );
$$;

-- A pessoa logada trabalha nesta loja (dono ou equipe)?
create function public.trabalha_na_loja(loja uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid())
      and store_id = loja
      and papel in ('dono', 'equipe')
  );
$$;

create function public.eh_dono_da_loja(loja uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid())
      and store_id = loja
      and papel = 'dono'
  );
$$;

revoke execute on function public.eh_admin() from public, anon;
revoke execute on function public.trabalha_na_loja(uuid) from public, anon;
revoke execute on function public.eh_dono_da_loja(uuid) from public, anon;
grant execute on function public.eh_admin() to authenticated;
grant execute on function public.trabalha_na_loja(uuid) to authenticated;
grant execute on function public.eh_dono_da_loja(uuid) to authenticated;

-- Funções internas de gatilho não são chamadas pela API.
revoke execute on function public.criar_perfil_do_usuario() from public, anon, authenticated;
revoke execute on function public.criar_configuracao_da_loja() from public, anon, authenticated;

-- O dono não pode mudar o que é da Jotta: slug, segmento, status e conta no gateway.
create function public.proteger_campos_da_loja()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Chamadas do servidor (service_role) e do próprio banco passam direto.
  if (select auth.role()) is distinct from 'authenticated' or public.eh_admin() then
    return new;
  end if;

  if new.slug is distinct from old.slug
     or new.segment is distinct from old.segment
     or new.status is distinct from old.status
     or new.payment_account_id is distinct from old.payment_account_id then
    raise exception 'Só o admin da Jotta pode mudar slug, segmento, status ou conta de pagamento da loja'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

create trigger stores_proteger_campos
  before update on public.stores
  for each row execute function public.proteger_campos_da_loja();

-- ---------------------------------------------------------------------------
-- Permissões e RLS
-- Primeiro tira tudo; depois libera só o que cada papel usa.
-- ---------------------------------------------------------------------------

revoke all on public.segments, public.settings, public.profiles, public.user_roles,
  public.stores, public.store_settings from anon, authenticated;

alter table public.segments enable row level security;
alter table public.settings enable row level security;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.stores enable row level security;
alter table public.store_settings enable row level security;

-- segments: todo mundo lê; só o admin muda.
grant select on public.segments to anon, authenticated;
grant insert, update on public.segments to authenticated;

create policy "segmentos: leitura publica" on public.segments
  for select to anon, authenticated using (true);
create policy "segmentos: admin muda" on public.segments
  for insert to authenticated with check ((select public.eh_admin()));
create policy "segmentos: admin atualiza" on public.segments
  for update to authenticated
  using ((select public.eh_admin())) with check ((select public.eh_admin()));

-- settings: todo mundo lê (a sacola mostra a taxa de conveniência); só o admin muda.
grant select on public.settings to anon, authenticated;
grant update on public.settings to authenticated;

create policy "config global: leitura publica" on public.settings
  for select to anon, authenticated using (true);
create policy "config global: admin atualiza" on public.settings
  for update to authenticated
  using ((select public.eh_admin())) with check ((select public.eh_admin()));

-- profiles: cada um vê e edita o seu; o admin vê todos.
grant select, update (nome, telefone) on public.profiles to authenticated;

create policy "perfil: ver o proprio ou admin" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()) or (select public.eh_admin()));
create policy "perfil: editar o proprio" on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- user_roles: cada um vê os seus papéis; o dono vê a equipe da loja;
-- só o admin dá ou tira papéis (no MVP).
grant select, insert, delete on public.user_roles to authenticated;

create policy "papeis: ver os proprios, da loja (dono) ou admin" on public.user_roles
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (store_id is not null and (select public.eh_dono_da_loja(store_id)))
    or (select public.eh_admin())
  );
create policy "papeis: admin da" on public.user_roles
  for insert to authenticated with check ((select public.eh_admin()));
create policy "papeis: admin tira" on public.user_roles
  for delete to authenticated using ((select public.eh_admin()));

-- stores: o público vê lojas ativas (sem a conta do gateway); quem trabalha
-- na loja vê a sua; o dono edita a sua (campos da Jotta protegidos pelo
-- gatilho acima); o admin cria e edita todas.
grant select (
  id, slug, nome_fantasia, razao_social, cnpj, endereco, location, whatsapp,
  logo_url, segment, status, delivery_aberto, criado_em, atualizado_em
) on public.stores to anon, authenticated;
-- payment_account_id fica de fora: só o servidor (service_role) lê, para
-- montar o split do pagamento.
grant insert, update on public.stores to authenticated;

create policy "lojas: publico ve as ativas" on public.stores
  for select to anon, authenticated using (status = 'ativa');
create policy "lojas: equipe ve a sua, admin ve todas" on public.stores
  for select to authenticated
  using ((select public.trabalha_na_loja(id)) or (select public.eh_admin()));
create policy "lojas: admin cria" on public.stores
  for insert to authenticated with check ((select public.eh_admin()));
create policy "lojas: dono ou admin edita" on public.stores
  for update to authenticated
  using ((select public.eh_dono_da_loja(id)) or (select public.eh_admin()))
  with check ((select public.eh_dono_da_loja(id)) or (select public.eh_admin()));

-- store_settings: o público lê as das lojas ativas (horário, entrega, formas
-- de pagamento); quem trabalha na loja lê; o dono e o admin editam.
grant select on public.store_settings to anon, authenticated;
grant update on public.store_settings to authenticated;

create policy "config loja: publico ve das lojas ativas" on public.store_settings
  for select to anon, authenticated
  using (exists (
    select 1 from public.stores s where s.id = store_id and s.status = 'ativa'
  ));
create policy "config loja: equipe ve a sua, admin ve todas" on public.store_settings
  for select to authenticated
  using ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "config loja: dono ou admin edita" on public.store_settings
  for update to authenticated
  using ((select public.eh_dono_da_loja(store_id)) or (select public.eh_admin()))
  with check ((select public.eh_dono_da_loja(store_id)) or (select public.eh_admin()));
