BEGIN;
CREATE TABLE hms.platform_admins (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 email text UNIQUE NOT NULL CHECK(email=lower(email)),
 identity_subject uuid UNIQUE,
 active boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),
 CHECK(NOT active OR identity_subject IS NOT NULL)
);
ALTER TABLE hms.platform_admins ENABLE ROW LEVEL SECURITY;
INSERT INTO hms.platform_admins(email) VALUES ('jeztechenterprises@gmail.com') ON CONFLICT(email) DO NOTHING;
-- Inactive bootstrap identity only. Activation requires verified identity and MFA.
COMMIT;
