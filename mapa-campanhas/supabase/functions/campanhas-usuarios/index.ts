// Usuários do Mapa de Campanhas (criar/remover). Separado do GGP: não lê nem grava public.perfis.
// Só executa se quem chama tiver papel "dono" em campanhas.papeis.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";

const DOMINIO_LOGIN = "campanhas.local";
const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const papeis = () => admin.schema("campanhas").from("papeis");

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: CORS_HEADERS });
  if (req.method !== "POST") return json({ error: "Método não permitido" }, 405);

  const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
  const { data: { user }, error: userErr } = await admin.auth.getUser(token);
  if (userErr || !user) return json({ error: "Sessão inválida, entre novamente" }, 401);
  const { data: eu } = await papeis().select("papel").eq("user_id", user.id).maybeSingle();
  if (eu?.papel !== "dono") return json({ error: "Somente o Dono pode gerenciar usuários" }, 403);

  let body: Record<string, unknown>;
  try { body = await req.json(); } catch { return json({ error: "JSON inválido" }, 400); }

  if (body.action === "create") {
    const usuario = String(body.usuario || "").trim().toLowerCase();
    const nome = String(body.nome || "").trim();
    const senha = String(body.senha || "");
    const papel = ["admin", "tecnico", "leitor"].includes(String(body.papel)) ? String(body.papel) : "leitor";
    if (!/^[a-z0-9._-]+$/.test(usuario)) return json({ error: "Use só letras sem acento, números, ponto ou hífen no login" }, 400);
    if (senha.length < 8) return json({ error: "A senha precisa ter pelo menos 8 caracteres" }, 400);

    const { data: criado, error } = await admin.auth.admin.createUser({
      email: `${usuario}@${DOMINIO_LOGIN}`, password: senha, email_confirm: true,
    });
    if (error) return json({ error: /already/i.test(error.message) ? "Esse login já existe no Mapa de Campanhas" : error.message }, 400);
    const { error: papErr } = await papeis().upsert({ user_id: criado.user.id, usuario, nome, papel, updated_by: user.id });
    if (papErr) {
      await admin.auth.admin.deleteUser(criado.user.id);
      return json({ error: "Não foi possível salvar o usuário: " + papErr.message }, 400);
    }
    return json({ ok: true, user_id: criado.user.id });
  }

  if (body.action === "delete") {
    const id = String(body.user_id || "");
    const { data: alvo } = await papeis().select("papel").eq("user_id", id).maybeSingle();
    if (!alvo) return json({ error: "Usuário não encontrado" }, 404);
    if (alvo.papel === "dono") return json({ error: "O Dono não pode ser removido" }, 400);
    const { data: conta } = await admin.auth.admin.getUserById(id);
    // Login do GGP só perde o acesso aqui; a conta dele continua no GGP
    const { error } = conta?.user?.email?.endsWith("@" + DOMINIO_LOGIN)
      ? await admin.auth.admin.deleteUser(id)
      : await papeis().delete().eq("user_id", id);
    if (error) return json({ error: error.message }, 400);
    return json({ ok: true });
  }

  return json({ error: "Ação desconhecida" }, 400);
});
