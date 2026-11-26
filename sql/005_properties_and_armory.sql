-- =============================================================================
--  SAN ANDREAS RP — Phase 13: Universal Property Constructor & Org Vault/Armory Points
--  File:        sql/005_properties_and_armory.sql
--  Roadmap:     ROADMAP [13.1] — Extended properties & organization vault/armory markers
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Extend properties with name, preset_id, garage_x/y/z/a, ORG_HQ, ORG_OWNED
--               2. Extend organizations with vault_x/y/z/interior/vw and armory_x/y/z/interior/vw
--               3. Initialize default vault/armory coordinates from HQ positions
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. EXTEND `properties` TABLE (Phase 13 Property Constructor & Interior Presets)
-- -----------------------------------------------------------------------------
ALTER TABLE `properties`
    MODIFY COLUMN `prop_type` ENUM(
        'TRAILER',
        'APARTMENT',
        'HOUSE',
        'MANSION',
        'COMMERCIAL',
        'WAREHOUSE',
        'GARAGE',
        'ORG_HQ'
    ) NOT NULL,
    MODIFY COLUMN `ownership` ENUM(
        'STATE_FOR_SALE',
        'STATE_FOR_RENT',
        'PRIVATE',
        'ORG_OWNED'
    ) NOT NULL DEFAULT 'STATE_FOR_SALE';

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'name') = 0,
    'ALTER TABLE `properties` ADD COLUMN `name` VARCHAR(64) NOT NULL DEFAULT ''Property'' COMMENT ''Custom property title or address'' AFTER `id`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'preset_id') = 0,
    'ALTER TABLE `properties` ADD COLUMN `preset_id` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT ''Interior preset ID (gInteriorPresets)'' AFTER `owner_org_id`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_x') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_x` FLOAT NOT NULL DEFAULT 0.0 AFTER `virtual_world`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_y') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_y` FLOAT NOT NULL DEFAULT 0.0 AFTER `garage_x`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_z') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_z` FLOAT NOT NULL DEFAULT 0.0 AFTER `garage_y`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_a') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_a` FLOAT NOT NULL DEFAULT 0.0 AFTER `garage_z`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

UPDATE `properties`
   SET `virtual_world` = 10000 + `id`
 WHERE `virtual_world` < 10000;

-- -----------------------------------------------------------------------------
--  2. EXTEND `organizations` TABLE (Phase 13 Vault Safe & Armory Markers)
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'vault_x') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `vault_x` FLOAT NOT NULL DEFAULT 0.0 AFTER `hq_z`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'vault_y') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `vault_y` FLOAT NOT NULL DEFAULT 0.0 AFTER `vault_x`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'vault_z') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `vault_z` FLOAT NOT NULL DEFAULT 0.0 AFTER `vault_y`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'vault_interior') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `vault_interior` INT NOT NULL DEFAULT 0 AFTER `vault_z`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'vault_vw') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `vault_vw` INT NOT NULL DEFAULT 0 AFTER `vault_interior`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'armory_x') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `armory_x` FLOAT NOT NULL DEFAULT 0.0 AFTER `vault_vw`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'armory_y') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `armory_y` FLOAT NOT NULL DEFAULT 0.0 AFTER `armory_x`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'armory_z') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `armory_z` FLOAT NOT NULL DEFAULT 0.0 AFTER `armory_y`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'armory_interior') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `armory_interior` INT NOT NULL DEFAULT 0 AFTER `armory_z`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'organizations' AND COLUMN_NAME = 'armory_vw') = 0,
    'ALTER TABLE `organizations` ADD COLUMN `armory_vw` INT NOT NULL DEFAULT 0 AFTER `armory_interior`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- Initialize default vault and armory coordinates from HQ positions if unset
UPDATE `organizations`
   SET `vault_x` = `hq_x`,
       `vault_y` = `hq_y`,
       `vault_z` = `hq_z`
 WHERE `vault_x` = 0.0 AND `vault_y` = 0.0 AND `vault_z` = 0.0;

UPDATE `organizations`
   SET `armory_x` = `hq_x` + 2.0,
       `armory_y` = `hq_y`,
       `armory_z` = `hq_z`
 WHERE `armory_x` = 0.0 AND `armory_y` = 0.0 AND `armory_z` = 0.0;

-- Grant ORG_PERM_MANAGE_POINTS (64) to top organization leaders (rank_order >= 5)
UPDATE `organization_ranks`
   SET `permissions_mask` = (`permissions_mask` | 64)
 WHERE `rank_order` >= 5;
