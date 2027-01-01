import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";
import { unzipSync } from "npm:fflate@0.8.2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const HCPCS_URL = "https://www.cms.gov/files/zip/january-2027-alpha-numeric-hcpcs-file.zip";
const FEE_URL = "https://www.cms.gov/files/zip/dme27.zip";
const HCPCS_SHA = "3431c598c98c8a0821c15e1eb558f4db5dc6adbb9a4382e7a5d1e389bf2106dd";
const FEE_SHA = "8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c";
const HCPCS_RELEASE = "CMS-HCPCS-2027-01";
const FEE_RELEASE = "CMS-DMEPOS-FEE-2027-01";
const PEN_RELEASE = "CMS-DMEPOS-PEN-2027-01";
const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, { auth: { persistSession: false } });

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: { ...corsHeaders, "content-type": "application/json", "cache-control": "no-store" } });
}
function sha256(bytes: Uint8Array) {
  return crypto.subtle.digest("SHA-256", bytes).then((hash) =>
    [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, "0")).join("")
  );
}
function cmsText(files: Record<string, Uint8Array>, name: string) {
  const key = Object.keys(files).find((k) => k.toLowerCase().endsWith(name.toLowerCase()));
  if (!key) throw new Error("Expected CMS archive member missing: " + name);
  return new TextDecoder("windows-1252").decode(files[key]);
}
async function downloadCms(url: string, expectedSha: string, maxBytes: number) {
  const response = await fetch(url, { headers: { "user-agent": "DMEvia-CMS-Reference-Importer/1.0" } });
  if (!response.ok) throw new Error("CMS download failed: HTTP " + response.status);
  const bytes = new Uint8Array(await response.arrayBuffer());
  if (bytes.length > maxBytes) throw new Error("CMS archive exceeds configured size limit");
  const digest = await sha256(bytes);
  if (digest !== expectedSha) throw new Error("CMS archive SHA-256 mismatch; refusing import");
  return unzipSync(bytes, { filter: (file) => !file.name.startsWith("__MACOSX/") });
}
function parseDate(value: string) {
  const v = (value || "").trim();
  if (!/^\d{8}$/.test(v) || v === "00000000") return null;
  return v.slice(0, 4) + "-" + v.slice(4, 6) + "-" + v.slice(6, 8);
}
function parseHcpcs(text: string) {
  const rows = new Map<string, any>();
  let current: any = null;
  for (const line of text.split(/\r?\n/)) {
    if (line.length < 11) continue;
    const type = line.slice(10, 11);
    if (type === "3") {
      const code = line.slice(0, 5).trim().toUpperCase();
      if (!/^[A-Z][0-9]{4}$/.test(code)) continue;
      const added = parseDate(line.slice(268, 276));
      const effective = parseDate(line.slice(276, 284));
      const terminated = parseDate(line.slice(284, 292));
      current = {
        hcpcs_code: code,
        short_description: line.slice(91, 119).trim(),
        long_description: line.slice(11, 91).trim(),
        effective_from: added || effective,
        effective_through: terminated,
        action_code: line.slice(292, 293).trim() || null,
        source_row: { sequence_number: line.slice(5, 10).trim(), record_type: type, code_added_date: added, action_effective_date: effective, termination_date: terminated },
      };
      rows.set(code, current);
    } else if (type === "4" && current) {
      const continuation = line.slice(11, 91).trim();
      if (continuation) current.long_description = (current.long_description + " " + continuation).trim();
    } else if (type === "7" || type === "8") {
      // Modifiers are deliberately not inserted into the procedure-code table.
      current = null;
    }
  }
  return [...rows.values()];
}
function num(value: string) {
  const v = (value || "").trim();
  if (!v) return null;
  const n = Number(v);
  if (!Number.isFinite(n) || n < 0) throw new Error("Invalid fee value in CMS file");
  return n;
}
function parsePenFees(text: string) {
  const grouped = new Map<string, any>();
  let records = 0;
  for (const line of text.split(/\r?\n/)) {
    if (!line.startsWith("2027~")) continue;
    const p = line.split("~");
    if (p.length !== 9) throw new Error("Unexpected CMS PEN ASCII record layout");
    const [year, codeRaw, mod1Raw, mod2Raw, baseRaw, stateRaw, updatedRaw, ruralRaw, descRaw] = p;
    const code = codeRaw.trim().toUpperCase();
    if (!/^[A-Z][0-9]{4}$/.test(code)) throw new Error("Invalid HCPCS code in CMS PEN file");
    const state = stateRaw.trim();
    if (!state) throw new Error("Missing state/territory in CMS PEN record");
    const mod1 = mod1Raw.trim().toUpperCase();
    const mod2 = mod2Raw.trim().toUpperCase();
    const rural = ruralRaw.trim().toUpperCase();
    if (rural && rural !== "R") throw new Error("Invalid PEN rural indicator");
    const key = [code, mod1, mod2].join("|");
    const stateRate = {
      original_base_year_fee: num(baseRaw),
      updated_fee_schedule_amount: num(updatedRaw),
      rural_indicator: rural || null,
    };
    const prior = grouped.get(key);
    if (!prior) {
      grouped.set(key, {
        hcpcs_code: code, modifier_1: mod1, modifier_2: mod2,
        state_rates: { [state]: stateRate }, description: descRaw.trim(),
        source_row: { year, state_records: 1 },
      });
    } else {
      if (prior.state_rates[state]) throw new Error("Duplicate state record for PEN fee combination");
      prior.state_rates[state] = stateRate;
      prior.source_row.state_records += 1;
      if (prior.description !== descRaw.trim()) throw new Error("Conflicting PEN descriptions within combination");
    }
    records++;
  }
  const rows = [...grouped.values()];
  for (const row of rows) {
    if (Object.keys(row.state_rates).length !== 53) throw new Error("PEN fee combination does not contain 53 state/territory rows");
  }
  return { rows, sourceRecords: records };
}
function parseFees(text: string) {
  const grouped = new Map<string, any>();
  let records = 0;
  for (const line of text.split(/\r?\n/)) {
    if (!line.startsWith("2027~")) continue;
    const p = line.split("~");
    if (p.length !== 17) throw new Error("Unexpected DMEPOS ASCII record layout");
    const [year, codeRaw, mod1Raw, mod2Raw, jurisdiction, category, status, region, stateRaw, baseRaw, ceilingRaw, floorRaw, updatedRaw, gap, pricing, rural, desc] = p;
    const code = codeRaw.trim().toUpperCase();
    if (!/^[A-Z][0-9]{4}$/.test(code)) throw new Error("Invalid HCPCS Level II code in DMEPOS fee file");
    const state = stateRaw.trim();
    if (!state) throw new Error("Missing state/territory in DMEPOS fee record");
    const key = [code, mod1Raw.trim(), mod2Raw.trim(), jurisdiction.trim(), category.trim()].join("|");
    const stateRate = {
      updated_fee_schedule_amount: num(updatedRaw),
      original_base_year_fee: num(baseRaw),
      rural_indicator: rural.trim() || null,
    };
    const prior = grouped.get(key);
    if (!prior) {
      grouped.set(key, {
        hcpcs_code: code, modifier_1: mod1Raw.trim(), modifier_2: mod2Raw.trim(),
        jurisdiction_code: jurisdiction.trim(), category_code: category.trim(),
        ceiling: num(ceilingRaw), floor: num(floorRaw), original_base_year_fee: num(baseRaw),
        updated_fee_schedule_amount: num(updatedRaw), fee_status: status.trim(),
        region_code: region.trim(), gap_fill_indicator: gap.trim(),
        pricing_change_indicator: pricing.trim(), rural_indicator: rural.trim(),
        state_rates: { [state]: stateRate }, description: desc.trim(),
        source_row: { year, state_records: 1 },
      });
    } else {
      if (prior.state_rates[state]) throw new Error("Duplicate state record for fee combination");
      if (prior.ceiling !== num(ceilingRaw) || prior.floor !== num(floorRaw)) throw new Error("Conflicting fee ceiling/floor within combination");
      prior.state_rates[state] = stateRate;
      prior.source_row.state_records += 1;
    }
    records++;
  }
  const values = [...grouped.values()];
  for (const row of values) {
    if (Object.keys(row.state_rates).length !== 53) throw new Error("Fee combination does not contain 53 state/territory rows");
  }
  return { rows: values, sourceRecords: records };
}
async function rpc(name: string, body: unknown) {
  const response = await fetch(SUPABASE_URL + "/rest/v1/rpc/" + name, {
    method: "POST",
    headers: { apikey: SERVICE_ROLE_KEY, authorization: "Bearer " + SERVICE_ROLE_KEY, "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  const text = await response.text();
  if (!response.ok) throw new Error(name + " failed: " + response.status + " " + text.slice(0, 500));
  return Number(text);
}
async function importBatches(name: string, release: string, rows: any[], size: number) {
  let inserted = 0;
  for (let i = 0; i < rows.length; i += size) {
    inserted += await rpc(name, { p_release_version: release, p_rows: rows.slice(i, i + size) });
  }
  return inserted;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "POST required" }, 405);
  try {
    const bearer = req.headers.get("authorization") || "";
    const token = bearer.replace(/^Bearer\s+/i, "");
    if (!token || token === SERVICE_ROLE_KEY) return json({ error: "Valid administrator user session required" }, 401);
    const { data: userData, error: userError } = await admin.auth.getUser(token);
    if (userError || !userData.user) return json({ error: "Invalid user session" }, 401);
    const { data: adminRow, error: adminError } = await admin.from("dmevia_admins").select("user_id").eq("user_id", userData.user.id).maybeSingle();
    if (adminError || !adminRow) return json({ error: "Administrator access required" }, 403);
    const input = await req.json().catch(() => ({}));
    const dataset = input.dataset || "both";
    const commit = input.commit === true;
    if (!["both", "hcpcs", "fees", "pen_fees"].includes(dataset)) return json({ error: "Invalid dataset selector" }, 400);

    const result: any = { commit, datasets: {} };
    if (dataset === "both" || dataset === "hcpcs") {
      const archive = await downloadCms(HCPCS_URL, HCPCS_SHA, 25 * 1024 * 1024);
      const records = parseHcpcs(cmsText(archive, "HCPC2027_JAN_ANWEB.txt"));
      if (records.length !== 8929) throw new Error("HCPCS record count mismatch: " + records.length);
      const uniqueHcpcsCodes = new Set(records.map((r) => r.hcpcs_code)).size;
      if (uniqueHcpcsCodes !== 8929) throw new Error("HCPCS uniqueness mismatch: expected 8929 unique procedure codes, found " + uniqueHcpcsCodes);
      result.datasets.hcpcs = { archive_sha256: HCPCS_SHA, procedure_records: records.length, unique_codes: uniqueHcpcsCodes, sample: records.slice(0, 3).map((r) => ({ code: r.hcpcs_code, short_description: r.short_description })), loaded: 0 };
      if (commit) result.datasets.hcpcs.loaded = await importBatches("dmevia_import_hcpcs_batch", HCPCS_RELEASE, records, 500);
    }
    if (dataset === "both" || dataset === "fees" || dataset === "pen_fees") {
      const archive = await downloadCms(FEE_URL, FEE_SHA, 30 * 1024 * 1024);
      if (dataset !== "pen_fees") {
        const parsed = parseFees(cmsText(archive, "DMEPOS27_JAN.txt"));
        if (parsed.rows.length !== 3538 || parsed.sourceRecords !== 187514) throw new Error("DMEPOS record count mismatch: groups=" + parsed.rows.length + ", state_rows=" + parsed.sourceRecords);
        result.datasets.fees = { archive_sha256: FEE_SHA, fee_combinations: parsed.rows.length, state_records: parsed.sourceRecords, distinct_codes: new Set(parsed.rows.map((r) => r.hcpcs_code)).size, sample: parsed.rows.slice(0, 2).map((r) => ({ code: r.hcpcs_code, jurisdiction: r.jurisdiction_code, category: r.category_code, states: Object.keys(r.state_rates).length })), loaded: 0 };
        if (commit) result.datasets.fees.loaded = await importBatches("dmevia_import_fee_batch", FEE_RELEASE, parsed.rows, 100);
      }
      const pen = parsePenFees(cmsText(archive, "DMEPEN27_JAN.txt"));
      if (pen.rows.length !== 50 || pen.sourceRecords !== 2650 || new Set(pen.rows.map((r) => r.hcpcs_code)).size !== 36) throw new Error("PEN record count mismatch: combinations=" + pen.rows.length + ", state_rows=" + pen.sourceRecords);
      result.datasets.pen_fees = { archive_sha256: FEE_SHA, fee_combinations: pen.rows.length, state_records: pen.sourceRecords, distinct_codes: new Set(pen.rows.map((r) => r.hcpcs_code)).size, sample: pen.rows.slice(0, 2).map((r) => ({ code: r.hcpcs_code, modifier_1: r.modifier_1, modifier_2: r.modifier_2, states: Object.keys(r.state_rates).length })), loaded: 0 };
      if (commit) result.datasets.pen_fees.loaded = await importBatches("dmevia_import_pen_fee_batch", PEN_RELEASE, pen.rows, 50);
    }
    return json(result);
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Import failed" }, 400);
  }
});