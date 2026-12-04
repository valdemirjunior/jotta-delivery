// Testes de criarLoja contra o Supabase local (npm run db:start antes).
import { afterAll, describe, expect, it } from "vitest";
import { createClient } from "@supabase/supabase-js";
import { criarClienteServico } from "@/lib/supabase/servico";
import { ErroLoja, criarLoja, listarLojas, normalizarWhatsapp, novaLojaSchema } from "./lojas";

const servico = criarClienteServico();
const sufixo = Date.now().toString(36);
const slugs: string[] = [];
const emails: string[] = [];

afterAll(async () => {
  await servico.from("stores").delete().in("slug", slugs);
  const { data } = await servico.from("profiles").select("id").in("email", emails);
  for (const p of data ?? []) await servico.auth.admin.deleteUser(p.id);
});

describe("novaLojaSchema", () => {
  it("normaliza slug e e-mail", () => {
    const dados = novaLojaSchema.parse({
      slug: " Loja-Nova ",
      nome_fantasia: "Loja Nova",
      dono_email: " Dono@Exemplo.COM ",
    });
    expect(dados.slug).toBe("loja-nova");
    expect(dados.dono_email).toBe("dono@exemplo.com");
    expect(dados.segment).toBe("racao_pet");
  });

  it("recusa slug com espaço ou acento", () => {
    expect(novaLojaSchema.safeParse({ slug: "pet shop", nome_fantasia: "X Y", dono_email: "a@b.co" }).success).toBe(false);
    expect(novaLojaSchema.safeParse({ slug: "petção", nome_fantasia: "X Y", dono_email: "a@b.co" }).success).toBe(false);
  });
});

describe("slug reservado e WhatsApp", () => {
  const base = { nome_fantasia: "Loja X", dono_email: "a@b.co" };

  it("recusa slugs que são rotas do app", () => {
    for (const slug of ["admin", "entrar", "api", "eu", "painel"]) {
      expect(novaLojaSchema.safeParse({ ...base, slug }).success).toBe(false);
    }
  });

  it("o banco também recusa slug reservado", async () => {
    const { error } = await servico.from("stores").insert({ slug: "admin", nome_fantasia: "X" });
    expect(error?.code).toBe("23514");
  });

  it("guarda o WhatsApp só com dígitos e com 55", () => {
    expect(normalizarWhatsapp("(11) 98765-4321")).toBe("5511987654321");
    expect(normalizarWhatsapp("11 3456-7890")).toBe("551134567890");
    expect(normalizarWhatsapp("+55 11 98765-4321")).toBe("5511987654321");
    expect(normalizarWhatsapp("98765-4321")).toBeNull();
    expect(novaLojaSchema.parse({ ...base, slug: "loja-x", whatsapp: "(11) 98765-4321" }).whatsapp).toBe("5511987654321");
    expect(novaLojaSchema.safeParse({ ...base, slug: "loja-x", whatsapp: "123" }).success).toBe(false);
  });
});

describe("criarLoja", () => {
  it("cria a loja, a configuração e convida o dono novo", async () => {
    const slug = `teste-${sufixo}`;
    const email = `dono-${sufixo}@teste.local`;
    slugs.push(slug);
    emails.push(email);

    const r = await criarLoja(servico, novaLojaSchema.parse({ slug, nome_fantasia: "Loja Teste", dono_email: email, dono_nome: "Dona Teste" }));

    expect(r.loja.slug).toBe(slug);
    expect(r.loja.status).toBe("ativa");
    expect(r.loja.delivery_aberto).toBe(false);
    expect(r.dono.convidado).toBe(true);
    expect(r.dono.link_convite).toMatch(/^http/);

    const { data: config } = await servico.from("store_settings").select("store_id").eq("store_id", r.loja.id);
    expect(config).toHaveLength(1);

    const { data: papeis } = await servico.from("user_roles").select("papel, store_id").eq("user_id", r.dono.id);
    expect(papeis).toEqual([{ papel: "dono", store_id: r.loja.id }]);

    const { data: perfil } = await servico.from("profiles").select("nome").eq("id", r.dono.id).single();
    expect(perfil?.nome).toBe("Dona Teste");
  });

  it("reaproveita quem já tem conta (dono de duas lojas)", async () => {
    const slug = `teste2-${sufixo}`;
    slugs.push(slug);
    const r = await criarLoja(servico, novaLojaSchema.parse({ slug, nome_fantasia: "Loja Dois", dono_email: `dono-${sufixo}@teste.local` }));
    expect(r.dono.convidado).toBe(false);
    expect(r.dono.link_convite).toBeNull();
    const { count } = await servico.from("user_roles").select("*", { count: "exact", head: true }).eq("user_id", r.dono.id);
    expect(count).toBe(2);
  });

  it("recusa slug repetido com 409", async () => {
    const erro = await criarLoja(servico, novaLojaSchema.parse({ slug: "amigofiel", nome_fantasia: "Outra", dono_email: `x-${sufixo}@teste.local` })).catch((e) => e);
    expect(erro).toBeInstanceOf(ErroLoja);
    expect(erro.status).toBe(409);
  });

  it("o dono convidado entra e vê só a loja dele, ainda vazia", async () => {
    const email = `dono-${sufixo}@teste.local`;
    // No teste, definimos a senha direto (na vida real o dono faz isso pelo link do convite).
    const { data: perfil } = await servico.from("profiles").select("id").eq("email", email).single();
    await servico.auth.admin.updateUserById(perfil!.id, { password: "senha-teste-123", email_confirm: true });

    const anon = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!, {
      auth: { persistSession: false },
    });
    const { error } = await anon.auth.signInWithPassword({ email, password: "senha-teste-123" });
    expect(error).toBeNull();

    const { data: produtos } = await anon.from("products").select("id").in("store_id",
      (await servico.from("stores").select("id").in("slug", slugs)).data!.map((s) => s.id));
    expect(produtos).toEqual([]);

    const { error: erroSlug } = await anon.from("stores").update({ slug: "trocado" }).eq("slug", `teste-${sufixo}`);
    expect(erroSlug?.code).toBe("42501");
  });
});

describe("listarLojas", () => {
  it("traz também as lojas de teste", async () => {
    const lojas = await listarLojas(servico);
    expect(lojas.map((l) => l.slug)).toContain("amigofiel");
  });
});
