import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const URL = Deno.env.get("SUPABASE_URL")!;
const KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const admin = createClient(URL, KEY, { auth: { persistSession: false } });
const EXPECTED_SHA = "cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587";
const RELEASE = "CMS-MCD-LCD-2026-12-27";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const reply = (data: unknown, status = 200) => new Response(JSON.stringify(data), {
  status, headers: { ...cors, "content-type": "application/json", "cache-control": "no-store" },
});
async function rpc(name: string, body: unknown) {
  const r = await fetch(URL + "/rest/v1/rpc/" + name, {
    method: "POST",
    headers: { apikey: KEY, authorization: "Bearer " + KEY, "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  const t = await r.text();
  if (!r.ok) throw new Error(name + " failed (" + r.status + "): " + t.slice(0, 400));
  return Number(t);
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "POST required" }, 405);
  try {
    const token = (req.headers.get("authorization") || "").replace(/^Bearer\s+/i, "");
    if (!token || token === KEY) return reply({ error: "Administrator session required" }, 401);
    const { data: user, error: authError } = await admin.auth.getUser(token);
    if (authError || !user.user) return reply({ error: "Invalid administrator session" }, 401);
    const { data: role, error: roleError } = await admin.from("dmevia_admins").select("role").eq("user_id", user.user.id).maybeSingle();
    if (roleError || role?.role !== "admin") return reply({ error: "Administrator access required" }, 403);

    const body = await req.json();
    const docs = body.documents;
    const associations = body.associations;
    if (body.archive_sha256 !== EXPECTED_SHA) return reply({ error: "CMS archive SHA-256 mismatch" }, 400);
    if (!Array.isArray(docs) || docs.length !== 58 || !Array.isArray(associations) || associations.length !== 1917) {
      return reply({ error: "Expected exactly 58 active DME MAC LCD documents and 1,917 HCPCS associations" }, 400);
    }
    if (associations.some((x: any) => !/^[A-Z][0-9]{4}$/.test(x.hcpcs_code || ""))) {
      return reply({ error: "Only HCPCS Level II identifiers are accepted" }, 400);
    }
    if (docs.some((x: any) => x.status !== "A" || x.display_id || !Array.isArray(x.dme_mac_jurisdictions) || x.dme_mac_jurisdictions.length < 1 || x.dme_mac_jurisdictions.some((j: string) => !["A","B","C","D"].includes(j)))) {
      return reply({ error: "LCD active status, proposal exclusion or DME MAC jurisdiction validation failed" }, 400);
    }
    if (body.commit !== true) return reply({
      dry_run: true, archive_sha256: EXPECTED_SHA, active_dme_mac_lcd_documents: docs.length,
      hcpcs_level_ii_associations: associations.length,
      unique_hcpcs_codes: new Set(associations.map((x: any) => x.hcpcs_code)).size,
      dme_mac_jurisdictions: ["A","B","C","D"], loaded_documents: 0, loaded_associations: 0,
    });

    await rpc("dmevia_register_mcd_lcd_archive", {
      p_release_version: RELEASE, p_checksum_sha256: EXPECTED_SHA,
      p_document_count: docs.length, p_hcpcs_association_count: associations.length,
    });
    let loadedDocs = 0;
    for (let i = 0; i < docs.length; i += 25) {
      loadedDocs += await rpc("dmevia_import_mcd_lcd_documents_batch", {
        p_release_version: RELEASE, p_rows: docs.slice(i, i + 25),
      });
    }
    let loadedAssociations = 0;
    for (let i = 0; i < associations.length; i += 100) {
      loadedAssociations += await rpc("dmevia_import_mcd_lcd_hcpcs_batch", {
        p_release_version: RELEASE, p_rows: associations.slice(i, i + 100),
      });
    }
    return reply({
      imported: true, archive_sha256: EXPECTED_SHA,
      active_dme_mac_lcd_documents: docs.length, loaded_documents: loadedDocs,
      hcpcs_level_ii_associations: associations.length, loaded_associations: loadedAssociations,
      release_status: "received",
    });
  } catch (e) {
    return reply({ error: e instanceof Error ? e.message : "MCD upload failed" }, 400);
  }
});