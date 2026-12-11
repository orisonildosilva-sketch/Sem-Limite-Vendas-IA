# Sem Limite Vendas IA 2.0

Frontend web para GitHub Pages, autenticação e dados no Supabase, com Edge Functions para IA e WhatsApp.

## Conteúdo
- `docs/`: aplicação web publicada pelo GitHub Pages.
- `docs/js/app.js`: navegação e operações conectadas ao Supabase.
- `docs/css/style.css`: interface responsiva.
- `supabase/migrations/`: esquema inicial, módulos comerciais e SL Crédito.
- `supabase/functions/`: endpoints protegidos de IA e WhatsApp.

## Publicação
1. Preserve o `config.js` do seu projeto atual e configure nele a URL e a chave pública (publishable/anon) do Supabase.
2. Envie o conteúdo desta pasta para a raiz do repositório GitHub.
3. Em Settings > Pages, publique a branch `main`, pasta `/docs`.
4. No Supabase, confirme que a migração `0001_initial_schema.sql` já foi aplicada.
5. Faça backup do banco e aplique `0002_commercial_modules.sql` pelo SQL Editor.
6. Configure os secrets das Edge Functions no Supabase; nunca os coloque no frontend.

## Observações importantes
- Este pacote é uma versão de desenvolvimento ampliada, não homologada em produção.
- A equipe/usuários são criados no Supabase Auth; a tabela `profiles` fornece papéis.
- A migração 0002 acrescenta metas, comissões, atividades, etapas e auditoria inicial.
- A interface usa operações reais do Supabase para leads, clientes, planos, metas e comissões. A experiência WhatsApp/IA depende de Edge Functions implantadas e secrets válidos.
- Faça homologação com usuários e dados de teste antes de cadastrar dados reais.
\n## SL Crédito (DEV)\n- Solicitações internas com consentimento expresso registrado.\n- Leitura, parecer e revisão restritos a administradores/gestores por RLS.\n- Não consulta Serasa nem qualquer birô automaticamente; não armazena CPF ou documentos neste módulo inicial.\n- A migração `0003_sl_credito.sql` depende de `0001` e `0002`.\n