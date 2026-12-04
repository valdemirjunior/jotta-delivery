-- Testes das regras de acesso (RLS) do núcleo: lojas, configurações e papéis.
-- Rodar com: npm run db:test

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(30);

-- ---------------------------------------------------------------------------
-- Preparação (como superusuário, sem RLS)
-- ---------------------------------------------------------------------------

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000a1', 'admin@jotta.test', '{"nome": "Admin"}'),
  ('00000000-0000-0000-0000-0000000000d1', 'dono.a@loja.test', '{"nome": "Dono A"}'),
  ('00000000-0000-0000-0000-0000000000e1', 'equipe.a@loja.test', '{"nome": "Equipe A"}'),
  ('00000000-0000-0000-0000-0000000000d2', 'dono.b@loja.test', '{"nome": "Dono B"}'),
  ('00000000-0000-0000-0000-0000000000f1', 'sem.papel@test', '{}');

insert into public.stores (id, slug, nome_fantasia, status, payment_account_id) values
  ('00000000-0000-0000-0000-00000000aaaa', 'loja-a', 'Loja A', 'ativa', 'conta-a'),
  ('00000000-0000-0000-0000-00000000bbbb', 'loja-b', 'Loja B', 'suspensa', 'conta-b');

insert into public.user_roles (user_id, papel, store_id) values
  ('00000000-0000-0000-0000-0000000000a1', 'admin', null),
  ('00000000-0000-0000-0000-0000000000d1', 'dono', '00000000-0000-0000-0000-00000000aaaa'),
  ('00000000-0000-0000-0000-0000000000e1', 'equipe', '00000000-0000-0000-0000-00000000aaaa'),
  ('00000000-0000-0000-0000-0000000000d2', 'dono', '00000000-0000-0000-0000-00000000bbbb');

