// Development relay only. Production must use a platform-owned OIDC BFF session.
const allowed=/^\/v1\/(projects(?:\/[a-f0-9-]+(?:\/(?:episodes|uploads|analytics))?)?|episodes\/[a-f0-9-]+(?:\/(?:approve|publish|unpublish))?|assets\/[a-f0-9-]+\/complete|export|capabilities)$/;
async function relay(req){
 const raw=new URL(req.url).searchParams.get('path')||'';
 const parts=raw.split('?');
 if(!allowed.test(parts[0])||parts.length>2||(parts[1]&&!/^version=\d+$/.test(parts[1])))return Response.json({detail:'Route not allowed'},{status:400});
 const origin=process.env.BACKEND_ORIGIN||'http://127.0.0.1:8000';
 try{const body=['GET','HEAD'].includes(req.method)?undefined:await req.text();if(body&&body.length>200000)return Response.json({detail:'Too large'},{status:413});const r=await fetch(origin+raw,{method:req.method,headers:{'Authorization':req.headers.get('authorization')||'','X-Tenant-ID':req.headers.get('x-tenant-id')||'','Content-Type':'application/json'},body,cache:'no-store',redirect:'error',signal:AbortSignal.timeout(15000)});return new Response(await r.text(),{status:r.status,headers:{'Content-Type':'application/json','Cache-Control':'no-store'}})}catch{return Response.json({detail:'Backend unavailable; configure BACKEND_ORIGIN and run API'},{status:503})}
}
export const GET=relay,POST=relay,PUT=relay;
