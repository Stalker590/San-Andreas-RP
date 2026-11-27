-- =============================================================================
--  SAN ANDREAS RP — Phase 14: Caliber-Based Ammunition, Tactical Weapon
--                             Modifications, Multi-Class Body Armor & Helmets
--  File:        sql/006_ballistics_ammo_armor.sql
--  Roadmap:     ROADMAP [14.1] — Caliber ammunition, AK-74, attachments, armor
--  Encoding:    utf8mb4 / utf8mb4_unicode_ci
--  Description: 1. Seed 23 new item definitions (ID 92..114):
--                  - 10 physical ammunition & ordnance rounds (ID 92..101)
--                  - AK-74 5.45x39mm Assault Rifle (ID 102)
--                  - Weapon Oil & 6 tactical weapon attachments (ID 103..109)
--                  - 4 graded ballistic body armors & helmet (ID 110..113)
--                  - Ceramic Armor Plate intermediate component (ID 114)
--               2. Seed 23 crafting recipes (ID 70..92) + inputs (Zero-Faucet)
--               3. Seed port market quotes and enterprise market orders
--               4. Seed initial physical ammunition, AK-74, attachments, and
--                  armor supplies in state/faction ORG_VAULTs & warehouses
-- =============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET FOREIGN_KEY_CHECKS = 0;

USE `san_andreas_rp`;

-- =============================================================================
--  1. NEW ITEM DEFINITIONS (`item_definitions`, ID 92..114)
-- =============================================================================

INSERT INTO `item_definitions` (
    `id`, `code_name`, `display_name`, `category`,
    `base_weight_g`, `base_volume_ml`, `is_stackable`, `max_stack`,
    `gta_weapon_id`, `ammo_unit_weight_g`, `inner_max_weight_g`, `inner_max_volume_ml`, `can_layer2`
) VALUES
-- -----------------------------------------------------------------------------
--  A. Physical Caliber Ammunition & Heavy Ordnance Rounds (ID 92..101)
-- -----------------------------------------------------------------------------
(92,  'AMMO_9X19_PARABELLUM',   '9x19mm Parabellum',                        'GEAR_ELECTRONICS', 8,     5,     1, 500,  0,  0,  0, 0, 1),
(93,  'AMMO_50_AE',             '.50 Action Express',                       'GEAR_ELECTRONICS', 20,    12,    1, 300,  0,  0,  0, 0, 1),
(94,  'AMMO_12_GAUGE_BUCKSHOT', '12 Gauge Buckshot',                        'GEAR_ELECTRONICS', 45,    30,    1, 200,  0,  0,  0, 0, 0),
(95,  'AMMO_545X39_SOVIET',     '5.45x39mm Soviet',                         'GEAR_ELECTRONICS', 11,    8,     1, 600,  0,  0,  0, 0, 0),
(96,  'AMMO_762X39_SOVIET',     '7.62x39mm Soviet',                         'GEAR_ELECTRONICS', 16,    11,    1, 600,  0,  0,  0, 0, 0),
(97,  'AMMO_556X45_NATO',       '5.56x45mm NATO',                           'GEAR_ELECTRONICS', 12,    9,     1, 600,  0,  0,  0, 0, 0),
(98,  'AMMO_762X51_NATO',       '7.62x51mm NATO',                           'GEAR_ELECTRONICS', 24,    16,    1, 400,  0,  0,  0, 0, 0),
(99,  'AMMO_PG7V_ROCKET',       'PG-7V Rocket',                             'HEAVY_THROWABLE',  2200,  3500,  1, 10,   0,  0,  0, 0, 0),
(100, 'AMMO_FIM92_MISSILE',     'FIM-92 Missile',                           'HEAVY_THROWABLE',  3000,  4500,  1, 10,   0,  0,  0, 0, 0),
(101, 'AMMO_NAPALM_FUEL_CAN',   'Napalm Fuel Can',                          'HEAVY_THROWABLE',  100,   100,   1, 500,  0,  0,  0, 0, 0),

