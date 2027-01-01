import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";
import { unzipSync } from "npm:fflate@0.8.2";
import { parse as parseCsv } from "npm:csv-parse@5.5.6/sync";

const URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const RELEASE = "CMS-MCD-ARTICLE-2026-12-27";
const SOURCE_URL = "https://downloads.cms.gov/medicare-coverage-database/downloads/exports/current_article.zip";
const SHA = "5a920f20f372c3b0e4836109bd5fa08a53da003fd810be11e5d1624b7f8cbdd7";
const admin = createClient(URL, SERVICE_KEY, { auth: { persistSession: false } });
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const reply = (data: unknown, status = 200) => new Response(JSON.stringify(data), {
  status, headers: { ...cors, "content-type": "application/json", "cache-control": "no-store" },
});

async function digest(bytes: Uint8Array) {
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(hash)].map(x => x.toString(16).padStart(2, "0")).join("");
}
function csvFrom(zip: Uint8Array, filename: string, fields: string[]) {
  const members = unzipSync(zip, {
    filter: file => file.name.toLowerCase().endsWith(filename.toLowerCase()),
  });
  const name = Object.keys(members).find(x => x.toLowerCase().endsWith(filename.toLowerCase()));
  if (!name) throw new Error("Required CMS Article CSV missing: " + filename);
  const text = new TextDecoder("windows-1252").decode(members[name]);
  const allowed = new Set(fields);
  return parseCsv(text, {
    bom: true, skip_empty_lines: true, relax_quotes: false, relax_column_count: false,
    columns: (headers: string[]) => {
      const normalized = headers.map(h => h.trim().toLowerCase());
      const missing = fields.filter(field => !normalized.includes(field.toLowerCase()));
      if (missing.length) throw new Error("CMS CSV " + filename + " is missing expected columns: " + missing.join(", "));
      return normalized.map(h => allowed.has(h) ? h : null);
    },
  }) as Record<string, string>[];
}
function dateOnly(v: string | undefined) {
  const s = (v || "").trim();
  if (!s || s.startsWith("1900-01-01") || s === "00000000" || s.startsWith("0000-00-00")) return null;
  if (/^\d{8}$/.test(s)) return s.slice(0,4)+"-"+s.slice(4,6)+"-"+s.slice(6,8);
  if (/^\d{4}-\d{2}-\d{2}/.test(s)) return s.slice(0,10);
  throw new Error("Unrecognized CMS date value: " + s.slice(0,30));
}
function stamp(v: string | undefined) {
  const d = dateOnly(v);
  if (!d) throw new Error("CMS association row is missing last_updated");
  return d + " 00:00:00+00";
}
function truth(v: string | undefined) {
  const s = (v || "").trim().toLowerCase();
  if (["y","yes","true","1"].includes(s)) return "Y";
  if (["n","no","false","0",""].includes(s)) return "N";
  throw new Error("Unexpected CMS boolean marker: " + s);
}
function articleUrl(id: string, version: string) {
  return "https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleId=" +
    encodeURIComponent(id) + "&ver=" + encodeURIComponent(version);
}
async function rpc(name: string, body: unknown) {
  const response = await fetch(URL + "/rest/v1/rpc/" + name, {
    method: "POST",
    headers: { apikey: SERVICE_KEY, authorization: "Bearer " + SERVICE_KEY, "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  const text = await response.text();
  if (!response.ok) throw new Error(name + " failed (" + response.status + "): " + text.slice(0,500));
  return Number(text);
}
async function batches(name: string, rows: Record<string, unknown>[]) {
  let written = 0;
  for (let i=0; i<rows.length; i+=100) {
    written += await rpc(name, { p_release_version: RELEASE, p_rows: rows.slice(i,i+100) });
  }
  return written;
}

Deno.serve(async req => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "POST required" }, 405);
  try {
    const bearer = req.headers.get("authorization") || "";
    const token = bearer.replace(/^Bearer\s+/i, "");
    if (!token || token === SERVICE_KEY) return reply({ error: "Administrator session required" }, 401);
    const { data: userData, error: userError } = await admin.auth.getUser(token);
    if (userError || !userData.user) return reply({ error: "Invalid administrator session" }, 401);
    const { data: adminRow, error: adminError } = await admin.from("dmevia_admins")
      .select("role").eq("user_id", userData.user.id).maybeSingle();
    if (adminError || adminRow?.role !== "admin") return reply({ error: "Administrator access required" }, 403);

    const input = await req.json().catch(() => ({}));
    const commit = input.commit === true;
    const metadataOnly = input.metadata_only === true;
    const response = await fetch(SOURCE_URL, { headers: { "user-agent": "DMEvia-CMS-Article-Importer/1.0" } });
    if (!response.ok) throw new Error("CMS Article archive download failed: HTTP " + response.status);
    const bytes = new Uint8Array(await response.arrayBuffer());
    if (bytes.length > 80 * 1024 * 1024) throw new Error("CMS Article archive exceeds 80 MB safety limit");
    const actualSha = await digest(bytes);
    if (actualSha !== SHA) return reply({
      error: "CMS Article archive checksum mismatch; refusing import",
      expected_sha256: SHA, actual_sha256: actualSha,
    }, 409);

    const outer = unzipSync(bytes, {
      filter: file => file.name.toLowerCase().endsWith("current_article_csv.zip"),
    });
    const nestedName = Object.keys(outer).find(x => x.toLowerCase().endsWith("current_article_csv.zip"));
    if (!nestedName) throw new Error("Nested current_article_csv.zip not found");
    const nested = outer[nestedName];

    const articleSource = csvFrom(nested, "article.csv", [
      "article_id","article_version","article_type","title","article_pub_date","article_eff_date",
      "article_end_date","status","last_updated","key_article","article_rev_end_date",
      "date_retired","icd10_doc","cms_cov_policy","display_id",
    ]);
    const articles: Record<string, unknown>[] = [];
    const articleKeys = new Set<string>();
    const allArticleSourceKeys = new Set<string>();
    const excludedArticleKeys = new Set<string>();
    const draftArticleKeys = new Set<string>();
    const articleTypeIds = new Set<string>();
    for (const r of articleSource) {
      const id = (r.article_id || "").trim(), version = (r.article_version || "").trim();
      const type = (r.article_type || "").trim(), status = (r.status || "").trim();
      if (!/^\d+$/.test(id) || !/^\d+$/.test(version) || !/^\d+$/.test(type)) {
        throw new Error("Invalid Article identifier/version/type in CMS base table");
      }
      const key = id + "|" + version;
      if (allArticleSourceKeys.has(key)) throw new Error("Duplicate Article ID/version in CMS source: " + key);
      allArticleSourceKeys.add(key);
      if (r.display_id?.trim()) {
        excludedArticleKeys.add(key);
        draftArticleKeys.add(key);
        continue;
      }
      if (!["A","R"].includes(status)) {
        excludedArticleKeys.add(key);
        continue;
      }
      if (articleKeys.has(key)) throw new Error("Duplicate importable Article ID/version: " + key);
      articleKeys.add(key); articleTypeIds.add(type);
      articles.push({
        article_id: id, article_version: version, article_type: type, title: r.title || "",
        publication_date: dateOnly(r.article_pub_date), effective_date: dateOnly(r.article_eff_date),
        end_date: dateOnly(r.article_end_date), status, last_updated_date: dateOnly(r.last_updated),
        key_article: truth(r.key_article), article_revision_end_date: dateOnly(r.article_rev_end_date),
        date_retired: dateOnly(r.date_retired), icd10_document: truth(r.icd10_doc),
        cms_coverage_policy_reference: r.cms_cov_policy || "",
        display_id: "", source_url: articleUrl(id,version), source_file_sha256: SHA,
      });
    }
    if (articles.length !== 1972) throw new Error("Article base-table count mismatch: expected 1972, found " + articles.length);

    const lookupSource = csvFrom(nested, "article_type_lookup.csv", ["article_type_id","description","last_updated"]);
    const lookup: Record<string, unknown>[] = [];
    const lookupIds = new Set<string>();
    for (const r of lookupSource) {
      const id = (r.article_type_id || "").trim();
      if (!/^\d+$/.test(id) || !r.description?.trim()) throw new Error("Invalid Article type lookup row");
      if (lookupIds.has(id)) throw new Error("Duplicate Article type lookup ID: " + id);
      lookupIds.add(id);
      lookup.push({ article_type_id:id, description:r.description.trim(), last_updated:dateOnly(r.last_updated), source_file_sha256:SHA });
    }
    const missingTypes = [...articleTypeIds].filter(x => !lookupIds.has(x));
    if (missingTypes.length) throw new Error("Article type lookup does not cover Article type IDs: " + missingTypes.join(","));

    const associationSpecs = [
      { file:"article_x_hcpc_code.csv", rpc:"dmevia_import_mcd_article_hcpcs_batch",
        fields:["article_id","article_version","hcpc_code_id","hcpc_code_version","hcpc_code_group","range","long_description","short_description","last_updated"],
        map:(r:Record<string,string>) => {
          const marker=(r.range||"").trim().toUpperCase();
          if (!["B","E","M","N"].includes(marker)) throw new Error("Invalid CMS Article HCPCS range marker: "+marker);
          return {article_id:r.article_id,article_version:r.article_version,hcpc_code_id:r.hcpc_code_id,
            hcpcs_code_version:r.hcpc_code_version,hcpcs_code_group:r.hcpc_code_group,range:marker,
            long_description:r.long_description||"",short_description:r.short_description||"",
            last_updated:stamp(r.last_updated),source_file_sha256:SHA};
        }},
      { file:"article_x_hcpc_code_group.csv", rpc:"dmevia_import_mcd_article_hcpcs_groups_batch",
        fields:["article_id","article_version","hcpc_code_group","paragraph","last_updated"],
        map:(r:Record<string,string>)=>({article_id:r.article_id,article_version:r.article_version,
          hcpc_code_group:r.hcpc_code_group,paragraph:r.paragraph||"",last_updated:stamp(r.last_updated),source_file_sha256:SHA})},
      { file:"article_x_contractor.csv", rpc:"dmevia_import_mcd_article_contractors_batch",
        fields:["article_id","article_version","article_type","contractor_id","contractor_type_id","contractor_version","last_updated"],
        map:(r:Record<string,string>)=>({article_id:r.article_id,article_version:r.article_version,
          article_type:r.article_type,contractor_id:r.contractor_id,contractor_type_id:r.contractor_type_id,
          contractor_version:r.contractor_version,last_updated:stamp(r.last_updated),source_file_sha256:SHA})},
      { file:"article_x_primary_jurisdiction.csv", rpc:"dmevia_import_mcd_article_primary_jurisdictions_batch",
        fields:["article_id","article_version","state_id","last_updated"],
        map:(r:Record<string,string>)=>({article_id:r.article_id,article_version:r.article_version,
          state_id:r.state_id,last_updated:stamp(r.last_updated),source_file_sha256:SHA})},
    ];
    const associations: {rpc:string,rows:Record<string,unknown>[]}[] = [];
    const counts: Record<string,number> = {};
    for (const spec of associationSpecs) {
      const raw = csvFrom(nested,spec.file,spec.fields);
      const eligible: Record<string,string>[] = [];
      let draftRowsExcluded = 0;
      for (const r of raw) {
        const key=(r.article_id||"").trim()+"|"+(r.article_version||"").trim();
        if (!allArticleSourceKeys.has(key)) throw new Error(spec.file+" contains orphan Article reference "+key);
        if (excludedArticleKeys.has(key)) { draftRowsExcluded++; continue; }
        if (!articleKeys.has(key)) throw new Error(spec.file+" references non-importable Article "+key);
        eligible.push(r);
      }
      const rows = eligible.map(spec.map);
      counts[spec.file]=rows.length;
      counts[spec.file+"_draft_rows_excluded"]=draftRowsExcluded;
      associations.push({rpc:spec.rpc,rows});
    }

    // Mirror every database RPC constraint before the first write. This prevents
    // a commit from partially loading metadata before an association batch fails.
    const validationErrors: {file:string,row:number,article:string,field:string,value:string}[] = [];
    const addValidationError = (file:string,row:number,r:Record<string,unknown>,field:string,value:unknown) => {
      if (validationErrors.length < 25) validationErrors.push({
        file, row, article:String(r.article_id||"")+"|"+String(r.article_version||""),
        field, value:String(value ?? "").slice(0,80),
      });
    };
    const isDigits = (v:unknown) => /^\d+$/.test(String(v ?? ""));
    const isStamp = (v:unknown) => /^\d{4}-\d{2}-\d{2} /.test(String(v ?? ""));
    const isHash = (v:unknown) => /^[0-9a-f]{64}$/.test(String(v ?? ""));
    const validateRows = (file:string, rows:Record<string,unknown>[], fields:{name:string,ok:(v:unknown)=>boolean}[]) => {
      rows.forEach((r,i) => fields.forEach(f => {
        if (!f.ok(r[f.name])) addValidationError(file,i+1,r,f.name,r[f.name]);
      }));
    };
    validateRows("article_type_lookup.csv",lookup,[
      {name:"article_type_id",ok:isDigits},
      {name:"description",ok:v=>String(v??"").trim().length>0},
      {name:"last_updated",ok:v=>/^\d{4}-\d{2}-\d{2}$/.test(String(v??""))},
      {name:"source_file_sha256",ok:isHash},
    ]);
    for (const group of associations) {
      if (group.rpc === "dmevia_import_mcd_article_hcpcs_batch") {
        validateRows("article_x_hcpc_code.csv",group.rows,[
          {name:"article_id",ok:isDigits},{name:"article_version",ok:isDigits},
          {name:"hcpc_code_id",ok:v=>/^[A-Z0-9]{5}$/.test(String(v??""))},{name:"hcpcs_code_version",ok:isDigits},
          {name:"hcpcs_code_group",ok:isDigits},{name:"range",ok:v=>["B","E","M","N"].includes(String(v??""))},
          {name:"last_updated",ok:isStamp},{name:"source_file_sha256",ok:isHash},
        ]);
      } else if (group.rpc === "dmevia_import_mcd_article_hcpcs_groups_batch") {
        validateRows("article_x_hcpc_code_group.csv",group.rows,[
          {name:"article_id",ok:isDigits},{name:"article_version",ok:isDigits},
          {name:"hcpc_code_group",ok:isDigits},{name:"last_updated",ok:isStamp},{name:"source_file_sha256",ok:isHash},
        ]);
      } else if (group.rpc === "dmevia_import_mcd_article_contractors_batch") {
        validateRows("article_x_contractor.csv",group.rows,[
          {name:"article_id",ok:isDigits},{name:"article_version",ok:isDigits},
          {name:"article_type",ok:isDigits},{name:"contractor_id",ok:isDigits},
          {name:"contractor_type_id",ok:isDigits},{name:"contractor_version",ok:isDigits},
          {name:"last_updated",ok:isStamp},{name:"source_file_sha256",ok:isHash},
        ]);
      } else if (group.rpc === "dmevia_import_mcd_article_primary_jurisdictions_batch") {
        validateRows("article_x_primary_jurisdiction.csv",group.rows,[
          {name:"article_id",ok:isDigits},{name:"article_version",ok:isDigits},
          {name:"state_id",ok:isDigits},{name:"last_updated",ok:isStamp},{name:"source_file_sha256",ok:isHash},
        ]);
      }
    }
    if (validationErrors.length) {
      return reply({error:"CMS Article archive contains rows that would be rejected by database import validation",validation_error_count:validationErrors.length,validation_errors:validationErrors},422);
    }

    const report = {
      dry_run: !commit, metadata_only:metadataOnly, dataset:"cms_mcd_current_article", release:RELEASE,
      archive_sha256:actualSha, archive_bytes:bytes.length, checksum_verified:true,
      article_documents:articles.length, article_type_lookup_rows:lookup.length,
      article_metadata_field_counts:{
        publication_date_populated:articles.filter(r=>!!r.publication_date).length,
        effective_date_populated:articles.filter(r=>!!r.effective_date).length,
        article_end_date_populated:articles.filter(r=>!!r.end_date).length,
        last_updated_date_populated:articles.filter(r=>!!r.last_updated_date).length,
        revision_end_date_populated:articles.filter(r=>!!r.article_revision_end_date).length,
        date_retired_populated:articles.filter(r=>!!r.date_retired).length,
        cms_coverage_policy_reference_populated:articles.filter(r=>!!r.cms_coverage_policy_reference).length,
      },
      article_type_ids_used:[...articleTypeIds].sort(), association_rows:counts,
      orphan_article_references:0, draft_articles_excluded:articleSource.filter(r=>!!r.display_id?.trim()).length,
      release_status_after_operation:"received",
      note:"Article body text is intentionally excluded. This import does not approve the release or enable Article-based compliance decisions.",
    };
    if (!commit) return reply(report);

    await rpc("dmevia_set_mcd_release_checksum",{p_release_version:RELEASE,p_checksum_sha256:SHA});
    const loaded = {
      article_documents:await batches("dmevia_import_mcd_article_metadata_batch",articles),
      article_type_lookup:await batches("dmevia_import_mcd_article_type_lookup_batch",lookup),
      associations:{} as Record<string,number>,
    };
    if (metadataOnly) {
      return reply({...report,dry_run:false,imported:true,loaded,
        association_import_skipped:true,
        note:"Article metadata dates and fields were refreshed from the pinned CMS source. Existing association rows were not rewritten."});
    }
    for (const group of associations) loaded.associations[group.rpc]=await batches(group.rpc,group.rows);
    return reply({...report,dry_run:false,imported:true,loaded});
  } catch (error) {
    return reply({error:error instanceof Error?error.message:"CMS Article ingestion failed"},400);
  }
});
