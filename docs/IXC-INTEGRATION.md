# Integração Sem Limite Vendas IA ↔ IXC Provedor

Status: desenvolvimento / não homologado. Esta documentação não habilita gravações no IXC.

## Arquitetura

- O painel GitHub Pages continua sendo apenas frontend.
- Supabase Auth/RLS mantém usuários, permissões, leads, conversas e trilha de auditoria.
- Uma Edge Function protegida será o único ponto de acesso ao IXC.
- O navegador e o modelo GPT nunca recebem host privado, token Basic Auth ou credenciais do IXC.
- O IXC é a fonte oficial para clientes, planos de venda, contratos e ordens de serviço.
- O Supabase mantém o vínculo entre lead/conversa e os IDs criados no IXC.

## Credenciais e rede

Criar no IXC um grupo exclusivo para integração e um usuário API exclusivo, com permissões mínimas. Liberar somente os IPs de saída do serviço de integração. A documentação oficial IXC exige Basic Auth, token gerado para usuário com acesso à API, permissões no grupo e liberação de IP.

Configurar somente em Supabase Edge Function Secrets (nunca no GitHub ou frontend):
- IXC_BASE_URL: https://100limitetelecom.com.br (confirmado pelo endereço de login informado; a API ainda precisa de teste autenticado).
- IXC_API_USERNAME: usuário dedicado da integração.
- IXC_API_TOKEN: token de acesso gerado pelo IXC.
- IXC_API_TIMEOUT_MS: timeout opcional.

Não enviar tokens, senhas ou dados reais de clientes pelo chat. Não reutilizar usuário administrador.

## Escopo por etapas

### Etapa 1 — leitura e homologação
1. Verificar conexão e autenticação.
2. Listar planos de venda ativos (vd_contratos).
3. Pesquisar cliente por CPF/CNPJ e telefone, com acesso restrito.
4. Registrar logs sem armazenar token, senha, CPF completo ou payload sensível.

### Etapa 2 — pré-venda e cobertura
1. Confirmar quais recursos/rotas do IXC estão habilitados para consulta de viabilidade/cobertura.
2. Mapear campos de endereço, cidade, condomínio, CTO/porta e disponibilidade usados pela Sem Limite.
3. Só informar cobertura quando houver resposta positiva do IXC ou sistema de viabilidade homologado.

### Etapa 3 — contratação controlada
1. Criar cliente somente após validação de identidade, consentimento e deduplicação.
2. Criar contrato a partir de um plano de venda e modelo/tipo de contrato previamente aprovados.
3. Gerar/enviar assinatura digital conforme módulo contratado (ex.: IXC Assina, se disponível).
4. Criar OS de instalação somente após contrato aceito e regras comerciais cumpridas.
5. Não ativar contrato nem agendar instalação automaticamente sem regras e confirmações explícitas.

### Etapa 4 — produção
- Idempotência por lead/conversa e chave de operação para impedir cliente, contrato ou OS duplicados.
- Aprovação humana configurável por valor, risco, exceção ou divergência cadastral.
- Auditoria com usuário/IA, ação, data, IDs IXC e resultado.
- Retry controlado, fila de falhas e reconciliação com o IXC.

## Endpoints de referência

A documentação pública de referência apresenta:
- GET/listagem: /webservice/v1/vd_contratos com cabeçalho ixcsoft: listar.
- GET/listagem: /webservice/v1/cliente com cabeçalho ixcsoft: listar.
- POST/inserção de cliente: /webservice/v1/cliente.
- POST/inserção de contrato: /webservice/v1/cliente_contrato.
- POST de OS: precisa ser mapeado conforme os assuntos, setores, técnicos e campos obrigatórios da instalação da Sem Limite.

A documentação de referência não substitui a documentação habilitada na instância da empresa. Os campos obrigatórios, permissões e métodos devem ser testados no ambiente de homologação da Sem Limite antes de qualquer gravação.

## Critérios de aceite

- Consulta de planos retorna dados reais do IXC e coincide com o catálogo aprovado.
- Busca de cliente não expõe dados pessoais a usuários sem permissão.
- Nenhuma escrita em produção durante testes.
- Teste de duplicidade, timeout, erro de autenticação e indisponibilidade.
- Contrato e OS só são criados após aceite do cliente e validações obrigatórias.
- Segredos permanecem apenas nos secrets do backend.

## Próxima informação necessária

Base URL informada: https://100limitetelecom.com.br. A tela /app/login não é o endpoint da API. Próximo passo: validar acesso autenticado a /webservice/v1 com usuário/token de integração e IP liberado. O token deve ser criado e configurado diretamente nos Secrets do Supabase, nunca compartilhado no chat.
