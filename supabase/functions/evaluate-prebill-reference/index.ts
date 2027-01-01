import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";
const URL=Deno.env.get("SUPABASE_URL")!,KEY=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const admin=createClient(URL,KEY,{auth:{persistSession:false}});
const ORIGINS=new Set(["https://dmevia.com","https://www.dmevia.com"]);
const reply=(data:unknown,status=200,origin="")=>new Response(JSON.stringify(data),{status,headers:{"Access-Control-Allow-Origin":ORIGINS.has(origin)?origin:"https://dmevia.com","Vary":"Origin","Access-Control-Allow-Headers":"authorization, apikey, x-client-info, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Content-Type":"application/json","Cache-Control":"no-store"}});
const DATE=/^\d{4}-\d{2}-\d{2}$/;

async function readLimitedBody(req: Request, maxBytes: number): Promise<string | null> {
 const reader=req.body?.getReader();
 if(!reader)return "";
 const chunks:Uint8Array[]=[];
 let total=0;
 try{
  while(true){
   const {done,value}=await reader.read();
   if(done)break;
   total+=value.byteLength;
   if(total>maxBytes){
    await reader.cancel();
    return null;
   }
   chunks.push(value);
  }
 }finally{
  reader.releaseLock();
 }
 const bytes=new Uint8Array(total);
 let offset=0;
 for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.byteLength;}
 return new TextDecoder().decode(bytes);
}
Deno.serve(async req=>{
 const origin=req.headers.get("origin")||"";
 if(req.method==="OPTIONS")return new Response("ok",{headers:{"Access-Control-Allow-Origin":ORIGINS.has(origin)?origin:"https://dmevia.com","Vary":"Origin","Access-Control-Allow-Headers":"authorization, apikey, x-client-info, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"}});
 if(req.method!=="POST")return reply({error:"POST required"},405,origin);
 const contentLengthHeader=req.headers.get("content-length");
 if(contentLengthHeader!==null){
  const contentLength=Number(contentLengthHeader);
  if(Number.isFinite(contentLength)&&contentLength>4096)return reply({error:"Request is too large."},413,origin);
 }
 try{
  const auth=req.headers.get("authorization")||"",token=auth.replace(/^Bearer\s+/i,"");
  if(!token||token===KEY)return reply({error:"Sign in to use Pre-Bill Intelligence."},401,origin);
  const {data:authData,error:authError}=await admin.auth.getUser(token);
  if(authError||!authData.user)return reply({error:"Your session is invalid or expired. Sign in again."},401,origin);
  const user=authData.user;
  const {data:subs,error:subError}=await admin.from("subscriptions").select("plan_name,subscription_status,current_period_end,paddle_environment").eq("user_id",user.id).eq("paddle_environment","live").in("plan_name",["Basic","Professional","Enterprise"]).in("subscription_status",["active","trialing"]).gt("current_period_end",new Date().toISOString()).order("current_period_end",{ascending:false}).limit(1);
  if(subError)return reply({error:"Subscription entitlement could not be verified."},503,origin);
  if(!subs||subs.length===0)return reply({error:"An active DMEvia Basic, Professional or Enterprise live subscription is required."},403,origin);
  const raw=await readLimitedBody(req,4096);
  if(raw===null)return reply({error:"Request is too large."},413,origin);
  let body:unknown;try{body=JSON.parse(raw)}catch{return reply({error:"Request body must be valid JSON."},400,origin)}
  const allowed=["hcpcs_code","date_of_service","state_code","program_type","claim_type","pa_applicability_date","pa_date_basis","f2f_applicability_date","modifiers","fee_jurisdiction_code","fee_category_code"];
  if(!body||typeof body!=="object"||Array.isArray(body)||Object.keys(body).some(k=>!allowed.includes(k)))return reply({error:"Unsupported input. Do not submit patient or claim information; only the listed non-PHI fields are accepted."},400,origin);
  const code=String(body.hcpcs_code||"").toUpperCase().trim(),state=String(body.state_code||"").toUpperCase().trim();
  if(!/^[A-Z][0-9]{4}$/.test(code)||!/^[A-Z]{2}$/.test(state))return reply({error:"Enter a valid HCPCS Level II code and two-letter state."},400,origin);
  const date=(v:unknown)=>typeof v==="string"&&DATE.test(v)&&!Number.isNaN(Date.parse(v+"T00:00:00Z"))&&new Date(v+"T00:00:00Z").toISOString().slice(0,10)===v;
  if(!date(body.date_of_service)||!date(body.pa_applicability_date)||!date(body.f2f_applicability_date))return reply({error:"Enter valid dates in YYYY-MM-DD format."},400,origin);
  if(!["original_medicare_ffs","medicare_advantage","medicaid","commercial","other"].includes(body.program_type))return reply({error:"Select a supported payer program."},400,origin);
  if(!["purchase","rental"].includes(body.claim_type))return reply({error:"Select purchase or rental."},400,origin);
  if(!["date_of_service","initial_delivery_date"].includes(body.pa_date_basis))return reply({error:"Select the correct PA applicability date basis."},400,origin);
  if((body.claim_type==="purchase"&&(body.pa_date_basis!=="date_of_service"||body.pa_applicability_date!==body.date_of_service))||(body.claim_type==="rental"&&body.pa_date_basis!=="initial_delivery_date"))return reply({error:"For purchase, PA applicability uses date of service. For rental, it uses initial delivery date."},400,origin);
  const modifiers=body.modifiers===undefined?[]:body.modifiers;
  if(!Array.isArray(modifiers)||modifiers.length>8||modifiers.some((m:unknown)=>typeof m!=="string"||!/^[A-Z0-9]{2}$/.test(m)))return reply({error:"Modifiers must be zero to eight two-character alphanumeric codes."},400,origin);
  const feeJurisdiction=body.fee_jurisdiction_code===undefined||body.fee_jurisdiction_code===""?null:String(body.fee_jurisdiction_code).toUpperCase().trim();
  const feeCategory=body.fee_category_code===undefined||body.fee_category_code===""?null:String(body.fee_category_code).toUpperCase().trim();
  if(feeJurisdiction!==null&&!["D","J","L"].includes(feeJurisdiction))return reply({error:"CMS DMEPOS fee jurisdiction must be D, J or L."},400,origin);
  if(feeCategory!==null&&!/^[A-Z]{2}$/.test(feeCategory))return reply({error:"CMS DMEPOS fee category must be a two-letter code."},400,origin);
  const {data,error:resultError}=await admin.rpc("dmevia_prebill_reference_check",{
   p_user_id:user.id,p_hcpcs_code:code,p_date_of_service:body.date_of_service,p_state_code:state,
   p_program_type:body.program_type,p_claim_type:body.claim_type,p_pa_applicability_date:body.pa_applicability_date,
   p_pa_date_basis:body.pa_date_basis,p_f2f_applicability_date:body.f2f_applicability_date,p_modifiers:modifiers,
   p_fee_jurisdiction_code:feeJurisdiction,p_fee_category_code:feeCategory
  });
  if(resultError)throw resultError;
  return reply({success:true,plan:subs[0].plan_name,result:data},200,origin);
 }catch(e){return reply({error:e instanceof Error?e.message:"Pre-bill reference check failed."},400,origin);}
});