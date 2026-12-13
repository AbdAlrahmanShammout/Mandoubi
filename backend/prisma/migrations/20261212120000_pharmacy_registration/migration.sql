-- AlterEnum
ALTER TYPE "AccountStatus" ADD VALUE 'PENDING';
ALTER TYPE "AccountStatus" ADD VALUE 'REJECTED';

-- CreateTable
CREATE TABLE "governorates" (
    "id" SERIAL NOT NULL,
    "name" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "governorates_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "areas" (
    "id" SERIAL NOT NULL,
    "governorate_id" INTEGER NOT NULL,
    "name" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "areas_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "governorates_name_key" ON "governorates"("name");

-- CreateIndex
CREATE UNIQUE INDEX "areas_governorate_id_name_key" ON "areas"("governorate_id", "name");

-- CreateIndex
CREATE INDEX "areas_governorate_id_idx" ON "areas"("governorate_id");

-- AddForeignKey
ALTER TABLE "areas" ADD CONSTRAINT "areas_governorate_id_fkey" FOREIGN KEY ("governorate_id") REFERENCES "governorates"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Seed Syrian governorates and the districts that currently exist in Damascus.
INSERT INTO "governorates" ("name", "updated_at") VALUES
    ('دمشق', CURRENT_TIMESTAMP),
    ('ريف دمشق', CURRENT_TIMESTAMP),
    ('حلب', CURRENT_TIMESTAMP),
    ('حمص', CURRENT_TIMESTAMP),
    ('حماة', CURRENT_TIMESTAMP),
    ('اللاذقية', CURRENT_TIMESTAMP),
    ('طرطوس', CURRENT_TIMESTAMP),
    ('إدلب', CURRENT_TIMESTAMP),
    ('الحسكة', CURRENT_TIMESTAMP),
    ('دير الزور', CURRENT_TIMESTAMP),
    ('الرقة', CURRENT_TIMESTAMP),
    ('درعا', CURRENT_TIMESTAMP),
    ('السويداء', CURRENT_TIMESTAMP),
    ('القنيطرة', CURRENT_TIMESTAMP);

INSERT INTO "areas" ("governorate_id", "name", "updated_at")
SELECT "governorates"."id", "area"."name", CURRENT_TIMESTAMP
FROM "governorates"
CROSS JOIN (
    VALUES
        ('ساروجة'),
        ('القنوات'),
        ('الشاغور'),
        ('الميدان'),
        ('القدم'),
        ('المهاجرين'),
        ('ركن الدين'),
        ('برزة'),
        ('القابون'),
        ('جوبر'),
        ('المزة'),
        ('كفرسوسة'),
        ('دمر'),
        ('البرامكة'),
        ('القصاع'),
        ('المالكي'),
        ('أبو رمانة'),
        ('المزرعة'),
        ('الشعلان'),
        ('الروضة'),
        ('باب توما'),
        ('باب شرقي'),
        ('التجارة'),
        ('العباسيين'),
        ('الزاهرة'),
        ('القزاز'),
        ('العمارة'),
        ('القيمرية'),
        ('باب الجابية'),
        ('الأنصاري')
) AS "area"("name")
WHERE "governorates"."name" = 'دمشق';

-- Reshape pharmacy profiles onto a governorate, an area, and a detailed line.
ALTER TABLE "pharmacies" ADD COLUMN "license_holder_name" TEXT;
ALTER TABLE "pharmacies" ADD COLUMN "governorate_id" INTEGER;
ALTER TABLE "pharmacies" ADD COLUMN "area_id" INTEGER;
ALTER TABLE "pharmacies" ADD COLUMN "address_detail" TEXT;
ALTER TABLE "pharmacies" ADD COLUMN "rejection_reason" TEXT;

UPDATE "pharmacies"
SET
    "license_holder_name" = "name",
    "governorate_id" = (SELECT "id" FROM "governorates" WHERE "name" = 'دمشق'),
    "area_id" = (
        SELECT "areas"."id"
        FROM "areas"
        INNER JOIN "governorates" ON "governorates"."id" = "areas"."governorate_id"
        WHERE "governorates"."name" = 'دمشق' AND "areas"."name" = 'المزة'
    ),
    "address_detail" = "address";

ALTER TABLE "pharmacies" ALTER COLUMN "license_holder_name" SET NOT NULL;
ALTER TABLE "pharmacies" ALTER COLUMN "governorate_id" SET NOT NULL;
ALTER TABLE "pharmacies" ALTER COLUMN "area_id" SET NOT NULL;
ALTER TABLE "pharmacies" ALTER COLUMN "address_detail" SET NOT NULL;
ALTER TABLE "pharmacies" DROP COLUMN "address";

-- CreateIndex
CREATE INDEX "pharmacies_governorate_id_idx" ON "pharmacies"("governorate_id");

-- CreateIndex
CREATE INDEX "pharmacies_area_id_idx" ON "pharmacies"("area_id");

-- CreateIndex
CREATE INDEX "pharmacies_status_idx" ON "pharmacies"("status");

-- AddForeignKey
ALTER TABLE "pharmacies" ADD CONSTRAINT "pharmacies_governorate_id_fkey" FOREIGN KEY ("governorate_id") REFERENCES "governorates"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "pharmacies" ADD CONSTRAINT "pharmacies_area_id_fkey" FOREIGN KEY ("area_id") REFERENCES "areas"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
