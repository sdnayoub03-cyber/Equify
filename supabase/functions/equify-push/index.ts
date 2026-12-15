// The worker sends generic alerts only. The authenticated inbox holds all private details.
const env = (k: string) => Deno.env.get(k) ?? "";
const json = (body: unknown, status = 200) => Response.json(body, { status });
const b64 = (v: Uint8Array) => btoa(String.fromCharCode(...v)).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
const encode = (v: unknown) => b64(new TextEncoder().encode(JSON.stringify(v)));
async function equal(a: string, b: string) {
  const hash = async (s: string) => new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)));
  const [x, y] = await Promise.all([hash(a), hash(b)]);
  return x.reduce((n, v, i) => n | (v ^ y[i]), 0) === 0;
}
async function accessToken(account: {client_email: string; private_key: string}) {
  const now = Math.floor(Date.now() / 1000);
  const payload = encode({alg:"RS256",typ:"JWT"}) + "." + encode({
    iss: account.client_email, scope:"https://www.googleapis.com/auth/firebase.messaging",
    aud:"https://oauth2.googleapis.com/token",iat:now,exp:now+3600,
  });
  const pem = account.private_key.replace(/-----[^-]+-----/g,"").replace(/\s/g,"");
  const key = await crypto.subtle.importKey("pkcs8", Uint8Array.from(atob(pem), c=>c.charCodeAt(0)),
    {name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"}, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5",key,new TextEncoder().encode(payload));
  const r = await fetch("https://oauth2.googleapis.com/token", {
    method:"POST", body:new URLSearchParams({grant_type:"urn:ietf:params:oauth:grant-type:jwt-bearer",assertion:payload+"."+b64(new Uint8Array(sig))}),
    signal:AbortSignal.timeout(12000)
  });
  if (!r.ok) throw Error("FCM OAuth failed");
  const value = await r.json();
  if (typeof value.access_token !== "string") throw Error("FCM OAuth missing token");
  return value.access_token;
}
async function rpc(name:string, args:Record<string,unknown> = {}) {
  const key = env("SUPABASE_SERVICE_ROLE_KEY");
  const r = await fetch(env("SUPABASE_URL")+"/rest/v1/rpc/"+name, {
    method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},
    body:JSON.stringify(args),signal:AbortSignal.timeout(12000)
  });
  if (!r.ok) throw Error("Database worker request failed");
  const body = await r.text();
  return body ? JSON.parse(body) : null;
}
type Job = {job_id:string;lease:string;token:string};
Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({error:"Method not allowed"},405);
  // A short-lived signature is issued by Postgres from Vault; the secret never
  // enters the HTTP request. Legacy manually configured workers still work.
  const secret = env("EQUIFY_PUSH_CRON_SECRET");
  const supplied = req.headers.get("x-equify-worker-secret") ?? "";
  const ts = req.headers.get("x-equify-timestamp") ?? "";
  const signature = req.headers.get("x-equify-signature") ?? "";
  let authorized = secret.length >= 32 && supplied.length <= 128 && await equal(supplied,secret);
  if (!authorized && /^\d{10}$/.test(ts) && /^[0-9a-f]{64}$/.test(signature)) {
    try { authorized = (await rpc("equify_verify_push_worker",{p_timestamp:ts,p_signature:signature})) === true; }
    catch { return json({error:"Worker authorization unavailable"},503); }
  }
  if (!authorized) return json({error:"Unauthorized"},401);
  const service = env("FCM_SERVICE_ACCOUNT_JSON");
  if (!service || !env("SUPABASE_SERVICE_ROLE_KEY")) return json({error:"Push not configured"},503);
  try {
    const account = JSON.parse(service);
    if (!/^[a-z0-9-]+$/.test(account.project_id)) throw Error("FCM project missing");
    // Authenticate with Google before consuming jobs.
    const google = await accessToken(account);
    const input = await req.json().catch(()=>({}));
    if (input.health === true) {
      // validate_only checks FCM credentials/API without delivering a notification.
      const check = await fetch("https://fcm.googleapis.com/v1/projects/"+account.project_id+"/messages:send", {
        method:"POST",headers:{Authorization:"Bearer "+google,"Content-Type":"application/json"},
        body:JSON.stringify({validate_only:true,message:{topic:"equify_setup_validation",notification:{title:"Equify",body:"Validation technique"}}}),
        signal:AbortSignal.timeout(12000)
      });
      return json({firebaseOAuth:true, fcmValidation:check.ok, fcmStatus:check.status},check.ok?200:503);
    }
    const jobs: Job[] = await rpc("equify_claim_push");
    let sent=0, retried=0, failed=0;
    for (let i=0; i<jobs.length; i+=5) {
      await Promise.all(jobs.slice(i,i+5).map(async job => {
        let result="retry";
        try {
          const r = await fetch("https://fcm.googleapis.com/v1/projects/"+account.project_id+"/messages:send", {
            method:"POST",headers:{Authorization:"Bearer "+google,"Content-Type":"application/json"},
            body:JSON.stringify({message:{token:job.token,
              notification:{title:"Equify",body:"Tu as une nouvelle alerte. Ouvre Equify pour la consulter."},
              android:{priority:"HIGH",ttl:"3600s",notification:{tag:"equify-"+job.job_id,visibility:"PRIVATE"}}}}),
            signal:AbortSignal.timeout(12000)
          });
          if(r.ok){result="sent";sent++;}
          else {
            const body=await r.json().catch(()=>({}));
            if(body.error?.details?.some((d:{errorCode?:string})=>d.errorCode==="UNREGISTERED")) result="invalid";
            else if(r.status===400) result="dead";
            if(result==="retry") retried++; else failed++;
          }
        } catch {retried++;}
        await rpc("equify_finish_push",{p_job:job.job_id,p_lease:job.lease,p_token:job.token,p_result:result});
      }));
    }
    await rpc("equify_prune_push");
    return json({processed:jobs.length,sent,retried,failed});
  } catch {return json({error:"Push worker temporarily unavailable"},503);}
});
