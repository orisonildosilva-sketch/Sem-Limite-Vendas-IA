# Sem Limite Vendas IA 2.0

Frontend web para GitHub Pages, autenticação e dados no Supabase, com Edge Functions para IA e WhatsApp.

## Conteúdo
- `docs/`: aplicação web publicada pelo GitHub Pages.
- `docs/js/app.js`: navegação e operações conectadas ao Supabase.
- `docs/css/style.css`: interface responsiva.
- `supabase/migrations/`: esquema inicial, módulos comerciais e SL Crédito.
- `supabase/functions/`: endpoints protegidos de IA e WhatsApp.

## Implantação e homologação
1. Trabalhe primeiro na branch `dev/ixc-integration`; não publique a branch `main` nesta etapa.
2. Crie um projeto Supabase separado para DEV e configure `docs/config.js` apenas com Project URL e chave pública (publishable/anon).
3. Aplique as migrações em ordem: `0001_initial_schema.sql`, `0002_commercial_modules.sql` e `0003_sl_credito.sql`.
4. Crie o usuário administrador inicial e confira o papel em `profiles`.
5. Implante as Edge Functions e configure os secrets no painel Supabase.
6. Siga `docs/DEPLOYMENT_DEV.md` e `docs/TESTES_HOMOLOGACAO_DEV.md` para validar o ambiente.
7. Só publique produção após homologação e autorização explícita.

## Observações importantes
- Este pacote é uma versão de desenvolvimento ampliada, não homologada em produção.
- A equipe/usuários são criados no Supabase Auth; a tabela `profiles` fornece papéis.
- A migração 0002 acrescenta metas, comissões, atividades, etapas e auditoria inicial.
- A interface usa operações reais do Supabase para leads, clientes, planos, metas e comissões. A experiência WhatsApp/IA depende de Edge Functions implantadas e secrets válidos.
- Faça homologação com usuários e dados de teste antes de cadastrar dados reais.
\n## SL Crédito (DEV)\n- Solicitações internas com consentimento expresso registrado.\n- Leitura, parecer e revisão restritos a administradores/gestores por RLS.\n- Não consulta Serasa nem qualquer birô automaticamente; não armazena CPF ou documentos neste módulo inicial.\n- A migração `0003_sl_credito.sql` depende de `0001` e `0002`.\n