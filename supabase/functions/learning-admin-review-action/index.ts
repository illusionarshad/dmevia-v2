const ORIGINS=new Set(["https://dmevia.com","https://www.dmevia.com"]);
Deno.serve(async req=>{
  const origin=req.headers.get("Origin");
  const headers={
    "Content-Type":"application/json",
    "Cache-Control":"no-store, private",
    "Vary":"Origin",
    ...(origin&&ORIGINS.has(origin)?{"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"}:{})
  };
  if(req.method==="OPTIONS")return new Response("ok",{headers});
  return new Response(JSON.stringify({
    error:"manual_review_disabled",
    message:"Per-lesson human review and course approval have been replaced by AI-assisted semantic review and automated validation. No manual attestation endpoint is available."
  }),{status:410,headers});
});