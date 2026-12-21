import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS", "Content-Type": "application/json" };
const reply = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: cors });
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);
  const url=Deno.env.get("SUPABASE_URL"), anon=Deno.env.get("SUPABASE_ANON_KEY"), service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if(!url||!anon||!service)return reply({error:"Server configuration missing"},500);
  const token=(req.headers.get("Authorization")||"").replace(/^Bearer\\s+/i,"");
  if(!token)return reply({error:"Authentication required"},401);
  const auth=createClient(url,anon,{global:{headers:{Authorization:`Bearer ${token}`}},auth:{persistSession:false}});
  const {data:{user},error:authError}=await auth.auth.getUser(token);
  if(authError||!user||user.app_metadata?.role!=="admin")return reply({error:"Administrator access required"},403);
  let body:{email?:string;account_type?:string;expires_in_days?:number};
  try{body=await req.json()}catch{return reply({error:"Invalid JSON body"},400)}
  const email=String(body.email||"").trim().toLowerCase(),type=body.account_type,days=Number(body.expires_in_days??7);
  if(!/^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(email))return reply({error:"A valid email address is required"},400);
  if(type!=="client"&&type!=="professional")return reply({error:"Invalid account type"},400);
  if(![1,7,14,30].includes(days))return reply({error:"Invalid invitation duration"},400);
  const bytes=crypto.getRandomValues(new Uint8Array(24)),code=Array.from(bytes,b=>b.toString(16).padStart(2,"0")).join("");
  const digest=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(code)),hash=Array.from(new Uint8Array(digest),b=>b.toString(16).padStart(2,"0")).join("");
  const admin=createClient(url,service,{auth:{persistSession:false}}),expires=new Date(Date.now()+days*86400000).toISOString();
  const {data:invitation,error}=await admin.from("invitations").insert({invited_email:email,code_hash:hash,account_type:type,created_by:user.id,expires_at:expires}).select("id,invited_email,account_type,expires_at").single();
  if(error)return reply({error:"Unable to create invitation"},400);
  await admin.from("admin_audit_logs").insert({actor_id:user.id,action:"invitation.created",target_type:"invitation",target_id:invitation.id,details:{invited_email:email,account_type:type,expires_at:expires}});
  return reply({invitation:{...invitation,code}},201);
});