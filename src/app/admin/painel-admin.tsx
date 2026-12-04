"use client";

// Tela do admin: lista de lojas + formulário "Nova loja" + link de convite.
// Usa a API do admin (docs/API.md): GET e POST /api/admin/lojas.
// O link de convite só fica na memória da tela: não é salvo em lugar nenhum.
import { useCallback, useEffect, useState } from "react";
import { useRouter } from "next/navigation";

type Loja = {
  id: string;
  slug: string;
  nome_fantasia: string;
  segment: string;
  status: string;
  delivery_aberto: boolean;
  criado_em: string;
};

type LojaCriada = {
  loja: { slug: string; nome_fantasia: string };
  dono: { email: string; convidado: boolean; link_convite: string | null };
  whatsapp: string;
  dono_nome: string;
};

type ErrosCampos = Partial<Record<string, string[]>>;

const NOMES_SEGMENTO: Record<string, string> = { racao_pet: "Ração e pet" };
const NOMES_STATUS: Record<string, string> = {
  ativa: "Ativa",
  suspensa: "Suspensa",
  cancelada: "Cancelada",
};

// "Ração do Zé" → "racao-do-ze" (só letras minúsculas, números e hífen).
function gerarSlug(texto: string) {
  return texto
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 40)
    .replace(/-+$/, "");
}

const classeCampo = "min-h-11 rounded-xl border border-grafite/20 px-3 text-base";

export function PainelAdmin() {
  const router = useRouter();
  const [lojas, setLojas] = useState<Loja[] | null>(null);
  const [erroGeral, setErroGeral] = useState<string | null>(null);
  const [semAcesso, setSemAcesso] = useState(false);

  const carregarLojas = useCallback(async () => {
    try {
      const resposta = await fetch("/api/admin/lojas");
      if (resposta.status === 401) {
        router.replace("/entrar");
        return;
      }
      if (resposta.status === 403) {
        setSemAcesso(true);
        return;
      }
      const dados = await resposta.json().catch(() => null);
      if (!resposta.ok) {
        setErroGeral(dados?.erro ?? "Não foi possível carregar as lojas.");
        return;
      }
      setLojas(dados.lojas);
    } catch {
      setErroGeral("Sem conexão. Confira a internet e recarregue a página.");
    }
  }, [router]);

  useEffect(() => {
    // Busca a lista de lojas assim que a tela abre.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    carregarLojas();
  }, [carregarLojas]);

  async function sair() {
    await fetch("/api/auth/sair", { method: "POST" }).catch(() => null);
    router.replace("/entrar");
  }

  return (
    <div className="flex flex-1 flex-col">
      <header className="flex items-center justify-between bg-grafite px-4 py-3 text-branco">
        <p className="font-titulo text-xl font-bold">
          jotta<span className="text-laranja">.</span>{" "}
          <span className="text-base font-medium text-branco/70">admin</span>
        </p>
        <button
          type="button"
          onClick={sair}
          className="min-h-11 rounded-xl px-3 text-sm font-medium text-branco/90"
        >
          Sair
        </button>
      </header>

      <main className="mx-auto flex w-full max-w-3xl flex-col gap-6 p-4 md:p-6">
        {semAcesso ? (
          <p role="alert" className="rounded-2xl bg-branco p-5 text-vermelho">
            Esta tela é só para o admin da Jotta.
          </p>
        ) : (
          <>
            <NovaLoja aoCriar={carregarLojas} />
            <ListaLojas lojas={lojas} erro={erroGeral} />
          </>
        )}
      </main>
    </div>
  );
}

