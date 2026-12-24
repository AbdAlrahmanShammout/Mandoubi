-- Pending invoices now hold stock from submission. Reserve the lines that are still waiting for review.
UPDATE "product_stocks" AS stock
SET
  "reserved_quantity" = stock."reserved_quantity" + pending.quantity,
  "updated_at" = CURRENT_TIMESTAMP
FROM (
  SELECT
    item."product_id",
    item."primary_warehouse_id",
    SUM(item."total_quantity") AS quantity
  FROM "invoice_items" AS item
  INNER JOIN "invoices" AS invoice ON invoice."id" = item."invoice_id"
  WHERE invoice."status" = 'PENDING'
  GROUP BY item."product_id", item."primary_warehouse_id"
) AS pending
WHERE stock."product_id" = pending."product_id"
  AND stock."warehouse_id" = pending."primary_warehouse_id";