-- -----------------------------------------------------------------------------
--  B. New Firearm: AK-74 Assault Rifle (ID 102, chambered in 5.45x39mm Soviet)
-- -----------------------------------------------------------------------------
(102, 'WEAPON_AK74',            'AK-74 Assault Rifle',                      'FIREARM',          3600,  4200,  0, 1,    30, 11, 0, 0, 0),

-- -----------------------------------------------------------------------------
--  C. Weapon Maintenance & Detachable Tactical Modifications (ID 103..109)
-- -----------------------------------------------------------------------------
(103, 'TOOL_WEAPON_OIL',        'Weapon Oil',                               'GEAR_ELECTRONICS', 250,   250,   1, 20,   0,  0,  0, 0, 1),
(104, 'MOD_SUPPRESSOR',         'Suppressor (9mm / 5.45 / 5.56 / 7.62)',    'GEAR_ELECTRONICS', 450,   350,   0, 1,    0,  0,  0, 0, 1),
(105, 'MOD_OPTICAL_SCOPE_4X',   '4x ACOG / PSO-1 Optical Scope',            'GEAR_ELECTRONICS', 600,   500,   0, 1,    0,  0,  0, 0, 1),
(106, 'MOD_TACTICAL_STOCK',     'Tactical Stock',                           'GEAR_ELECTRONICS', 550,   600,   0, 1,    0,  0,  0, 0, 0),
(107, 'MOD_VERTICAL_FOREGRIP',  'Vertical Foregrip',                        'GEAR_ELECTRONICS', 250,   200,   0, 1,    0,  0,  0, 0, 1),
(108, 'MOD_EXTENDED_MAG_45',    'Extended 45-Rnd Magazine',                 'GEAR_ELECTRONICS', 400,   350,   0, 1,    0,  0,  0, 0, 1),
(109, 'MOD_TACTICAL_SLING',     'Tactical Sling',                           'GEAR_ELECTRONICS', 300,   250,   0, 1,    0,  0,  0, 0, 1),

-- -----------------------------------------------------------------------------
--  D. Multi-Class Body Armor, Ballistic Helmet & Ceramic Plate (ID 110..114)
-- -----------------------------------------------------------------------------
(110, 'GEAR_ARMOR_CLASS_II',    'Concealed Kevlar Vest (Class II)',         'GEAR_ELECTRONICS', 2200,  2500,  0, 1,    0,  0,  0, 0, 1),
(111, 'GEAR_ARMOR_CLASS_IIIA',  'Tactical Plate Carrier (Class IIIA)',      'GEAR_ELECTRONICS', 5500,  6500,  0, 1,    0,  0,  0, 0, 0),
(112, 'GEAR_ARMOR_CLASS_IV',    'Heavy Ceramic Armor (Class IV)',           'GEAR_ELECTRONICS', 11500, 12000, 0, 1,    0,  0,  0, 0, 0),
(113, 'GEAR_BALLISTIC_HELMET',  'Ballistic Helmet',                         'GEAR_ELECTRONICS', 2000,  3000,  0, 1,    0,  0,  0, 0, 0),
(114, 'INT_CERAMIC_PLATE',      'Ceramic Armor Plate',                      'INTERMEDIATE',     1500,  1000,  1, 500,  0,  0,  0, 0, 0)
ON DUPLICATE KEY UPDATE
    `code_name`           = VALUES(`code_name`),
    `display_name`        = VALUES(`display_name`),
    `category`            = VALUES(`category`),
    `base_weight_g`       = VALUES(`base_weight_g`),
    `base_volume_ml`      = VALUES(`base_volume_ml`),
    `is_stackable`        = VALUES(`is_stackable`),
    `max_stack`           = VALUES(`max_stack`),
    `gta_weapon_id`       = VALUES(`gta_weapon_id`),
    `ammo_unit_weight_g`  = VALUES(`ammo_unit_weight_g`),
    `inner_max_weight_g`  = VALUES(`inner_max_weight_g`),
    `inner_max_volume_ml` = VALUES(`inner_max_volume_ml`),
    `can_layer2`          = VALUES(`can_layer2`);

-- =============================================================================
--  2. CRAFTING RECIPES FOR AMMO, AK-74, ATTACHMENTS & ARMOR (`craft_recipes`, ID 70..92)
-- =============================================================================

