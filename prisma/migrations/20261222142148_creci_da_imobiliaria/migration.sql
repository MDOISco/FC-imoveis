/*
  Warnings:

  - You are about to drop the column `responsibleBroker` on the `Settings` table. All the data in the column will be lost.

*/
-- RedefineTables
PRAGMA defer_foreign_keys=ON;
PRAGMA foreign_keys=OFF;
CREATE TABLE "new_Settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT DEFAULT 1,
    "agencyName" TEXT NOT NULL DEFAULT 'FC Imóveis',
    "tradeName" TEXT,
    "cnpj" TEXT,
    "creci" TEXT,
    "phone" TEXT,
    "whatsapp" TEXT,
    "email" TEXT,
    "publicBaseUrl" TEXT,
    "logoPath" TEXT,
    "watermarkDefault" BOOLEAN NOT NULL DEFAULT true,
    "watermarkPosition" TEXT NOT NULL DEFAULT 'CANTO',
    "watermarkOpacity" REAL NOT NULL DEFAULT 0.45,
    "anthropicApiKey" TEXT,
    "nextRefSeq" INTEGER NOT NULL DEFAULT 1,
    "updatedAt" DATETIME NOT NULL
);
INSERT INTO "new_Settings" ("agencyName", "anthropicApiKey", "cnpj", "creci", "email", "id", "logoPath", "nextRefSeq", "phone", "publicBaseUrl", "tradeName", "updatedAt", "watermarkDefault", "watermarkOpacity", "watermarkPosition", "whatsapp") SELECT "agencyName", "anthropicApiKey", "cnpj", "creci", "email", "id", "logoPath", "nextRefSeq", "phone", "publicBaseUrl", "tradeName", "updatedAt", "watermarkDefault", "watermarkOpacity", "watermarkPosition", "whatsapp" FROM "Settings";
DROP TABLE "Settings";
ALTER TABLE "new_Settings" RENAME TO "Settings";
PRAGMA foreign_keys=ON;
PRAGMA defer_foreign_keys=OFF;

-- Dados oficiais pedidos pela dona (dez/2026): no rodapé vai o CRECI da
-- imobiliária (pessoa jurídica) e o nome dela, sem nome de corretor.
-- Continua tudo editável em Configurações → Imobiliária.
UPDATE "Settings"
SET "tradeName" = 'FC Bragança Imóveis',
    "creci" = '56228-J'
WHERE "id" = 1;
