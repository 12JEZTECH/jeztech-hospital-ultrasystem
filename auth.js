import { randomBytes, scrypt, timingSafeEqual, createHash } from 'node:crypto';
import { promisify } from 'node:util';
const derive=promisify(scrypt);
export const departments=['Reception','Triage','Doctor','Nursing','Pharmacy','Laboratory','Radiology','Cashier','Finance','Procurement','HR','Director','Administration','ICU','Theatre','Maternity','Biomedical','Audit','Clinical Services','Registry','Security','Morgue'];
export function installAuth(app,pool){
 const attempts=new Map();
 const digest=t=>createHash('sha256').update(t).digest('hex');
 const cookie=req=>/\b__Host-hms=([a-f0-9]{64})(?:;|$)/.exec(req.headers.cookie||'')?.[1];
 const clear=res=>res.clearCookie('__Host-hms',{secure:true,httpOnly:true,sameSite:'strict',path:'/'});
 app.post('/api/auth/login',async(req,res)=>{
  res.set('Cache-Control','no-store');
  if(!pool)return res.status(503).json({error:'Staff database unavailable'});
  const {facility,email,password,department,newPassword}=req.body||{};
  if(typeof facility!=='string'||!/^[a-f0-9-]{36}$/i.test(facility)||typeof email!=='string'||email.length>254||typeof password!=='string'||password.length>256||!departments.includes(department))return res.status(400).json({error:'Invalid credentials or department'});
  const key=req.ip;const now=Date.now();for(const [k,v] of attempts)if(v.until<now)attempts.delete(k);
  const a=attempts.get(key)||{count:0,until:now+600000};if(a.count>=10||attempts.size>10000)return res.status(429).json({error:'Try again later'});a.count++;attempts.set(key,a);
  try{
   const q=await pool.query('SELECT * FROM hms.auth_staff WHERE tenant_id=$1 AND email=$2 AND active=true',[facility,email.trim().toLowerCase()]);
   const u=q.rows[0];const salt=u?.salt||'00000000000000000000000000000000';
   const hash=await derive(password,salt,64);const expected=Buffer.from(u?.password_hash||'0'.repeat(128),'hex');
   const ok=expected.length===64&&timingSafeEqual(hash,expected)&&u&&u.departments.includes(department);
   await pool.query('INSERT INTO hms.auth_events(tenant_id,email,department,success) VALUES($1,$2,$3,$4)',[u?.tenant_id||null,email.trim().toLowerCase(),department,Boolean(ok)]);
   if(!ok)return res.status(401).json({error:'Invalid credentials or department'});
   if(u.mfa_required)return res.status(403).json({error:'MFA enrollment required; privileged access disabled'});
   if(u.temporary_password_expires_at){
    if(new Date(u.temporary_password_expires_at).getTime()<=Date.now())return res.status(403).json({error:'Temporary password expired; contact administrator'});
    if(typeof newPassword!=='string'||newPassword.length<16||newPassword.length>256||newPassword===password)return res.status(409).json({error:'Set a new password of at least 16 characters',passwordChangeRequired:true});
    const newSalt=randomBytes(16).toString('hex');const newHash=(await derive(newPassword,newSalt,64)).toString('hex');
    const c=await pool.connect();try{await c.query('BEGIN');const changed=await c.query('UPDATE hms.auth_staff SET salt=$1,password_hash=$2,temporary_password_expires_at=NULL WHERE tenant_id=$3 AND id=$4 AND password_hash=$5 AND temporary_password_expires_at>now() AND active AND NOT mfa_required',[newSalt,newHash,u.tenant_id,u.id,u.password_hash]);if(!changed.rowCount){await c.query('ROLLBACK');return res.sendStatus(409);}await c.query('DELETE FROM hms.auth_sessions WHERE tenant_id=$1 AND staff_id=$2',[u.tenant_id,u.id]);await c.query('COMMIT');}catch(e){await c.query('ROLLBACK');throw e;}finally{c.release();}
    return res.json({passwordChanged:true});
   }
   const token=randomBytes(32).toString('hex');
   await pool.query('INSERT INTO hms.auth_sessions(token_hash,tenant_id,staff_id,department,expires_at) VALUES($1,$2,$3,$4,now()+interval \'15 minutes\')',[digest(token),u.tenant_id,u.id,department]);
   res.cookie('__Host-hms',token,{secure:true,httpOnly:true,sameSite:'strict',path:'/',maxAge:900000});res.json({department});
  }catch{return res.status(503).json({error:'Authentication unavailable'});}
 });
 app.get('/api/auth/session',async(req,res)=>{
  res.set('Cache-Control','no-store');const token=cookie(req);if(!pool||!token)return res.sendStatus(401);
  try{const q=await pool.query('SELECT s.department FROM hms.auth_sessions s JOIN hms.auth_staff u ON u.tenant_id=s.tenant_id AND u.id=s.staff_id WHERE s.token_hash=$1 AND s.expires_at>now() AND u.active AND NOT u.mfa_required AND s.department=ANY(u.departments)',[digest(token)]);if(!q.rowCount)return res.sendStatus(401);res.json(q.rows[0]);}catch{res.sendStatus(503);}
 });
 app.post('/api/auth/logout',async(req,res)=>{try{const token=cookie(req);if(pool&&token)await pool.query('DELETE FROM hms.auth_sessions WHERE token_hash=$1',[digest(token)]);clear(res);res.sendStatus(204);}catch{res.sendStatus(503);}});
}
