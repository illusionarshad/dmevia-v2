import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";
const URL=Deno.env.get("SUPABASE_URL")!,KEY=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const admin=createClient(URL,KEY,{auth:{persistSession:false}});
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const reply=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers:{...cors,"content-type":"application/json","cache-control":"no-store"}});
const EXPECTED_SHA:Record<string,string>={article:"5a920f20f372c3b0e4836109bd5fa08a53da003fd810be11e5d1624b7f8cbdd7",ncd:"ada634dbfde6ca5df094491613473e2f52f6e61bc57dede1b5b320f8ec31e6da"};
async function rpc(name:string,body:unknown){const r=await fetch(URL+"/rest/v1/rpc/"+name,{method:"POST",headers:{apikey:KEY,authorization:"Bearer "+KEY,"content-type":"application/json"},body:JSON.stringify(body)});const t=await r.text();if(!r.ok)throw new Error(name+" failed ("+r.status+"): "+t.slice(0,500));return t==="true"?true:Number(t);}
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return reply({error:"POST required"},405);
 try{
  const auth=req.headers.get("authorization")||"",token=auth.replace(/^Bearer\s+/i,"");
  if(!token||token===KEY)return reply({error:"Administrator session required"},401);
  const {data:user,error:authError}=await admin.auth.getUser(token);
  if(authError||!user.user)return reply({error:"Invalid administrator session"},401);
  const {data:role,error:roleError}=await admin.from("dmevia_admins").select("role").eq("user_id",user.user.id).maybeSingle();
  if(roleError||role?.role!=="admin")return reply({error:"Administrator access required"},403);
  const b=await req.json(),kind=b.dataset,sha=b.archive_sha256;
  if(!["article","ncd"].includes(kind))return reply({error:"Invalid dataset"},400);
  if(sha!==EXPECTED_SHA[kind])return reply({error:"CMS archive SHA-256 mismatch for the pinned official source release",expected_sha256:EXPECTED_SHA[kind],received_sha256:sha||null},400);
  const release=kind==="article"?"CMS-MCD-ARTICLE-2026-12-27":"CMS-MCD-NCD-2026-12-27";
  const docs=b.documents,benefits=b.benefit_categories||[];
  if(!Array.isArray(docs)||docs.length>100||(kind==="article"&&docs.length<1))return reply({error:"Article requests require 1-100 documents; NCD requests allow 0-100 documents per batch"},400);
  if(!Array.isArray(benefits)||benefits.length>100)return reply({error:"Benefit batch must contain at most 100 rows"},400);
  if(kind==="article"&&docs.some((x:any)=>x.display_id||!["A","R"].includes(x.status)||!x.article_id||!/^[0-9]+$/.test(String(x.article_version))))return reply({error:"Article draft/status/schema validation failed"},400);
  if(kind==="ncd"&&docs.some((x:any)=>!x.ncd_id||!/^[0-9]+$/.test(String(x.ncd_version))||!["1","2","3","4"].includes(String(x.coverage_level_code))))return reply({error:"NCD identifier/coverage-level validation failed"},400);
  if(kind==="ncd"&&benefits.some((x:any)=>!x.ncd_id||!/^[0-9]+$/.test(String(x.ncd_version))||!x.benefit_category_code||!x.created_timestamp||!x.last_updated_timestamp))return reply({error:"NCD benefit-category row validation failed"},400);
  if(kind==="ncd"&&docs.length===0&&benefits.length===0)return reply({error:"NCD batch must contain document rows or benefit-category rows"},400);
  if(b.commit!==true)return reply({dry_run:true,dataset:kind,release,archive_sha256:sha,checksum_verified:true,document_batch_size:docs.length,benefit_category_batch_size:benefits.length,release_status:"received",automation_approval_status:"blocked"});
  await rpc("dmevia_block_dme_release_automation",{p_release_version:release});
  await rpc("dmevia_set_mcd_release_checksum",{p_release_version:release,p_checksum_sha256:sha});
  let loaded=0;
  if(docs.length){const rpcName=kind==="article"?"dmevia_import_mcd_article_metadata_batch":"dmevia_import_mcd_ncd_metadata_batch";loaded=await rpc(rpcName,{p_release_version:release,p_rows:docs});}
  let benefitLoaded=0;
  if(kind==="ncd"&&benefits.length)benefitLoaded=await rpc("dmevia_import_mcd_ncd_benefit_batch",{p_release_version:release,p_rows:benefits});
  return reply({imported:true,dataset:kind,archive_sha256:sha,checksum_verified:true,loaded_documents:loaded,received_benefit_categories:benefits.length,matched_benefit_categories:benefitLoaded,release_status:"received",automation_approval_status:"blocked",note:"Final benefit-category completeness must be reconciled against the full CMS source export."});
 }catch(e){return reply({error:e instanceof Error?e.message:"MCD metadata ingestion failed"},400);}
});