-- One driver is assigned to the order. Invoice results stay on delivery_events.invoice_id.

ALTER TABLE "delivery_assignments" ADD COLUMN "order_id" INTEGER;

UPDATE "delivery_assignments" AS assignment
SET "order_id" = invoice."order_id"
FROM "invoices" AS invoice
WHERE invoice."id" = assignment."invoice_id";

WITH ranked AS (
  SELECT "id", "order_id", ROW_NUMBER() OVER (PARTITION BY "order_id" ORDER BY "id" DESC) AS row_number
  FROM "delivery_assignments"
),
keeper AS (
  SELECT "order_id", "id" AS keep_id
  FROM ranked
  WHERE row_number = 1
)
UPDATE "delivery_events" AS event
SET "assignment_id" = keeper.keep_id
FROM "delivery_assignments" AS assignment
JOIN keeper ON keeper."order_id" = assignment."order_id"
WHERE event."assignment_id" = assignment."id"
  AND assignment."id" <> keeper.keep_id;

DELETE FROM "delivery_assignments" AS assignment
USING (
  SELECT "id"
  FROM (
    SELECT "id", ROW_NUMBER() OVER (PARTITION BY "order_id" ORDER BY "id" DESC) AS row_number
    FROM "delivery_assignments"
  ) ranked
  WHERE row_number > 1
) extra
WHERE assignment."id" = extra."id";

UPDATE "invoices"
SET "status" = 'APPROVED'
WHERE "status" IN ('ASSIGNED', 'OUT_FOR_DELIVERY');

ALTER TABLE "delivery_assignments" ALTER COLUMN "order_id" SET NOT NULL;
ALTER TABLE "delivery_assignments" DROP CONSTRAINT "delivery_assignments_invoice_id_fkey";
DROP INDEX "delivery_assignments_invoice_id_key";
ALTER TABLE "delivery_assignments" DROP COLUMN "invoice_id";
CREATE UNIQUE INDEX "delivery_assignments_order_id_key" ON "delivery_assignments"("order_id");
ALTER TABLE "delivery_assignments" ADD CONSTRAINT "delivery_assignments_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "delivery_events" ADD CONSTRAINT "delivery_events_invoice_id_fkey" FOREIGN KEY ("invoice_id") REFERENCES "invoices"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
