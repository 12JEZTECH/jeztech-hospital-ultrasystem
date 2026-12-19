BEGIN;
CREATE TABLE hms.institution_roles (
 tenant_id uuid NOT NULL REFERENCES hms.tenants(id),
 code text NOT NULL CHECK(code ~ '^[A-Z][A-Z0-9_]{1,63}$'),
 name text NOT NULL,
 PRIMARY KEY(tenant_id,code)
);
CREATE TABLE hms.institution_role_permissions (
 tenant_id uuid NOT NULL, role_code text NOT NULL,
 permission text NOT NULL,
 PRIMARY KEY(tenant_id,role_code,permission),
 FOREIGN KEY(tenant_id,role_code) REFERENCES hms.institution_roles(tenant_id,code)
);
CREATE TABLE hms.staff_role_assignments (
 tenant_id uuid NOT NULL, staff_id uuid NOT NULL, role_code text NOT NULL,
 department text NOT NULL,
 PRIMARY KEY(tenant_id,staff_id,role_code,department),
 FOREIGN KEY(tenant_id,staff_id) REFERENCES hms.auth_staff(tenant_id,id),
 FOREIGN KEY(tenant_id,role_code) REFERENCES hms.institution_roles(tenant_id,code)
);
ALTER TABLE hms.institution_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.institution_role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.staff_role_assignments ENABLE ROW LEVEL SECURITY;
-- Default deny. Role assignment APIs must enforce tenant scope, verified MFA,
-- non-escalation, audit logging and session revocation before enabling access.
COMMIT;
