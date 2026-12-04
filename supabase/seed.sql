-- Dados de teste: Pet Shop Amigo Fiel (contrato de dados, seção 10).
-- Roda sozinho no "npm run db:reset" (só no banco local; nunca em produção).
--
-- Logins de teste (senha de todos: jotta-teste-123):
--   admin@jotta.local         admin da Jotta
--   dono@amigofiel.local      dono da loja
--   equipe@amigofiel.local    equipe da loja
--
-- Cupons e pedidos de exemplo entram junto com as tabelas deles (M3).

-- ---------------------------------------------------------------------------
-- Usuários de teste
-- ---------------------------------------------------------------------------

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
select
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
  extensions.crypt('jotta-teste-123', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}'::jsonb,
  jsonb_build_object('nome', u.nome), now(), now(), '', '', '', ''
from (values
  ('00000000-0000-4000-a000-0000000000a1'::uuid, 'admin@jotta.local', 'Admin Jotta'),
  ('00000000-0000-4000-a000-0000000000d1'::uuid, 'dono@amigofiel.local', 'Dono Amigo Fiel'),
  ('00000000-0000-4000-a000-0000000000e1'::uuid, 'equipe@amigofiel.local', 'Equipe Amigo Fiel')
) as u (id, email, nome);

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
  'email', now(), now(), now()
from auth.users u
where u.email in ('admin@jotta.local', 'dono@amigofiel.local', 'equipe@amigofiel.local');

-- ---------------------------------------------------------------------------
-- Loja e configuração
-- ---------------------------------------------------------------------------

insert into public.stores (id, slug, nome_fantasia, razao_social, endereco, whatsapp, segment, status, delivery_aberto)
values ('00000000-0000-4000-a000-00000000a001', 'amigofiel', 'Pet Shop Amigo Fiel', 'Amigo Fiel Comércio de Rações Ltda (fictícia)',
  'Rua Exemplo, 123 · Centro', '5500000000000', 'racao_pet', 'ativa', true);

-- A linha de store_settings nasce com a loja; aqui só ajustamos os valores.
update public.store_settings set
  horario = '{"dias": ["seg", "ter", "qua", "qui", "sex", "sab"], "abre": "08:00", "fecha": "19:00"}'::jsonb,
  pedido_minimo_cents = 3000,
  entrega_ativa = true,
  retirada_ativa = true,
  taxa_entrega_modo = 'fixa',
  taxa_entrega_cents = 600,
  entrega_gratis_acima_cents = 0,
  aceita_pix = true,
  aceita_cartao = true,
  aceita_na_loja = true,
  parcelas_max = 3,
  taxa_cartao_paga_por = 'loja',
  sync_intervalo_min = 30,
  margem_estoque = 2,
  busca_foto_automatica = true
where store_id = '00000000-0000-4000-a000-00000000a001';

insert into public.user_roles (user_id, papel, store_id) values
  ('00000000-0000-4000-a000-0000000000a1', 'admin', null),
  ('00000000-0000-4000-a000-0000000000d1', 'dono', '00000000-0000-4000-a000-00000000a001'),
  ('00000000-0000-4000-a000-0000000000e1', 'equipe', '00000000-0000-4000-a000-00000000a001');

-- ---------------------------------------------------------------------------
-- Catálogo (produtos do protótipo; "Ração premium gatos adultos 3 kg" esgotada,
-- "Areia higiênica" e "Bebedouro automático" novos, três sem foto)
-- ---------------------------------------------------------------------------

