import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ALLOWED_ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);
const ENGINE = "dmevia-deterministic-content-qa";
const ENGINE_VERSION = "0.1.1";
const RULESET = "dmevia-learning-qa-2026-12-19-r13";
const APPROVED_NON_GOV_HOSTS = new Set(["cedi.wellpointfederal.com"]);

const headers = (origin: string | null) => ({
  "Content-Type": "application/json",
  "Cache-Control": "no-store, private",
  "Vary": "Origin",
  ...(origin && ALLOWED_ORIGINS.has(origin) ? {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-dmevia-automation-key",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
  } : {}),
});
const reply = (data: unknown, status: number, origin: string | null) =>
  new Response(JSON.stringify(data), { status, headers: headers(origin) });
const isUuid = (v: unknown): v is string =>
  typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);

function addFinding(
  findings: Record<string, unknown>[],
  courseId: string,
  lessonId: string | null,
  code: string,
  category: string,
  severity: "blocker" | "warning" | "info",
  title: string,
  description: string,
  evidence: unknown[] = [],
  action?: string,
) {
  findings.push({
    course_id: courseId, lesson_id: lessonId, finding_code: code,
    category, severity, finding_status: "open", title, description,
    evidence, source_references: [], recommended_action: action ?? null,
    confidence: 1,
  });
}

function trustedSourceUrl(raw: string): boolean {
  try {
    const u = new URL(raw);
    return u.protocol === "https:" &&
      ((u.hostname === "gov" || u.hostname.endsWith(".gov")) || APPROVED_NON_GOV_HOSTS.has(u.hostname));
  } catch { return false; }
}

