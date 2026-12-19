BEGIN;
ALTER TABLE hms.auth_staff ADD COLUMN staff_code text CHECK (staff_code ~ '^[A-Z0-9]{5}$');
ALTER TABLE hms.auth_staff ADD COLUMN account_manager boolean NOT NULL DEFAULT false;
ALTER TABLE hms.auth_staff ADD CONSTRAINT staff_code_per_tenant UNIQUE(tenant_id,staff_code);
ALTER TABLE hms.auth_staff ADD CONSTRAINT manager_requires_mfa CHECK (NOT account_manager OR (mfa_required AND 'Administration'=ANY(departments)));
CREATE TABLE hms.password_recovery (
 token_hash text PRIMARY KEY CHECK(token_hash ~ '^[a-f0-9]{64}$'),
 tenant_id uuid NOT NULL,
 staff_id uuid NOT NULL,
 expires_at timestamptz NOT NULL,
 consumed_at timestamptz,
 FOREIGN KEY(tenant_id,staff_id) REFERENCES hms.auth_staff(tenant_id,id)
);
ALTER TABLE hms.password_recovery ENABLE ROW LEVEL SECURITY;
-- Default deny; email delivery, verified MFA and atomic token consumption must be implemented before activation.
COMMIT;
