BEGIN;
CREATE TABLE hms.clinical_notes(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,encounter_id uuid NOT NULL,author_id uuid NOT NULL,note text NOT NULL,created_at timestamptz NOT NULL DEFAULT now(),FOREIGN KEY(tenant_id,encounter_id) REFERENCES hms.encounters(tenant_id,id),FOREIGN KEY(tenant_id,author_id) REFERENCES hms.staff(tenant_id,id));
CREATE TABLE hms.patient_location_logs(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,encounter_id uuid NOT NULL,location text NOT NULL,recorded_by uuid NOT NULL,recorded_at timestamptz NOT NULL DEFAULT now(),FOREIGN KEY(tenant_id,encounter_id) REFERENCES hms.encounters(tenant_id,id),FOREIGN KEY(tenant_id,recorded_by) REFERENCES hms.staff(tenant_id,id));
CREATE TABLE hms.clinical_orders(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,encounter_id uuid NOT NULL,ordered_by uuid NOT NULL,department text NOT NULL CHECK(department IN ('LABORATORY','RADIOLOGY','PHARMACY')),description text NOT NULL,status text NOT NULL DEFAULT 'REQUESTED' CHECK(status IN ('REQUESTED','ACCEPTED','COMPLETED','CANCELLED')),created_at timestamptz NOT NULL DEFAULT now(),FOREIGN KEY(tenant_id,encounter_id) REFERENCES hms.encounters(tenant_id,id),FOREIGN KEY(tenant_id,ordered_by) REFERENCES hms.staff(tenant_id,id),UNIQUE(tenant_id,id));
CREATE TABLE hms.care_locations(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL REFERENCES hms.tenants(id),name text NOT NULL,category text NOT NULL CHECK(category IN ('WARD','ICU','MATERNITY','THEATRE','TRIAGE')),UNIQUE(tenant_id,id),UNIQUE(tenant_id,name));
CREATE TABLE hms.medical_devices(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL REFERENCES hms.tenants(id),device_code text NOT NULL,protocol text NOT NULL CHECK(protocol IN ('HL7','FHIR','ASTM','DICOM')),active boolean NOT NULL DEFAULT false,UNIQUE(tenant_id,id),UNIQUE(tenant_id,device_code));
ALTER TABLE hms.clinical_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.patient_location_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.clinical_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.care_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.medical_devices ENABLE ROW LEVEL SECURITY;
-- Default deny. No clinical API access until role policies and clinical validation are complete.
COMMIT;
