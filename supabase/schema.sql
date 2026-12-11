-- ============================================================================
-- Banco de dados do Portfólio do Matheus (Supabase / PostgreSQL)
-- ============================================================================
-- Como usar: no painel do Supabase, abra "SQL Editor", cole este arquivo
-- inteiro e clique em "Run". Pode rodar mais de uma vez sem duplicar nada
-- (o script é idempotente: usa IF NOT EXISTS e ON CONFLICT DO NOTHING).
--
-- Tabelas criadas:
--   projetos          -> trabalhos exibidos na grade do portfólio
--   servicos          -> serviços oferecidos (sites, vídeos, Reels)
--   depoimentos       -> depoimentos de clientes (começa vazia)
--   mensagens_contato -> leads da carta de contato do site
--
-- Segurança (RLS - Row Level Security):
--   * Qualquer visitante pode LER projetos/serviços/depoimentos PUBLICADOS.
--   * Qualquer visitante pode ENVIAR uma mensagem de contato (INSERT).
--   * Ninguém de fora pode LER as mensagens recebidas (só você, logado
--     no painel do Supabase ou com a chave service_role).
-- ============================================================================

-- Extensão para gerar UUIDs (já vem ativa no Supabase, mas garantimos aqui)
create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1) PROJETOS
-- ----------------------------------------------------------------------------
create table if not exists public.projetos (
  id            uuid primary key default gen_random_uuid(),
  slug          text unique not null,               -- identificador curto, ex.: 'sonho-meu-site'
  titulo        text not null,                      -- ex.: 'Sonho Meu'
  categoria     text,                               -- ex.: 'Landing page · Loja de colchões'
  descricao     text,
  imagem_url    text,                               -- caminho/URL da imagem de capa
  video_url     text,                               -- caminho/URL do vídeo (se houver)
  link_externo  text,                               -- link para abrir o projeto
  destaque      boolean not null default false,     -- aparece em destaque?
  publicado     boolean not null default true,      -- só publicado aparece no site
  ordem         integer not null default 0,         -- ordem de exibição (menor primeiro)
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 2) SERVIÇOS
-- ----------------------------------------------------------------------------
create table if not exists public.servicos (
  id            uuid primary key default gen_random_uuid(),
  slug          text unique not null,               -- ex.: 'sites-landing-pages'
  titulo        text not null,                      -- ex.: 'Sites e landing pages'
  descricao     text,
  entrega       text,                               -- ex.: 'página completa'
  detalhes      text,                               -- ex.: 'catálogo · quiz · unidades'
  publicado     boolean not null default true,
  ordem         integer not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 3) DEPOIMENTOS (começa vazia: preencha quando tiver depoimentos reais)
-- ----------------------------------------------------------------------------
create table if not exists public.depoimentos (
  id            uuid primary key default gen_random_uuid(),
  nome          text not null,                      -- nome de quem depôs
  empresa       text,
  texto         text not null,
  foto_url      text,
  publicado     boolean not null default false,     -- nasce oculto; publique quando aprovar
  ordem         integer not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 4) MENSAGENS DE CONTATO (leads da carta "Agora é a sua vez de escrever")
-- ----------------------------------------------------------------------------
create table if not exists public.mensagens_contato (
  id            uuid primary key default gen_random_uuid(),
  nome          text not null check (char_length(trim(nome)) between 1 and 120),
  empresa       text check (empresa is null or char_length(empresa) <= 160),
  tipo_servico  text check (tipo_servico is null or char_length(tipo_servico) <= 120),
  -- valores usados no site: 'Um site / landing page', 'Um vídeo motion graphics',
  -- 'Um Reels para Instagram', 'O pacote completo: site + vídeo + Reels',
  -- 'Ainda não sei — quero uma sugestão'
  mensagem      text check (mensagem is null or char_length(mensagem) <= 4000),
  status        text not null default 'novo'
                check (status in ('novo', 'lido', 'respondido', 'fechado', 'arquivado')),
  created_at    timestamptz not null default now()
);

-- Índices para as consultas mais comuns
create index if not exists idx_projetos_publicado_ordem
  on public.projetos (publicado, ordem);
create index if not exists idx_servicos_publicado_ordem
  on public.servicos (publicado, ordem);
create index if not exists idx_depoimentos_publicado_ordem
  on public.depoimentos (publicado, ordem);
create index if not exists idx_mensagens_status_created
  on public.mensagens_contato (status, created_at desc);

-- ----------------------------------------------------------------------------
-- Atualização automática de updated_at
-- ----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_projetos_updated_at on public.projetos;
create trigger trg_projetos_updated_at
  before update on public.projetos
  for each row execute function public.set_updated_at();

drop trigger if exists trg_servicos_updated_at on public.servicos;
create trigger trg_servicos_updated_at
  before update on public.servicos
  for each row execute function public.set_updated_at();

drop trigger if exists trg_depoimentos_updated_at on public.depoimentos;
create trigger trg_depoimentos_updated_at
  before update on public.depoimentos
  for each row execute function public.set_updated_at();

