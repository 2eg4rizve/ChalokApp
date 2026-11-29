-- Add the authenticated user's operational garage scope.
ALTER TABLE "user" ADD COLUMN IF NOT EXISTS "garageId" TEXT;
ALTER TABLE "user" ALTER COLUMN "phone" DROP NOT NULL;
CREATE INDEX IF NOT EXISTS "user_garageId_idx" ON "user"("garageId");

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'user_garageId_fkey'
  ) THEN
    ALTER TABLE "user"
      ADD CONSTRAINT "user_garageId_fkey"
      FOREIGN KEY ("garageId") REFERENCES "garages"("id")
      ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END $$;

-- A newly registered vehicle must be available before its first Gate OUT.
ALTER TABLE "vehicle_types" ALTER COLUMN "status" SET DEFAULT 'IDLE';
ALTER TABLE "vehicle_types" ADD COLUMN IF NOT EXISTS "deletedAt" TIMESTAMP(3);
CREATE INDEX IF NOT EXISTS "vehicle_types_deletedAt_idx" ON "vehicle_types"("deletedAt");
UPDATE "vehicle_types" v
SET "status" = 'IDLE'
WHERE "status" = 'RUNNING'
  AND NOT EXISTS (
    SELECT 1 FROM "vehicle_movements" m
    WHERE m."vehicleId" = v."id"
      AND m."status" = 'OUT'
      AND m."deletedAt" IS NULL
  );

CREATE TABLE IF NOT EXISTS "idempotency_records" (
  "id" TEXT NOT NULL,
  "key" TEXT NOT NULL,
  "userId" TEXT NOT NULL,
  "method" TEXT NOT NULL,
  "path" TEXT NOT NULL,
  "state" TEXT NOT NULL DEFAULT 'PENDING',
  "statusCode" INTEGER,
  "response" JSONB,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "expiresAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "idempotency_records_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "idempotency_records_key_userId_key"
  ON "idempotency_records"("key", "userId");
CREATE INDEX IF NOT EXISTS "idempotency_records_expiresAt_idx"
  ON "idempotency_records"("expiresAt");
