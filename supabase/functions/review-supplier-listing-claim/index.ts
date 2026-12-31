import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders={"Access-Control-Allow-Origin":"https://dmevia.com","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...corsHeaders,"Content-Type":"application/json"}});
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

Deno.serve(async(req:Request)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:corsHeaders});
 if(req.method!=="POST")return json({error:"Method not allowed"},405);
 const authorization=req.headers.get("Authorization");
 if(!authorization?.startsWith("Bearer "))return json({error:"Authentication required"},401);
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(!url||!anon||!service)return json({error:"Server configuration is incomplete"},500);
 try{
  const userClient=createClient(url,anon,{global:{headers:{Authorization:authorization}},auth:{persistSession:false,autoRefreshToken:false}});
  const {data:authData,error:authError}=await userClient.auth.getUser();
  if(authError||!authData.user)return json({error:"Invalid session"},401);
  const {data:admin,error:adminError}=await userClient.from("dmevia_admins").select("role").eq("user_id",authData.user.id).maybeSingle();
  if(adminError||admin?.role!=="admin")return json({error:"Administrator access required"},403);
  const body=await req.json(),claimId=String(body?.claim_id??""),decision=body?.decision,note=typeof body?.note==="string"?body.note.trim().slice(0,2000):"";
  if(!uuid.test(claimId))return json({error:"A valid claim ID is required."},400);
  if(!["approved","rejected","needs_information"].includes(decision))return json({error:"Invalid review decision."},400);
  if(decision!=="approved"&&!note)return json({error:"A review note is required for this decision."},400);
  const adminClient=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data,error}=await adminClient.rpc("admin_review_supplier_listing_claim",{p_claim_id:claimId,p_decision:decision,p_admin_id:authData.user.id,p_note:note||null});
  if(error){console.error("Supplier listing claim review failed",error);return json({error:error.message||"Could not save the claim review."},409);}
  return json(data);
 }catch(error){console.error("Supplier listing claim review error",error);return json({error:"Unable to process the claim review."},500);}
});