INSERT INTO `craft_recipes` (
    `id`, `output_item_id`, `output_amount`, `station_type`,
    `required_skill`, `min_skill_level`, `craft_time_sec`
) VALUES
-- Caliber Ammunition & Ordnance Packs (70..79)
(70, 92,  60, 'WORKBENCH_WEAPON',   'gunsmithing', 100, 10), -- 60x 9x19mm Parabellum
(71, 93,  35, 'WORKBENCH_WEAPON',   'gunsmithing', 250, 12), -- 35x .50 Action Express
(72, 94,  24, 'WORKBENCH_WEAPON',   'gunsmithing', 200, 12), -- 24x 12 Gauge Buckshot
(73, 95,  60, 'WORKBENCH_WEAPON',   'gunsmithing', 450, 15), -- 60x 5.45x39mm Soviet
(74, 96,  60, 'WORKBENCH_WEAPON',   'gunsmithing', 500, 16), -- 60x 7.62x39mm Soviet
(75, 97,  60, 'WORKBENCH_WEAPON',   'gunsmithing', 500, 16), -- 60x 5.56x45mm NATO
(76, 98,  30, 'WORKBENCH_WEAPON',   'gunsmithing', 600, 18), -- 30x 7.62x51mm NATO
(77, 99,  1,  'WORKBENCH_WEAPON',   'demolitions', 700, 25), -- 1x PG-7V Rocket
(78, 100, 1,  'FACTORY_ASSEMBLY',   'demolitions', 850, 35), -- 1x FIM-92 Missile
(79, 101, 50, 'WORKBENCH_CHEM',     'chemistry',   300, 15), -- 50x Napalm Fuel Can

-- AK-74 Assault Rifle (80)
(80, 102, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 580, 28), -- 1x AK-74 Assault Rifle

-- Weapon Oil & Tactical Weapon Modifications (81..87)
(81, 103, 2,  'WORKBENCH_CHEM',     'chemistry',   100, 8),  -- 2x Weapon Oil
(82, 104, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 400, 18), -- 1x Suppressor
(83, 105, 1,  'FACTORY_ASSEMBLY',   'gunsmithing', 500, 22), -- 1x 4x ACOG / PSO-1 Optical Scope
(84, 106, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 250, 14), -- 1x Tactical Stock
(85, 107, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 200, 12), -- 1x Vertical Foregrip
(86, 108, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 350, 15), -- 1x Extended 45-Rnd Magazine
(87, 109, 1,  'HAND',               'survivalism', 150, 10), -- 1x Tactical Sling

-- Ceramic Plate, Multi-Class Body Armor & Ballistic Helmet (88..92)
(88, 114, 1,  'FACTORY_METALLURGY', 'metallurgy',  400, 16), -- 1x Ceramic Armor Plate
(89, 110, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 250, 16), -- 1x Concealed Kevlar Vest (Class II)
(90, 111, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 450, 22), -- 1x Tactical Plate Carrier (Class IIIA)
(91, 112, 1,  'FACTORY_ASSEMBLY',   'gunsmithing', 700, 32), -- 1x Heavy Ceramic Armor (Class IV)
(92, 113, 1,  'WORKBENCH_WEAPON',   'gunsmithing', 400, 18)  -- 1x Ballistic Helmet
ON DUPLICATE KEY UPDATE
    `output_item_id`  = VALUES(`output_item_id`),
    `output_amount`   = VALUES(`output_amount`),
    `station_type`    = VALUES(`station_type`),
    `required_skill`  = VALUES(`required_skill`),
    `min_skill_level` = VALUES(`min_skill_level`),
    `craft_time_sec`  = VALUES(`craft_time_sec`);

