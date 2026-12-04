-- A vitrine fica em /{slug}: estes nomes são rotas do app e não podem ser
-- endereço de loja. A mesma lista está em src/lib/admin/lojas.ts
-- (SLUGS_RESERVADOS): mudar nos dois lugares.

alter table public.stores add constraint stores_slug_nao_reservado check (
  slug <> all (array[
    'admin', 'api', 'app', 'ajuda', 'auth', 'cadastro', 'carrinho', 'checkout',
    'conta', 'configuracao', 'convite', 'entrar', 'entregador', 'eu', 'icons',
    'jotta', 'login', 'logout', 'loja', 'lojas', 'manifest', 'painel', 'pedido',
    'pedidos', 'privacidade', 'sacola', 'sair', 'senha', 'suporte', 'termos', 'www',
    'dados-teste'
  ])
);

-- WhatsApp da loja só com dígitos, com o 55 do Brasil (12 ou 13 dígitos).
alter table public.stores add constraint stores_whatsapp_digitos check (
  whatsapp is null or whatsapp ~ '^55[0-9]{10,11}$'
);