insert into public.categories (id, store_id, nome, grupo, ordem, external_id) values
  ('00000000-0000-4000-a000-0000000c0001', '00000000-0000-4000-a000-00000000a001', 'Ração', 'Cães', 1, 'CAT-CAES-RACAO'),
  ('00000000-0000-4000-a000-0000000c0002', '00000000-0000-4000-a000-00000000a001', 'Ração premium', 'Cães', 2, 'CAT-CAES-PREMIUM'),
  ('00000000-0000-4000-a000-0000000c0003', '00000000-0000-4000-a000-00000000a001', 'Petiscos', 'Cães', 3, 'CAT-CAES-PETISCOS'),
  ('00000000-0000-4000-a000-0000000c0004', '00000000-0000-4000-a000-00000000a001', 'Ração', 'Gatos', 4, 'CAT-GATOS-RACAO'),
  ('00000000-0000-4000-a000-0000000c0005', '00000000-0000-4000-a000-00000000a001', 'Ração premium', 'Gatos', 5, 'CAT-GATOS-PREMIUM'),
  ('00000000-0000-4000-a000-0000000c0006', '00000000-0000-4000-a000-00000000a001', 'Areia', 'Gatos', 6, 'CAT-GATOS-AREIA'),
  ('00000000-0000-4000-a000-0000000c0007', '00000000-0000-4000-a000-00000000a001', 'Saúde e higiene', 'Mais categorias', 7, 'CAT-SAUDE'),
  ('00000000-0000-4000-a000-0000000c0008', '00000000-0000-4000-a000-00000000a001', 'Brinquedos', 'Mais categorias', 8, 'CAT-BRINQUEDOS'),
  ('00000000-0000-4000-a000-0000000c0009', '00000000-0000-4000-a000-00000000a001', 'Roupas', 'Mais categorias', 9, 'CAT-ROUPAS'),
  ('00000000-0000-4000-a000-0000000c0010', '00000000-0000-4000-a000-00000000a001', 'Artigos p/ pet', 'Mais categorias', 10, 'CAT-ARTIGOS'),
  ('00000000-0000-4000-a000-0000000c0011', '00000000-0000-4000-a000-00000000a001', 'Outras categorias', 'Mais categorias', 11, 'CAT-OUTRAS');

