-- Draft migration; requires initial-schema.sql and security review before use.
BEGIN;
CREATE TABLE hms.ledger_accounts(tenant_id uuid NOT NULL REFERENCES hms.tenants(id),code text NOT NULL,name text NOT NULL,kind text NOT NULL CHECK(kind IN ('ASSET','LIABILITY','EQUITY','REVENUE','EXPENSE')),PRIMARY KEY(tenant_id,code));
CREATE TABLE hms.journals(tenant_id uuid NOT NULL REFERENCES hms.tenants(id),id uuid NOT NULL DEFAULT gen_random_uuid(),reference text NOT NULL,description text NOT NULL,entry_date date NOT NULL DEFAULT current_date,status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','POSTED')),PRIMARY KEY(tenant_id,id),UNIQUE(tenant_id,reference));
CREATE TABLE hms.journal_lines(tenant_id uuid NOT NULL,journal_id uuid NOT NULL,line_no integer NOT NULL,account_code text NOT NULL,debit_minor bigint NOT NULL DEFAULT 0,credit_minor bigint NOT NULL DEFAULT 0,CHECK((debit_minor>0 AND credit_minor=0) OR (credit_minor>0 AND debit_minor=0)),PRIMARY KEY(tenant_id,journal_id,line_no),FOREIGN KEY(tenant_id,journal_id) REFERENCES hms.journals(tenant_id,id),FOREIGN KEY(tenant_id,account_code) REFERENCES hms.ledger_accounts(tenant_id,code));
CREATE TABLE hms.invoices(tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(),patient_id uuid NOT NULL,reference text NOT NULL,status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','ISSUED','VOID')),PRIMARY KEY(tenant_id,id),UNIQUE(tenant_id,reference),FOREIGN KEY(tenant_id,patient_id) REFERENCES hms.patients(tenant_id,id));
CREATE TABLE hms.invoice_lines(tenant_id uuid NOT NULL,invoice_id uuid NOT NULL,line_no integer NOT NULL,description text NOT NULL,quantity integer NOT NULL CHECK(quantity>0),unit_price_minor bigint NOT NULL CHECK(unit_price_minor>=0),PRIMARY KEY(tenant_id,invoice_id,line_no),FOREIGN KEY(tenant_id,invoice_id) REFERENCES hms.invoices(tenant_id,id));
CREATE TABLE hms.payments(tenant_id uuid NOT NULL,id uuid NOT NULL DEFAULT gen_random_uuid(),invoice_id uuid NOT NULL,method text NOT NULL CHECK(method IN ('CASH','MPESA','BANK','CARD')),amount_minor bigint NOT NULL CHECK(amount_minor>0),reference text NOT NULL,status text NOT NULL DEFAULT 'PENDING' CHECK(status IN ('PENDING','VERIFIED','FAILED','REVERSED')),PRIMARY KEY(tenant_id,id),UNIQUE(tenant_id,method,reference),FOREIGN KEY(tenant_id,invoice_id) REFERENCES hms.invoices(tenant_id,id));
CREATE TABLE hms.claims(tenant_id uuid NOT NULL,id uuid NOT NULL DEFAULT gen_random_uuid(),invoice_id uuid NOT NULL,reference text NOT NULL,amount_minor bigint NOT NULL CHECK(amount_minor>0),status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','SUBMITTED','APPROVED','REJECTED','SETTLED')),PRIMARY KEY(tenant_id,id),UNIQUE(tenant_id,reference),FOREIGN KEY(tenant_id,invoice_id) REFERENCES hms.invoices(tenant_id,id));
ALTER TABLE hms.ledger_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.journals ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.journal_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.invoice_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.claims ENABLE ROW LEVEL SECURITY;
-- Default deny. Posting balance enforcement, immutable posted journals, authorization,
-- period locks, reconciliation and transaction tests are required before enabling writes.
COMMIT;
