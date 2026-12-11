# Roteiro de homologação — Supabase DEV

Projeto alvo: `sem-limite-vendas-ia`  
Project ref: `fblkpxybmquiegaicgv`  
Branch de código: `dev/ixc-integration`

> Execute somente no projeto DEV confirmado. Não execute no projeto pausado nem na produção. Faça backup antes de alterações de banco. Não cole secrets neste repositório, em issues ou no chat.

## 1. Aplicar as migrações

No Supabase Dashboard do projeto DEV, abra **SQL Editor → New query**. Abra cada arquivo do repositório na branch `dev/ixc-integration`, copie o conteúdo integral e execute **um de cada vez**, nesta ordem:

1. `supabase/migrations/0001_initial_schema.sql`
2. `supabase/migrations/0002_commercial_modules.sql`
3. `supabase/migrations/0003_sl_credito.sql`

A migração 0001 cria tipos, tabelas, funções e trigger sem proteção geral contra reexecução. Não clique em Run novamente se houver dúvida sobre o resultado: confira primeiro o esquema. 0002 e 0003 também devem ser tratadas como migrações versionadas e aplicadas uma única vez.

Depois de cada execução, confirme a mensagem de sucesso antes de seguir. Se houver erro, pare, copie a mensagem completa (sem credenciais) e investigue; não tente executar a próxima migração.

## 2. Conferir tabelas e RLS

Execute esta consulta no SQL Editor depois das três migrações:

```sql
select table_name
from information_schema.tables
where table_schema = 'public'
  and table_name in (
    'profiles','plans','leads','customers','messages','ai_settings',
    'lead_activities','sales_goals','commissions','pipeline_stages',
    'audit_logs','credit_assessments'
  )
order by table_name;

select c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and c.relname in (
    'profiles','plans','leads','customers','messages','ai_settings',
    'lead_activities','sales_goals','commissions','pipeline_stages',
    'audit_logs','credit_assessments'
  )
order by c.relname;
```

Esperado: 12 tabelas listadas e `rls_enabled = true` em todas.

## 3. Criar o primeiro administrador

1. No Dashboard, abra **Authentication → Users → Add user**.
2. Crie o usuário administrador com e-mail corporativo controlado pela empresa e senha forte. Confirme o usuário conforme a configuração de Auth.
3. Copie o UUID do usuário recém-criado.
4. No SQL Editor, execute o comando abaixo substituindo o UUID pelo valor real:

```sql
update public.profiles
set role = 'admin',
    full_name = 'Administrador Sem Limite',
    active = true
where id = 'COLE-AQUI-O-UUID-DO-USUARIO'::uuid;

select id, full_name, role, active
from public.profiles
where id = 'COLE-AQUI-O-UUID-DO-USUARIO'::uuid;
```

Confirme que exatamente uma linha foi atualizada e que o resultado mostra `admin` e `active = true`. Não crie usuários de equipe até validar esse primeiro acesso.

## 4. Publicar Edge Functions

No terminal autenticado com Supabase CLI, dentro da raiz do repositório e com o projeto DEV selecionado:

```bash
supabase login
supabase link --project-ref fblkpxybmquiegaicgv
supabase functions deploy ai-assistant
supabase functions deploy whatsapp-send
supabase functions deploy whatsapp-webhook --no-verify-jwt
```

Confira no painel **Edge Functions** se as três funções estão implantadas no projeto DEV. A função webhook valida a assinatura HMAC da Meta no próprio código; mantenha a verificação JWT desativada apenas para o webhook público.

## 5. Secrets

No Dashboard, abra **Edge Functions → Secrets** (ou use `supabase secrets set` no terminal autenticado). Configure somente no ambiente DEV:

- `OPENAI_API_KEY` — chave da API OpenAI.
- `OPENAI_MODEL` — opcional; o código usa `gpt-4.1-mini` por padrão.
- `META_ACCESS_TOKEN` — token da WhatsApp Cloud API.
- `META_PHONE_NUMBER_ID` — ID do número de telefone na Meta.
- `META_VERIFY_TOKEN` — segredo aleatório criado pela empresa para validar a inscrição do webhook.
- `META_APP_SECRET` — App Secret do aplicativo Meta, usado para validar `X-Hub-Signature-256`.
- `META_GRAPH_VERSION` — opcional; o código usa `v23.0` por padrão.

O Supabase fornece as variáveis de ambiente do projeto, incluindo URL e chave de serviço, às Edge Functions. Nunca adicione `service_role`, secret keys, tokens Meta, senha do banco ou chave OpenAI em `docs/config.js`, no GitHub ou no frontend. A Publishable Key do frontend não substitui RLS.

## 6. Configurar webhook Meta

Depois de implantar a função, a URL terá o formato:

`https://fblkpxyvbmquiegaicgv.supabase.co/functions/v1/whatsapp-webhook`

Cadastre essa URL e o mesmo `META_VERIFY_TOKEN` no painel Meta for Developers, na configuração do produto WhatsApp/Webhooks. Inscreva-se nos eventos necessários, incluindo mensagens. Não habilite resposta automática antes dos testes internos.

## 7. Homologação com dados fictícios

- Login: administrador entra e encerra sessão sem erros.
- RLS: usuário sem sessão não lê dados; vendedor autenticado não altera perfis nem configurações de IA; vendedor só vê as próprias comissões e solicitações de crédito.
- Cadastros: criar/editar lead, cliente e plano de teste; validar funil, atividades, metas e comissões.
- SL Crédito: registrar somente solicitação fictícia com consentimento e verificar trilha de auditoria; não inserir CPF, documentos ou dados bancários.
- IA: testar a função com usuário autenticado e catálogo ativo; conferir que preços vêm apenas de `plans`.
- WhatsApp: primeiro validar webhook com payload de teste e assinatura válida; depois enviar mensagem apenas para número de teste autorizado. Conferir histórico em `messages`.
- Segurança: testar acesso negado com perfil inativo e com vendedor tentando acessar dados administrativos.

Mantenha `ai_settings.enabled = false` até concluir os testes e aprovar o texto comercial. Não habilite integração de produção nesta fase.

## Estado que ainda exige confirmação no painel

Este roteiro e os arquivos estão preparados na branch DEV. A aplicação das migrações, criação do usuário, cadastro de secrets, deploy das funções e testes reais não podem ser considerados concluídos até que o Dashboard/CLI confirme cada operação.
