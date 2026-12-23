-- Barcode uniqueness is enforced in the API when a barcode is present.
-- Empty barcodes stay empty, and the source catalog may repeat a barcode.
DROP INDEX IF EXISTS "products_barcode_key";
CREATE INDEX IF NOT EXISTS "products_barcode_idx" ON "products"("barcode");
