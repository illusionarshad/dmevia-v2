const ALLOWED_ORIGINS = new Set(["https://dmevia.com", "https://www.dmevia.com"]);
Deno.serve((req: Request) => {
  const origin = req.headers.get("Origin");
  const headers = {
    "Content-Type": "application/json",
    "Cache-Control": "no-store, private",
    "Vary": "Origin",
    ...(origin && ALLOWED_ORIGINS.has(origin) ? {
      "Access-Control-Allow-Origin": origin,
      "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      "Access-Control-Allow-Methods": "POST, OPTIONS"
    } : {})
  };
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  return new Response(JSON.stringify({
    error: "cms_mcd_legal_hold",
    message: "CMS MCD Article/NCD archive ingestion is paused pending qualified counsel and rights-holder review. Existing staged records remain private and are not used for customer-facing compliance decisions."
  }), { status: 410, headers });
});
