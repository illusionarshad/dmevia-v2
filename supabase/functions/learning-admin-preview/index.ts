import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ALLOWED_ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);

function cors(origin: string | null) {
  return {
    "Access-Control-Allow-Origin": origin && ALLOWED_ORIGINS.has(origin) ? origin : "https://dmevia.com",
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}
function reply(body: Record<string, unknown>, status: number, origin: string | null) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors(origin), "Content-Type": "application/json", "Cache-Control": "no-store, private" },
  });
}
const isUuid = (v: unknown): v is string =>
  typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(origin) });
  if (req.method !== "POST") return reply({ error: "method_not_allowed" }, 405, origin);
  if (origin && !ALLOWED_ORIGINS.has(origin)) return reply({ error: "origin_not_allowed" }, 403, origin);
  if (!SUPABASE_URL || !SERVICE_ROLE_KEY) return reply({ error: "server_configuration_error" }, 500, origin);

  const token = (req.headers.get("Authorization") ?? "").match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token) return reply({ error: "authentication_required" }, 401, origin);

  try {
    const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await admin.auth.getUser(token);
    const user = authData?.user;
    if (authError || !user) return reply({ error: "invalid_or_expired_session" }, 401, origin);

    const { data: adminRecord, error: adminError } = await admin.from("dmevia_admins")
      .select("user_id,role").eq("user_id", user.id).maybeSingle();
    if (adminError) {
      console.error("Admin preview registry lookup failed:", adminError.message);
      return reply({ error: "admin_lookup_failed" }, 500, origin);
    }
    if (!adminRecord) return reply({ error: "admin_access_required" }, 403, origin);

    let body: Record<string, unknown>;
    try { body = await req.json(); } catch { return reply({ error: "invalid_json" }, 400, origin); }
    if (body.action === "list") {
      const { data, error } = await admin.from("learning_courses")
        .select("id,course_code,title,description,level,estimated_minutes,status,version,updated_at")
        .order("course_code");
      if (error) {
        console.error("Admin course list failed:", error.message);
        return reply({ error: "course_list_failed" }, 500, origin);
      }
      return reply({ courses: data ?? [] }, 200, origin);
    }
    if (body.action !== "detail" || !isUuid(body.course_id)) {
      return reply({ error: "valid_action_and_course_id_required" }, 400, origin);
    }

    const { data: course, error: courseError } = await admin.from("learning_courses")
      .select("id,course_code,slug,title,description,level,estimated_minutes,status,version,updated_at,published_at")
      .eq("id", body.course_id).maybeSingle();
    if (courseError) {
      console.error("Admin course detail failed:", courseError.message);
      return reply({ error: "course_lookup_failed" }, 500, origin);
    }
    if (!course) return reply({ error: "course_not_found" }, 404, origin);

    const { data: lessons, error: lessonError } = await admin.from("learning_lessons")
      .select("id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,regulatory_verified_at,regulatory_review_status,human_approved_at,human_approved_by,automated_check_status,automated_check_run_id,automated_checked_at,automated_check_summary,next_review_due,published_at,updated_at")
      .eq("course_id", body.course_id).order("sequence_no");
    if (lessonError) {
      console.error("Admin lesson preview failed:", lessonError.message);
      return reply({ error: "lesson_preview_failed" }, 500, origin);
    }

    const lessonIds = (lessons ?? []).map((l) => l.id);
    if (!lessonIds.length) return reply({ course, lessons: [] }, 200, origin);

    const [{ data: sources, error: sourceError }, { data: assessments, error: assessmentError }] = await Promise.all([
      admin.from("learning_lesson_sources")
        .select("id,lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,last_checked_at,verification_notes,is_current")
        .in("lesson_id", lessonIds).order("source_name"),
      admin.from("learning_assessments")
        .select("id,lesson_id,title,passing_score,max_attempts,is_required,status,updated_at")
        .in("lesson_id", lessonIds),
    ]);
    if (sourceError || assessmentError) {
      console.error("Admin source/assessment preview failed:", sourceError?.message, assessmentError?.message);
      return reply({ error: "course_review_material_failed" }, 500, origin);
    }

    const assessmentIds = (assessments ?? []).map((a) => a.id);
    let questions: Record<string, unknown>[] = [];
    let keys: Record<string, unknown>[] = [];
    if (assessmentIds.length) {
      const { data: qData, error: qError } = await admin.from("learning_questions")
        .select("id,assessment_id,question_code,sequence_no,question_text,question_type,options,points,status")
        .in("assessment_id", assessmentIds).order("sequence_no");
      if (qError) {
        console.error("Admin question preview failed:", qError.message);
        return reply({ error: "question_preview_failed" }, 500, origin);
      }
      questions = qData ?? [];
      const questionIds = questions.map((q) => q.id as string);
      if (questionIds.length) {
        const { data: keyData, error: keyError } = await admin.rpc("learning_admin_preview_keys", {
          p_question_ids: questionIds,
        });
        if (keyError) {
          console.error("Admin answer-key preview failed:", keyError.message);
          return reply({ error: "answer_key_preview_failed" }, 500, origin);
        }
        keys = keyData ?? [];
      }
    }

    const enrichedLessons = (lessons ?? []).map((lesson) => ({
      ...lesson,
      sources: (sources ?? []).filter((s) => s.lesson_id === lesson.id),
      assessments: (assessments ?? []).filter((a) => a.lesson_id === lesson.id).map((assessment) => ({
        ...assessment,
        questions: questions.filter((q) => q.assessment_id === assessment.id).map((question) => ({
          ...question,
          answer_key: keys.find((k) => k.question_id === question.id) ?? null,
        })),
      })),
    }));

    return reply({
      course,
      lessons: enrichedLessons,
      reviewer: { user_id: user.id, role: adminRecord.role },
      generated_at: new Date().toISOString(),
      read_only: true,
    }, 200, origin);
  } catch (error) {
    console.error("Admin learning preview failed:", error);
    return reply({ error: "internal_error" }, 500, origin);
  }
});