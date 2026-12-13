CREATE TABLE "order_minimums" (
    "id" INTEGER NOT NULL,
    "minimum_syp" DECIMAL(18,2) NOT NULL,
    "minimum_usd" DECIMAL(18,2) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "order_minimums_pkey" PRIMARY KEY ("id")
);
