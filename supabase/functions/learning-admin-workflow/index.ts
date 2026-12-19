import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const URL = Deno.env.get("SUPABASE_URL")!;
const KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ORIGINS = new Set(["https://dmevia.com","https://www.dmevia.com"]);
const cors = (origin: string | null) => ({
  "Content-Type":"application/json","Cache-Control":"no-store, private","Vary":"Origin",
  ...(origin && ORIGINS.has(origin) ? {"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"} : {})
});
const out = (data: unknown, status: number, origin: string | null) =>
  new Response(JSON.stringify(data),{status,headers:cors(origin)});
const uuid = (v: unknown): v is string =>
  typeof v==="string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);

Deno.serve(async req => {
  const origin=req.headers.get("Origin");
  if(req.method==="OPTIONS") return new Response("ok",{headers:cors(origin)});
  if(req.method!=="POST") return out({error:"method_not_allowed"},405,origin);
  if(origin && !ORIGINS.has(origin)) return out({error:"origin_not_allowed"},403,origin);
  const token=(req.headers.get("Authorization")??"").match(/^Bearer\s+(.+)$/i)?.[1];
  if(!token) return out({error:"authentication_required"},401,origin);
  try {
    const db=createClient(URL,KEY,{auth:{persistSession:false,autoRefreshToken:false}});
    const {data:{user},error:authError}=await db.auth.getUser(token);
    if(authError||!user) return out({error:"invalid_or_expired_session"},401,origin);
    const {data:admin,error:adminError}=await db.from("dmevia_admins").select("user_id").eq("user_id",user.id).maybeSingle();
    if(adminError) return out({error:"admin_lookup_failed"},500,origin);
    if(!admin) return out({error:"admin_access_required"},403,origin);
    let b:Record<string,unknown>; try{b=await req.json()}catch{return out({error:"invalid_json"},400,origin)}
    if(b.action!=="dashboard"||!uuid(b.course_id)) return out({error:"unsupported_action"},400,origin);
    const {data,error}=await db.rpc("learning_admin_workflow_dashboard",{p_course_id:b.course_id});
    if(error) return out({error:"dashboard_query_failed",detail:error.message},500,origin);
    return out(data,200,origin);
  } catch(e) {
    console.error("learning admin dashboard error",e);
    return out({error:"internal_error"},500,origin);
  }
});