insert into public.products (id, store_id, category_id, external_id, nome, marca, preco_cents, estoque_qtd, estoque_atualizado_em, volta_em, volta_texto, foto_url, foto_origem, novo_desde, source, atributos_segmento) values
  ('00000000-0000-4000-a000-0000000d0001', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0001', 'Ração cães adultos 15 kg', 'Marca A', 18990, 5, now(), null, null, '/dados-teste/produtos/01.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 15000}'),
  ('00000000-0000-4000-a000-0000000d0002', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0004', 'AF-0002', 'Ração gatos castrados 10 kg', 'Marca B', 16490, 12, now(), null, null, '/dados-teste/produtos/02.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 10000}'),
  ('00000000-0000-4000-a000-0000000d0003', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0003', 'Saco 20 kg cães adultos', 'Marca A', 21990, 19, now(), null, null, '/dados-teste/produtos/03.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 20000}'),
  ('00000000-0000-4000-a000-0000000d0004', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0004', 'Saco 9 kg raças pequenas', 'Marca A', 11990, 26, now(), null, null, '/dados-teste/produtos/04.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 9000}'),
  ('00000000-0000-4000-a000-0000000d0005', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0005', 'Saco 3 kg cães adultos', 'Marca A', 4490, 33, now(), null, null, '/dados-teste/produtos/05.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 3000}'),
  ('00000000-0000-4000-a000-0000000d0006', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0006', 'Saco 15 kg cães filhotes', 'Marca B', 19990, 40, now(), null, null, '/dados-teste/produtos/06.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 15000}'),
  ('00000000-0000-4000-a000-0000000d0007', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0007', 'Saco 5 kg premium', 'Marca B', 8990, 7, now(), null, null, '/dados-teste/produtos/07.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 5000}'),
  ('00000000-0000-4000-a000-0000000d0008', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0008', 'Saco 1 kg cães filhotes', 'Marca B', 1990, 14, now(), null, null, '/dados-teste/produtos/08.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 1000}'),
  ('00000000-0000-4000-a000-0000000d0009', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0009', 'Saco 10 kg cães sênior', 'Marca C', 13990, 21, now(), null, null, '/dados-teste/produtos/09.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 10000}'),
  ('00000000-0000-4000-a000-0000000d0010', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0010', 'Saco 15 kg cães adultos', 'Marca C', 15990, 28, now(), null, null, '/dados-teste/produtos/10.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 15000}'),
  ('00000000-0000-4000-a000-0000000d0011', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0011', 'Saco 2 kg raças pequenas', 'Marca C', 3290, 35, now(), null, null, '/dados-teste/produtos/11.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 2000}'),
  ('00000000-0000-4000-a000-0000000d0012', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0001', 'AF-0012', 'Ração filhotes 3 kg', 'Marca C', 5990, 42, now(), null, null, '/dados-teste/produtos/12.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 3000}'),
  ('00000000-0000-4000-a000-0000000d0013', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0002', 'AF-0013', 'Ração premium cães raças pequenas 7,5 kg', 'Marca A', 21990, 9, now(), null, null, '/dados-teste/produtos/13.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 7500}'),
  ('00000000-0000-4000-a000-0000000d0014', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0003', 'AF-0014', 'Petisco bifinho para cães 500 g', 'Marca B', 1890, 16, now(), null, null, '/dados-teste/produtos/14.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 500}'),
  ('00000000-0000-4000-a000-0000000d0015', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0004', 'AF-0015', 'Sachê para gatos 85 g', 'Marca C', 349, 23, now(), null, null, null, 'nenhuma', null, 'api', '{"peso_embalagem_g": 85}'),
  ('00000000-0000-4000-a000-0000000d0016', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0005', 'AF-0016', 'Ração premium gatos adultos 3 kg', 'Marca A', 12990, 0, now(), ((date_trunc('day', now() at time zone 'America/Sao_Paulo') + interval '1 day 10 hours') at time zone 'America/Sao_Paulo'), 'volta amanhã às 10h', '/dados-teste/produtos/16.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 3000}'),
  ('00000000-0000-4000-a000-0000000d0017', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0006', 'AF-0017', 'Areia higiênica para gatos 4 kg', 'Marca B', 2490, 37, now(), null, null, '/dados-teste/produtos/17.svg', 'sistema', now() - interval '1 day', 'api', '{"peso_embalagem_g": 4000}'),
  ('00000000-0000-4000-a000-0000000d0018', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0004', 'AF-0018', 'Saco 20 kg gatos adultos', 'Marca B', 9900, 44, now(), null, null, '/dados-teste/produtos/18.svg', 'sistema', null, 'api', '{"peso_embalagem_g": 20000}'),
  ('00000000-0000-4000-a000-0000000d0019', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0007', 'AF-0019', 'Shampoo para cães 500 ml', 'Marca C', 3990, 11, now(), null, null, '/dados-teste/produtos/19.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0020', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0007', 'AF-0020', 'Coleira antipulgas cães médios', 'Marca B', 7990, 18, now(), null, null, '/dados-teste/produtos/20.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0021', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0007', 'AF-0021', 'Shampoo neutro para pets 500 ml', 'Marca C', 2790, 25, now(), null, null, '/dados-teste/produtos/21.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0022', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0008', 'AF-0022', 'Bolinha de borracha', 'Marca A', 1290, 32, now(), null, null, null, 'nenhuma', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0023', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0009', 'AF-0023', 'Roupinha de frio para cães P', 'Marca B', 3990, 39, now(), null, null, '/dados-teste/produtos/23.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0024', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0010', 'AF-0024', 'Comedouro inox', 'Marca C', 2990, 6, now(), null, null, '/dados-teste/produtos/24.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0025', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0010', 'AF-0025', 'Tapete higiênico 30 unidades', 'Marca A', 5490, 13, now(), null, null, '/dados-teste/produtos/25.svg', 'sistema', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0026', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0011', 'AF-0026', 'Gaiola para pássaros média', 'Marca B', 14990, 20, now(), null, null, null, 'nenhuma', null, 'api', '{}'),
  ('00000000-0000-4000-a000-0000000d0027', '00000000-0000-4000-a000-00000000a001', '00000000-0000-4000-a000-0000000c0010', 'AF-0027', 'Bebedouro automático', 'Marca C', 8990, 27, now(), null, null, '/dados-teste/produtos/27.svg', 'sistema', now() - interval '1 day', 'api', '{}');
