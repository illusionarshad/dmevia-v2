import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://dmevia.com",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const clean = (v: unknown, max: number) => typeof v === "string" ? v.trim().slice(0,max) : "";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" },405);
  const authorization=req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return json({error:"Authentication required"},401);
  const url=Deno.env.get("SUPABASE_URL"), anon=Deno.env.get("SUPABASE_ANON_KEY"), service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if(!url||!anon||!service)return json({error:"Server configuration is incomplete"},500);
  try{
    const userClient=createClient(url,anon,{global:{headers:{Authorization:authorization}},auth:{persistSession:false,autoRefreshToken:false}});
    const {data:authData,error:authError}=await userClient.auth.getUser();
    if(authError||!authData.user)return json({error:"Invalid session"},401);
    const body=await req.json();
    const accountId=clean(body?.account_id,64), providerRaw=String(body?.cms_provider_id??"");
    const providerId=Number(providerRaw);
    const cms=body?.cms_record;
    const claimant=clean(body?.claimant_name,160), title=clean(body?.claimant_title,120);
    const email=clean(body?.business_email,254), phone=clean(body?.business_phone,40);
    const basis=body?.authority_basis, evidence=clean(body?.evidence_summary,3000);
    if(!uuidPattern.test(accountId))return json({error:"Select a valid supplier account."},400);
    if(!/^\d{1,12}$/.test(providerRaw)||!Number.isSafeInteger(providerId)||providerId<=0)return json({error:"A valid CMS provider ID is required."},400);
    if(!cms||typeof cms!=="object"||Array.isArray(cms)||String(cms.provider_id??"")!==providerRaw)return json({error:"The selected CMS listing could not be validated."},400);
    if(claimant.length<2||title.length<2||email.length<5||phone.length<7||!["owner","officer","employee","authorized_agent"].includes(basis)||evidence.length<30)return json({error:"Complete all claimant, authority and evidence fields. The evidence summary must contain at least 30 characters."},400);
    const {data:account,error:accountError}=await userClient.from("supplier_accounts").select("id,account_status").eq("id",accountId).maybeSingle();
    if(accountError||!account)return json({error:"Supplier account not found or access denied."},404);
    if(account.account_status!=="approved")return json({error:"Your supplier account must be approved before claiming a directory listing."},403);
    const {data:membership,error:memberError}=await userClient.from("supplier_account_members").select("member_role").eq("account_id",accountId).eq("user_id",authData.user.id).eq("membership_status","active").maybeSingle();
    if(memberError||!membership)return json({error:"You must be an active member of this supplier account."},403);
    const adminClient=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
    const {data:existing,error:existingError}=await adminClient.from("supplier_listing_claims").select("id,claim_status").eq("cms_provider_id",providerId).in("claim_status",["pending_review","approved"]).maybeSingle();
    if(existingError)return json({error:"Could not check existing claims."},500);
    if(existing)return json({error:existing.claim_status==="approved"?"This listing has already been claimed and verified.":"A claim for this listing is already awaiting review."},409);
    const {data:location,error:locationError}=await adminClient.from("supplier_locations").select("id,account_id,claim_verification_status").eq("cms_provider_id",providerId).maybeSingle();
    if(locationError)return json({error:"Could not check the existing supplier listing."},500);
    if(location&&location.account_id!==accountId)return json({error:"This CMS listing is already associated with another supplier account. DMEvia support must resolve the association."},409);
    const {data:claim,error:insertError}=await adminClient.from("supplier_listing_claims").insert({
      account_id:accountId,cms_provider_id:providerId,cms_record:cms,
      claimant_name:claimant,claimant_title:title,business_email:email,business_phone:phone,
      authority_basis:basis,evidence_summary:evidence,submitted_by:authData.user.id
    }).select("id,claim_status,submitted_at").single();
    if(insertError){console.error("Supplier listing claim insert failed",insertError);return json({error:"A claim could not be submitted. Check whether another claim is already active."},409);}
    return json({ok:true,claim});
  }catch(error){console.error("Supplier claim submission error",error);return json({error:"Unable to submit the supplier listing claim."},500);}
});