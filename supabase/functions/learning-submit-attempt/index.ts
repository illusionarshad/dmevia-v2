import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const URL = Deno.env.get("SUPABASE_URL");
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);
const cors = (o: string | null) => ({ "Access-Control-Allow-Origin": o && ORIGINS.has(o) ? o : "https://dmevia.com", "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info", "Access-Control-Allow-Methods": "POST, OPTIONS", "Vary": "Origin" });
const out = (b: Record<string, unknown>, s: number, o: string | null) => new Response(JSON.stringify(b), { status:s, headers:{...cors(o),"Content-Type":"application/json","Cache-Control":"no-store"} });
const uuid = (v: unknown): v is string => typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
Deno.serve(async (req: Request) => {
  const origin=req.headers.get("Origin");
  if(req.method==="OPTIONS") return new Response("ok",{headers:cors(origin)});
  if(req.method!=="POST") return out({error:"method_not_allowed"},405,origin);
  if(origin&&!ORIGINS.has(origin)) return out({error:"origin_not_allowed"},403,origin);
  if(!URL||!SERVICE_KEY) return out({error:"server_configuration_error"},500,origin);
  const token=(req.headers.get("Authorization")??"").match(/^Bearer\s+(.+)$/i)?.[1];
  if(!token) return out({error:"authentication_required"},401,origin);
  try {
    const db=createClient(URL,SERVICE_KEY,{auth:{persistSession:false,autoRefreshToken:false}});
    const {data:auth,error:authErr}=await db.auth.getUser(token);
    if(authErr||!auth.user) return out({error:"invalid_or_expired_session"},401,origin);
    let body: Record<string,unknown>;
    try{body=await req.json();}catch{return out({error:"invalid_json"},400,origin);}
    if(!uuid(body.attempt_id)||!Array.isArray(body.responses)||Object.keys(body).some(k=>!["attempt_id","responses"].includes(k))) return out({error:"attempt_id_and_responses_required"},400,origin);
    const {data:attempt,error:aErr}=await db.from("learning_assessment_attempts")
      .select("id,user_id,assessment_id,attempt_no,status")
      .eq("id",body.attempt_id).eq("user_id",auth.user.id).maybeSingle();
    if(aErr){console.error("Attempt lookup:",aErr.message);return out({error:"attempt_lookup_failed"},500,origin);}
    if(!attempt) return out({error:"attempt_not_found"},404,origin);
    if(attempt.status!=="in_progress") return out({error:"attempt_not_in_progress"},409,origin);

    const {data:assessment,error:asErr}=await db.from("learning_assessments")
      .select("id,title,passing_score,is_required,lesson:learning_lessons!inner(id,course_id,status,course:learning_courses!inner(id,status))")
      .eq("id",attempt.assessment_id).eq("status","published").eq("lesson.status","published").eq("lesson.course.status","published").maybeSingle();
    if(asErr){console.error("Assessment lookup:",asErr.message);return out({error:"assessment_lookup_failed"},500,origin);}
    if(!assessment) return out({error:"published_assessment_not_found"},404,origin);
    const lesson=Array.isArray(assessment.lesson)?assessment.lesson[0]:assessment.lesson;
    const {data:enrollment,error:eErr}=await db.from("learning_enrollments").select("id,enrollment_status")
      .eq("user_id",auth.user.id).eq("course_id",lesson.course_id).maybeSingle();
    if(eErr){console.error("Enrollment lookup:",eErr.message);return out({error:"enrollment_lookup_failed"},500,origin);}
    if(!enrollment||!["active","completed"].includes(enrollment.enrollment_status)) return out({error:"active_course_enrollment_required"},403,origin);

    const {data:subs,error:sErr}=await db.from("subscriptions").select("plan_name,subscription_status,paddle_environment,current_period_end")
      .eq("user_id",auth.user.id).eq("paddle_environment","live").in("plan_name",["Basic","Professional","Enterprise"])
      .in("subscription_status",["active","trialing"]).gt("current_period_end",new Date().toISOString());
    if(sErr){console.error("Entitlement lookup:",sErr.message);return out({error:"entitlement_lookup_failed"},500,origin);}
    if(!(subs??[]).some(s=>s.paddle_environment==="live"&&["Basic","Professional","Enterprise"].includes(s.plan_name))) return out({error:"active_live_compliance_suite_subscription_required"},403,origin);

    const {data:questions,error:qErr}=await db.from("learning_questions").select("id,question_code,question_type,options,points")
      .eq("assessment_id",assessment.id).eq("status","published").order("sequence_no");
    if(qErr){console.error("Questions lookup:",qErr.message);return out({error:"question_lookup_failed"},500,origin);}
    if(!questions?.length) return out({error:"assessment_has_no_published_questions"},409,origin);
    const incoming=body.responses as unknown[];
    if(incoming.length!==questions.length) return out({error:"all_questions_must_be_answered"},400,origin);
    const qMap=new Map(questions.map(q=>[q.id,q]));
    const seen=new Set<string>();
    const normalized:{attempt_id:string;question_id:string;selected_option_keys:string[]}[]=[];
    for(const raw of incoming){
      if(!raw||typeof raw!=="object") return out({error:"invalid_response_item"},400,origin);
      const r=raw as Record<string,unknown>;
      if(!uuid(r.question_id)||!Array.isArray(r.selected_option_keys)||seen.has(r.question_id)) return out({error:"invalid_or_duplicate_response"},400,origin);
      const q=qMap.get(r.question_id);
      if(!q) return out({error:"question_not_in_assessment"},400,origin);
      const keys=r.selected_option_keys;
      if(keys.length===0||keys.some(k=>typeof k!=="string")||new Set(keys).size!==keys.length) return out({error:"invalid_selected_options"},400,origin);
      const allowed=new Set((Array.isArray(q.options)?q.options:[]).map((o:Record<string,unknown>)=>o.key));
      if(keys.some(k=>!allowed.has(k))) return out({error:"selected_option_not_valid"},400,origin);
      if(q.question_type!=="multiple_choice"&&keys.length!==1) return out({error:"exactly_one_option_required"},400,origin);
      seen.add(r.question_id);
      normalized.push({attempt_id:attempt.id,question_id:r.question_id,selected_option_keys:keys as string[]});
    }
    const {data:keyRows,error:keyErr}=await db.schema("private").from("learning_question_keys")
      .select("question_id,correct_option_keys,rationale").in("question_id",questions.map(q=>q.id));
    if(keyErr){console.error("Answer key lookup:",keyErr.message);return out({error:"scoring_unavailable"},500,origin);}
    const keysByQuestion=new Map((keyRows??[]).map(k=>[k.question_id,k]));
    if(questions.some(q=>!keysByQuestion.has(q.id))) return out({error:"assessment_answer_key_incomplete"},409,origin);
    let earned=0,total=0;
    const results=questions.map(q=>{
      const submitted=normalized.find(r=>r.question_id===q.id)!.selected_option_keys.slice().sort();
      const key=keysByQuestion.get(q.id)!;
      const correct=(key.correct_option_keys as string[]).slice().sort();
      const isCorrect=submitted.length===correct.length&&submitted.every((v,i)=>v===correct[i]);
      const points=Number(q.points); total+=points; if(isCorrect) earned+=points;
      return {question_id:q.id,question_code:q.question_code,correct:isCorrect,correct_option_keys:correct,rationale:key.rationale};
    });
    const score=total>0?Number(((earned/total)*100).toFixed(2)):0;
    const passed=score>=Number(assessment.passing_score);
    const now=new Date().toISOString();

    const {error:responseErr}=await db.from("learning_assessment_responses").insert(normalized);
    if(responseErr){console.error("Response insert:",responseErr.message);return out({error:"response_save_failed"},500,origin);}
    const {data:scored,error:scoreErr}=await db.from("learning_assessment_attempts").update({
      status:"scored",score,passed,submitted_at:now,scored_at:now,scoring_version:"exact_set_v1"
    }).eq("id",attempt.id).eq("user_id",auth.user.id).eq("status","in_progress")
      .select("id,attempt_no,status,score,passed,submitted_at").maybeSingle();
    if(scoreErr||!scored){
      await db.from("learning_assessment_responses").delete().eq("attempt_id",attempt.id);
      console.error("Attempt scoring update:",scoreErr?.message);
      return out({error:"attempt_scoring_failed"},500,origin);
    }
    if(passed){
      const {error:pErr}=await db.from("learning_progress").upsert({
        user_id:auth.user.id,lesson_id:lesson.id,progress_status:"completed",percent_complete:100,
        first_started_at:now,last_accessed_at:now,completed_at:now,last_assessment_attempt_id:attempt.id
      },{onConflict:"user_id,lesson_id"});
      if(pErr){console.error("Progress update:",pErr.message);return out({error:"progress_update_failed",attempt:scored},500,origin);}
      const {data:lessons,error:lErr}=await db.from("learning_lessons").select("id").eq("course_id",lesson.course_id).eq("status","published");
      if(!lErr&&lessons?.length){
        const {data:done}=await db.from("learning_progress").select("lesson_id").eq("user_id",auth.user.id).eq("progress_status","completed").in("lesson_id",lessons.map(l=>l.id));
        if((done??[]).length>=lessons.length){
          await db.from("learning_enrollments").update({enrollment_status:"completed",completed_at:now}).eq("id",enrollment.id);
        }
      }
    }
    return out({attempt:scored,score,passed,passing_score:assessment.passing_score,results},200,origin);
  }catch(error){console.error("Submit attempt failed:",error);return out({error:"internal_error"},500,origin);}
});
