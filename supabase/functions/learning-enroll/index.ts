import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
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
    headers: { ...cors(origin), "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}
function isUuid(value: unknown): value is string {
  return typeof value === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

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
      .select("user_id").eq("user_id", user.id).maybeSingle();
    if (adminError) {
      console.error("Learning admin lookup failed:", adminError.message);
      return reply({ error: "admin_lookup_failed" }, 500, origin);
    }
    const isAdmin = !!adminRecord;

    let body: Record<string, unknown>;
    try { body = await req.json(); } catch { return reply({ error: "invalid_json" }, 400, origin); }
    if (!isUuid(body.course_id)) return reply({ error: "valid_course_id_required" }, 400, origin);
    if ("user_id" in body || "status" in body || "enrollment_status" in body) {
      return reply({ error: "client_supplied_identity_or_status_not_allowed" }, 400, origin);
    }

    const now = new Date().toISOString();
    const { data: subscriptions, error: subError } = await admin
      .from("subscriptions")
      .select("plan_name,subscription_status,paddle_environment,current_period_end")
      .eq("user_id", user.id)
      .eq("paddle_environment", "live")
      .in("plan_name", ["Basic", "Professional", "Enterprise"])
      .in("subscription_status", ["active", "trialing"])
      .gt("current_period_end", now);

    if (subError) {
      console.error("Learning enrollment entitlement lookup failed:", subError.message);
      return reply({ error: "entitlement_lookup_failed" }, 500, origin);
    }
    const eligible = (subscriptions ?? []).filter((s) =>
      s.paddle_environment === "live" &&
      ["Basic", "Professional", "Enterprise"].includes(s.plan_name) &&
      ["active", "trialing"].includes(s.subscription_status)
    );
    if (!eligible.length && !isAdmin) return reply({ error: "active_live_compliance_suite_subscription_required" }, 403, origin);

    const { data: course, error: courseError } = await admin
      .from("learning_courses")
      .select("id,course_code,title,status")
      .eq("id", body.course_id)
      .eq("status", "published")
      .maybeSingle();

    if (courseError) {
      console.error("Course lookup failed:", courseError.message);
      return reply({ error: "course_lookup_failed" }, 500, origin);
    }
    if (!course) return reply({ error: "published_course_not_found" }, 404, origin);

    const { data: existing, error: existingError } = await admin
      .from("learning_enrollments")
      .select("id,enrollment_status,enrolled_at,completed_at")
      .eq("user_id", user.id)
      .eq("course_id", course.id)
      .maybeSingle();

    if (existingError) {
      console.error("Enrollment lookup failed:", existingError.message);
      return reply({ error: "enrollment_lookup_failed" }, 500, origin);
    }

    if (existing) {
      if (["suspended", "cancelled"].includes(existing.enrollment_status)) {
        return reply({ error: "enrollment_not_eligible", enrollment_status: existing.enrollment_status }, 409, origin);
      }
      return reply({
        enrolled: true,
        already_enrolled: true,
        enrollment: existing,
        course: { id: course.id, code: course.course_code, title: course.title },
      }, 200, origin);
    }

    const { data: enrollment, error: insertError } = await admin
      .from("learning_enrollments")
      .insert({ user_id: user.id, course_id: course.id, enrollment_status: "active" })
      .select("id,enrollment_status,enrolled_at,completed_at")
      .single();

    if (insertError) {
      // A concurrent request may have inserted the unique user/course enrollment
      // after our initial lookup. Treat that race as an idempotent success.
      if (insertError.code === "23505") {
        const { data: racedEnrollment, error: raceLookupError } = await admin
          .from("learning_enrollments")
          .select("id,enrollment_status,enrolled_at,completed_at")
          .eq("user_id", user.id)
          .eq("course_id", course.id)
          .maybeSingle();

        if (raceLookupError) {
          console.error("Concurrent enrollment lookup failed:", raceLookupError.message);
          return reply({ error: "enrollment_lookup_failed" }, 500, origin);
        }
        if (racedEnrollment) {
          if (["suspended", "cancelled"].includes(racedEnrollment.enrollment_status)) {
            return reply({ error: "enrollment_not_eligible", enrollment_status: racedEnrollment.enrollment_status }, 409, origin);
          }
          return reply({
            enrolled: true,
            already_enrolled: true,
            enrollment: racedEnrollment,
            course: { id: course.id, code: course.course_code, title: course.title },
          }, 200, origin);
        }
      }
      console.error("Enrollment creation failed:", insertError.message);
      return reply({ error: "enrollment_creation_failed" }, 500, origin);
    }

    return reply({
      enrolled: true,
      admin_testing_access: isAdmin && eligible.length === 0,
      already_enrolled: false,
      enrollment,
      course: { id: course.id, code: course.course_code, title: course.title },
    }, 201, origin);
  } catch (error) {
    console.error("Learning enrollment request failed:", error);
    return reply({ error: "internal_error" }, 500, origin);
  }
});
