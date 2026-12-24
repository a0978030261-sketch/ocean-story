import {createClient} from 'npm:@supabase/supabase-js@2'
const cors={'Access-Control-Allow-Origin':'https://oceanstory-tw.github.io','Access-Control-Allow-Headers':'apikey, content-type, authorization','Access-Control-Allow-Methods':'POST, OPTIONS','Cache-Control':'no-store'}
Deno.serve(async req=>{
 const reply=(status:number)=>Response.json({ok:status===200},{status,headers:cors})
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors})
 if(req.method!=='POST'||req.headers.get('origin')!==cors['Access-Control-Allow-Origin'])return reply(403)
 try{
  const {name,password}=await req.json()
  if(typeof name!=='string'||!/^[a-zA-Z0-9_\u3400-\u9fff]{2,12}$/.test(name)||name==='訪客'||typeof password!=='string'||password.length<8||new TextEncoder().encode(password).length>72)return reply(400)
  const secret=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')||JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS')||'{}').default
  const db=createClient(Deno.env.get('SUPABASE_URL')!,secret,{auth:{persistSession:false,autoRefreshToken:false}})
  const ip=req.headers.get('x-forwarded-for')?.split(',')[0].trim()||'shared'
  const {data,error}=await db.rpc('ocean_signup_allowed',{source:ip})
  if(error)return reply(503)
  if(!data)return reply(429)
  const hex=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(name.toLowerCase()))),b=>b.toString(16).padStart(2,'0')).join('')
  const {error:failed}=await db.auth.admin.createUser({email:hex+'@players.oceanstory.invalid',password,email_confirm:true})
  if(failed)return reply(failed.status===422||failed.status===400?409:503)
  return reply(200)
 }catch{return reply(503)}
})
