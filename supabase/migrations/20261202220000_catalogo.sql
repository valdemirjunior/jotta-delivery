-- M1/M2 · Catálogo (tarefas #6 e #8)
-- categories e products como no contrato de dados (seções 4.1 e 4.2).
-- Entram agora para os dados de teste da vitrine (#9). O conector, a
-- sincronização e o log (inventory_sync_log) vêm no M2.

create type public.foto_origem as enum ('sistema', 'propria', 'achada', 'nenhuma');
create type public.origem_produto as enum ('api', 'arquivo', 'manual');

-- ---------------------------------------------------------------------------
-- categories (contrato, 4.1)
-- ---------------------------------------------------------------------------

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores (id) on delete cascade,
  nome text not null,
  grupo text,
  ordem integer not null default 0,
  external_id text
);

comment on column public.categories.grupo is
  'Agrupa no menu lateral. Ex.: Cães, Gatos, Mais categorias. Opcional.';

create index categories_store_id on public.categories (store_id, ordem);
create unique index categories_external_id
  on public.categories (store_id, external_id) where external_id is not null;

-- ---------------------------------------------------------------------------
-- products (contrato, 4.2)
-- ---------------------------------------------------------------------------

create table public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  external_id text,
  gtin text,
  nome text not null,
  marca text,
  descricao text,
  preco_cents integer not null check (preco_cents >= 0),
  estoque_qtd numeric,
  estoque_atualizado_em timestamptz,
  mostrar_no_delivery boolean not null default true,
  disponivel boolean not null default true,
  volta_em timestamptz,
  volta_texto text,
  foto_url text,
  foto_origem public.foto_origem not null default 'nenhuma',
  foto_sugerida_url text,
  novo_desde timestamptz,
  source public.origem_produto not null default 'manual',
  atributos_segmento jsonb not null default '{}'::jsonb,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

comment on column public.products.estoque_qtd is
  'Quantidade vinda do sistema da loja. Nulo no nível manual.';
comment on column public.products.disponivel is
  'Calculado pelo banco. Com estoque: mostrar_no_delivery e estoque acima da margem da loja. '
  'Sem estoque (nível manual): o que o lojista marcar, e sempre falso se o produto estiver escondido.';
comment on column public.products.foto_sugerida_url is
  'Sugestão de foto ainda não confirmada pelo lojista. Nunca aparece na vitrine.';

create index products_store_categoria on public.products (store_id, category_id);
create unique index products_external_id
  on public.products (store_id, external_id) where external_id is not null;

create trigger products_atualizado_em
  before update on public.products
  for each row execute function public.tocar_atualizado_em();

-- A categoria do produto precisa ser da mesma loja.
create function public.conferir_categoria_do_produto()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.category_id is not null and not exists (
    select 1 from public.categories c
    where c.id = new.category_id and c.store_id = new.store_id
  ) then
    raise exception 'A categoria não é desta loja' using errcode = '23503';
  end if;
  return new;
end;
$$;

create trigger products_conferir_categoria
  before insert or update of category_id, store_id on public.products
  for each row execute function public.conferir_categoria_do_produto();

-- disponivel: calculado aqui, nunca na tela (regra 3 do plano do backend).
create function public.calcular_disponivel()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  margem integer;
begin
  if not new.mostrar_no_delivery then
    new.disponivel := false;
  elsif new.estoque_qtd is not null then
    select s.margem_estoque into margem
    from public.store_settings s where s.store_id = new.store_id;
    new.disponivel := new.estoque_qtd > coalesce(margem, 0);
  end if;
  -- Estoque nulo (nível manual): fica o que o lojista marcou.
  return new;
end;
$$;

create trigger products_calcular_disponivel
  before insert or update on public.products
  for each row execute function public.calcular_disponivel();

-- Quando a loja muda a margem de segurança, recalcula os produtos com estoque.
create function public.recalcular_disponivel_da_loja()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.margem_estoque is distinct from old.margem_estoque then
    update public.products
      set disponivel = disponivel  -- o gatilho calcular_disponivel recalcula
      where store_id = new.store_id and estoque_qtd is not null;
  end if;
  return new;
end;
$$;

create trigger store_settings_recalcular_disponivel
  after update of margem_estoque on public.store_settings
  for each row execute function public.recalcular_disponivel_da_loja();

revoke execute on function public.recalcular_disponivel_da_loja() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Permissões e RLS
-- Vitrine: vê categorias e produtos visíveis das lojas ativas (inclusive
-- esgotados, que aparecem com "volta em").
-- Equipe: vê tudo da sua loja, cadastra e edita (esconder, foto, preço no
-- nível manual). Dono e admin também apagam.
-- ---------------------------------------------------------------------------

revoke all on public.categories, public.products from anon, authenticated;

alter table public.categories enable row level security;
alter table public.products enable row level security;

grant select on public.categories, public.products to anon, authenticated;
grant insert, update, delete on public.categories, public.products to authenticated;

create policy "categorias: publico ve das lojas ativas" on public.categories
  for select to anon, authenticated
  using (exists (
    select 1 from public.stores s where s.id = store_id and s.status = 'ativa'
  ));
create policy "categorias: equipe ve a sua, admin ve todas" on public.categories
  for select to authenticated
  using ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "categorias: equipe cria" on public.categories
  for insert to authenticated
  with check ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "categorias: equipe edita" on public.categories
  for update to authenticated
  using ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()))
  with check ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "categorias: dono apaga" on public.categories
  for delete to authenticated
  using ((select public.eh_dono_da_loja(store_id)) or (select public.eh_admin()));

create policy "produtos: publico ve os visiveis das lojas ativas" on public.products
  for select to anon, authenticated
  using (
    mostrar_no_delivery
    and exists (
      select 1 from public.stores s where s.id = store_id and s.status = 'ativa'
    )
  );
create policy "produtos: equipe ve a sua, admin ve todas" on public.products
  for select to authenticated
  using ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "produtos: equipe cria" on public.products
  for insert to authenticated
  with check ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "produtos: equipe edita" on public.products
  for update to authenticated
  using ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()))
  with check ((select public.trabalha_na_loja(store_id)) or (select public.eh_admin()));
create policy "produtos: dono apaga" on public.products
  for delete to authenticated
  using ((select public.eh_dono_da_loja(store_id)) or (select public.eh_admin()));
