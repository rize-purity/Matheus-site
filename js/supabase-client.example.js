/*
 * EXEMPLO de conexão do portfólio com o Supabase.
 *
 * Este arquivo NÃO está ligado no index.html — o site atual funciona sem
 * banco. Use como referência quando quiser salvar os leads da carta de
 * contato na tabela `mensagens_contato` (criada por supabase/schema.sql).
 *
 * Como ativar no futuro:
 * 1) No index.html, antes do </body>, carregue a biblioteca oficial:
 *      <script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
 * 2) Preencha SUPABASE_URL e SUPABASE_ANON_KEY abaixo com os valores do seu
 *    projeto (painel do Supabase > Settings > API). A chave "anon" é
 *    pública por design; a segurança vem das regras RLS do banco.
 *    NUNCA use aqui a chave "service_role" (secreta).
 * 3) No clique de enviar da carta, chame salvarLead({ nome, empresa,
 *    tipoServico, mensagem }) com os valores dos campos do formulário.
 */

const SUPABASE_URL = "https://SEU-PROJETO.supabase.co"; // <-- troque
const SUPABASE_ANON_KEY = "SUA-CHAVE-ANON-PUBLICA";     // <-- troque

// Cria o cliente (requer a biblioteca carregada, passo 1 acima)
const supabaseClient = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

/**
 * Salva um lead da carta de contato.
 * Retorna { ok: true } ou { ok: false, erro }.
 */
async function salvarLead({ nome, empresa, tipoServico, mensagem }) {
  const { error } = await supabaseClient
    .from("mensagens_contato")
    .insert({
      nome: nome,
      empresa: empresa || null,
      tipo_servico: tipoServico || null,
      mensagem: mensagem || null,
      // status e created_at são preenchidos pelo banco ('novo' + agora)
    });

  if (error) {
    console.error("Erro ao salvar lead:", error.message);
    return { ok: false, erro: error.message };
  }
  return { ok: true };
}

/**
 * Exemplo de leitura pública: projetos publicados, na ordem de exibição.
 * (Útil se um dia a grade de projetos passar a vir do banco.)
 */
async function listarProjetos() {
  const { data, error } = await supabaseClient
    .from("projetos")
    .select("*")
    .eq("publicado", true)
    .order("ordem", { ascending: true });

  if (error) {
    console.error("Erro ao listar projetos:", error.message);
    return [];
  }
  return data;
}

// Exemplo de uso (descomente para testar no console do navegador):
// salvarLead({
//   nome: "Ana",
//   empresa: "Loja da Ana",
//   tipoServico: "Um site / landing page",
//   mensagem: "Olá, Matheus! Vi seu portfólio e quero um orçamento.",
// }).then(console.log);