async function checkSource(url: string): Promise<{status: string; http_status?: number; final_url?: string; method?: string; note?: string}> {
  if (!trustedSourceUrl(url)) return { status: "blocked", note: "HTTPS source host is not in the approved automatic-check policy." };
  const requestHeaders = { "User-Agent": "DMEvia-Learning-QA/0.2 (+https://www.dmevia.com)" };
  try {
    let response = await fetch(url, { method: "HEAD", redirect: "manual", signal: AbortSignal.timeout(8000), headers: requestHeaders });
    let method = "HEAD";
    // Some official CMS endpoints reject HEAD but serve the same resource to GET.
    if ([403,404,405].includes(response.status) || response.status >= 500) {
      response = await fetch(url, { method: "GET", redirect: "manual", signal: AbortSignal.timeout(10000), headers: { ...requestHeaders, "Range": "bytes=0-0" } });
      method = "GET";
    }
    if (response.status >= 200 && response.status < 400) {
      if (method === "GET") await response.body?.cancel();
      return { status: "reachable", http_status: response.status, final_url: url, method };
    }
    if ([301,302,303,307,308].includes(response.status)) return { status: "redirect_unverified", http_status: response.status, method, note: "Redirect not followed automatically; destination requires separate allowlist validation." };
    // A 403 proves the host responded but denied this automated client. It does
    // not prove the official source is missing or invalid; retain the machine-readable status and retry on a later QA run.
    if (response.status === 403) return { status: "access_restricted", http_status: response.status, method, note: "The official host denied automated access (HTTP 403). This is an access restriction, not evidence that the source is invalid." };
    return { status: "http_error", http_status: response.status, method, note: "Source endpoint did not return a successful HEAD or fallback GET response." };
  } catch (e) {
    return { status: "unreachable_or_blocked", note: e instanceof Error ? e.message.slice(0,180) : "Network check failed." };
  }
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: headers(origin) });
  if (req.method !== "POST") return reply({ error: "method_not_allowed" }, 405, origin);
  if (origin && !ALLOWED_ORIGINS.has(origin)) return reply({ error: "origin_not_allowed" }, 403, origin);
  if (!SUPABASE_URL || !SERVICE_ROLE_KEY) return reply({ error: "server_configuration_error" }, 500, origin);

  const token = (req.headers.get("Authorization") ?? "").match(/^Bearer\s+(.+)$/i)?.[1];
  const automationKey = req.headers.get("x-dmevia-automation-key");
  let initiatedBy: string | null = null;

  try {
    const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    if (token) {
      const { data: authData, error: authError } = await admin.auth.getUser(token);
      const user = authData?.user;
      if (authError || !user) return reply({ error: "invalid_or_expired_session" }, 401, origin);
      const { data: adminRecord, error: adminError } = await admin.from("dmevia_admins")
        .select("user_id,role").eq("user_id", user.id).maybeSingle();
      if (adminError) {
        console.error("QA admin lookup failed:", adminError.message);
        return reply({ error: "admin_lookup_failed" }, 500, origin);
      }
      if (!adminRecord) return reply({ error: "admin_access_required" }, 403, origin);
      initiatedBy = user.id;
    } else if (automationKey) {
      const { data: validAutomationKey, error: automationError } = await admin.rpc(
        "learning_hub_validate_automation_secret",
        { p_candidate: automationKey }
      );
      if (automationError || validAutomationKey !== true) {
        console.error("QA automation authentication failed:", automationError?.message);
        return reply({ error: "automation_authentication_failed" }, 401, origin);
      }
    } else {
      return reply({ error: "authentication_required" }, 401, origin);
    }

    let body: Record<string, unknown>;
    try { body = await req.json(); } catch { return reply({ error: "invalid_json" }, 400, origin); }
    if (body.action !== "run_course" || !isUuid(body.course_id)) {
      return reply({ error: "run_course_and_valid_course_id_required" }, 400, origin);
    }

    const { data: course, error: courseError } = await admin.from("learning_courses")
      .select("id,course_code,title,version,status,jurisdiction")
      .eq("id", body.course_id).maybeSingle();
    if (courseError) return reply({ error: "course_lookup_failed" }, 500, origin);
    if (!course) return reply({ error: "course_not_found" }, 404, origin);
    if (course.status !== "draft") return reply({ error: "qa_only_runs_on_draft_courses" }, 409, origin);

    const started = new Date().toISOString();
    const { data: lessons, error: lessonError } = await admin.from("learning_lessons")
      .select("id,lesson_code,title,summary,content_markdown,status,version,jurisdiction")
      .eq("course_id", course.id).order("sequence_no");
    if (lessonError) return reply({ error: "lesson_lookup_failed" }, 500, origin);
    if (!lessons?.length) return reply({ error: "course_has_no_lessons" }, 422, origin);

    const findings: Record<string, unknown>[] = [];
    const sourceSummary: Record<string, unknown> = { checked: 0, reachable: 0, http_errors: 0, unverified: 0 };
    const lessonSnapshots: Record<string, unknown>[] = [];

    for (const lesson of lessons) {
      const lessonId = String(lesson.id);
      const content = String(lesson.content_markdown ?? "");
      const words = content.trim().split(/\s+/).filter(Boolean).length;
      lessonSnapshots.push({ lesson_id: lessonId, lesson_code: lesson.lesson_code, version: lesson.version });

      if (lesson.status !== "draft") {
        addFinding(findings, course.id, lessonId, "LESSON_NOT_DRAFT", "structure", "blocker",
          "Lesson is not in draft state", "The course QA run expects every included lesson to remain in draft status.",
          [{ status: lesson.status }], "Return the lesson to the appropriate editorial workflow before review.");
      }
      if (words < 450) {
        addFinding(findings, course.id, lessonId, "MANUSCRIPT_SHORT", "structure", "warning",
          "Manuscript may be too brief", `The lesson contains approximately ${words} words; the initial ruleset flags manuscripts below 450 words for editorial review.`,
          [{ approximate_word_count: words }], "Confirm the lesson provides sufficient instructional depth and examples.");
      }
      if (!/^\s*#\s+.+/m.test(content)) {
        addFinding(findings, course.id, lessonId, "MISSING_TITLE_HEADING", "structure", "warning",
          "No top-level Markdown heading detected", "The manuscript does not begin with a detectable H1 heading.",
          [], "Add a clear lesson heading if one is missing.");
      }
      const headingCount = (content.match(/^#{1,3}\s+.+/gm) ?? []).length;
      if (headingCount < 3) {
        addFinding(findings, course.id, lessonId, "LOW_SECTION_STRUCTURE", "structure", "warning",
          "Limited section structure", `Only ${headingCount} Markdown headings were detected.`,
          [{ heading_count: headingCount }], "Check that the lesson is organized into meaningful instructional sections.");
      }
      // Review categorical wording in context. Imperative safeguards and examples
      // warning against an unsafe assumption are not factual absolute claims.
      const absoluteSentences = content
        .split(/(?<=[.!?;])\s+|\n+/)
        .map(s => s.trim())
        .filter(s => /\b(always|never|guaranteed|all claims|every claim|must be covered)\b/i.test(s))
        .filter(s => !/^[-*]?\s*(?:never|always|do not|must not|must never)\s+[a-z]/i.test(s))
        .filter(s => !/\b(?:never|must\s+not|do\s+not)\b/i.test(s))
        .filter(s => !/\bnot\s+always\b/i.test(s))
        .filter(s => !/\?\s*$/.test(s))
        .filter(s => !/\bassumes?\b.{0,100}\balways\s+(?:required|covered|payable|approved)\b/i.test(s));
      const absoluteClaims = absoluteSentences.slice(0, 8).map(s => s.slice(0, 240));
      if (absoluteClaims.length) {
        addFinding(findings, course.id, lessonId, "ABSOLUTE_LANGUAGE_REVIEW", "content_accuracy", "warning",
          "Absolute or categorical wording needs review", "Categorical factual claims can overstate Medicare coverage or billing rules when exceptions apply.",
          [{ matched_sentences: absoluteClaims }], "Verify each categorical factual claim against current authoritative guidance and state applicable exceptions.");
      }

      const { data: sources, error: sourceError } = await admin.from("learning_lesson_sources")
        .select("id,source_name,source_url,source_type,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current")
        .eq("lesson_id", lessonId).order("source_name");
      if (sourceError) return reply({ error: "source_lookup_failed", lesson_code: lesson.lesson_code }, 500, origin);
      if (!sources?.length) {
        addFinding(findings, course.id, lessonId, "NO_REGISTERED_SOURCES", "source_quality", "blocker",
          "No source register entries", "No supporting sources are registered for this lesson.",
          [], "Add authoritative sources and document their applicable version/effective date.");
      } else {
        for (const source of sources) {
          sourceSummary.checked = Number(sourceSummary.checked) + 1;
          const today = new Date().toISOString().slice(0,10);
          const futureEffective = Boolean(source.published_or_effective_date && source.published_or_effective_date > today);
          const expired = Boolean(source.valid_through && source.valid_through < today);
          if (futureEffective) {
            addFinding(findings, course.id, lessonId, "SOURCE_FUTURE_EFFECTIVE", "regulatory_currency", "info",
              "Future-effective source is registered", source.source_name + " becomes effective " + source.published_or_effective_date + "; it is not treated as current before that date.",
              [{ source_id: source.id, source_url: source.source_url, effective_date: source.published_or_effective_date }], "The scheduled currentness job activates this source on its effective date.");
          } else if (expired) {
            addFinding(findings, course.id, lessonId, "SOURCE_EXPIRED_HISTORICAL", "regulatory_currency", "info",
              "Expired source retained for historical traceability", source.source_name + " was valid through " + source.valid_through + " and is retained as historical reference.",
              [{ source_id: source.id, source_url: source.source_url, valid_through: source.valid_through }], "No action is required unless this expired version is still cited as current.");
          } else if (!source.is_current) {
            addFinding(findings, course.id, lessonId, "SOURCE_MARKED_NOT_CURRENT", "regulatory_currency", "blocker",
              "Source is marked not current", source.source_name + " is flagged as not current in the source register.",
              [{ source_id: source.id, source_url: source.source_url }], "Replace or formally revalidate this source before relying on it.");
          }
          if (!source.source_version && !source.published_or_effective_date) {
            addFinding(findings, course.id, lessonId, "SOURCE_VERSION_MISSING", "source_quality", "warning",
              "Source version or effective date is missing", `${source.source_name} has no version or effective date recorded.`,
              [{ source_id: source.id }], "Record the applicable publication/version or effective date.");
          }
          if (!source.last_checked_at) {
            addFinding(findings, course.id, lessonId, "SOURCE_CHECK_DATE_MISSING", "source_quality", "warning",
              "Source check date is missing", `${source.source_name} has no last-checked timestamp.`,
              [{ source_id: source.id }], "Record when the source was actually checked.");
          } else if (Date.now() - new Date(source.last_checked_at).getTime() > 365 * 86400000) {
            addFinding(findings, course.id, lessonId, "SOURCE_CHECK_STALE", "regulatory_currency", "warning",
              "Source check is older than one year", `${source.source_name} was last checked more than 365 days ago.`,
              [{ source_id: source.id, last_checked_at: source.last_checked_at }], "Recheck the source and update its version/effective-date metadata.");
          }
          if (expired) continue;
          const reach = await checkSource(String(source.source_url ?? ""));
          if (reach.status === "reachable") sourceSummary.reachable = Number(sourceSummary.reachable) + 1;
          else if (reach.status === "http_error") sourceSummary.http_errors = Number(sourceSummary.http_errors) + 1;
          else sourceSummary.unverified = Number(sourceSummary.unverified) + 1;
          if (reach.status === "access_restricted") {
            addFinding(findings, course.id, lessonId, "SOURCE_ACCESS_RESTRICTED", "source_quality", "info",
              "Official source restricts automated access", `${source.source_name}: ${reach.note}`,
              [{ source_id: source.id, source_url: source.source_url, ...reach }], "Automated access was restricted by the official host. This is not evidence that the source is invalid; retain as access-restricted and retry automatically during a later QA run.");
          } else if (reach.status === "blocked") {
            addFinding(findings, course.id, lessonId, "SOURCE_URL_OUTSIDE_AUTO_CHECK_SCOPE", "source_quality", "warning",
              "Source not eligible for automated reachability check", `${source.source_name}: ${reach.note}`,
              [{ source_id: source.id, source_url: source.source_url }], "This domain is outside the automated-check allowlist. Retain as unverified; only extend the allowlist after confirming that the host is an authoritative issuer and that redirects are safely constrained.");
          } else if (reach.status === "http_error" && [404, 410].includes(Number(reach.http_status))) {
            const cmsHost = new URL(source.source_url).hostname.endsWith("cms.gov");
            addFinding(findings, course.id, lessonId, "SOURCE_ENDPOINT_NOT_FOUND", "source_quality", cmsHost ? "info" : "warning",
              cmsHost ? "Official CMS endpoint did not return a direct response" : "Source endpoint returned a not-found response",
              source.source_name + ": HTTP " + reach.http_status + ". A single automated 404/410 from a CMS host is not treated as proof that an indexed official page is invalid.",
              [{ source_id: source.id, source_url: source.source_url, ...reach }], "Retry automatically. Escalate to a warning only for non-CMS endpoints or when independent evidence confirms the source is retired.");
          } else if (reach.status !== "reachable") {
            addFinding(findings, course.id, lessonId, "SOURCE_REACHABILITY_UNCONFIRMED", "source_quality", "info",
              "Source reachability could not be confirmed automatically", `${source.source_name}: ${reach.note ?? reach.status}. This is not evidence that the source is invalid.`,
              [{ source_id: source.id, source_url: source.source_url, ...reach }], "Retry automatically during the next QA run. No manual verification task is created solely because of an automated network/access limitation.");
          }
        }
      }

      const { data: assessments, error: assessmentError } = await admin.from("learning_assessments")
        .select("id,title,status,passing_score,max_attempts,is_required")
        .eq("lesson_id", lessonId);
      if (assessmentError) return reply({ error: "assessment_lookup_failed", lesson_code: lesson.lesson_code }, 500, origin);
      if (!assessments?.length) {
        addFinding(findings, course.id, lessonId, "ASSESSMENT_MISSING", "assessment", "blocker",
          "Assessment missing", "No assessment is associated with this lesson.", [],
          "Create and validate an assessment before marking the course publication-ready.");
        continue;
      }

      const assessmentIds = assessments.map(a => a.id);
      const { data: questions, error: questionError } = await admin.from("learning_questions")
        .select("id,assessment_id,question_code,question_text,question_type,options,status")
        .in("assessment_id", assessmentIds).order("sequence_no");
      if (questionError) return reply({ error: "question_lookup_failed", lesson_code: lesson.lesson_code }, 500, origin);
      if (!questions?.length) {
        addFinding(findings, course.id, lessonId, "QUESTIONS_MISSING", "assessment", "blocker",
          "Assessment contains no questions", "The assessment has no question records.", [],
          "Add questions and validate the answer keys and rationales.");
        continue;
      }
      const { data: keys, error: keyError } = await admin.rpc("learning_admin_preview_keys", {
        p_question_ids: questions.map(q => q.id),
      });
      if (keyError) return reply({ error: "answer_key_validation_failed", lesson_code: lesson.lesson_code }, 500, origin);
      const keyById = new Map((keys ?? []).map((k: Record<string, unknown>) => [String(k.question_id), k]));
      for (const q of questions) {
        if (q.status !== "draft") {
          addFinding(findings, course.id, lessonId, "QUESTION_NOT_DRAFT", "assessment", "blocker",
            "Assessment question is not draft", `${q.question_code} is not in draft state.`,
            [{ question_code: q.question_code, status: q.status }]);
        }
        const key = keyById.get(String(q.id)) as Record<string, unknown> | undefined;
        if (!key) {
          addFinding(findings, course.id, lessonId, "ANSWER_KEY_MISSING", "answer_key", "blocker",
            "Answer key missing", `No private answer key was returned for ${q.question_code}.`,
            [{ question_code: q.question_code }]);
          continue;
        }
        const rationale = typeof key.rationale === "string" ? key.rationale.trim() : "";
        if (rationale.length < 40) {
          addFinding(findings, course.id, lessonId, "RATIONALE_TOO_SHORT", "answer_key", "warning",
            "Answer rationale is too short", `${q.question_code} has a rationale shorter than 40 characters.`,
            [{ question_code: q.question_code, rationale_length: rationale.length }]);
        }
        const options = Array.isArray(q.options) ? q.options as Array<Record<string, unknown>> : [];
        if (options.length < 3 || options.length > 6) {
          addFinding(findings, course.id, lessonId, "OPTION_COUNT_OUT_OF_RANGE", "assessment", "blocker",
            "Question option count is outside the supported range", q.question_code + " has " + options.length + " options; expected 3–6.",
            [{ question_code: q.question_code, option_count: options.length }]);
        }
        const optionKeyList = options.map(o => String(o.key ?? ""));
        const optionKeys = new Set(optionKeyList);
        if (optionKeys.size !== optionKeyList.length || optionKeyList.some(k => !k)) {
          addFinding(findings, course.id, lessonId, "DUPLICATE_OR_EMPTY_OPTION_KEY", "assessment", "blocker",
            "Question options contain duplicate or empty keys", q.question_code + " has duplicate or empty option identifiers.",
            [{ question_code: q.question_code, option_keys: optionKeyList }]);
        }
        if (options.some(o => typeof o.text !== "string" || !String(o.text).trim())) {
          addFinding(findings, course.id, lessonId, "OPTION_TEXT_MISSING", "assessment", "blocker",
            "Question option text is missing", q.question_code + " contains an empty option.",
            [{ question_code: q.question_code }]);
        }
        const correct = Array.isArray(key.correct_option_keys) ? key.correct_option_keys.map(String) : [];
        if (q.question_type === "single_choice" && correct.length !== 1) {
          addFinding(findings, course.id, lessonId, "SINGLE_CHOICE_KEY_CARDINALITY", "answer_key", "blocker",
            "Single-choice question must have exactly one correct answer", q.question_code + " has " + correct.length + " correct option keys.",
            [{ question_code: q.question_code, correct_option_keys: correct }]);
        }
        if (new Set(correct).size !== correct.length) {
          addFinding(findings, course.id, lessonId, "DUPLICATE_CORRECT_OPTION_KEY", "answer_key", "blocker",
            "Answer key repeats a correct option", q.question_code + " repeats one or more correct option keys.",
            [{ question_code: q.question_code, correct_option_keys: correct }]);
        }
        if (!correct.length || correct.some(k => !optionKeys.has(k))) {
          addFinding(findings, course.id, lessonId, "ANSWER_KEY_OPTION_MISMATCH", "answer_key", "blocker",
            "Correct answer does not match available options", `${q.question_code} has missing or invalid correct option keys.`,
            [{ question_code: q.question_code, available_option_keys: [...optionKeys], correct_option_keys: correct }]);
        }
      }
      for (const assessment of assessments) {
        const assessmentQuestions = questions.filter(q => q.assessment_id === assessment.id);
        if (assessmentQuestions.length < 3 || assessmentQuestions.length > 10) {
          addFinding(findings, course.id, lessonId, "ASSESSMENT_QUESTION_COUNT_OUT_OF_RANGE", "assessment", "warning",
            "Assessment question count is unusual", assessment.title + " has " + assessmentQuestions.length + " questions; expected 3–10 for this course format.",
            [{ assessment_id: assessment.id, question_count: assessmentQuestions.length }]);
        }
        const codes = assessmentQuestions.map(q => String(q.question_code ?? "").trim().toLowerCase());
        if (codes.some(x => !x) || new Set(codes).size !== codes.length) {
          addFinding(findings, course.id, lessonId, "DUPLICATE_OR_EMPTY_QUESTION_CODE", "assessment", "blocker",
            "Assessment contains duplicate or empty question codes", assessment.title + " has missing or duplicate question identifiers.",
            [{ assessment_id: assessment.id, question_codes: codes }]);
        }
        const texts = assessmentQuestions.map(q => String(q.question_text ?? "").trim().toLowerCase());
        if (new Set(texts).size !== texts.length) {
          addFinding(findings, course.id, lessonId, "DUPLICATE_QUESTION_TEXT", "assessment", "warning",
            "Assessment repeats a question", assessment.title + " contains duplicate question text.",
            [{ assessment_id: assessment.id }]);
        }
        if (Number(assessment.passing_score) < 50 || Number(assessment.passing_score) > 100) {
          addFinding(findings, course.id, lessonId, "PASSING_SCORE_OUT_OF_RANGE", "assessment", "blocker",
            "Assessment passing score is invalid", assessment.title + " has an unsupported passing score.",
            [{ assessment_id: assessment.id, passing_score: assessment.passing_score }]);
        }
        if (assessment.status !== "draft") {
          addFinding(findings, course.id, lessonId, "ASSESSMENT_NOT_DRAFT", "assessment", "blocker",
            "Assessment is not in draft state", `${assessment.title} is not in draft status.`,
            [{ assessment_id: assessment.id, status: assessment.status }]);
        }
      }
    }

    const blockers = findings.filter(f => f.severity === "blocker").length;
    const warnings = findings.filter(f => f.severity === "warning").length;
    const infos = findings.filter(f => f.severity === "info").length;
    const finished = new Date().toISOString();
    const runStatus = blockers > 0 || warnings > 0 ? "issues_found" : "passed";
    const runPayload = {
      course_id: course.id, run_status: runStatus, qa_engine: ENGINE,
      qa_engine_version: ENGINE_VERSION, ruleset_version: RULESET,
      model_provider: null, model_name: null, model_version: null,
      initiated_by: initiatedBy, started_at: started, completed_at: finished,
      lesson_count: lessons.length, finding_count: findings.length,
      blocker_count: blockers, warning_count: warnings, info_count: infos,
      source_check_summary: sourceSummary,
      input_snapshot: { course_code: course.course_code, course_version: course.version, lessons: lessonSnapshots },
      output_summary: {
        result_type: "deterministic_structural_metadata_source_reachability_and_assessment_integrity_checks",
        automated_lesson_statuses_persisted: true,
        regulatory_accuracy_semantically_reviewed: false,
        legal_or_regulatory_certification: false,
        findings_by_severity: { blocker: blockers, warning: warnings, info: infos },
      },
    };
    const { data: runId, error: persistError } = await admin.rpc("learning_qa_persist_run", {
      p_run: runPayload, p_findings: findings,
    });
    if (persistError) {
      console.error("QA persistence failed:", persistError.message);
      return reply({ error: "qa_results_persistence_failed" }, 500, origin);
    }

    return reply({
      success: true, run_id: runId, course: { id: course.id, code: course.course_code, title: course.title },
      status: runStatus, lesson_count: lessons.length,
      findings: { total: findings.length, blockers, warnings, info: infos },
      source_checks: sourceSummary,
      limitations: [
        "This first engine performs deterministic structure, metadata, source reachability and assessment-integrity checks.",
        "It does not determine whether Medicare coverage, coding, billing or legal interpretations are substantively correct.",
        "Reachability does not establish source authority, currency or correctness.",
        "Per-lesson automated check status was recorded. No human approval or publication status was changed.",
        "This engine does not perform semantic regulatory/legal review or certify substantive accuracy. Automated checks are not a legal or regulatory certification.",
      ],
    }, 200, origin);
  } catch (error) {
    console.error("Learning QA run failed:", error);
    return reply({ error: "internal_error" }, 500, origin);
  }
});