-- ============================================================================
-- SEGURANÇA: Row Level Security (RLS)
-- ============================================================================
-- Com o RLS ligado, nada é acessível até existir uma política (policy)
-- permitindo. As políticas abaixo liberam exatamente o necessário:
-- leitura pública do conteúdo publicado e envio público de mensagens.
-- ============================================================================

alter table public.projetos          enable row level security;
alter table public.servicos          enable row level security;
alter table public.depoimentos       enable row level security;
alter table public.mensagens_contato enable row level security;

-- Leitura pública: só projetos publicados
drop policy if exists "projetos: leitura publica dos publicados" on public.projetos;
create policy "projetos: leitura publica dos publicados"
  on public.projetos for select
  to anon, authenticated
  using (publicado = true);

-- Leitura pública: só serviços publicados
drop policy if exists "servicos: leitura publica dos publicados" on public.servicos;
create policy "servicos: leitura publica dos publicados"
  on public.servicos for select
  to anon, authenticated
  using (publicado = true);

-- Leitura pública: só depoimentos publicados
drop policy if exists "depoimentos: leitura publica dos publicados" on public.depoimentos;
create policy "depoimentos: leitura publica dos publicados"
  on public.depoimentos for select
  to anon, authenticated
  using (publicado = true);

-- Envio público de mensagens: qualquer visitante pode INSERIR um lead,
-- mas NÃO existe política de leitura — ou seja, ninguém de fora lê os leads.
-- (Você lê pelo painel do Supabase em Table Editor > mensagens_contato.)
drop policy if exists "mensagens: envio publico" on public.mensagens_contato;
create policy "mensagens: envio publico"
  on public.mensagens_contato for insert
  to anon, authenticated
  with check (true);

-- ============================================================================
-- DADOS INICIAIS (seeds) — o conteúdo real exibido hoje no site
-- ============================================================================
-- ON CONFLICT DO NOTHING: rodar o script de novo não duplica os registros.
-- ============================================================================

insert into public.projetos
  (slug, titulo, categoria, descricao, imagem_url, video_url, link_externo, destaque, publicado, ordem)
values
  (
    'sonho-meu-site',
    'Sonho Meu',
    'Landing page · Loja de colchões',
    'Site de apresentação para a loja: ofertas em destaque, catálogo com filtros por tamanho, compra em um toque pelo WhatsApp, quiz de recomendação e as quatro unidades com endereços e horários.',
    'assets/projeto-sonho-meu-site.jpg',
    null,
    'https://muse.ai/s/landing-page-loja-sonho-meu-xwu6xjxxxtoxdmuc/8CxjOnKFu9Zcz7_3EHS19qyCYpPAjE9UBG2Rc5qMUvo',
    true, true, 1
  ),
  (
    'sonho-meu-video-apresentacao',
    'Vídeo que apresenta',
    'Motion graphics · Narração',
    'Vídeo narrado de cerca de um minuto, em ritmo rápido, mostrando o site detalhe por detalhe: ofertas, parcelamento, catálogo, compra pelo WhatsApp e unidades.',
    'assets/video-apresentacao-poster.jpg',
    'assets/video-apresentacao.mp4',
    null,
    false, true, 2
  ),
  (
    'sonho-meu-reels-instagram',
    'Reels para Instagram',
    'Vídeo vertical · Redes sociais',
    'Versão em pé do vídeo, feita para o feed: gancho forte nos primeiros segundos, legenda na tela, selo de parcelamento animado e chamada para seguir e chamar no WhatsApp.',
    'assets/reels-instagram-poster.jpg',
    'assets/reels-instagram.mp4',
    null,
    false, true, 3
  )
on conflict (slug) do nothing;

insert into public.servicos
  (slug, titulo, descricao, entrega, detalhes, publicado, ordem)
values
  (
    'sites-landing-pages',
    'Sites e landing pages',
    'Página rápida e bonita no celular, com catálogo, ofertas, unidades e compra pelo WhatsApp em um toque. Cabeçalho fixo, movimento suave e leitura fácil.',
    'página completa',
    'catálogo · quiz · unidades',
    true, 1
  ),
  (
    'videos-motion-graphics',
    'Vídeos motion graphics',
    'Apresentação narrada da sua empresa ou do seu site, com textos em movimento e ritmo ágil — feita para enviar no WhatsApp e fechar a venda.',
    'vídeo narrado',
    'roteiro · locução · legendas',
    true, 2
  ),
  (
    'reels-instagram',
    'Reels para Instagram',
    'Vídeo vertical com gancho nos primeiros segundos e legenda na tela, pronto para postar e atrair cliente novo para o perfil e para o WhatsApp.',
    'Reels vertical',
    'capa · legenda do post',
    true, 3
  )
on conflict (slug) do nothing;

-- Depoimentos: nenhum seed de propósito. Quando um cliente autorizar,
-- adicione pelo Table Editor e marque publicado = true. Exemplo:
--
-- insert into public.depoimentos (nome, empresa, texto, publicado, ordem)
-- values ('Nome do cliente', 'Empresa', 'Texto do depoimento...', true, 1);

-- ============================================================================
-- Fim. Para conferir: Table Editor deve mostrar as 4 tabelas, com
-- 3 projetos e 3 serviços já cadastrados.
-- ============================================================================
