-- =============================================================================
--  SAN ANDREAS RP — Phase 17.3 Remaining Gameplay, World & UX Fixes
--  File:        sql/012_fixes_stage2_3.sql
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Idempotently extend `properties` with standalone garage
--                  anchor, interior preset, virtual world, capacity, lock,
--                  and exit coordinates.
--               2. Create and populate `role_display_localization` preserving
--                  canonical English `code_name` while localizing display labels.
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. STANDALONE GARAGE ANCHOR COLUMNS ON `properties`
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_enabled') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_enabled` TINYINT(1) NOT NULL DEFAULT 0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_angle') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_angle` DOUBLE NOT NULL DEFAULT 0.0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_interior_code') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_interior_code` VARCHAR(48) NOT NULL DEFAULT ''INT_GARAGE_SMALL''',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_dimension_id') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_dimension_id` INT NOT NULL DEFAULT 0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_is_locked') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_is_locked` TINYINT(1) NOT NULL DEFAULT 1',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_exit_x') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_exit_x` DOUBLE NOT NULL DEFAULT 0.0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_exit_y') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_exit_y` DOUBLE NOT NULL DEFAULT 0.0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'properties' AND COLUMN_NAME = 'garage_exit_z') = 0,
    'ALTER TABLE `properties` ADD COLUMN `garage_exit_z` DOUBLE NOT NULL DEFAULT 0.0',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -----------------------------------------------------------------------------
--  2. ROLE DISPLAY LOCALIZATION TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `role_display_localization` (
    `role_id`      INT UNSIGNED NOT NULL PRIMARY KEY,
    `code_name`    VARCHAR(48) NOT NULL UNIQUE,
    `locale`       VARCHAR(12) NOT NULL DEFAULT 'uk',
    `display_name` VARCHAR(96) NOT NULL,
    `subtitle`     VARCHAR(96) NOT NULL DEFAULT ''
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `role_display_localization` (`role_id`, `code_name`, `locale`, `display_name`, `subtitle`) VALUES
    (1,  'ROLE_GUTTER_RAT',        'uk', 'Бомж',                     'Мешканець провулків'),
    (3,  'ROLE_STREETWALKER',      'uk', 'Проститутка',              'Вулична спокусниця'),
    (7,  'ROLE_DESERT_RADICAL',    'uk', 'Бойовик Аль Каїди',        'Підривник-радикал'),
    (8,  'ROLE_GREASE_MONKEY',     'uk', 'Автомеханік',              'Майстер СТО'),
    (11, 'ROLE_BURNED_DETECTIVE',  'uk', 'Минулий детектив',         'Колишній слідчий'),
    (15, 'ROLE_TRAILER_CHEMIST',   'uk', 'Наркохімік із Мексики',    'Лаборант-синтезатор'),
    (25, 'ROLE_TRUST_FUND_KID',    'uk', 'Син депутата',             'Золота молодь')
ON DUPLICATE KEY UPDATE
    `code_name` = VALUES(`code_name`),
    `locale` = VALUES(`locale`),
    `display_name` = VALUES(`display_name`),
    `subtitle` = VALUES(`subtitle`);
