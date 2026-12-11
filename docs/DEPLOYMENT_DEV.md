# Implantação DEV — Sem Limite Vendas IA

## Arquitetura
- Frontend atual: aplicação estática em `docs/`.
- Banco, autenticação e políticas de acesso: Supabase (PostgreSQL + Auth + RLS).
- Backend complementar: Railway para API/serviços Node.js quando o projeto Railway estiver disponível.
- Código-fonte: GitHub, branch `dev/ixc-integration`.

## Estado atual
- A aplicação e os módulos comerciais estão no repositório.
- `docs/config.js` está configurado para o projeto Supabase DEV `fblkpxybmquiegaicgv` com a Publishable Key fornecida.
- As migrações SQL existem, mas ainda não foram aplicadas a um projeto Supabase.
- As Edge Functions de IA e WhatsApp precisam ser implantadas e receber secrets no Supabase.
- Não publicar a branch DEV como produção nem alterar `main` sem autorização específica.

## Roteiro detalhado
Consulte `docs/SUPABASE_HOMOLOGACAO.md` para os comandos SQL de conferência, criação do primeiro administrador, deploy das Edge Functions, configuração de secrets, webhook Meta e testes de homologação.

## Ordem segura de ativação
1. Projeto Supabase DEV criado: `sem-limite-vendas-ia` (`fblkpxybmquiegaicgv`). Confirmar que este projeto é exclusivo para desenvolvimento antes de aplicar as migrações.
2. Project URL e Publishable Key configuradas em `docs/config.js` na branch DEV. A chave pública pode ficar no frontend; nunca colocar `service_role`, senha do banco, token Meta ou chave OpenAI em arquivos públicos.
3. Aplicar em ordem as migrações `0001_initial_schema.sql`, `0002_commercial_modules.sql` e `0003_sl_credito.sql`, revisando o SQL e usando um projeto novo de DEV.
4. Criar o primeiro usuário pelo Supabase Auth e promover o perfil inicial a administrador pelo procedimento documentado na migração 0001.
5. Implantar as Edge Functions e configurar secrets exclusivamente no painel/ambiente seguro do Supabase. Para WhatsApp, cadastrar também a URL pública da função `whatsapp-webhook` e o token de verificação correspondente no Meta for Developers.
6. Criar o projeto/serviço Railway quando houver capacidade de provisionamento no plano; conectar somente a branch DEV e configurar variáveis secretas no Railway.
7. Testar autenticação, RLS por perfil, CRUD de leads/clientes/planos, metas, comissões, SL Crédito, IA e WhatsApp com dados fictícios.
8. Só considerar publicação após homologação e autorização separada para produção.

## Secrets previstos
- Supabase Edge Functions: `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` são disponibilizados pelo ambiente Supabase; configurar manualmente `OPENAI_API_KEY`, `META_ACCESS_TOKEN`, `META_PHONE_NUMBER_ID`, `META_VERIFY_TOKEN` e `META_APP_SECRET`. `OPENAI_MODEL` e `META_GRAPH_VERSION` são opcionais. `META_VERIFY_TOKEN` valida a inscrição do webhook e `META_APP_SECRET` valida a assinatura HMAC das notificações recebidas.
- Railway: somente variáveis exigidas pelo serviço Node/API que vier a ser criado. Não duplicar secrets no frontend.

## Limites e segurança
- Não armazenar CPF, documentos ou dados bancários no módulo inicial SL Crédito.
- SL Crédito é análise manual, condicionada a consentimento registrado; não há consulta automática a birôs.
- Usar exclusivamente dados fictícios durante testes.
- Nunca solicitar ou registrar a chave `service_role` em conversa, GitHub ou frontend.
- Não afirmar que a aplicação está online/funcional até concluir testes reais no ambiente DEV.
