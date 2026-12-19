import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const URL = Deno.env.get("SUPABASE_URL");
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);

const headers = (origin: string | null) => ({
  "Access-Control-Allow-Origin": origin && ORIGINS.has(origin) ? origin : "https://dmevia.com",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
});

const json = (body: Record<string, unknown>, status: number, origin: string | null) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...headers(origin), "Content-Type": "application/json", "Cache-Control": "no-store" },
  });

const uuid = (v: unknown): v is string =>
  typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: headers(origin) });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405, origin);
  if (origin && !ORIGINS.has(origin)) return json({ error: "origin_not_allowed" }, 403, origin);
  if (!URL || !SERVICE_KEY) return json({ error: "server_configuration_error" }, 500, origin);

  const token = (req.headers.get("Authorization") ?? "").match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token) return json({ error: "authentication_required" }, 401, origin);

  try {
    const db = createClient(URL, SERVICE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: auth, error: authError } = await db.auth.getUser(token);
    if (authError || !auth.user) return json({ error: "invalid_or_expired_session" }, 401, origin);
    const { data: adminRecord, error: adminError } = await db.from("dmevia_admins")
      .select("user_id").eq("user_id", auth.user.id).maybeSingle();
    if (adminError) {
      console.error("Learning admin lookup failed:", adminError.message);
      return json({ error: "admin_lookup_failed" }, 500, origin);
    }
    const isAdmin = !!adminRecord;

    let body: Record<string, unknown>;
    try { body = await req.json(); } catch { return json({ error: "invalid_json" }, 400, origin); }
    if (!uuid(body.assessment_id)) return json({ error: "valid_assessment_id_required" }, 400, origin);
    if (Object.keys(body).some((k) => k !== "assessment_id")) return json({ error: "unexpected_fields" }, 400, origin);

    const now = new Date().toISOString();
    const { data: subs, error: subErr } = await db.from("subscriptions")
      .select("plan_name,subscription_status,paddle_environment,current_period_end")
      .eq("user_id", auth.user.id)
      .eq("paddle_environment", "live")
      .in("plan_name", ["Basic", "Professional", "Enterprise"])
      .in("subscription_status", ["active", "trialing"])
      .gt("current_period_end", now);

    if (subErr) {
      console.error("Entitlement lookup failed:", subErr.message);
      return json({ error: "entitlement_lookup_failed" }, 500, origin);
    }
    if (!(subs ?? []).some((s) =>
      s.paddle_environment === "live" &&
      ["Basic", "Professional", "Enterprise"].includes(s.plan_name)
    ) && !isAdmin) {
      return json({ error: "active_live_compliance_suite_subscription_required" }, 403, origin);
    }

    const { data: assessment, error: aErr } = await db.from("learning_assessments")
      .select("id,title,passing_score,max_attempts,status,lesson:learning_lessons!inner(id,title,status,course_id,course:learning_courses!inner(id,title,status))")
      .eq("id", body.assessment_id)
      .eq("status", "published")
      .eq("lesson.status", "published")
      .eq("lesson.course.status", "published")
      .maybeSingle();

    if (aErr) {
      console.error("Assessment lookup failed:", aErr.message);
      return json({ error: "assessment_lookup_failed" }, 500, origin);
    }
    if (!assessment) return json({ error: "published_assessment_not_found" }, 404, origin);

    const lesson = Array.isArray(assessment.lesson) ? assessment.lesson[0] : assessment.lesson;
    if (!lesson) return json({ error: "published_assessment_not_found" }, 404, origin);
    const course = Array.isArray(lesson.course) ? lesson.course[0] : lesson.course;
    if (!course) return json({ error: "published_assessment_not_found" }, 404, origin);

    const { data: enrollment, error: eErr } = await db.from("learning_enrollments")
      .select("id,enrollment_status")
      .eq("user_id", auth.user.id)
      .eq("course_id", lesson.course_id)
      .maybeSingle();

    if (eErr) {
      console.error("Enrollment lookup failed:", eErr.message);
      return json({ error: "enrollment_lookup_failed" }, 500, origin);
    }
    if (!enrollment || !["active", "completed"].includes(enrollment.enrollment_status)) {
      return json({ error: "active_course_enrollment_required" }, 403, origin);
    }

    // Load the learner-safe question payload before creating an attempt.
    // This avoids leaving an in-progress attempt behind if the assessment is empty or unreadable.
    const { data: questions, error: qErr } = await db.from("learning_questions")
      .select("id,question_code,question_text,question_type,options,points,sequence_no")
      .eq("assessment_id", assessment.id)
      .eq("status", "published")
      .order("sequence_no", { ascending: true });

    if (qErr) {
      console.error("Question lookup failed:", qErr.message);
      return json({ error: "question_lookup_failed" }, 500, origin);
    }
    if (!questions?.length) return json({ error: "assessment_has_no_published_questions" }, 409, origin);

    // Reuse an existing in-progress attempt after a refresh or interrupted session.
    // The database RPC remains the concurrency authority for creating new attempts.
    const { count: usedAttempts, error: countErr } = await db.from("learning_assessment_attempts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", auth.user.id)
      .eq("assessment_id", assessment.id)
      .neq("status", "voided");
    if (countErr) {
      console.error("Attempt count lookup failed:", countErr.message);
      return json({ error: "attempt_lookup_failed" }, 500, origin);
    }
    const attemptsRemaining = assessment.max_attempts === null
      ? null : Math.max(0, assessment.max_attempts - (usedAttempts ?? 0));

    const { data: existingAttempt, error: existingAttemptErr } = await db.from("learning_assessment_attempts")
      .select("id,attempt_no,status,started_at")
      .eq("user_id", auth.user.id)
      .eq("assessment_id", assessment.id)
      .eq("status", "in_progress")
      .order("attempt_no", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (existingAttemptErr) {
      console.error("Existing attempt lookup failed:", existingAttemptErr.message);
      return json({ error: "attempt_lookup_failed" }, 500, origin);
    }

    if (existingAttempt) {
      return json({
        attempt: {
          id: existingAttempt.id,
          attempt_no: existingAttempt.attempt_no,
          status: existingAttempt.status,
          started_at: existingAttempt.started_at,
        },
        resumed: true,
        attempts_remaining: attemptsRemaining,
        max_attempts: assessment.max_attempts,
        admin_testing_access: isAdmin,
        assessment: { id: assessment.id, title: assessment.title, passing_score: assessment.passing_score },
        lesson: { id: lesson.id, title: lesson.title },
        course: { id: course.id, title: course.title },
        questions: questions.map((q) => ({
          id: q.id,
          question_code: q.question_code,
          question_text: q.question_text,
          question_type: q.question_type,
          points: q.points,
          sequence_no: q.sequence_no,
          options: Array.isArray(q.options) ? q.options.map((o: Record<string, unknown>) => ({ key: o.key, text: o.text })) : [],
        })),
      }, 200, origin);
    }

    const { data: createdRows, error: createErr } = await db.rpc("create_learning_assessment_attempt", {
      p_user_id: auth.user.id,
      p_assessment_id: assessment.id,
      p_max_attempts: assessment.max_attempts,
    });

    if (createErr) {
      const message = createErr.message ?? "";
      if (message.includes("attempt_already_in_progress")) {
        // A parallel request may have created the attempt after the lookup above.
        const { data: racedAttempt, error: racedErr } = await db.from("learning_assessment_attempts")
          .select("id,attempt_no,status,started_at")
          .eq("user_id", auth.user.id).eq("assessment_id", assessment.id)
          .eq("status", "in_progress").order("attempt_no", { ascending: false }).limit(1).maybeSingle();
        if (racedErr || !racedAttempt) return json({ error: "attempt_lookup_failed" }, 500, origin);
        const { count: racedUsed, error: racedCountErr } = await db.from("learning_assessment_attempts")
          .select("id", { count: "exact", head: true })
          .eq("user_id", auth.user.id).eq("assessment_id", assessment.id).neq("status", "voided");
        if (racedCountErr) return json({ error: "attempt_lookup_failed" }, 500, origin);
        const racedRemaining = assessment.max_attempts === null
          ? null : Math.max(0, assessment.max_attempts - (racedUsed ?? 0));
        return json({
          attempt: { id: racedAttempt.id, attempt_no: racedAttempt.attempt_no, status: racedAttempt.status, started_at: racedAttempt.started_at },
          resumed: true, attempts_remaining: racedRemaining, max_attempts: assessment.max_attempts, admin_testing_access: isAdmin,
          assessment: { id: assessment.id, title: assessment.title, passing_score: assessment.passing_score },
          lesson: { id: lesson.id, title: lesson.title }, course: { id: course.id, title: course.title },
          questions: questions.map((q) => ({
            id: q.id, question_code: q.question_code, question_text: q.question_text,
            question_type: q.question_type, points: q.points, sequence_no: q.sequence_no,
            options: Array.isArray(q.options) ? q.options.map((o: Record<string, unknown>) => ({ key: o.key, text: o.text })) : [],
          })),
        }, 200, origin);
      }
      if (message.includes("maximum_attempts_reached")) {
        return json({ error: "maximum_attempts_reached", max_attempts: assessment.max_attempts, attempts_remaining: 0 }, 409, origin);
      }
      console.error("Atomic attempt creation failed:", message);
      return json({ error: "attempt_creation_failed" }, 500, origin);
    }

    const created = Array.isArray(createdRows) ? createdRows[0] : createdRows;
    if (!created?.attempt_id) return json({ error: "attempt_creation_failed" }, 500, origin);

    const { count: createdUsed, error: createdCountErr } = await db.from("learning_assessment_attempts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", auth.user.id).eq("assessment_id", assessment.id).neq("status", "voided");
    if (createdCountErr) return json({ error: "attempt_lookup_failed" }, 500, origin);
    const createdRemaining = assessment.max_attempts === null
      ? null : Math.max(0, assessment.max_attempts - (createdUsed ?? 0));

    const attempt = {
      id: created.attempt_id,
      attempt_no: created.attempt_no,
      status: created.attempt_status,
      started_at: created.attempt_started_at,
    };

    return json({
      attempt,
      attempts_remaining: createdRemaining,
      max_attempts: assessment.max_attempts,
      admin_testing_access: isAdmin,
      assessment: { id: assessment.id, title: assessment.title, passing_score: assessment.passing_score },
      lesson: { id: lesson.id, title: lesson.title },
      course: { id: course.id, title: course.title },
      questions: questions.map((q) => ({
        id: q.id,
        question_code: q.question_code,
        question_text: q.question_text,
        question_type: q.question_type,
        points: q.points,
        sequence_no: q.sequence_no,
        options: Array.isArray(q.options)
          ? q.options.map((o: Record<string, unknown>) => ({ key: o.key, text: o.text }))
          : [],
      })),
    }, 201, origin);
  } catch (error) {
    console.error("Start attempt failed:", error);
    return json({ error: "internal_error" }, 500, origin);
  }
});
