BEGIN;
CREATE TABLE hms.facility_applications (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 facility_name text NOT NULL CHECK(length(facility_name) BETWEEN 2 AND 200),
 facility_type text NOT NULL CHECK(facility_type IN ('HOSPITAL','CLINIC','PHARMACY','LABORATORY','MEDICAL_CENTRE')),
 registration_number text NOT NULL,
 county text NOT NULL,
 administrator_email text NOT NULL CHECK(administrator_email=lower(administrator_email)),
 status text NOT NULL DEFAULT 'PENDING' CHECK(status IN ('PENDING','APPROVED','REJECTED')),
 tenant_id uuid UNIQUE REFERENCES hms.tenants(id),
 submitted_at timestamptz NOT NULL DEFAULT now(),
 reviewed_at timestamptz,
 CHECK(status <> 'APPROVED' OR (tenant_id IS NOT NULL AND reviewed_at IS NOT NULL))
);
ALTER TABLE hms.facility_applications ENABLE ROW LEVEL SECURITY;
-- Default deny. Approval must be transactional and restricted to verified platform administrators.
COMMIT;
