// Regras do admin para criar loja (M1: "o admin cria uma loja e o dono entra
// no painel vazio"). A rota /api/admin/lojas confere que quem chama é admin
// e só então chama estas funções com o cliente de serviço.
import { z } from "@/lib/validacao";
import type { ClienteServico } from "@/lib/supabase/servico";

// A vitrine fica em /{slug}. Estes nomes são rotas do próprio app (ou vão
// ser) e não podem virar endereço de loja. A mesma lista está no banco
// (migração 20261204150000_slug_reservado.sql): mudar nos dois lugares.
export const SLUGS_RESERVADOS = [
  "admin", "api", "app", "ajuda", "auth", "cadastro", "carrinho", "checkout",
  "conta", "configuracao", "convite", "entrar", "entregador", "eu", "icons",
  "jotta", "login", "logout", "loja", "lojas", "manifest", "painel", "pedido",
  "pedidos", "privacidade", "sacola", "sair", "senha", "suporte", "termos", "www",
  "dados-teste",
] as const;

/**
 * WhatsApp só com dígitos e com o 55 do Brasil: "(11) 98765-4321" vira
 * "5511987654321". Aceita 10 ou 11 dígitos (DDD + número) ou já com 55.
 */
export function normalizarWhatsapp(valor: string): string | null {
  const digitos = valor.replace(/\D/g, "");
  if (digitos.length === 10 || digitos.length === 11) return `55${digitos}`;
  if ((digitos.length === 12 || digitos.length === 13) && digitos.startsWith("55")) return digitos;
  return null;
}

export const novaLojaSchema = z.object({
  slug: z
    .string()
    .trim()
    .toLowerCase()
    .regex(/^[a-z0-9]+(-[a-z0-9]+)*$/, "Use só letras minúsculas, números e hífen")
    .min(2)
    .max(40)
    .refine((slug) => !(SLUGS_RESERVADOS as readonly string[]).includes(slug), {
      message: "Esse endereço é reservado pelo sistema. Escolha outro.",
    }),
  nome_fantasia: z.string().trim().min(2).max(80),
  segment: z.enum(["racao_pet"]).default("racao_pet"),
  whatsapp: z
    .string()
    .trim()
    .max(30)
    .optional()
    .transform((valor, ctx) => {
      if (!valor) return undefined;
      const numero = normalizarWhatsapp(valor);
      if (!numero) {
        ctx.addIssue({ code: "custom", message: "WhatsApp inválido: use DDD + número, ex.: (11) 98765-4321" });
        return z.NEVER;
      }
      return numero;
    }),
  dono_email: z.string().trim().toLowerCase().pipe(z.email()),
  dono_nome: z.string().trim().max(80).optional(),
});

export type NovaLoja = z.infer<typeof novaLojaSchema>;

export class ErroLoja extends Error {
  constructor(
    message: string,
    public status: number,
  ) {
    super(message);
  }
}

/**
 * Acha o usuário pelo e-mail ou cria o convite. O convite NÃO vai por e-mail:
 * a API devolve o link para o admin mandar ao dono (ex.: pelo WhatsApp), e o
 * dono define a senha por ele. Assim não dependemos do envio de e-mail do
 * Supabase, que no plano gratuito manda poucos por hora.
 */
async function obterOuConvidarDono(
  servico: ClienteServico,
  email: string,
  nome: string | undefined,
  urlRetorno: string | undefined,
): Promise<{ id: string; link_convite: string | null }> {
  const { data: existente } = await servico
    .from("profiles")
    .select("id")
    .eq("email", email)
    .maybeSingle();
  if (existente) return { id: existente.id, link_convite: null };

  const { data, error } = await servico.auth.admin.generateLink({
    type: "invite",
    email,
    options: { data: nome ? { nome } : undefined, redirectTo: urlRetorno },
  });
  if (error || !data.user) {
    throw new ErroLoja(`Não foi possível convidar o dono: ${error?.message ?? "erro"}`, 502);
  }
  return { id: data.user.id, link_convite: data.properties.action_link };
}

export async function criarLoja(
  servico: ClienteServico,
  dados: NovaLoja,
  opcoes: { urlRetornoConvite?: string } = {},
) {
  const { data: slugUsado } = await servico
    .from("stores")
    .select("id")
    .eq("slug", dados.slug)
    .maybeSingle();
  if (slugUsado) throw new ErroLoja("Já existe uma loja com esse endereço (slug)", 409);

  const dono = await obterOuConvidarDono(
    servico,
    dados.dono_email,
    dados.dono_nome,
    opcoes.urlRetornoConvite,
  );

  const { data: loja, error: erroLoja } = await servico
    .from("stores")
    .insert({
      slug: dados.slug,
      nome_fantasia: dados.nome_fantasia,
      segment: dados.segment,
      whatsapp: dados.whatsapp,
    })
    .select("id, slug, nome_fantasia, segment, status, delivery_aberto")
    .single();
  if (erroLoja) {
    if (erroLoja.code === "23505") {
      throw new ErroLoja("Já existe uma loja com esse endereço (slug)", 409);
    }
    throw new ErroLoja(`Não foi possível criar a loja: ${erroLoja.message}`, 500);
  }

  const { error: erroPapel } = await servico
    .from("user_roles")
    .insert({ user_id: dono.id, papel: "dono", store_id: loja.id });
  if (erroPapel) {
    // Desfaz a loja para não ficar uma loja sem dono.
    await servico.from("stores").delete().eq("id", loja.id);
    throw new ErroLoja(`Não foi possível ligar o dono à loja: ${erroPapel.message}`, 500);
  }

  return {
    loja,
    dono: {
      id: dono.id,
      email: dados.dono_email,
      convidado: dono.link_convite !== null,
      // Só para o admin: o link deixa o dono criar a senha. Não registrar em log.
      link_convite: dono.link_convite,
    },
  };
}

export async function listarLojas(servico: ClienteServico) {
  const { data, error } = await servico
    .from("stores")
    .select("id, slug, nome_fantasia, segment, status, delivery_aberto, criado_em")
    .order("criado_em", { ascending: false });
  if (error) throw new ErroLoja(error.message, 500);
  return data;
}
