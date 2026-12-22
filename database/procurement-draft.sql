BEGIN;
CREATE TABLE hms.suppliers (
 tenant_id uuid NOT NULL REFERENCES hms.tenants(id), id uuid DEFAULT gen_random_uuid(), name text NOT NULL, tax_pin text, email text, active boolean NOT NULL DEFAULT true, PRIMARY KEY(tenant_id,id)
);
CREATE TABLE hms.purchase_orders (
 tenant_id uuid NOT NULL, id uuid DEFAULT gen_random_uuid(), supplier_id uuid NOT NULL, reference text NOT NULL, department text NOT NULL, ordered_on date NOT NULL DEFAULT current_date, status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','APPROVED','SENT','PART_RECEIVED','RECEIVED','CANCELLED')), PRIMARY KEY(tenant_id,id), UNIQUE(tenant_id,reference), FOREIGN KEY(tenant_id,supplier_id) REFERENCES hms.suppliers(tenant_id,id)
);
CREATE TABLE hms.purchase_order_lines (
 tenant_id uuid NOT NULL, order_id uuid NOT NULL, line_no integer NOT NULL, description text NOT NULL, unit text NOT NULL, quantity numeric(14,3) NOT NULL CHECK(quantity>0), unit_price_minor bigint NOT NULL CHECK(unit_price_minor>=0), tax_minor bigint NOT NULL DEFAULT 0 CHECK(tax_minor>=0), PRIMARY KEY(tenant_id,order_id,line_no), FOREIGN KEY(tenant_id,order_id) REFERENCES hms.purchase_orders(tenant_id,id)
);
CREATE TABLE hms.goods_receipts (
 tenant_id uuid NOT NULL, id uuid DEFAULT gen_random_uuid(), order_id uuid NOT NULL, reference text NOT NULL, received_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(tenant_id,id), UNIQUE(tenant_id,reference), UNIQUE(tenant_id,id,order_id), FOREIGN KEY(tenant_id,order_id) REFERENCES hms.purchase_orders(tenant_id,id)
);
CREATE TABLE hms.goods_receipt_lines (
 tenant_id uuid NOT NULL, receipt_id uuid NOT NULL, order_id uuid NOT NULL, line_no integer NOT NULL, quantity numeric(14,3) NOT NULL CHECK(quantity>0), batch_number text, expiry_date date, PRIMARY KEY(tenant_id,receipt_id,line_no), FOREIGN KEY(tenant_id,receipt_id,order_id) REFERENCES hms.goods_receipts(tenant_id,id,order_id), FOREIGN KEY(tenant_id,order_id,line_no) REFERENCES hms.purchase_order_lines(tenant_id,order_id,line_no)
);
CREATE TABLE hms.supplier_invoices (
 tenant_id uuid NOT NULL, id uuid DEFAULT gen_random_uuid(), order_id uuid NOT NULL, invoice_number text NOT NULL, invoice_date date NOT NULL, due_date date, total_minor bigint NOT NULL CHECK(total_minor>0), status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','MATCHED','APPROVED','VOID')), PRIMARY KEY(tenant_id,id), UNIQUE(tenant_id,order_id,invoice_number), FOREIGN KEY(tenant_id,order_id) REFERENCES hms.purchase_orders(tenant_id,id)
);
CREATE TABLE hms.purchase_payment_receipts (
 tenant_id uuid NOT NULL, id uuid DEFAULT gen_random_uuid(), invoice_id uuid NOT NULL, reference text NOT NULL, method text NOT NULL CHECK(method IN ('CASH','BANK','MPESA','CARD','CHEQUE')), amount_minor bigint NOT NULL CHECK(amount_minor>0), paid_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(tenant_id,id), UNIQUE(tenant_id,reference), FOREIGN KEY(tenant_id,invoice_id) REFERENCES hms.supplier_invoices(tenant_id,id)
);
ALTER TABLE hms.suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.purchase_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.purchase_order_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.goods_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.goods_receipt_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.supplier_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE hms.purchase_payment_receipts ENABLE ROW LEVEL SECURITY;
-- Default deny. Approval, cumulative quantity checks, invoice matching, payment verification and balanced journal posting require transactional service APIs.
COMMIT;
