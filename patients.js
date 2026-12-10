import {createHash} from 'node:crypto';
export function installPatients(app,pool){
 async function authorize(req,res,next){
 res.set('Cache-Control','no-store');
 if(!pool)return res.status(503).json({error:'Database unavailable'});
 const token=/\b__Host-hms=([a-f0-9]{64})(?:;|$)/.exec(req.headers.cookie||'')?.[1];
 if(!token)return res.sendStatus(401);
 try{const q=await pool.query("SELECT s.tenant_id,s.staff_id FROM hms.auth_sessions s JOIN hms.auth_staff u ON u.tenant_id=s.tenant_id AND u.id=s.staff_id WHERE s.token_hash=$1 AND s.expires_at>now() AND u.active AND NOT u.mfa_required AND s.department='Reception' AND s.department=ANY(u.departments)",[createHash('sha256').update(token).digest('hex')]);if(!q.rowCount)return res.sendStatus(403);req.staff=q.rows[0];next();}catch{return res.sendStatus(503);}
 }
 app.get('/api/preview/patients',authorize,async(req,res)=>{try{const page=Math.min(10000,Math.max(0,Number.parseInt(req.query.page,10)||0));const q=await pool.query("SELECT id,mrn,full_name,created_at FROM hms.patients WHERE tenant_id=$1 AND mrn LIKE 'DEMO-%' ORDER BY created_at DESC,id LIMIT 25 OFFSET $2",[req.staff.tenant_id,page*25]);res.json({items:q.rows,page});}catch{res.sendStatus(503);}});
 app.post('/api/preview/patients',authorize,async(req,res)=>{if(!req.is('application/json'))return res.sendStatus(415);const n=req.body?.number;if(!Number.isSafeInteger(n)||n<1||n>999999)return res.status(400).json({error:'Enter a fictional patient number from 1 to 999999'});try{const q=await pool.query("INSERT INTO hms.patients(tenant_id,mrn,full_name) VALUES($1,$2,$3) RETURNING id,mrn,full_name",[req.staff.tenant_id,'DEMO-'+n,'Fictional patient '+n]);res.status(201).json(q.rows[0]);}catch(e){res.status(e.code==='23505'?409:503).json({error:e.code==='23505'?'Demo number already exists':'Unable to save'});}});
}
