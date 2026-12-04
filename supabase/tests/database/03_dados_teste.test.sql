-- Confere que os dados de teste (supabase/seed.sql) estão como no contrato, seção 10.
-- Rodar com: npm run db:test (depois de npm run db:reset)

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(9);

select is(
  (select nome_fantasia from public.stores where slug = 'amigofiel'),
  'Pet Shop Amigo Fiel',
  'loja de teste existe'
);
select results_eq(
  $$ select pedido_minimo_cents, taxa_entrega_cents, parcelas_max
     from public.store_settings s join public.stores l on l.id = s.store_id
     where l.slug = 'amigofiel' $$,
  $$ values (3000, 600, 3) $$,
  'pedido mínimo R$ 30, entrega R$ 6 e cartão até 3x'
);
select ok(
  (select aceita_pix and aceita_cartao and aceita_na_loja and retirada_ativa
     from public.store_settings s join public.stores l on l.id = s.store_id
     where l.slug = 'amigofiel'),
  'Pix, cartão, pagar na loja e retirada ligados'
);
select is(
  (select count(*)::int from public.categories c join public.stores l on l.id = c.store_id where l.slug = 'amigofiel'),
  11,
  '11 categorias'
);
select is(
  (select count(*)::int from public.products p join public.stores l on l.id = p.store_id where l.slug = 'amigofiel'),
  27,
  '27 produtos'
);
select is(
  (select count(*)::int from public.products p join public.stores l on l.id = p.store_id
     where l.slug = 'amigofiel' and not p.disponivel and p.volta_texto is not null),
  1,
  'um produto esgotado com "volta em"'
);
select is(
  (select count(*)::int from public.products p join public.stores l on l.id = p.store_id
     where l.slug = 'amigofiel' and p.novo_desde is not null),
  2,
  'dois produtos novos'
);
select ok(
  (select count(*) from public.products p join public.stores l on l.id = p.store_id
     where l.slug = 'amigofiel' and p.foto_url is null) > 0,
  'alguns produtos sem foto'
);
select results_eq(
  $$ select r.papel::text from public.user_roles r join auth.users u on u.id = r.user_id
     where u.email like '%.local' order by r.papel $$,
  array['admin', 'dono', 'equipe'],
  'logins de teste: admin, dono e equipe'
);

select * from finish();
rollback;
