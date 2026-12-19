import {createHash,randomBytes,scrypt} from 'node:crypto';
import {promisify} from 'node:util';
import {departments} from './auth.js';
const derive=promisify(scrypt);
export function installStaffAdmin(app,pool){
 async function manager(req,res,next){
  res.set('Cache-Control','no-store');
  if(!pool)return res.sendStatus(503);
  const token=/\b__Host-hms=([a-f0-9]{64})(?:;|$)/.exec(req.headers.cookie||'')?.[1];
  if(!token)return res.sendStatus(401);
  // Existing authentication has no verified MFA session. Never bypass this requirement.
  return res.status(403).json({error:'Verified administrator MFA is required before staff management can be enabled'});
 }
 app.get('/api/admin/staff',manager,async(req,res)=>{
  const q=await pool.query('SELECT id,email,staff_code,departments,active FROM hms.auth_staff WHERE tenant_id=$1 ORDER BY email LIMIT 200',[req.manager.tenant_id]);
  res.json(q.rows);
 });
 app.post('/api/admin/staff',manager,async(req,res)=>{
  const {email,staffCode,department}=req.body||{};
  if(typeof email!=='string'||email.length>254||!/^\S+@\S+\.\S+$/.test(email)||typeof staffCode!=='string'||!/^[A-Z0-9]{5}$/.test(staffCode)||!departments.includes(department)||department==='Administration')return res.sendStatus(400);
  const salt=randomBytes(16).toString('hex');
  const hash=(await derive(randomBytes(32).toString('hex'),salt,64)).toString('hex');
  try{
   const q=await pool.query('INSERT INTO hms.auth_staff(tenant_id,email,staff_code,salt,password_hash,departments,active,mfa_required) VALUES($1,$2,$3,$4,$5,$6,false,true) RETURNING id,email,staff_code,departments,active',[req.manager.tenant_id,email.trim().toLowerCase(),staffCode,salt,hash,[department]]);
   res.status(201).json(q.rows[0]);
  }catch(e){res.sendStatus(e.code==='23505'?409:503);}
 });
}
