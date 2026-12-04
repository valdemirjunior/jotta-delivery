-- Testes do catálogo: disponibilidade calculada no banco e regras de acesso.
-- Rodar com: npm run db:test

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(16);

-- ---------------------------------------------------------------------------
-- Preparação (como superusuário)
-- ---------------------------------------------------------------------------

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000d1', 'dono.a@loja.test'),
  ('00000000-0000-0000-0000-0000000000e1', 'equipe.a@loja.test'),
  ('00000000-0000-0000-0000-0000000000d2', 'dono.b@loja.test');

insert into public.stores (id, slug, nome_fantasia, status) values
  ('00000000-0000-0000-0000-00000000aaaa', 'loja-a', 'Loja A', 'ativa'),
  ('00000000-0000-0000-0000-00000000bbbb', 'loja-b', 'Loja B', 'suspensa');

update public.store_settings set margem_estoque = 3
  where store_id = '00000000-0000-0000-0000-00000000aaaa';

insert into public.user_roles (user_id, papel, store_id) values
  ('00000000-0000-0000-0000-0000000000d1', 'dono', '00000000-0000-0000-0000-00000000aaaa'),
  ('00000000-0000-0000-0000-0000000000e1', 'equipe', '00000000-0000-0000-0000-00000000aaaa'),
  ('00000000-0000-0000-0000-0000000000d2', 'dono', '00000000-0000-0000-0000-00000000bbbb');

insert into public.categories (id, store_id, nome) values
  ('00000000-0000-0000-0000-0000000ca001', '00000000-0000-0000-0000-00000000aaaa', 'Ração'),
  ('00000000-0000-0000-0000-0000000cb001', '00000000-0000-0000-0000-00000000bbbb', 'Ração');

insert into public.products (id, store_id, category_id, nome, preco_cents, estoque_qtd, mostrar_no_delivery, disponivel) values
  ('00000000-0000-0000-0000-0000000da001', '00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000ca001', 'Com estoque', 1000, 10, true, false),
  ('00000000-0000-0000-0000-0000000da002', '00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000ca001', 'Na margem', 1000, 3, true, true),
  ('00000000-0000-0000-0000-0000000da003', '00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000ca001', 'Manual esgotado', 1000, null, true, false),
  ('00000000-0000-0000-0000-0000000da004', '00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000ca001', 'Escondido', 1000, 50, false, true),
  ('00000000-0000-0000-0000-0000000db001', '00000000-0000-0000-0000-00000000bbbb', '00000000-0000-0000-0000-0000000cb001', 'Da loja suspensa', 1000, 50, true, true);

-- ---------------------------------------------------------------------------
-- Disponibilidade calculada pelo banco
-- ---------------------------------------------------------------------------

select ok(
  (select disponivel from public.products where nome = 'Com estoque'),
  'estoque acima da margem: disponível, mesmo que a tela mande falso'
);
select ok(
  not (select disponivel from public.products where nome = 'Na margem'),
  'estoque igual à margem: sai da vitrine'
);
select ok(
  not (select disponivel from public.products where nome = 'Manual esgotado'),
  'sem estoque (manual): vale o que o lojista marcou'
);
select ok(
  not (select disponivel from public.products where nome = 'Escondido'),
  'produto escondido nunca fica disponível'
);

update public.store_settings set margem_estoque = 2
  where store_id = '00000000-0000-0000-0000-00000000aaaa';
select ok(
  (select disponivel from public.products where nome = 'Na margem'),
  'baixar a margem da loja recalcula os produtos'
);

select throws_ok(
  $$ insert into public.products (store_id, category_id, nome, preco_cents)
     values ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000cb001', 'x', 1) $$,
  '23503', null,
  'produto não pode usar categoria de outra loja'
);

create function pg_temp.entrar(usuario uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', usuario, 'role', 'authenticated')::text, true);
$$;

-- ---------------------------------------------------------------------------
-- Visitante da vitrine
-- ---------------------------------------------------------------------------

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';

select results_eq(
  $$ select nome from public.products where store_id in ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-00000000bbbb') order by nome $$,
  array['Com estoque', 'Manual esgotado', 'Na margem'],
  'visitante vê os produtos visíveis (inclusive esgotados) só das lojas ativas'
);
select is(
  (select count(*)::int from public.categories where store_id in ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-00000000bbbb')),
  1,
  'visitante vê as categorias só das lojas ativas'
);
select throws_ok(
  $$ update public.products set preco_cents = 1 $$,
  '42501', null,
  'visitante não muda produto'
);

-- ---------------------------------------------------------------------------
-- Equipe da loja A
-- ---------------------------------------------------------------------------

reset role;
select pg_temp.entrar('00000000-0000-0000-0000-0000000000e1');

select is(
  (select count(*)::int from public.products where store_id = '00000000-0000-0000-0000-00000000aaaa'),
  4,
  'equipe vê todos os produtos da loja, inclusive escondidos'
);
select lives_ok(
  $$ update public.products set mostrar_no_delivery = false where nome = 'Com estoque' $$,
  'equipe esconde produto'
);
delete from public.products where nome = 'Na margem';
select is(
  (select count(*)::int from public.products where nome = 'Na margem'),
  1,
  'equipe não apaga produto'
);
update public.products set preco_cents = 1 where nome = 'Da loja suspensa';

-- ---------------------------------------------------------------------------
-- Dono da loja A
-- ---------------------------------------------------------------------------

reset role;
select pg_temp.entrar('00000000-0000-0000-0000-0000000000d1');

delete from public.products where nome = 'Na margem';
select lives_ok(
  $$ insert into public.products (store_id, category_id, nome, preco_cents)
     values ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-0000000ca001', 'Novo manual', 2590) $$,
  'dono cadastra produto manual'
);
select throws_ok(
  $$ insert into public.products (store_id, nome, preco_cents)
     values ('00000000-0000-0000-0000-00000000bbbb', 'Intruso', 1) $$,
  '42501', null,
  'dono não cadastra produto em outra loja'
);

-- ---------------------------------------------------------------------------
-- Conferência final
-- ---------------------------------------------------------------------------

reset role;

select is(
  (select count(*)::int from public.products where nome = 'Na margem'),
  0,
  'dono apagou o produto'
);
select is(
  (select preco_cents from public.products where nome = 'Da loja suspensa'),
  1000,
  'equipe da loja A não mudou produto da loja B'
);

select * from finish();
rollback;
