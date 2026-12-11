# Supabase — banco de dados do portfólio

O site funciona sem banco. Este passo é para guardar as mensagens da carta
de contato (leads) e, no futuro, editar projetos/serviços/depoimentos pelo
painel, sem mexer no código.

## Passo a passo

1. Entre em [supabase.com](https://supabase.com) e crie uma conta (pode ser
   com o GitHub).
2. Clique em **New project**, dê um nome (ex.: `portfolio-matheus`), crie uma
   senha para o banco (guarde essa senha — ela não vai para o site) e escolha
   a região mais perto do Brasil (ex.: **South America (São Paulo)**).
3. Aguarde o projeto terminar de criar (1–2 minutos).
4. No menu lateral, abra **SQL Editor → New query**.
5. Abra o arquivo [`schema.sql`](schema.sql) deste repositório, copie o
   conteúdo inteiro, cole no editor e clique em **Run**.
   - Deve aparecer "Success. No rows returned".
   - Pode rodar de novo quando quiser: o script não duplica dados.
6. Confira em **Table Editor**: devem existir as tabelas `projetos` (3
   registros), `servicos` (3), `depoimentos` (vazia) e `mensagens_contato`
   (vazia, é onde os leads vão cair).

## Onde pegar a URL e a chave do projeto

1. No painel do projeto, vá em **Settings (engrenagem) → API**
   (em versões novas: **Project Settings → API Keys**).
2. Copie:
   - **Project URL** → é o seu `SUPABASE_URL`
     (formato `https://abcdefghijkl.supabase.co`);
   - **anon public** → é o seu `SUPABASE_ANON_KEY`.
3. Na raiz do projeto, copie `.env.example` para `.env` e preencha os dois
   valores. O `.env` fica só no seu computador (está no `.gitignore`).

> **Atenção às chaves:**
> - A chave **anon** é pública por design — ela pode aparecer no site. Quem
>   protege os dados são as regras de segurança (RLS) criadas pelo
>   `schema.sql`: visitante só lê conteúdo publicado e só consegue *enviar*
>   mensagem, nunca ler as mensagens dos outros.
> - A chave **service_role** é secreta e dá acesso total. **Nunca** coloque
>   ela no site, no GitHub ou em qualquer arquivo público.

## Como ver os leads recebidos

**Table Editor → mensagens_contato**. Cada envio da carta vira uma linha com
nome, empresa, tipo de serviço, mensagem, status (`novo`, `lido`,
`respondido`, `fechado`, `arquivado`) e data/hora. Você pode mudar o status
direto na tabela para organizar o atendimento.

## Como conectar o site (quando quiser ativar)

Veja o exemplo comentado em
[`../js/supabase-client.example.js`](../js/supabase-client.example.js):
ele carrega a biblioteca oficial do Supabase, conecta com URL + anon key e
salva um lead na tabela `mensagens_contato`. É um exemplo separado — o site
atual não depende dele.
