import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const ALLOWED_ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);

function cors(origin: string | null) {
  const allowed = origin && ALLOWED_ORIGINS.has(origin) ? origin : "https://dmevia.com";
  return {
    "Access-Control-Allow-Origin": allowed,
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

function json(body: Record<string, unknown>, status: number, origin: string | null) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors(origin), "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(origin) });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405, origin);
  if (origin && !ALLOWED_ORIGINS.has(origin)) return json({ error: "origin_not_allowed" }, 403, origin);
  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
    console.error("Learning entitlement function is missing server configuration.");
    return json({ error: "server_configuration_error" }, 500, origin);
  }

  // Supabase sends the session token as "Bearer <JWT>".
  const tokenMatch = (req.headers.get("Authorization") ?? "").match(/^Bearer\s+(.+)$/i);
  if (!tokenMatch) return json({ error: "authentication_required" }, 401, origin);

  try {
    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await supabase.auth.getUser(tokenMatch[1]);
    const user = authData?.user;
    if (authError || !user) return json({ error: "invalid_or_expired_session" }, 401, origin);

    const { data: adminRecord, error: adminError } = await supabase
      .from("dmevia_admins").select("user_id").eq("user_id", user.id).maybeSingle();
    if (adminError) {
      console.error("Learning admin lookup failed:", adminError.message);
      return json({ error: "admin_lookup_failed" }, 500, origin);
    }
    const isAdmin = !!adminRecord;

    const { data: allLiveSubscriptions, error: historyError } = await supabase
      .from("subscriptions")
      .select("id")
      .eq("user_id", user.id)
      .eq("paddle_environment", "live")
      .limit(1);
    if (historyError) {
      console.error("Subscription history lookup failed:", historyError.message);
      return json({ error: "subscription_lookup_failed" }, 500, origin);
    }

    // Only accounts without any prior live Paddle subscription can start the no-card trial.
    if (!allLiveSubscriptions?.length) {
      const trialStart = new Date();
      const trialEnd = new Date(trialStart.getTime() + 30 * 24 * 60 * 60 * 1000);
      const { error: trialStartError } = await supabase
        .from("dmevia_free_trials")
        .upsert({ user_id: user.id, started_at: trialStart.toISOString(), ends_at: trialEnd.toISOString() }, { onConflict: "user_id", ignoreDuplicates: true });
      if (trialStartError) {
        console.error("Free trial start failed:", trialStartError.message);
        return json({ error: "trial_start_failed" }, 500, origin);
      }
    }

    const { data: trial, error: trialError } = await supabase
      .from("dmevia_free_trials")
      .select("started_at, ends_at")
      .eq("user_id", user.id)
      .gt("ends_at", new Date().toISOString())
      .maybeSingle();
    if (trialError) {
      console.error("Free trial lookup failed:", trialError.message);
      return json({ error: "trial_lookup_failed" }, 500, origin);
    }

    const { data: rows, error } = await supabase
      .from("subscriptions")
      .select("plan_name, subscription_status, paddle_environment, current_period_end")
      .eq("user_id", user.id)
      .eq("paddle_environment", "live")
      .in("plan_name", ["Basic", "Professional", "Enterprise"])
      .in("subscription_status", ["active", "trialing"])
      .gt("current_period_end", new Date().toISOString());

    if (error) {
      console.error("Learning entitlement lookup failed:", error.message);
      return json({ error: "entitlement_lookup_failed" }, 500, origin);
    }

    const eligible = (rows ?? []).filter((row) =>
      row.paddle_environment === "live" &&
      ["Basic", "Professional", "Enterprise"].includes(row.plan_name) &&
      ["active", "trialing"].includes(row.subscription_status)
    );

    return json({
      has_access: !!trial || eligible.length > 0 || isAdmin,
      free_trial: trial ? { started_at: trial.started_at, ends_at: trial.ends_at } : null,
      is_admin: isAdmin,
      testing_access: isAdmin && eligible.length === 0,
      product: "learning_hub",
      plans: [...new Set(eligible.map((row) => row.plan_name))],
      reason: isAdmin && eligible.length === 0 ? "admin_testing_access" : trial ? "active_free_trial" : eligible.length > 0 ? "eligible_subscription" : "active_live_subscription_required",
    }, 200, origin);
  } catch (error) {
    console.error("Learning entitlement request failed:", error);
    return json({ error: "internal_error" }, 500, origin);
  }
});