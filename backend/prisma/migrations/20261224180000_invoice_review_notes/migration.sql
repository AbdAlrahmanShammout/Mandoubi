-- Review can change a pending invoice, then store the reason when it is approved.
ALTER TABLE "invoices" ADD COLUMN "notes" VARCHAR(500);
ALTER TABLE "invoices" ADD COLUMN "is_modified" BOOLEAN NOT NULL DEFAULT false;