INSERT INTO `craft_recipe_inputs` (`recipe_id`, `input_item_id`, `input_amount`) VALUES
-- Caliber Ammunition & Ordnance Packs (70..79)
(70, 82, 1), (70, 87, 1),                           -- 60x 9x19mm: 1 Steel Sheet + 1 Smokeless Gunpowder
(71, 82, 1), (71, 87, 2),                           -- 35x .50 AE: 1 Steel Sheet + 2 Smokeless Gunpowder
(72, 82, 1), (72, 86, 1), (72, 87, 1),              -- 24x 12 Gauge: 1 Steel Sheet + 1 Synthetic Plastic + 1 Gunpowder
(73, 82, 1), (73, 87, 2),                           -- 60x 5.45x39mm: 1 Steel Sheet + 2 Smokeless Gunpowder
(74, 82, 2), (74, 87, 2),                           -- 60x 7.62x39mm: 2 Steel Sheets + 2 Smokeless Gunpowder
(75, 82, 1), (75, 87, 2),                           -- 60x 5.56x45mm: 1 Steel Sheet + 2 Smokeless Gunpowder
(76, 82, 2), (76, 87, 2),                           -- 30x 7.62x51mm: 2 Steel Sheets + 2 Smokeless Gunpowder
(77, 82, 2), (77, 87, 3), (77, 81, 1),              -- 1x PG-7V Rocket: 2 Steel Sheets + 3 Gunpowder + 1 Chem Precursors
(78, 82, 3), (78, 87, 4), (78, 86, 1),              -- 1x FIM-92 Missile: 3 Steel Sheets + 4 Gunpowder + 1 Plastic
(79, 90, 2), (79, 81, 1),                           -- 50x Napalm Fuel Can: 2 Refined Fuel + 1 Chem Precursors

-- AK-74 Assault Rifle (80)
(80, 82, 3), (80, 86, 1), (80, 83, 2), (80, 87, 2), -- AK-74: 3 Steel Sheets + 1 Plastic + 2 Springs + 2 Gunpowder

-- Weapon Oil & Tactical Weapon Modifications (81..87)
(81, 76, 1), (81, 81, 1),                           -- 2x Weapon Oil: 1 Crude Oil + 1 Chem Precursors
(82, 82, 1), (82, 83, 1),                           -- Suppressor: 1 Steel Sheet + 1 Springs & Pins
(83, 82, 1), (83, 86, 1), (83, 84, 1),              -- 4x Optical Scope: 1 Steel Sheet + 1 Plastic + 1 Bearings
(84, 86, 1), (84, 83, 1),                           -- Tactical Stock: 1 Plastic + 1 Springs & Pins
(85, 86, 1), (85, 85, 1),                           -- Vertical Foregrip: 1 Plastic + 1 Nails & Fasteners
(86, 82, 1), (86, 83, 1),                           -- Extended 45-Rnd Mag: 1 Steel Sheet + 1 Springs & Pins
(87, 89, 2), (87, 85, 1),                           -- Tactical Sling: 2 Fabric + 1 Nails & Fasteners

-- Ceramic Plate, Multi-Class Body Armor & Ballistic Helmet (88..92)
(88, 77, 2), (88, 81, 1),                           -- Ceramic Armor Plate: 2 Iron Ore + 1 Chem Precursors
(89, 89, 3), (89, 86, 1),                           -- Concealed Kevlar Vest (Class II): 3 Fabric + 1 Plastic
(90, 89, 4), (90, 82, 2), (90, 114, 1),             -- Tactical Plate Carrier (Class IIIA): 4 Fabric + 2 Steel + 1 Ceramic Plate
(91, 89, 4), (91, 82, 3), (91, 114, 3),             -- Heavy Ceramic Armor (Class IV): 4 Fabric + 3 Steel + 3 Ceramic Plates
(92, 89, 2), (92, 82, 1), (92, 86, 1)               -- Ballistic Helmet: 2 Fabric + 1 Steel Sheet + 1 Plastic
ON DUPLICATE KEY UPDATE
    `input_amount` = VALUES(`input_amount`);

-- =============================================================================
--  3. PORT MARKET QUOTES & ENTERPRISE ORDERS FOR PHASE 14 ITEMS
-- =============================================================================

