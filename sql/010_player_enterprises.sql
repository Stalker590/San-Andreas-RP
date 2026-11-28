-- =============================================================================
--  SAN ANDREAS RP — Player-Driven Enterprise Constructor & Dynamic Work Nodes
--  File:        sql/010_player_enterprises.sql
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Idempotently extend `enterprises` with:
--                  - `is_registered` TINYINT(1) NOT NULL DEFAULT 1
--                    (1 = legal state-registered enterprise,
--                     0 = unregistered clandestine garage lab / street plantation)
--                  - `property_id` INT UNSIGNED DEFAULT NULL
--                    (optional link to owned/rented `properties.id`)
--                  - `max_work_nodes` TINYINT UNSIGNED NOT NULL DEFAULT 6
--                  - `interior` INT NOT NULL DEFAULT 0
--                  - `virtual_world` INT NOT NULL DEFAULT 0
--                  - `pickup_model` SMALLINT UNSIGNED NOT NULL DEFAULT 1274
--                  - Expand `enterprise_type` ENUM to support 'WORKBENCH_CHEM'
--               2. Idempotently extend `enterprise_work_points` with:
--                  - `object_model` SMALLINT UNSIGNED NOT NULL DEFAULT 0
--                  - `output_item_id` SMALLINT UNSIGNED NOT NULL DEFAULT 0
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. EXTEND `enterprises` TABLE IDEMPOTENTLY
-- -----------------------------------------------------------------------------
ALTER TABLE `enterprises`
    MODIFY COLUMN `enterprise_type` ENUM(
        'MINE_ORE',
        'OIL_RIG',
        'SAWMILL',
        'FARM',
        'REFINERY',
        'METALLURGY',
        'FACTORY',
        'RETAIL_SHOP',
        'GAS_STATION',
        'CHOP_SHOP',
        'WORKBENCH_CHEM'
    ) NOT NULL;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'is_registered') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `is_registered` TINYINT(1) NOT NULL DEFAULT 1 COMMENT ''1 = legal state-registered enterprise, 0 = unregistered clandestine lab/plantation'' AFTER `yield_max_g`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'property_id') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `property_id` INT UNSIGNED DEFAULT NULL COMMENT ''Optional link to owned/rented properties.id'' AFTER `is_registered`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'max_work_nodes') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `max_work_nodes` TINYINT UNSIGNED NOT NULL DEFAULT 6 COMMENT ''Maximum configurable work nodes for this enterprise'' AFTER `property_id`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'interior') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `interior` INT NOT NULL DEFAULT 0 COMMENT ''Interior ID for indoor enterprises/labs'' AFTER `max_work_nodes`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'virtual_world') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `virtual_world` INT NOT NULL DEFAULT 0 COMMENT ''Virtual world ID for indoor enterprises/labs'' AFTER `interior`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'pickup_model') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `pickup_model` SMALLINT UNSIGNED NOT NULL DEFAULT 1274 COMMENT ''Main warehouse/office pickup GTA SA model ID'' AFTER `virtual_world`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -----------------------------------------------------------------------------
--  2. EXTEND `enterprise_work_points` TABLE IDEMPOTENTLY
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprise_work_points' AND COLUMN_NAME = 'object_model') = 0,
    'ALTER TABLE `enterprise_work_points` ADD COLUMN `object_model` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''Custom 3D prop model ID for this work node (0 = enterprise preset)'' AFTER `cooldown_sec`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprise_work_points' AND COLUMN_NAME = 'output_item_id') = 0,
    'ALTER TABLE `enterprise_work_points` ADD COLUMN `output_item_id` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''Node-specific output item_def_id (0 = enterprise yield_item_def_id)'' AFTER `object_model`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
