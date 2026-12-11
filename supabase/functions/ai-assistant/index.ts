import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return reply({ error: 'Método não permitido' }, 405);

  try {
    const url = Deno.env.get('SUPABASE_URL');
    const anon = Deno.env.get('SUPABASE_ANON_KEY');
    const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !anon || !service) throw new Error('Ambiente Supabase incompleto.');

    const auth = req.headers.get('Authorization');
    if (!auth?.startsWith('Bearer ')) return reply({ error: 'Não autenticado' }, 401);

    const userClient = createClient(url, anon, { global: { headers: { Authorization: auth } } });
    const { data: { user }, error: authError } = await userClient.auth.getUser();
    if (authError || !user) return reply({ error: 'Sessão inválida' }, 401);

    const admin = createClient(url, service);
    const { data: profile, error: profileError } = await admin
      .from('profiles').select('active').eq('id', user.id).maybeSingle();
    if (profileError || !profile?.active) return reply({ error: 'Usuário sem permissão ativa' }, 403);

    const body = await req.json();
    const message = typeof body.message === 'string' ? body.message.trim() : '';
    if (!message) return reply({ error: 'Informe a mensagem' }, 400);
    if (message.length > 4000) return reply({ error: 'A mensagem deve ter no máximo 4.000 caracteres' }, 400);

    const history = Array.isArray(body.history)
      ? body.history.slice(-8).filter((item: any) =>
          item && ['user', 'assistant'].includes(item.role) &&
          typeof item.content === 'string' && item.content.trim().length > 0
        ).map((item: any) => ({ role: item.role, content: item.content.slice(0, 2000) }))
      : [];

    const key = Deno.env.get('OPENAI_API_KEY');
    if (!key) throw new Error('Configure OPENAI_API_KEY nos Secrets do Supabase.');

    const [{ data: plans, error: plansError }, { data: settings, error: settingsError }] = await Promise.all([
      admin.from('plans').select('name,category,speed,price,description').eq('active', true),
      admin.from('ai_settings').select('system_prompt').eq('id', 1).maybeSingle(),
    ]);
    if (plansError || settingsError) throw new Error('Não foi possível carregar catálogo ou configurações da IA.');

    const instructions = (settings?.system_prompt || 'Você é o assistente comercial da Sem Limite Telecom.')
      + '\nUse os planos ativos abaixo como única fonte de preços. Não invente cobertura, disponibilidade ou condições.\n'
      + JSON.stringify(plans || []);

    const response = await fetch('https://api.openai.com/v1/responses', {
      method: 'POST',
      headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: Deno.env.get('OPENAI_MODEL') || 'gpt-4.1-mini',
        instructions,
        input: [...history, { role: 'user', content: message }],
        max_output_tokens: 700,
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      console.error('OpenAI request failed:', data.error?.type || response.status);
      return reply({ error: 'O assistente de IA está indisponível no momento.' }, 502);
    }
    const answer = data.output?.flatMap((item: any) => item.content || [])
      .filter((item: any) => item.type === 'output_text')
      .map((item: any) => item.text).join('\n') || 'Não consegui gerar uma resposta.';
    return reply({ answer });
  } catch (error) {
    console.error('ai-assistant:', error);
    return reply({ error: error instanceof Error ? error.message : 'Falha interna no assistente.' }, 400);
  }
});