INSERT INTO `port_market_quotes` (
    `port_id`, `item_def_id`, `ref_price_usd`, `current_stock`, `target_stock`, `spread_percent`
) VALUES
(1, 92,  3,    15000, 15000, 0.12), -- LS Port: 9x19mm Parabellum
(1, 94,  6,    8000,  8000,  0.12), -- LS Port: 12 Gauge Buckshot
(1, 97,  5,    12000, 12000, 0.12), -- LS Port: 5.56x45mm NATO
(1, 103, 40,   3000,  3000,  0.12), -- LS Port: Weapon Oil
(1, 110, 420,  1000,  1000,  0.12), -- LS Port: Concealed Kevlar Vest (Class II)
(2, 95,  5,    12000, 12000, 0.12), -- SF Port: 5.45x39mm Soviet
(2, 96,  6,    12000, 12000, 0.12), -- SF Port: 7.62x39mm Soviet
(2, 104, 320,  800,   800,   0.12), -- SF Port: Suppressor
(2, 105, 450,  800,   800,   0.12), -- SF Port: 4x Optical Scope
(2, 114, 140,  3000,  3000,  0.12), -- SF Port: Ceramic Armor Plate
(3, 93,  7,    8000,  8000,  0.12), -- LV Port: .50 Action Express
(3, 98,  9,    8000,  8000,  0.12), -- LV Port: 7.62x51mm NATO
(3, 111, 850,  800,   800,   0.12), -- LV Port: Tactical Plate Carrier (Class IIIA)
(3, 112, 1650, 500,   500,   0.12), -- LV Port: Heavy Ceramic Armor (Class IV)
(3, 113, 380,  1000,  1000,  0.12)  -- LV Port: Ballistic Helmet
ON DUPLICATE KEY UPDATE
    `ref_price_usd` = VALUES(`ref_price_usd`),
    `target_stock`  = VALUES(`target_stock`);

-- =============================================================================
--  4. INITIAL PHYSICAL AMMO, ATTACHMENTS & GRADED ARMOR IN FACTION VAULTS
-- =============================================================================

INSERT INTO `storage_items` (
    `storage_id`, `item_def_id`, `amount`, `durability`, `ammo_count`,
    `nested_storage_id`, `meta_int1`, `meta_int2`, `meta_str`
) VALUES
-- LSPD, SFPD, LVPD, SASD Armories (Storages 2..5)
(2,  92,  1800, 100.0, 0, NULL, 0, 0, 'LSPD_AMMO_9X19'),
(2,  97,  2400, 100.0, 0, NULL, 0, 0, 'LSPD_AMMO_556'),
(2,  94,  600,  100.0, 0, NULL, 0, 0, 'LSPD_AMMO_12G'),
(2,  110, 15,   100.0, 0, NULL, 0, 0, 'LSPD_VEST_CLASS_II'),
(2,  111, 15,   100.0, 0, NULL, 0, 0, 'LSPD_VEST_CLASS_IIIA'),
(2,  113, 15,   100.0, 0, NULL, 0, 0, 'LSPD_BALLISTIC_HELMET'),
(2,  103, 30,   100.0, 0, NULL, 0, 0, 'LSPD_WEAPON_OIL'),

(3,  92,  1800, 100.0, 0, NULL, 0, 0, 'SFPD_AMMO_9X19'),
(3,  97,  2400, 100.0, 0, NULL, 0, 0, 'SFPD_AMMO_556'),
(3,  111, 15,   100.0, 0, NULL, 0, 0, 'SFPD_VEST_CLASS_IIIA'),
(3,  113, 15,   100.0, 0, NULL, 0, 0, 'SFPD_BALLISTIC_HELMET'),

(4,  92,  1800, 100.0, 0, NULL, 0, 0, 'LVPD_AMMO_9X19'),
(4,  97,  2400, 100.0, 0, NULL, 0, 0, 'LVPD_AMMO_556'),
(4,  111, 15,   100.0, 0, NULL, 0, 0, 'LVPD_VEST_CLASS_IIIA'),
(4,  113, 15,   100.0, 0, NULL, 0, 0, 'LVPD_BALLISTIC_HELMET'),

(5,  92,  1500, 100.0, 0, NULL, 0, 0, 'SASD_AMMO_9X19'),
(5,  94,  800,  100.0, 0, NULL, 0, 0, 'SASD_AMMO_12G'),
(5,  98,  600,  100.0, 0, NULL, 0, 0, 'SASD_AMMO_762X51'),
(5,  111, 15,   100.0, 0, NULL, 0, 0, 'SASD_VEST_CLASS_IIIA'),
(5,  113, 15,   100.0, 0, NULL, 0, 0, 'SASD_BALLISTIC_HELMET'),

