import pg from 'pg';
import {randomBytes,scrypt} from 'node:crypto';
import {promisify} from 'node:util';
import {departments} from '../auth.js';
const [facility,emailInput,department]=process.argv.slice(2);
const email=(emailInput||'').trim().toLowerCase();
if(!process.env.DATABASE_URL||!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(facility||'')||!/^\S+@\S+\.\S+$/.test(email)||email.length>254||!departments.includes(department)||['Administration','Director','Finance','Audit','HR'].includes(department)||process.stdin.isTTY){
 console.error('Usage: supply DATABASE_URL privately and pipe a strong password from a secure secret source to node scripts/provision-staff.js FACILITY_UUID EMAIL DEPARTMENT. Privileged roles are not supported.');process.exit(1);
}
let password='';for await(const chunk of process.stdin){password+=chunk;if(password.length>257){console.error('Password too long');process.exit(1);}}
password=password.replace(/\r?\n$/,'');
if(password.length<16||password.length>256){console.error('Password must contain 16–256 characters');process.exit(1);}
const salt=randomBytes(16).toString('hex');
const hash=(await promisify(scrypt)(password,salt,64)).toString('hex');password='';
const pool=new pg.Pool({connectionString:process.env.DATABASE_URL,connectionTimeoutMillis:8000});
try{
 const q=await pool.query('INSERT INTO hms.auth_staff(tenant_id,email,salt,password_hash,departments,active,mfa_required) SELECT id,$2,$3,$4,ARRAY[$5]::text[],true,false FROM hms.tenants WHERE id=$1 RETURNING id,email,departments',[facility,email,salt,hash,department]);
 if(!q.rowCount)throw Object.assign(new Error(),{code:'FACILITY_NOT_FOUND'});
 console.log(JSON.stringify(q.rows[0]));
}catch(e){console.error('Provisioning failed:',/^[A-Z0-9_]{1,32}$/.test(e.code||'')?e.code:'UNKNOWN');process.exitCode=1;}finally{await pool.end();}
