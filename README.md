# Sem Limite Vendas IA — Cloud Edition

Plataforma web para a operação comercial da Sem Limite Telecom. Frontend estático no GitHub Pages; autenticação e dados no Supabase; integrações protegidas em Supabase Edge Functions.

## Recursos implementados neste pacote

- Login por e-mail e senha (Supabase Auth).
- Dashboard com totais, funil por status, leads recentes e planos ativos.
- CRUD de leads, alteração de status e conversão em cliente.
- Cadastro/ativação/exclusão de planos.
- Consulta de clientes e exportação CSV de leads.
- Atendimento com histórico de mensagens recebidas pelo webhook e envio pela WhatsApp Cloud API.
- Assistente comercial OpenAI, usando o catálogo de planos ativos como contexto.
- Resposta automática opcional no webhook do WhatsApp (desativada por padrão).
- Row Level Security (RLS) nas tabelas.

> O código é uma base funcional de aplicação, mas ainda exige configuração dos projetos Supabase/Meta/OpenAI e homologação com credenciais reais antes de produção. Nenhum projeto externo é criado ou publicado automaticamente por este ZIP.

## Arquitetura

- `docs/`: frontend estático publicado pelo GitHub Pages.
- `supabase/migrations/`: esquema SQL, perfis, políticas RLS.
- `supabase/functions/ai-assistant`: endpoint autenticado para OpenAI.
- `supabase/functions/whatsapp-send`: envio autenticado pela Cloud API.
- `supabase/functions/whatsapp-webhook`: verificação do webhook, validação HMAC e persistência de mensagens; resposta automática opcional.

## 1. Criar o projeto Supabase

1. Crie um projeto em https://supabase.com/dashboard.
2. Em SQL Editor, execute `supabase/migrations/0001_initial_schema.sql`.
3. Em Authentication → Users, crie o primeiro usuário administrador.
4. Copie o UUID desse usuário e execute no SQL Editor:

```sql
update public.profiles set role='admin', full_name='Administrador'
where id='UUID-DO-USUARIO';
```

5. Em Project Settings → API, copie Project URL e a publishable key (ou anon key legada).
6. Edite `docs/config.js` com estes dois valores. A publishable/anon key é pública por definição; a segurança depende de RLS. **Nunca coloque a secret/service_role key no frontend.**

## 2. Publicar o frontend no GitHub Pages

1. Crie um repositório GitHub (recomendo privado se a política da empresa permitir; GitHub Pages pode exigir plano/configuração compatível para repositórios privados).
2. Envie o conteúdo deste diretório para a raiz do repositório, preservando `.github/` e `docs/`.
3. Em Settings → Pages, escolha **Deploy from a branch**, branch `main`, pasta `/docs`; ou use o workflow incluído selecionando GitHub Actions.
4. Aguarde o workflow `Deploy GitHub Pages` terminar e abra o endereço publicado.

O workflow `.github/workflows/pages.yml` publica `docs/`.

## 3. Implantar Edge Functions

Instale Supabase CLI, autentique e vincule o projeto:

```bash
supabase login
supabase link --project-ref SEU_PROJECT_REF
supabase functions deploy ai-assistant
supabase functions deploy whatsapp-send
supabase functions deploy whatsapp-webhook --no-verify-jwt
```

Configure os segredos (não os commite no GitHub):

```bash
supabase secrets set OPENAI_API_KEY=... OPENAI_MODEL=gpt-4.1-mini
supabase secrets set META_ACCESS_TOKEN=... META_PHONE_NUMBER_ID=... META_VERIFY_TOKEN=... META_APP_SECRET=... META_GRAPH_VERSION=v23.0
```

`META_GRAPH_VERSION` deve ser definida para uma versão Graph API atualmente suportada pelo seu app Meta. O valor acima é apenas um exemplo e deve ser confirmado no painel/documentação Meta antes da produção.

## 4. Configurar WhatsApp Cloud API

1. Configure WhatsApp Business Platform no Meta for Developers e associe o número empresarial.
2. Na configuração de Webhooks da Meta, assine o campo `messages` para o objeto WhatsApp Business Account.
3. Callback URL: `https://SEU_PROJECT_REF.supabase.co/functions/v1/whatsapp-webhook`.
4. Verify token: exatamente o valor configurado em `META_VERIFY_TOKEN`.
5. Configure `META_APP_SECRET` para validar `X-Hub-Signature-256`.
6. Teste recebimento e envio com número permitido/teste e depois com o número aprovado.

Mensagens livres do WhatsApp estão sujeitas à janela de atendimento e às regras de templates da Meta. O envio de texto livre pode ser recusado fora da janela permitida; implemente templates aprovados para mensagens iniciadas pela empresa.

## 5. Ativar respostas automáticas com IA

A IA manual fica disponível na seção Assistente IA para usuários autenticados. Para habilitar resposta automática aos novos contatos recebidos no webhook, execute:

```sql
update public.ai_settings set enabled=true where id=1;
```

Comece com `enabled=false`, teste com número de homologação e revise o prompt em `ai_settings.system_prompt`. A IA deve transferir casos sensíveis ou fora do catálogo para um atendente. A automação atual é um fluxo inicial; não substitui supervisão humana nem regras de atendimento comercial.

## 6. Criar usuários da equipe

Crie os usuários em Supabase → Authentication → Users. O trigger cria um perfil com papel `sales`. Para conceder gestão, um administrador altera o papel na tabela `profiles` para `manager` ou `admin`.

## Segurança e produção

- Ative MFA para administradores e use senhas fortes.
- Não publique tokens Meta, OpenAI ou `service_role` no repositório, no `config.js` ou no navegador.
- Configure RLS antes de cadastrar dados reais. Não remova as políticas.
- Restrinja CORS das Edge Functions ao domínio GitHub Pages/domínio próprio antes da produção.
- Defina política de retenção e aviso de privacidade/LGPD para contatos e mensagens.
- Ative backups e monitore logs/limites do Supabase, OpenAI e Meta.
- O frontend possui cadastro, listagem e operações básicas; gestão avançada de usuários, edição completa de cadastro, templates WhatsApp, mídia/anexos, atribuição de vendedor, comissões e auditoria ainda precisam de ciclos adicionais.

## Licença e uso

Projeto interno da Sem Limite Telecom. Não inclua dados pessoais reais em issues ou commits públicos.
