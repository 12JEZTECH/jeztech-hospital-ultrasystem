-- Initial schema; not yet applied. No public API grants.
BEGIN;
CREATE SCHEMA IF NOT EXISTS hms;
REVOKE ALL ON SCHEMA hms FROM PUBLIC;
CREATE TABLE hms.tenants(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name text NOT NULL,created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE hms.staff(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL REFERENCES hms.tenants(id),auth_user_id uuid NOT NULL,role text NOT NULL CHECK(role IN ('ADMIN','DOCTOR','NURSE','RECEPTION','LAB','PHARMACIST','BILLING')),active boolean NOT NULL DEFAULT true,UNIQUE(tenant_id,id),UNIQUE(tenant_id,auth_user_id));
CREATE TABLE hms.patients(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL REFERENCES hms.tenants(id),mrn text NOT NULL,full_name text NOT NULL,date_of_birth date,created_at timestamptz NOT NULL DEFAULT now(),UNIQUE(tenant_id,id),UNIQUE(tenant_id,mrn));
CREATE TABLE hms.encounters(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,patient_id uuid NOT NULL,clinician_id uuid NOT NULL,started_at timestamptz NOT NULL DEFAULT now(),status text NOT NULL CHECK(status IN ('OPEN','CLOSED')),FOREIGN KEY(tenant_id,patient_id) REFERENCES hms.patients(tenant_id,id),FOREIGN KEY(tenant_id,clinician_id) REFERENCES hms.staff(tenant_id,id),UNIQUE(tenant_id,id));
CREATE TABLE hms.appointments(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,patient_id uuid NOT NULL,doctor_id uuid NOT NULL,starts_at timestamptz NOT NULL,ends_at timestamptz NOT NULL CHECK(ends_at>starts_at),status text NOT NULL CHECK(status IN ('BOOKED','CANCELLED','COMPLETED')),FOREIGN KEY(tenant_id,patient_id) REFERENCES hms.patients(tenant_id,id),FOREIGN KEY(tenant_id,doctor_id) REFERENCES hms.staff(tenant_id,id));
CREATE TABLE hms.audit_events(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,tenant_id uuid NOT NULL REFERENCES hms.tenants(id),actor_id uuid NOT NULL,action text NOT NULL,entity_id uuid,occurred_at timestamptz NOT NULL DEFAULT now(),FOREIGN KEY(tenant_id,actor_id) REFERENCES hms.staff(tenant_id,id));
ALTER TABLE hms.tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.encounters ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.audit_events ENABLE ROW LEVEL SECURITY;
-- Default deny until authenticated role policies and tests are implemented.
COMMIT;