select is(
  (select nome from public.profiles where id = '00000000-0000-0000-0000-0000000000d1'),
  'Dono A',
  'perfil é criado sozinho no cadastro, com o nome'
);
select is(
  (select count(*)::int from public.store_settings where store_id in ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-00000000bbbb')),
  2,
  'configuração da loja é criada junto com a loja'
);
select throws_ok(
  $$ insert into public.user_roles (user_id, papel, store_id)
     values ('00000000-0000-0000-0000-0000000000f1', 'dono', null) $$,
  '23514', null,
  'papel de loja exige store_id'
);

-- Ajuda: entrar como um usuário logado.
create function pg_temp.entrar(usuario uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', usuario, 'role', 'authenticated')::text, true);
$$;

-- ---------------------------------------------------------------------------
-- Visitante da vitrine (anon)
-- ---------------------------------------------------------------------------

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';

select results_eq(
  $$ select slug from public.stores where slug in ('loja-a', 'loja-b') order by slug $$,
  array['loja-a'],
  'visitante vê só as lojas ativas'
);
select throws_ok(
  $$ select payment_account_id from public.stores $$,
  '42501', null,
  'visitante não lê a conta do gateway da loja'
);
select is(
  (select taxa_conveniencia_cents from public.settings),
  199,
  'visitante lê a taxa de conveniência (R$ 1,99)'
);
select is(
  (select count(*)::int from public.store_settings where store_id in ('00000000-0000-0000-0000-00000000aaaa', '00000000-0000-0000-0000-00000000bbbb')),
  1,
  'visitante lê a configuração só das lojas ativas'
);
select is(
  (select count(*)::int from public.segments where ativo),
  1,
  'visitante lê os segmentos'
);
select throws_ok(
  $$ insert into public.stores (slug, nome_fantasia) values ('nova', 'Nova') $$,
  '42501', null,
  'visitante não cria loja'
);
select throws_ok(
  $$ select * from public.user_roles $$,
  '42501', null,
  'visitante não vê papéis'
);

-- ---------------------------------------------------------------------------
-- Dono da loja A
-- ---------------------------------------------------------------------------

reset role;
select pg_temp.entrar('00000000-0000-0000-0000-0000000000d1');

select ok(not public.eh_admin(), 'dono não é admin');
select ok(public.trabalha_na_loja('00000000-0000-0000-0000-00000000aaaa'), 'dono trabalha na loja A');

update public.stores set delivery_aberto = true
  where id = '00000000-0000-0000-0000-00000000aaaa';
update public.store_settings set pedido_minimo_cents = 3000
  where store_id = '00000000-0000-0000-0000-00000000aaaa';

select throws_ok(
  $$ update public.stores set slug = 'outro' where id = '00000000-0000-0000-0000-00000000aaaa' $$,
  '42501', null,
  'dono não muda o slug'
);
select throws_ok(
  $$ update public.stores set status = 'cancelada' where id = '00000000-0000-0000-0000-00000000aaaa' $$,
  '42501', null,
  'dono não muda o status'
);
select throws_ok(
  $$ update public.stores set payment_account_id = 'x' where id = '00000000-0000-0000-0000-00000000aaaa' $$,
  '42501', null,
  'dono não muda a conta do gateway'
);

-- Loja B está suspensa e não é dele: nem vê, nem muda.
select is(
  (select count(*)::int from public.stores where id = '00000000-0000-0000-0000-00000000bbbb'),
  0,
  'dono não vê loja suspensa de outro'
);
update public.store_settings set pedido_minimo_cents = 1
  where store_id = '00000000-0000-0000-0000-00000000bbbb';

select is(
  (select count(*)::int from public.user_roles),
  2,
  'dono vê os papéis da loja dele (ele e a equipe)'
);
select throws_ok(
  $$ insert into public.user_roles (user_id, papel) values ('00000000-0000-0000-0000-0000000000d1', 'admin') $$,
  '42501', null,
  'dono não se dá papel de admin'
);
-- Sem permissão, a mudança da taxa simplesmente não acontece (conferido no fim).
update public.settings set taxa_conveniencia_cents = 0;

-- ---------------------------------------------------------------------------
-- Equipe da loja A
-- ---------------------------------------------------------------------------

reset role;
select pg_temp.entrar('00000000-0000-0000-0000-0000000000e1');

select is(
  (select count(*)::int from public.store_settings where store_id = '00000000-0000-0000-0000-00000000aaaa'),
  1,
  'equipe vê a configuração da loja'
);
update public.store_settings set pedido_minimo_cents = 1
  where store_id = '00000000-0000-0000-0000-00000000aaaa';
select is(
  (select count(*)::int from public.user_roles),
  1,
  'equipe vê só o próprio papel'
);

-- ---------------------------------------------------------------------------
-- Admin da Jotta
-- ---------------------------------------------------------------------------

reset role;
select pg_temp.entrar('00000000-0000-0000-0000-0000000000a1');

select ok(public.eh_admin(), 'admin é admin');
select is(
  (select count(*)::int from public.stores where slug in ('loja-a', 'loja-b')),
  2,
  'admin vê todas as lojas, inclusive suspensas'
);
select lives_ok(
  $$ insert into public.stores (slug, nome_fantasia) values ('loja-c', 'Loja C') $$,
  'admin cria loja'
);
select lives_ok(
  $$ update public.stores set status = 'ativa' where id = '00000000-0000-0000-0000-00000000bbbb' $$,
  'admin muda o status da loja'
);
update public.settings set taxa_conveniencia_cents = 249;
select lives_ok(
  $$ insert into public.user_roles (user_id, papel, store_id)
     values ('00000000-0000-0000-0000-0000000000f1', 'equipe', '00000000-0000-0000-0000-00000000aaaa') $$,
  'admin dá papel de equipe'
);

-- ---------------------------------------------------------------------------
-- Conferência final (como superusuário)
-- ---------------------------------------------------------------------------

reset role;

select ok(
  (select delivery_aberto from public.stores where id = '00000000-0000-0000-0000-00000000aaaa'),
  'dono abriu o delivery da loja dele'
);
select is(
  (select pedido_minimo_cents from public.store_settings where store_id = '00000000-0000-0000-0000-00000000aaaa'),
  3000,
  'dono mudou o pedido mínimo; a equipe não conseguiu mudar'
);
select is(
  (select pedido_minimo_cents from public.store_settings where store_id = '00000000-0000-0000-0000-00000000bbbb'),
  0,
  'dono A não mudou a configuração da loja B'
);
select is(
  (select taxa_conveniencia_cents from public.settings),
  249,
  'só o admin mudou a taxa de conveniência'
);
select is(
  (select count(*)::int from public.store_settings
     where store_id = (select id from public.stores where slug = 'loja-c')),
  1,
  'loja criada pelo admin já nasce com configuração'
);

select * from finish();
rollback;
