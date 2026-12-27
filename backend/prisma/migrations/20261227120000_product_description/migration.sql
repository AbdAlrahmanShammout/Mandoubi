-- Product description holds catalog notes such as trade name, strength, and form.
ALTER TABLE "products" ADD COLUMN "description" TEXT NOT NULL DEFAULT '';
