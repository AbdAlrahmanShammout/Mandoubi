-- Keep the previous shared floors, then give each invoice category its own row.
CREATE TABLE "order_minimums_next" (
    "category" "ProductCategory" NOT NULL,
    "minimum_syp" DECIMAL(18,2) NOT NULL,
    "minimum_usd" DECIMAL(18,2) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "order_minimums_next_pkey" PRIMARY KEY ("category")
);

INSERT INTO "order_minimums_next" ("category", "minimum_syp", "minimum_usd", "created_at", "updated_at")
SELECT category.category, COALESCE(current.minimum_syp, 0), COALESCE(current.minimum_usd, 0), COALESCE(current.created_at, CURRENT_TIMESTAMP), COALESCE(current.updated_at, CURRENT_TIMESTAMP)
FROM (VALUES
  ('NATIONAL_MEDICINE'::"ProductCategory"),
  ('FOREIGN_MEDICINE'::"ProductCategory"),
  ('ACCESSORY'::"ProductCategory")
) AS category(category)
LEFT JOIN "order_minimums" AS current ON current.id = 1;

DROP TABLE "order_minimums";
ALTER TABLE "order_minimums_next" RENAME TO "order_minimums";
ALTER TABLE "order_minimums" RENAME CONSTRAINT "order_minimums_next_pkey" TO "order_minimums_pkey";
