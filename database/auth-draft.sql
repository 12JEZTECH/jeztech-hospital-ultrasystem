BEGIN;
CREATE TABLE hms.auth_staff(tenant_id uuid NOT NULL REFERENCES hms.tenants(id),id uuid NOT NULL DEFAULT gen_random_uuid(),email text NOT NULL CHECK(email=lower(email)),salt text NOT NULL CHECK(length(salt)=32),password_hash text NOT NULL CHECK(length(password_hash)=128),departments text[] NOT NULL DEFAULT '{}',active boolean NOT NULL DEFAULT false,mfa_required boolean NOT NULL DEFAULT true,PRIMARY KEY(tenant_id,id),UNIQUE(tenant_id,email));
CREATE TABLE hms.auth_sessions(token_hash text PRIMARY KEY,tenant_id uuid NOT NULL,staff_id uuid NOT NULL,department text NOT NULL,expires_at timestamptz NOT NULL,FOREIGN KEY(tenant_id,staff_id) REFERENCES hms.auth_staff(tenant_id,id));
CREATE TABLE hms.auth_events(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,tenant_id uuid,email text NOT NULL,department text NOT NULL,success boolean NOT NULL,created_at timestamptz NOT NULL DEFAULT now());
ALTER TABLE hms.auth_staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.auth_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.auth_events ENABLE ROW LEVEL SECURITY;
COMMIT;
-- No public policies. Dedicated restricted backend grants and provisioning required.