-- Military Branches, FBI, CIA, PMC (Storages 6..10, 13)
(6,  97,  6000, 100.0, 0, NULL, 0, 0, 'LSA_AMMO_556'),
(6,  98,  2000, 100.0, 0, NULL, 0, 0, 'LSA_AMMO_762X51'),
(6,  112, 20,   100.0, 0, NULL, 0, 0, 'LSA_ARMOR_CLASS_IV'),
(6,  113, 25,   100.0, 0, NULL, 0, 0, 'LSA_BALLISTIC_HELMET'),
(6,  105, 10,   100.0, 0, NULL, 0, 0, 'LSA_ACOG_SCOPES'),

(7,  97,  6000, 100.0, 0, NULL, 0, 0, 'SFA_AMMO_556'),
(7,  112, 20,   100.0, 0, NULL, 0, 0, 'SFA_ARMOR_CLASS_IV'),
(7,  113, 25,   100.0, 0, NULL, 0, 0, 'SFA_BALLISTIC_HELMET'),

(8,  97,  8000, 100.0, 0, NULL, 0, 0, 'LVA_AMMO_556'),
(8,  98,  3000, 100.0, 0, NULL, 0, 0, 'LVA_AMMO_762X51'),
(8,  99,  20,   100.0, 0, NULL, 0, 0, 'LVA_PG7V_ROCKETS'),
(8,  100, 15,   100.0, 0, NULL, 0, 0, 'LVA_FIM92_MISSILES'),
(8,  112, 30,   100.0, 0, NULL, 0, 0, 'LVA_ARMOR_CLASS_IV'),
(8,  113, 30,   100.0, 0, NULL, 0, 0, 'LVA_BALLISTIC_HELMET'),

(9,  92,  3000, 100.0, 0, NULL, 0, 0, 'FBI_AMMO_9X19'),
(9,  97,  3000, 100.0, 0, NULL, 0, 0, 'FBI_AMMO_556'),
(9,  104, 15,   100.0, 0, NULL, 0, 0, 'FBI_SUPPRESSORS'),
(9,  105, 10,   100.0, 0, NULL, 0, 0, 'FBI_OPTICAL_SCOPES'),
(9,  111, 20,   100.0, 0, NULL, 0, 0, 'FBI_VEST_CLASS_IIIA'),
(9,  112, 10,   100.0, 0, NULL, 0, 0, 'FBI_ARMOR_CLASS_IV'),
(9,  113, 20,   100.0, 0, NULL, 0, 0, 'FBI_BALLISTIC_HELMET'),

(10, 92,  2400, 100.0, 0, NULL, 0, 0, 'CIA_AMMO_9X19'),
(10, 95,  2400, 100.0, 0, NULL, 0, 0, 'CIA_AMMO_545X39'),
(10, 102, 10,   100.0, 0, NULL, 0, 900102, 'CIA_AK74_RIFLES'),
(10, 104, 20,   100.0, 0, NULL, 0, 0, 'CIA_SUPPRESSORS'),
(10, 110, 20,   100.0, 0, NULL, 0, 0, 'CIA_CONCEALED_KEVLAR'),

(13, 97,  4000, 100.0, 0, NULL, 0, 0, 'PMC_AMMO_556'),
(13, 95,  2400, 100.0, 0, NULL, 0, 0, 'PMC_AMMO_545'),
(13, 102, 10,   100.0, 0, NULL, 0, 930102, 'PMC_AK74_RIFLES'),
(13, 111, 20,   100.0, 0, NULL, 0, 0, 'PMC_VEST_CLASS_IIIA'),
(13, 112, 15,   100.0, 0, NULL, 0, 0, 'PMC_ARMOR_CLASS_IV'),
(13, 113, 20,   100.0, 0, NULL, 0, 0, 'PMC_BALLISTIC_HELMET');

SET FOREIGN_KEY_CHECKS = 1;
