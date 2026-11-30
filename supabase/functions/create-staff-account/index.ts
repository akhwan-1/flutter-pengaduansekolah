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
    const authHeader = req.headers.get("Authorization") ?? "";
    const token = authHeader.replace("Bearer ", "").trim();
    if (!token) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const admin = createClient(supabaseUrl, serviceRoleKey, { auth: { autoRefreshToken: false, persistSession: false } });

    const { data: userData, error: userErr } = await admin.auth.getUser(token);
    if (userErr || !userData?.user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }
    const callerId = userData.user.id;
    const { data: callerProfile } = await admin.from("profiles").select("role").eq("id", callerId).maybeSingle();
    if (callerProfile?.role !== "admin") {
      return new Response(JSON.stringify({ error: "Hanya admin" }), { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    const { username, nama, password } = await req.json();
    if (!username || !nama || !password) {
      return new Response(JSON.stringify({ error: "Data tidak lengkap" }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }
    if (String(password).length < 6) {
      return new Response(JSON.stringify({ error: "Password minimal 6 karakter" }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    // ensure siswa master row exists (nis = username) for FK
    const { data: existingSiswa } = await admin.from("siswa").select("nis").eq("nis", String(username).trim()).maybeSingle();
    if (!existingSiswa) {
      await admin.from("siswa").insert({ nis: String(username).trim(), nama: String(nama).trim(), kelas: "Petugas" });
    } else {
      await admin.from("siswa").update({ nama: String(nama).trim() }).eq("nis", String(username).trim());
    }

    const email = `${String(username).trim()}@petugas.app`;
    const { data: created, error: createErr } = await admin.auth.admin.createUser({
      email,
      password: String(password),
      email_confirm: true,
      user_metadata: { username: String(username).trim(), role: "petugas" },
    });
    if (createErr) throw createErr;
    const uid = created.user?.id;
    if (!uid) throw new Error("Gagal membuat user");

    const { error: profErr } = await admin.from("profiles").upsert({
      id: uid,
      nis: String(username).trim(),
      role: "petugas",
      account_status: "active",
    });
    if (profErr) throw profErr;

    return new Response(JSON.stringify({ success: true, uid }), { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e?.message ?? e) }), { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  }
});