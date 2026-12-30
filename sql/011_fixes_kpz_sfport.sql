-- =============================================================================
--  SAN ANDREAS RP — Phase 17.2 Core Gameplay & World Fixes
--  File:        sql/011_fixes_kpz_sfport.sql
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Idempotently extend `characters` with:
--                  - `kpz_seconds_left` INT UNSIGNED NOT NULL DEFAULT 0
--                  - `kpz_facility_id` TINYINT UNSIGNED NOT NULL DEFAULT 0
--                  - `court_pending` TINYINT(1) NOT NULL DEFAULT 0
--               2. Idempotently extend `port_market_quotes` with dockside
--                  terminal anchor coordinates (`anchor_x`, `anchor_y`,
--                  `anchor_z`, `interior`, `virtual_world`) and relocate
--                  `port_id = 2` (San Fierro Port) from Easter Basin carrier
--                  fairway (-1510.0, 490.0, 7.1) to solid dockside terminal
--                  apron (-1704.5, 136.0, 3.55, interior = 0, virtual_world = 0).
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. EXTEND `characters` WITH KPZ BOOKING & COURT SENTENCING STATE
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'characters' AND COLUMN_NAME = 'kpz_seconds_left') = 0,
    'ALTER TABLE `characters` ADD COLUMN `kpz_seconds_left` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''Remaining KPZ pretrial detention seconds'' AFTER `jail_seconds_left`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'characters' AND COLUMN_NAME = 'kpz_facility_id') = 0,
    'ALTER TABLE `characters` ADD COLUMN `kpz_facility_id` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''Precinct KPZ facility identifier'' AFTER `kpz_seconds_left`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'characters' AND COLUMN_NAME = 'court_pending') = 0,
    'ALTER TABLE `characters` ADD COLUMN `court_pending` TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''1 = awaiting judicial sentencing from KPZ'' AFTER `kpz_facility_id`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

UPDATE `characters`
SET `kpz_seconds_left` = `jail_seconds_left`,
    `court_pending` = 1
WHERE `jail_type` = 'KPZ'
  AND `jail_seconds_left` > 0
  AND `kpz_seconds_left` = 0;

-- -----------------------------------------------------------------------------
--  2. EXTEND `port_market_quotes` & RELOCATE SAN FIERRO PORT (`port_id = 2`)
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'port_market_quotes' AND COLUMN_NAME = 'anchor_x') = 0,
    'ALTER TABLE `port_market_quotes` ADD COLUMN `anchor_x` FLOAT NOT NULL DEFAULT 0.0 COMMENT ''Terminal dockside X coordinate'' AFTER `spread_percent`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'port_market_quotes' AND COLUMN_NAME = 'anchor_y') = 0,
    'ALTER TABLE `port_market_quotes` ADD COLUMN `anchor_y` FLOAT NOT NULL DEFAULT 0.0 COMMENT ''Terminal dockside Y coordinate'' AFTER `anchor_x`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'port_market_quotes' AND COLUMN_NAME = 'anchor_z') = 0,
    'ALTER TABLE `port_market_quotes` ADD COLUMN `anchor_z` FLOAT NOT NULL DEFAULT 0.0 COMMENT ''Terminal dockside Z coordinate'' AFTER `anchor_y`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'port_market_quotes' AND COLUMN_NAME = 'interior') = 0,
    'ALTER TABLE `port_market_quotes` ADD COLUMN `interior` INT NOT NULL DEFAULT 0 COMMENT ''Terminal interior ID'' AFTER `anchor_z`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'port_market_quotes' AND COLUMN_NAME = 'virtual_world') = 0,
    'ALTER TABLE `port_market_quotes` ADD COLUMN `virtual_world` INT NOT NULL DEFAULT 0 COMMENT ''Terminal virtual world ID'' AFTER `interior`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- Port 1: Los Santos (Ocean Docks)
UPDATE `port_market_quotes`
SET `anchor_x` = 2746.1,
    `anchor_y` = -2437.2,
    `anchor_z` = 13.6,
    `interior` = 0,
    `virtual_world` = 0
WHERE `port_id` = 1;

-- Port 2: San Fierro Port (Relocated from Easter Basin carrier water to solid dockside terminal apron)
UPDATE `port_market_quotes`
SET `anchor_x` = -1704.5,
    `anchor_y` = 136.0,
    `anchor_z` = 3.55,
    `interior` = 0,
    `virtual_world` = 0
WHERE `port_id` = 2;

-- Port 3: Las Venturas Rail/Cargo Hub
UPDATE `port_market_quotes`
SET `anchor_x` = 2115.2,
    `anchor_y` = 920.1,
    `anchor_z` = 10.8,
    `interior` = 0,
    `virtual_world` = 0
WHERE `port_id` = 3;
