import express from 'express';
import helmet from 'helmet';
import pg from 'pg';
import { installAppointments } from './appointments.js';
import { installPatients } from './patients.js';
import { installAuth } from './auth.js';
const app=express();
function dbFailure(err){const code=String(err?.code||'UNKNOWN');const safe=/^[A-Z0-9_]{1,32}$/.test(code)?code:'UNKNOWN';console.error('Database connection/query failure code:',safe);return safe;}
app.use(helmet());
app.use(express.json({limit:'64kb'}));
const pool=process.env.DATABASE_URL?new pg.Pool({connectionString:process.env.DATABASE_URL,connectionTimeoutMillis:8000,query_timeout:10000}):null;
app.get('/health',async(req,res)=>{try{if(pool)await pool.query('SELECT 1');res.json({status:'ok',database:pool?'connected':'not configured',mode:'preview'});}catch(err){dbFailure(err);res.status(503).json({status:'unavailable'});}});
app.get('/ready',async(req,res)=>{res.set('Cache-Control','no-store');if(!pool)return res.status(503).json({ready:false,database:'not configured'});try{const q=await pool.query("SELECT to_regclass('hms.auth_staff') IS NOT NULL AND to_regclass('hms.patients') IS NOT NULL AS schema_ready");const schemaReady=q.rows[0].schema_ready;res.status(schemaReady?200:503).json({ready:false,database:'connected',schemaReady,mode:'preview',clinicalReady:false});}catch(err){dbFailure(err);res.status(503).json({ready:false,database:'unavailable'});}});
installAuth(app,pool);
installPatients(app,pool);
installAppointments(app,pool);
app.use(express.static('public'));
app.listen(process.env.PORT||3000);
