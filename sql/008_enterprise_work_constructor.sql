-- =============================================================================
--  SAN ANDREAS RP — In-Game Enterprise & Multi-Node Work Zone Constructor
--  File:        sql/008_enterprise_work_constructor.sql
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Idempotently extend `enterprises` with:
--                  - `work_mode` ENUM('NONE', 'INVENTORY', 'CARRY_PROP')
--                  - `visual_preset` TINYINT UNSIGNED (1=Ore, 2=Timber, 3=Hay, 4=Oil, 5=Crate)
--                  - `require_tool` TINYINT(1)
--                  - `work_duration_sec` TINYINT UNSIGNED
--                  - `yield_item_def_id` SMALLINT UNSIGNED
--                  - `yield_min_g` INT UNSIGNED
--                  - `yield_max_g` INT UNSIGNED
--                  - Expand `ownership` ENUM to support 'ORG_OWNED'
--               2. Create `enterprise_work_points` table for multi-checkpoint work zones
--               3. Initialize work configuration & seed default work nodes for
--                  primary extraction enterprises (Hunter Quarry, Octane Springs,
--                  Angel Pine Sawmill, Flint County Farm)
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. EXTEND `enterprises` TABLE IDEMPOTENTLY
-- -----------------------------------------------------------------------------
ALTER TABLE `enterprises`
    MODIFY COLUMN `ownership` ENUM(
        'STATE',
        'PRIVATE',
        'UNOWNED',
        'ORG_OWNED'
    ) NOT NULL DEFAULT 'UNOWNED';

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'work_mode') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `work_mode` ENUM(''NONE'', ''INVENTORY'', ''CARRY_PROP'') NOT NULL DEFAULT ''NONE'' COMMENT ''Worker harvesting mode'' AFTER `auction_price_usd`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'visual_preset') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `visual_preset` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT ''1=Ore/Rock, 2=Timber/Log, 3=Hay/Crop, 4=Oil Barrel, 5=Industrial Crate'' AFTER `work_mode`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'require_tool') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `require_tool` TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''1 = requires appropriate extraction tool'' AFTER `visual_preset`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'work_duration_sec') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `work_duration_sec` TINYINT UNSIGNED NOT NULL DEFAULT 5 COMMENT ''Harvest animation duration (2..30 sec)'' AFTER `require_tool`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'yield_item_def_id') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `yield_item_def_id` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''Extracted item_def_id (77=Ore, 76=Oil, 78=Log, 80=Grain)'' AFTER `work_duration_sec`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'yield_min_g') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `yield_min_g` INT UNSIGNED NOT NULL DEFAULT 10 COMMENT ''Minimum units/kg yielded per harvest cycle'' AFTER `yield_item_def_id`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'enterprises' AND COLUMN_NAME = 'yield_max_g') = 0,
    'ALTER TABLE `enterprises` ADD COLUMN `yield_max_g` INT UNSIGNED NOT NULL DEFAULT 20 COMMENT ''Maximum units/kg yielded per harvest cycle'' AFTER `yield_min_g`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -----------------------------------------------------------------------------
--  2. CREATE `enterprise_work_points` TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `enterprise_work_points` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `enterprise_id` INT UNSIGNED NOT NULL,
    `node_index` SMALLINT UNSIGNED NOT NULL,
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `interior` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL DEFAULT 0,
    `cooldown_sec` SMALLINT UNSIGNED NOT NULL DEFAULT 15,
    PRIMARY KEY (`id`),
    KEY `idx_ewp_enterprise` (`enterprise_id`),
    CONSTRAINT `fk_ewp_enterprise` FOREIGN KEY (`enterprise_id`)
        REFERENCES `enterprises` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
--  3. INITIALIZE DEFAULT WORK CONFIGURATIONS FOR PRIMARY EXTRACTION ENTERPRISES
-- -----------------------------------------------------------------------------
UPDATE `enterprises`
   SET `work_mode` = 'CARRY_PROP',
       `visual_preset` = 1,
       `require_tool` = 1,
       `work_duration_sec` = 5,
       `yield_item_def_id` = 77,
       `yield_min_g` = 10,
       `yield_max_g` = 20
 WHERE `enterprise_type` = 'MINE_ORE' AND `work_mode` = 'NONE';

UPDATE `enterprises`
   SET `work_mode` = 'INVENTORY',
       `visual_preset` = 4,
       `require_tool` = 1,
       `work_duration_sec` = 6,
       `yield_item_def_id` = 76,
       `yield_min_g` = 10,
       `yield_max_g` = 20
 WHERE `enterprise_type` = 'OIL_RIG' AND `work_mode` = 'NONE';

UPDATE `enterprises`
   SET `work_mode` = 'CARRY_PROP',
       `visual_preset` = 2,
       `require_tool` = 1,
       `work_duration_sec` = 5,
       `yield_item_def_id` = 78,
       `yield_min_g` = 10,
       `yield_max_g` = 20
 WHERE `enterprise_type` = 'SAWMILL' AND `work_mode` = 'NONE';

UPDATE `enterprises`
   SET `work_mode` = 'CARRY_PROP',
       `visual_preset` = 3,
       `require_tool` = 0,
       `work_duration_sec` = 4,
       `yield_item_def_id` = 80,
       `yield_min_g` = 10,
       `yield_max_g` = 20
 WHERE `enterprise_type` = 'FARM' AND `work_mode` = 'NONE';

-- -----------------------------------------------------------------------------
--  4. SEED INITIAL MULTI-NODE WORK POINTS FOR STARTING EXTRACTION SITES (1..4)
-- -----------------------------------------------------------------------------
INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 1, 1, 608.50, 868.20, -42.96, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 1)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 1 AND `node_index` = 1);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 1, 2, 616.80, 879.40, -42.96, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 1)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 1 AND `node_index` = 2);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 1, 3, 584.10, 859.30, -42.50, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 1)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 1 AND `node_index` = 3);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 2, 1, 272.40, 1419.60, 10.58, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 2)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 2 AND `node_index` = 1);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 2, 2, 252.80, 1424.10, 10.58, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 2)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 2 AND `node_index` = 2);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 3, 1, -522.40, -187.10, 78.40, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 3)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 3 AND `node_index` = 1);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 3, 2, -544.90, -191.60, 78.40, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 3)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 3 AND `node_index` = 2);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 4, 1, -371.50, -1434.80, 25.72, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 4)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 4 AND `node_index` = 1);

INSERT INTO `enterprise_work_points` (`enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`)
SELECT 4, 2, -393.20, -1438.10, 25.72, 0, 0, 15 FROM DUAL
WHERE EXISTS (SELECT 1 FROM `enterprises` WHERE `id` = 4)
  AND NOT EXISTS (SELECT 1 FROM `enterprise_work_points` WHERE `enterprise_id` = 4 AND `node_index` = 2);
