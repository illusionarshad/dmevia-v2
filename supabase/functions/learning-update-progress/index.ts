import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const URL=Deno.env.get("SUPABASE_URL"), KEY=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const ORIGINS=new Set(["https://dmevia.com","https://www.dmevia.com"]);
const cors=(o:string|null)=>({"Access-Control-Allow-Origin":o&&ORIGINS.has(o)?o:"https://dmevia.com","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"});
const out=(b:Record<string,unknown>,s:number,o:string|null)=>new Response(JSON.stringify(b),{status:s,headers:{...cors(o),"Content-Type":"application/json","Cache-Control":"no-store"}});
const uuid=(v:unknown):v is string=>typeof v==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
Deno.serve(async(req:Request)=>{
 const origin=req.headers.get("Origin");
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors(origin)});
 if(req.method!=="POST")return out({error:"method_not_allowed"},405,origin);
 if(origin&&!ORIGINS.has(origin))return out({error:"origin_not_allowed"},403,origin);
 if(!URL||!KEY)return out({error:"server_configuration_error"},500,origin);
 const token=(req.headers.get("Authorization")??"").match(/^Bearer\s+(.+)$/i)?.[1];
 if(!token)return out({error:"authentication_required"},401,origin);
 try{
  const db=createClient(URL,KEY,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:auth,error:authErr}=await db.auth.getUser(token);
  if(authErr||!auth.user)return out({error:"invalid_or_expired_session"},401,origin);
  const {data:adminRecord,error:adminErr}=await db.from("dmevia_admins").select("user_id").eq("user_id",auth.user.id).maybeSingle();
  if(adminErr){console.error("Admin lookup:",adminErr.message);return out({error:"admin_lookup_failed"},500,origin);}
  const isAdmin=!!adminRecord;
  let body:Record<string,unknown>;try{body=await req.json();}catch{return out({error:"invalid_json"},400,origin);}
  if(!uuid(body.lesson_id)||typeof body.percent_complete!=="number"||!Number.isFinite(body.percent_complete)||body.percent_complete<0||body.percent_complete>=100||Object.keys(body).some(k=>!["lesson_id","percent_complete"].includes(k)))
   return out({error:"lesson_id_and_progress_between_0_and_99_required"},400,origin);
  const now=new Date().toISOString();
  const {data:lesson,error:lErr}=await db.from("learning_lessons")
   .select("id,course_id,status,course:learning_courses!inner(id,status)")
   .eq("id",body.lesson_id).eq("status","published").eq("course.status","published").maybeSingle();
  if(lErr){console.error("Lesson lookup:",lErr.message);return out({error:"lesson_lookup_failed"},500,origin);}
  if(!lesson)return out({error:"published_lesson_not_found"},404,origin);
  const {data:enrollment,error:eErr}=await db.from("learning_enrollments").select("id,enrollment_status")
   .eq("user_id",auth.user.id).eq("course_id",lesson.course_id).maybeSingle();
  if(eErr){console.error("Enrollment lookup:",eErr.message);return out({error:"enrollment_lookup_failed"},500,origin);}
  if(!enrollment||!["active","completed"].includes(enrollment.enrollment_status))return out({error:"active_course_enrollment_required"},403,origin);
  const {data:subs,error:sErr}=await db.from("subscriptions").select("plan_name,paddle_environment,subscription_status,current_period_end")
   .eq("user_id",auth.user.id).eq("paddle_environment","live").in("plan_name",["Basic","Professional","Enterprise"])
   .in("subscription_status",["active","trialing"]).gt("current_period_end",now);
  if(sErr){console.error("Entitlement lookup:",sErr.message);return out({error:"entitlement_lookup_failed"},500,origin);}
  if(!(subs??[]).some(s=>s.paddle_environment==="live"&&["Basic","Professional","Enterprise"].includes(s.plan_name))&&!isAdmin)return out({error:"active_live_compliance_suite_subscription_required"},403,origin);
  const {data:existing,error:pErr}=await db.from("learning_progress").select("id,progress_status,percent_complete,first_started_at,completed_at")
   .eq("user_id",auth.user.id).eq("lesson_id",lesson.id).maybeSingle();
  if(pErr){console.error("Progress lookup:",pErr.message);return out({error:"progress_lookup_failed"},500,origin);}
  if(existing?.progress_status==="completed")return out({progress:existing,already_completed:true},200,origin);
  const percent=Math.max(Number(existing?.percent_complete??0),body.percent_complete);
  const values={user_id:auth.user.id,lesson_id:lesson.id,progress_status:percent>0?"in_progress":"not_started",
   percent_complete:percent,first_started_at:existing?.first_started_at??now,last_accessed_at:now};
  const {data:progress,error:saveErr}=await db.from("learning_progress").upsert(values,{onConflict:"user_id,lesson_id"})
   .select("id,progress_status,percent_complete,first_started_at,last_accessed_at,completed_at").single();
  if(saveErr){console.error("Progress save:",saveErr.message);return out({error:"progress_save_failed"},500,origin);}
  return out({progress,admin_testing_access:isAdmin,completion_requires_passing_assessment:true},200,origin);
 }catch(error){console.error("Progress update failed:",error);return out({error:"internal_error"},500,origin);}
});
