import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { nis, nama, kelas, password } = await req.json();
    if (!nis || !nama || !kelas || !password) {
      return new Response(JSON.stringify({ error: "Data tidak lengkap" }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }
    if (String(password).length < 6) {
      return new Response(JSON.stringify({ error: "Password minimal 6 karakter" }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const admin = createClient(supabaseUrl, serviceRoleKey, { auth: { autoRefreshToken: false, persistSession: false } });

    // validate NIS exists
    const { data: siswa, error: siswaErr } = await admin.from("siswa").select("nis").eq("nis", String(nis).trim()).maybeSingle();
    if (siswaErr) throw siswaErr;
    if (!siswa) {
      // insert master siswa if not exists
      const { error: insErr } = await admin.from("siswa").insert({ nis: String(nis).trim(), nama: String(nama).trim(), kelas: String(kelas).trim() });
      if (insErr) throw insErr;
    } else {
      await admin.from("siswa").update({ nama: String(nama).trim(), kelas: String(kelas).trim() }).eq("nis", String(nis).trim());
    }

    const email = `${String(nis).trim()}@siswa.app`;
    const { data: created, error: createErr } = await admin.auth.admin.createUser({
      email,
      password: String(password),
      email_confirm: true,
      user_metadata: { nis: String(nis).trim(), role: "siswa" },
    });
    if (createErr) throw createErr;
    const uid = created.user?.id;
    if (!uid) throw new Error("Gagal membuat user");

    const { error: profErr } = await admin.from("profiles").upsert({ id: uid, nis: String(nis).trim(), role: "siswa", account_status: "pending" });
    if (profErr) throw profErr;

    return new Response(JSON.stringify({ success: true, uid }), { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e?.message ?? e) }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  }
});