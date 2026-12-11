# Checklist de homologação — Sem Limite Vendas IA (DEV)

Este roteiro deve ser executado somente em um projeto Supabase separado para desenvolvimento, usando dados fictícios. Não habilite produção durante esta homologação.

## 1. Preparação
- [ ] Projeto Supabase DEV criado na conta da Sem Limite.
- [ ] Project URL e chave pública configuradas em `docs/config.js`.
- [ ] Migrações 0001, 0002 e 0003 aplicadas nessa ordem.
- [ ] Primeiro usuário criado em Supabase Auth.
- [ ] Perfil inicial promovido a `admin` conforme instruções da migração 0001.
- [ ] Edge Functions implantadas: `ai-assistant`, `whatsapp-send`, `whatsapp-webhook`.
- [ ] Secrets configurados no painel Supabase, sem gravar segredos no GitHub ou frontend.

## 2. Autenticação e permissões
- [ ] Login com usuário ativo funciona.
- [ ] Logout encerra a sessão.
- [ ] Usuário sem perfil ativo não acessa os módulos.
- [ ] Vendedor consulta somente suas próprias comissões e metas individuais.
- [ ] Gestor consegue consultar e administrar metas e comissões.
- [ ] SL Crédito: vendedor registra solicitação consentida; somente gestão revisa.
- [ ] Usuário não autorizado recebe erro 401/403 nas Edge Functions.

## 3. Operação comercial
- [ ] Criar, listar e alterar etapa de lead.
- [ ] Listar clientes.
- [ ] Criar e listar planos.
- [ ] Criar meta como gestor.
- [ ] Registrar comissão do próprio vendedor.
- [ ] Exportar relatório de leads em CSV.
- [ ] Verificar se erros de tabelas ausentes/RLS são exibidos claramente.

## 4. Assistente IA
- [ ] Sem `OPENAI_API_KEY`, a função informa indisponibilidade sem expor segredo.
- [ ] Com chave de DEV, responder pergunta comercial de teste.
- [ ] Resposta usa somente catálogo ativo como fonte de preços.
- [ ] Mensagem acima do limite é rejeitada.
- [ ] Histórico recebido é limitado e filtrado para papéis `user` e `assistant`.
- [ ] Confirmar que a IA não inventa cobertura, disponibilidade, preço ou condição.

## 5. WhatsApp
- [ ] Configurar número de teste da Meta e credenciais próprias de DEV.
- [ ] Confirmar que chamada sem sessão recebe 401.
- [ ] Testar envio apenas para número de teste autorizado.
- [ ] Conferir registro da mensagem enviada na tabela `messages`.
- [ ] Validar inscrição do webhook com `META_VERIFY_TOKEN`.
- [ ] Enviar evento de teste com assinatura válida e conferir registro.
- [ ] Evento com assinatura inválida deve ser rejeitado.
- [ ] Manter resposta automática da IA desativada até aprovação do roteiro comercial.

## 6. SL Crédito e privacidade
- [ ] Consentimento expresso é obrigatório para registrar solicitação.
- [ ] Não inserir CPF, documentos ou dados bancários no módulo inicial.
- [ ] Não há consulta automática a Serasa ou outro birô.
- [ ] Parecer e observações ficam restritos à gestão.
- [ ] Conferir registros de auditoria das alterações.

## 7. Critério de aprovação
- [ ] Todos os testes críticos de autenticação, RLS e privacidade passaram.
- [ ] IA e WhatsApp foram testados com credenciais de teste.
- [ ] Nenhum segredo foi incluído no repositório.
- [ ] Erros e limitações conhecidos foram documentados.
- [ ] Aprovação explícita recebida antes de qualquer publicação em produção.

**Estado inicial:** pendente de projeto Supabase DEV e credenciais de teste. A presença deste checklist não significa que os testes já foram executados.
