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
    const client = createClient(url, anon, { global: { headers: { Authorization: auth } } });
    const { data: { user }, error: authError } = await client.auth.getUser();
    if (authError || !user) return reply({ error: 'Sessão inválida' }, 401);

    const admin = createClient(url, service);
    const { data: profile, error: profileError } = await admin
      .from('profiles').select('active').eq('id', user.id).maybeSingle();
    if (profileError || !profile?.active) return reply({ error: 'Usuário sem permissão ativa' }, 403);

    const payload = await req.json();
    const to = typeof payload.to === 'string' ? payload.to.replace(/\D/g, '') : '';
    const message = typeof payload.message === 'string' ? payload.message.trim() : '';
    if (!/^\d{10,15}$/.test(to)) return reply({ error: 'Informe telefone internacional com DDI, somente números.' }, 400);
    if (!message) return reply({ error: 'Informe a mensagem.' }, 400);
    if (message.length > 4096) return reply({ error: 'A mensagem deve ter no máximo 4.096 caracteres.' }, 400);

    const token = Deno.env.get('META_ACCESS_TOKEN');
    const phoneId = Deno.env.get('META_PHONE_NUMBER_ID');
    const version = Deno.env.get('META_GRAPH_VERSION') || 'v23.0';
    if (!token || !phoneId) throw new Error('Configure META_ACCESS_TOKEN e META_PHONE_NUMBER_ID nos Secrets do Supabase.');

    const response = await fetch(`https://graph.facebook.com/${version}/${phoneId}/messages`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        messaging_product: 'whatsapp',
        recipient_type: 'individual',
        to,
        type: 'text',
        text: { preview_url: false, body: message },
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      console.error('Meta send failed:', data.error?.code || response.status);
      return reply({ error: 'A Meta não aceitou o envio. Confira o número e a configuração do WhatsApp.' }, 502);
    }

    const messageId = data.messages?.[0]?.id || null;
    const { error: logError } = await admin.from('messages').insert({
      wa_message_id: messageId,
      phone: to,
      direction: 'out',
      body: message,
      status: 'sent',
    });
    if (logError) console.error('WhatsApp sent but message log failed:', logError.message);

    return reply({ ok: true, message_id: messageId, logged: !logError });
  } catch (error) {
    console.error('whatsapp-send:', error);
    return reply({ error: error instanceof Error ? error.message : 'Falha interna no envio.' }, 400);
  }
});
