-- =============================================================================
--  SAN ANDREAS RP — Enterprise Economy, On-Site Tools, Node Cooldowns & Crafting Fixes
--  File:        sql/009_enterprise_fixes.sql
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Rebalance `20L Fuel Canister` (item_def_id = 48) to realistic
--                  empty/working industrial canister mass (2500 g) and volume (3500 mL)
--                  so oil field workers retain 25+ kg and 26.5+ L in PLAYER_LAYER1
--                  to harvest and haul 10..20 units of Crude Oil (ID 76).
--               2. Add `has_claimed_free_tool` (TINYINT(1) NOT NULL DEFAULT 0) to
--                  `characters` for the 1st-time free on-site work tool issuer ($0 starter,
--                  $50 USD subsequent paid into enterprise reserve_usd).
--               3. Update `enterprise_work_points.cooldown_sec` default to 30 seconds
--                  (and 60 seconds for Oil Field rig nodes) for per-node harvest cooldowns.
--               4. Seed `Processed Metal Unit` (ID 75) recipe at `FACTORY_METALLURGY`
--                  so all metallurgy outputs are strictly available at steel mills.
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @db_name := DATABASE();

-- -----------------------------------------------------------------------------
--  1. REBALANCE `20L Fuel Canister` (`item_def_id = 48`) WEIGHT & VOLUME
-- -----------------------------------------------------------------------------
UPDATE `item_definitions`
   SET `base_weight_g`  = 2500,
       `base_volume_ml` = 3500
 WHERE `id` = 48;

-- -----------------------------------------------------------------------------
--  2. EXTEND `characters` WITH `has_claimed_free_tool` IDEMPOTENTLY
-- -----------------------------------------------------------------------------
SET @sql := IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = @db_name AND TABLE_NAME = 'characters' AND COLUMN_NAME = 'has_claimed_free_tool') = 0,
    'ALTER TABLE `characters` ADD COLUMN `has_claimed_free_tool` TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''1 = character already claimed free starter extraction tool'' AFTER `is_ck_dead`',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -----------------------------------------------------------------------------
--  3. CONFIGURE PER-NODE COOLDOWNS (`enterprise_work_points.cooldown_sec`)
-- -----------------------------------------------------------------------------
ALTER TABLE `enterprise_work_points`
    MODIFY COLUMN `cooldown_sec` SMALLINT UNSIGNED NOT NULL DEFAULT 30;

UPDATE `enterprise_work_points`
   SET `cooldown_sec` = 30
 WHERE `cooldown_sec` < 30 AND `enterprise_id` IN (1, 3, 4);

UPDATE `enterprise_work_points`
   SET `cooldown_sec` = 60
 WHERE `cooldown_sec` < 30 AND `enterprise_id` = 2;

-- -----------------------------------------------------------------------------
--  4. SEED `Processed Metal Unit` (`item_def_id = 75`) AT `FACTORY_METALLURGY`
-- -----------------------------------------------------------------------------
INSERT INTO `craft_recipes` (
    `id`, `output_item_id`, `output_amount`, `station_type`,
    `required_skill`, `min_skill_level`, `craft_time_sec`
) VALUES
(93, 75, 2, 'FACTORY_METALLURGY', 'metallurgy', 50, 10)
ON DUPLICATE KEY UPDATE
    `output_item_id`  = VALUES(`output_item_id`),
    `output_amount`   = VALUES(`output_amount`),
    `station_type`    = VALUES(`station_type`),
    `required_skill`  = VALUES(`required_skill`),
    `min_skill_level` = VALUES(`min_skill_level`),
    `craft_time_sec`  = VALUES(`craft_time_sec`);

INSERT INTO `craft_recipe_inputs` (`recipe_id`, `input_item_id`, `input_amount`) VALUES
(93, 77, 2)
ON DUPLICATE KEY UPDATE
    `input_amount` = VALUES(`input_amount`);