function ListaLojas({ lojas, erro }: { lojas: Loja[] | null; erro: string | null }) {
  return (
    <section aria-labelledby="titulo-lojas" className="rounded-2xl bg-branco p-5 shadow-sm">
      <h2 id="titulo-lojas" className="mb-3 font-titulo text-xl font-semibold">
        Lojas {lojas && <span className="text-grafite/60">({lojas.length})</span>}
      </h2>
      {erro && (
        <p role="alert" className="text-sm text-vermelho">
          {erro}
        </p>
      )}
      {!erro && lojas === null && <p className="text-sm text-grafite/70">Carregando…</p>}
      {lojas?.length === 0 && (
        <p className="text-sm text-grafite/70">Nenhuma loja ainda. Crie a primeira acima.</p>
      )}
      {lojas && lojas.length > 0 && (
        <ul className="divide-y divide-grafite/10">
          {lojas.map((loja) => (
            <li key={loja.id} className="flex flex-wrap items-center justify-between gap-2 py-3">
              <div>
                <p className="font-semibold">{loja.nome_fantasia}</p>
                <p className="text-sm text-grafite/70">
                  /{loja.slug} · {NOMES_SEGMENTO[loja.segment] ?? loja.segment}
                </p>
              </div>
              <div className="flex gap-2 text-xs font-medium">
                <span
                  className={`rounded-full px-2 py-1 ${
                    loja.status === "ativa" ? "bg-verde/15 text-verde" : "bg-vermelho/15 text-vermelho"
                  }`}
                >
                  {NOMES_STATUS[loja.status] ?? loja.status}
                </span>
                <span className="rounded-full bg-grafite/10 px-2 py-1">
                  {loja.delivery_aberto ? "Delivery aberto" : "Delivery pausado"}
                </span>
              </div>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

function NovaLoja({ aoCriar }: { aoCriar: () => void }) {
  const [nome, setNome] = useState("");
  const [slug, setSlug] = useState("");
  const [slugEditado, setSlugEditado] = useState(false);
  const [whatsapp, setWhatsapp] = useState("");
  const [donoNome, setDonoNome] = useState("");
  const [donoEmail, setDonoEmail] = useState("");
  const [erros, setErros] = useState<ErrosCampos>({});
  const [erro, setErro] = useState<string | null>(null);
  const [enviando, setEnviando] = useState(false);
  const [criada, setCriada] = useState<LojaCriada | null>(null);

  function mudarNome(valor: string) {
    setNome(valor);
    // Enquanto o admin não mexer no endereço, ele acompanha o nome.
    if (!slugEditado) setSlug(gerarSlug(valor));
  }

  function limpar() {
    setNome("");
    setSlug("");
    setSlugEditado(false);
    setWhatsapp("");
    setDonoNome("");
    setDonoEmail("");
    setErros({});
    setErro(null);
    setCriada(null);
  }

  async function criar(evento: React.FormEvent<HTMLFormElement>) {
    evento.preventDefault();
    setErros({});
    setErro(null);
    setEnviando(true);
    try {
      const resposta = await fetch("/api/admin/lojas", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          nome_fantasia: nome,
          slug,
          segment: "racao_pet",
          whatsapp: whatsapp || undefined,
          dono_nome: donoNome || undefined,
          dono_email: donoEmail,
        }),
      });
      const dados = await resposta.json().catch(() => null);
      if (!resposta.ok) {
        if (dados?.campos) setErros(dados.campos);
        if (resposta.status === 409) setErros({ slug: [dados.erro] });
        else setErro(dados?.erro ?? "Não foi possível criar a loja.");
        return;
      }
      setCriada({ ...dados, whatsapp, dono_nome: donoNome });
      aoCriar();
    } catch {
      setErro("Sem conexão. Confira a internet e tente de novo.");
    } finally {
      setEnviando(false);
    }
  }

  if (criada) return <LojaCriadaCartao criada={criada} aoFechar={limpar} />;

  return (
    <section aria-labelledby="titulo-nova-loja" className="rounded-2xl bg-branco p-5 shadow-sm">
      <h1 id="titulo-nova-loja" className="mb-4 font-titulo text-2xl font-semibold">
        Nova loja
      </h1>
      <form onSubmit={criar} className="grid gap-4 md:grid-cols-2" noValidate>
        <Campo id="nome" rotulo="Nome da loja" erros={erros.nome_fantasia}>
          <input
            id="nome"
            required
            value={nome}
            onChange={(e) => mudarNome(e.target.value)}
            placeholder="Ex.: Ração do Zé"
            className={classeCampo}
          />
        </Campo>
        <Campo
          id="slug"
          rotulo="Endereço da vitrine"
          ajuda={slug ? `A vitrine fica em /${slug}` : "Só letras minúsculas, números e hífen"}
          erros={erros.slug}
        >
          <input
            id="slug"
            required
            value={slug}
            onChange={(e) => {
              setSlugEditado(true);
              setSlug(e.target.value);
            }}
            placeholder="racao-do-ze"
            className={classeCampo}
          />
        </Campo>
        <Campo id="segmento" rotulo="Segmento" ajuda="Os outros segmentos entram depois do piloto">
          <select id="segmento" disabled value="racao_pet" className={`${classeCampo} bg-creme`}>
            <option value="racao_pet">Ração e pet</option>
          </select>
        </Campo>
        <Campo id="whatsapp" rotulo="WhatsApp da loja (opcional)" erros={erros.whatsapp}>
          <input
            id="whatsapp"
            type="tel"
            inputMode="tel"
            value={whatsapp}
            onChange={(e) => setWhatsapp(e.target.value)}
            placeholder="(21) 99999-9999"
            className={classeCampo}
          />
        </Campo>
        <Campo id="dono-nome" rotulo="Nome do dono (opcional)" erros={erros.dono_nome}>
          <input
            id="dono-nome"
            value={donoNome}
            onChange={(e) => setDonoNome(e.target.value)}
            className={classeCampo}
          />
        </Campo>
        <Campo id="dono-email" rotulo="E-mail do dono" erros={erros.dono_email}>
          <input
            id="dono-email"
            type="email"
            required
            value={donoEmail}
            onChange={(e) => setDonoEmail(e.target.value)}
            className={classeCampo}
          />
        </Campo>
        {erro && (
          <p role="alert" className="text-sm text-vermelho md:col-span-2">
            {erro}
          </p>
        )}
        <button
          type="submit"
          disabled={enviando}
          className="min-h-11 rounded-xl bg-laranja px-4 font-semibold text-branco disabled:opacity-60 md:col-span-2 md:justify-self-end md:px-8"
        >
          {enviando ? "Criando…" : "Criar loja"}
        </button>
      </form>
    </section>
  );
}

function Campo({
  id,
  rotulo,
  ajuda,
  erros,
  children,
}: {
  id: string;
  rotulo: string;
  ajuda?: string;
  erros?: string[];
  children: React.ReactNode;
}) {
  return (
    <div className="flex flex-col gap-1">
      <label htmlFor={id} className="text-sm font-medium">
        {rotulo}
      </label>
      {children}
      {erros?.length ? (
        <p role="alert" className="text-sm text-vermelho">
          {erros[0]}
        </p>
      ) : (
        ajuda && <p className="text-sm text-grafite/60">{ajuda}</p>
      )}
    </div>
  );
}

function LojaCriadaCartao({ criada, aoFechar }: { criada: LojaCriada; aoFechar: () => void }) {
  const [copiado, setCopiado] = useState(false);
  const { loja, dono } = criada;
  const link = dono.link_convite;

  async function copiar() {
    if (!link) return;
    try {
      await navigator.clipboard.writeText(link);
      setCopiado(true);
    } catch {
      setCopiado(false);
    }
  }

  const saudacao = criada.dono_nome ? `Olá, ${criada.dono_nome}!` : "Olá!";
  const mensagem = `${saudacao} A loja ${loja.nome_fantasia} foi criada na Jotta. Crie sua senha por este link: ${link}`;
  const numero = criada.whatsapp.replace(/\D/g, "");
  const numeroComPais = numero && !numero.startsWith("55") ? `55${numero}` : numero;
  const linkWhatsapp = `https://wa.me/${numeroComPais}?text=${encodeURIComponent(mensagem)}`;

  return (
    <section aria-labelledby="titulo-criada" className="rounded-2xl bg-branco p-5 shadow-sm">
      <h1 id="titulo-criada" className="mb-1 font-titulo text-2xl font-semibold text-verde">
        Loja criada
      </h1>
      <p className="mb-4">
        <strong>{loja.nome_fantasia}</strong> · vitrine em /{loja.slug}
      </p>

      {link ? (
        <div className="flex flex-col gap-3">
          <p className="text-sm">
            Mande este link para <strong>{dono.email}</strong> criar a senha. Ele não fica salvo:
            copie ou envie agora.
          </p>
          <label htmlFor="link-convite" className="sr-only">
            Link de convite
          </label>
          <input
            id="link-convite"
            readOnly
            value={link}
            onFocus={(e) => e.target.select()}
            className={`${classeCampo} bg-creme text-sm`}
          />
          <div className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={copiar}
              className="min-h-11 rounded-xl border border-grafite/20 px-4 font-semibold"
            >
              {copiado ? "Copiado!" : "Copiar"}
            </button>
            <a
              href={linkWhatsapp}
              target="_blank"
              rel="noopener noreferrer"
              className="flex min-h-11 items-center rounded-xl bg-verde px-4 font-semibold text-branco"
            >
              Mandar no WhatsApp
            </a>
          </div>
        </div>
      ) : (
        <p className="text-sm">
          <strong>{dono.email}</strong> já tem conta na Jotta e já vê a loja nova ao entrar.
        </p>
      )}

      <button
        type="button"
        onClick={aoFechar}
        className="mt-5 min-h-11 rounded-xl bg-laranja px-4 font-semibold text-branco"
      >
        Criar outra loja
      </button>
    </section>
  );
}
