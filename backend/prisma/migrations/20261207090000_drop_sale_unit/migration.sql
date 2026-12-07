ALTER TABLE "products" DROP COLUMN "sale_unit";
ALTER TABLE "invoice_items" DROP COLUMN "sale_unit";
DROP TYPE "SaleUnit";
