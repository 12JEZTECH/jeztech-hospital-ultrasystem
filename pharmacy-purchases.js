import {createHash} from 'node:crypto';
export function installPharmacyPurchases(app,pool){
 const base='/api/pharmacy/purchases';
 const guard=async(req,res,next)=>{
 res.set('Cache-Control','no-store');
 if(!pool)return res.sendStatus(503);
 const token=/(?:^|;\s*)__Host-hms=([a-f0-9]{64})(?:;|$)/.exec(req.headers.cookie||'')?.[1];
 if(!token)return res.sendStatus(401);
 try{
 const q=await pool.query("SELECT s.tenant_id FROM hms.auth_sessions s JOIN hms.auth_staff u ON u.tenant_id=s.tenant_id AND u.id=s.staff_id WHERE s.token_hash=$1 AND s.expires_at>now() AND s.department='Pharmacy' AND 'Pharmacy'=ANY(u.departments) AND u.active AND NOT u.mfa_required",[createHash('sha256').update(token).digest('hex')]);
 if(!q.rowCount)return res.sendStatus(403);
 req.tenant=q.rows[0].tenant_id;next();
 }catch{return res.sendStatus(503);}
 };
 app.get(base,guard,async(req,res)=>{try{const [s,o]=await Promise.all([pool.query('SELECT id,name FROM hms.suppliers WHERE tenant_id=$1 AND active ORDER BY name LIMIT 200',[req.tenant]),pool.query("SELECT p.id,p.reference,p.status,s.name AS supplier FROM hms.purchase_orders p JOIN hms.suppliers s ON s.tenant_id=p.tenant_id AND s.id=p.supplier_id WHERE p.tenant_id=$1 AND p.department='Pharmacy' ORDER BY p.ordered_on DESC,p.id LIMIT 100",[req.tenant])]);res.json({suppliers:s.rows,orders:o.rows});}catch{res.sendStatus(503);}});
 app.post(base+'/suppliers',guard,async(req,res)=>{const name=req.body?.name;if(!req.is('application/json')||typeof name!=='string'||name.trim().length<2||name.length>200)return res.sendStatus(400);try{const q=await pool.query('INSERT INTO hms.suppliers(tenant_id,name) VALUES($1,$2) RETURNING id,name',[req.tenant,name.trim()]);res.status(201).json(q.rows[0]);}catch{res.sendStatus(503);}});
 app.post(base+'/orders',guard,async(req,res)=>{
 const {supplier,reference,items}=req.body||{};
 if(!req.is('application/json')||typeof supplier!=='string'||!/^[a-f0-9-]{36}$/i.test(supplier)||typeof reference!=='string'||!reference.trim()||reference.length>80||!Array.isArray(items)||!items.length||items.length>100||items.some(i=>!i||typeof i.description!=='string'||!i.description.trim()||i.description.length>200||!Number.isSafeInteger(i.quantity)||i.quantity<1||i.quantity>1000000||!Number.isSafeInteger(i.priceMinor)||i.priceMinor<0||i.priceMinor>1000000000))return res.sendStatus(400);
 let c;try{c=await pool.connect();await c.query('BEGIN');const q=await c.query("INSERT INTO hms.purchase_orders(tenant_id,supplier_id,reference,department) SELECT tenant_id,id,$3,'Pharmacy' FROM hms.suppliers WHERE tenant_id=$1 AND id=$2 AND active RETURNING id",[req.tenant,supplier,reference.trim()]);if(!q.rowCount){await c.query('ROLLBACK');return res.sendStatus(400);}const id=q.rows[0].id;for(const [n,i] of items.entries())await c.query("INSERT INTO hms.purchase_order_lines(tenant_id,order_id,line_no,description,unit,quantity,unit_price_minor) VALUES($1,$2,$3,$4,'unit',$5,$6)",[req.tenant,id,n+1,i.description.trim(),i.quantity,i.priceMinor]);await c.query('COMMIT');res.status(201).json({id,status:'DRAFT'});}catch(e){if(c)await c.query('ROLLBACK').catch(()=>{});res.sendStatus(e.code==='23505'?409:503);}finally{c?.release();}
 });
}
