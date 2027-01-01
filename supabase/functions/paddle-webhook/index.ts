import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const SANDBOX_SECRET = Deno.env.get("PADDLE_WEBHOOK_SECRET");
const LIVE_SECRET = Deno.env.get("PADDLE_LIVE_WEBHOOK_SECRET");

const SANDBOX_PLAN_NAMES: Record<string, string> = {
  "pri_01m84akj4bhphgvkwh0xrkfhkv": "Basic",
  "pri_01m84apjygw7vg9sa674mdg3nd": "Professional",
  "pri_01m84atd90ddwcxhccexmcnyvd": "Enterprise",
};
const LIVE_PLAN_NAMES: Record<string, string> = {
  "pri_01m9rf6q3fx292e1cd13ngvnwj": "Basic",
  "pri_01m9rf90em07zmra7d30t4hyfx": "Professional",
  "pri_01m9rfas3dh5njezeajbk72mr4": "Enterprise",
};
const ALLOWED_STATUSES = new Set(["active", "trialing", "past_due", "paused", "canceled"]);

function response(message: string, status = 200) {
  return new Response(JSON.stringify({ message }), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function readRequestBody(req: Request, maxBytes: number): Promise<string> {
  const declaredLength = req.headers.get("Content-Length");
  if (declaredLength && /^\\d+$/.test(declaredLength) && Number(declaredLength) > maxBytes) {
    throw new Error("Request body too large");
  }
  if (!req.body) return "";
  const reader = req.body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > maxBytes) {
        await reader.cancel();
        throw new Error("Request body too large");
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }
  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder().decode(bytes);
}

function toHex(buffer: ArrayBuffer): string {
  return Array.from(new Uint8Array(buffer)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function verifySignature(rawBody: string, header: string, secret: string): Promise<boolean> {
  const parts = header.split(";");
  const timestamp = parts.find((p) => p.startsWith("ts="))?.slice(3);
  const signatures = parts.filter((p) => p.startsWith("h1=")).map((p) => p.slice(3));
  if (!timestamp || signatures.length === 0 || !/^\d+$/.test(timestamp)) return false;

  const eventSeconds = Number(timestamp);
  if (!Number.isSafeInteger(eventSeconds) || Math.abs(Date.now() / 1000 - eventSeconds) > 5) {
    return false;
  }

  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const digest = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${timestamp}:${rawBody}`));
  const expected = toHex(digest);

  return signatures.some((received) => {
    if (!/^[0-9a-f]+$/i.test(received) || received.length !== expected.length) return false;
    let diff = 0;
    for (let i = 0; i < expected.length; i++) diff |= expected.charCodeAt(i) ^ received.charCodeAt(i);
    return diff === 0;
  });
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return response("Method not allowed", 405);
  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
    console.error("Supabase server credentials are missing.");
    return response("Server configuration incomplete", 500);
  }
  if (!SANDBOX_SECRET && !LIVE_SECRET) {
    console.error("Both Paddle webhook secrets are missing.");
    return response("Webhook configuration incomplete", 500);
  }

  try {
    const rawBody = await readRequestBody(req, 1_000_000);
    const signatureHeader = req.headers.get("Paddle-Signature");
    if (!signatureHeader) return response("Missing Paddle signature", 401);

    let environment: "sandbox" | "live" | null = null;
    if (SANDBOX_SECRET && await verifySignature(rawBody, signatureHeader, SANDBOX_SECRET)) {
      environment = "sandbox";
    } else if (LIVE_SECRET && await verifySignature(rawBody, signatureHeader, LIVE_SECRET)) {
      environment = "live";
    }
    if (!environment) return response("Invalid Paddle signature", 401);

    const event = JSON.parse(rawBody);
    if (typeof event?.event_id !== "string" || !event.event_id ||
        typeof event?.event_type !== "string" || !event.event_type) {
      return response("Invalid Paddle event envelope", 400);
    }
    if (!event.event_type.startsWith("subscription.")) {
      return response("Event received; no subscription update required");
    }

    const data = event.data;
    if (!data || typeof data.id !== "string" || !data.id.startsWith("sub_")) {
      return response("Subscription ID missing or invalid", 400);
    }
    if (typeof data.customer_id !== "string" || !data.customer_id.startsWith("ctm_")) {
      return response("Paddle customer ID missing or invalid", 400);
    }
    if (typeof event.occurred_at !== "string" || Number.isNaN(Date.parse(event.occurred_at))) {
      return response("Invalid event timestamp", 400);
    }
    if (!ALLOWED_STATUSES.has(data.status)) return response("Unsupported subscription status", 422);

    const items = Array.isArray(data.items) ? data.items : [];
    if (items.length !== 1) return response("Unsupported subscription item configuration", 422);
    const item = items[0];
    const priceId = item?.price?.id ?? item?.price_id ?? null;
    const productId = item?.price?.product_id ?? item?.product?.id ?? null;
    const planMap = environment === "live" ? LIVE_PLAN_NAMES : SANDBOX_PLAN_NAMES;
    const planName = priceId ? planMap[priceId] : null;
    if (!planName) return response("Unrecognised subscription price", 422);

    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: existing, error: lookupError } = await supabase
      .from("subscriptions")
      .select("user_id")
      .eq("paddle_subscription_id", data.id)
      .maybeSingle();
    if (lookupError) throw lookupError;

    const suppliedUserId = data.custom_data?.supabase_user_id;
    if (existing?.user_id && suppliedUserId && suppliedUserId !== existing.user_id) {
      return response("Subscription ownership mismatch", 409);
    }
    const userId = existing?.user_id ?? suppliedUserId;
    const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
    if (typeof userId !== "string" || !uuidPattern.test(userId)) {
      return response("DMEvia user ID missing or invalid", 422);
    }

    const { data: authUserResult, error: authUserError } = await supabase.auth.admin.getUserById(userId);
    if (authUserError || !authUserResult?.user) return response("Unknown DMEvia user", 422);

    const period = data.current_billing_period ?? {};
    const { data: outcome, error: processError } = await supabase.rpc(
      "process_paddle_subscription_event",
      {
        p_event_id: event.event_id,
        p_event_type: event.event_type,
        p_subscription_id: data.id,
        p_environment: environment,
        p_occurred_at: event.occurred_at,
        p_user_id: userId,
        p_customer_id: data.customer_id,
        p_product_id: productId,
        p_price_id: priceId,
        p_plan_name: planName,
        p_status: data.status,
        p_period_start: period.starts_at ?? null,
        p_period_end: period.ends_at ?? data.next_billed_at ?? null,
        p_scheduled_change: data.scheduled_change ?? null,
      },
    );
    if (processError) throw processError;

    switch (outcome) {
      case "processed":
        console.info("Paddle subscription event processed", { eventType: event.event_type, subscriptionId: data.id, environment });
        return response("Subscription successfully updated");
      case "duplicate":
        return response("Duplicate event ignored");
      case "older_event_ignored":
        return response("Older event ignored");
      case "environment_mismatch":
        return response("Subscription environment mismatch", 409);
      case "ownership_mismatch":
        return response("Subscription ownership mismatch", 409);
      case "customer_mismatch":
        return response("Paddle customer mismatch", 409);
      case "invalid_payload":
        return response("Invalid subscription payload", 400);
      default:
        console.error("Unexpected subscription event processing result", outcome);
        return response("Webhook processing failed", 500);
    }
  } catch (error) {
    if (error instanceof Error && error.message === "Request body too large") {
      return response("Request body too large", 413);
    }
    console.error("Paddle webhook processing error:", error);
    return response("Webhook processing failed", 500);
  }
});
