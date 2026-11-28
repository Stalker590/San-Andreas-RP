# SAN ANDREAS RP — Technical Architecture & System Specification (`TECH_CONTEXT.MD`)

**Document Version:** 1.2.0  
**Platform:** open.mp Server v1.6.7+ (Linux x86/x64 Native Thin Game Server Node for Realm `sa_main`)  
**Distributed Core Engine:** `~/IT/Projects/sarpEngine` (C++20 + Drogon + PostgreSQL 16 + Nginx API Gateway on external Docker network `sarp_core_net`)  
**Primary Development Language:** Pawn (`qawno` compiler with `-O2 -d1` optimization) + C++20 Bridge Component (`components/sarp_bridge/` with `libcurl` + `nlohmann::json`)  
**User Interface Language:** English (`Windows-1251 / CP1251` encoding for Pawn client strings with automatic `CP1251 <-> UTF-8` bridge transcoding; players retain full freedom to communicate in IC/OOC chats in any language)  
**DBMS:** PostgreSQL 16 (`sarp-postgres` in `sarpEngine`, `UTF-8`, `JSONB`, `FOR UPDATE` row locking) + Strangler Fig MySQL/MariaDB compatibility layer  
**Architectural Style:** Distributed Game-Agnostic Core (`sarpEngine`) + Event-Driven `open.mp` Game Server Adapter (`y_hooks`), strict state encapsulation, and a Server-Authoritative execution model.

---

## 1. System Architecture and Technology Stack

### 1.1. Core Server Configuration (`config.json` and C++ Components)
The server runs as a single-threaded game loop (`main thread` for Pawn gameplay logic) paired with multi-threaded C++ components for network I/O and database operations:

1. **`omp-server` (Core Engine v1.6.7+):** Manages world entities, player and vehicle synchronization, native callbacks, and custom client models (`models/`).
2. **`mysql` (BlueG R41-4+):** Asynchronous SQL query execution (`mysql_tquery`, `mysql_pquery`) across a background pool of 12 worker threads. Blocking queries (`mysql_query`) are **strictly forbidden** during active gameplay sessions (permitted only inside `OnGameModeInit` when loading static reference tables). Upon initializing the connection, the client character set must be set via `mysql_set_charset(gMySQL, "cp1251")`.
3. **`streamer` (Incognito Streamer v2.9.6+):** Dynamic streaming of objects, pickups, 3D text labels, and spherical/polygonal zones (`DynamicArea`) for mines, ports, border checkpoints, crime scenes, and dropped world items.
4. **`Pawn.CMD`:** High-speed hash-table command processor supporting access flags and command aliases (`alias`).
5. **`Pawn.RakNet`:** Network-level interception and validation of raw packets (`RPC` and `Packet`) providing anti-cheat protection against weapon/ammo spawning, teleportation, vehicle speed spoofing, and fake bullet packets.
6. **`Pawn.Regex`:** Input validation (RP names in `First_Last` format, phone numbers, SSN strings).
7. **`bcrypt`:** Asynchronous password hashing (cost factor = `12`).
8. **`YSI-Includes` (`y_hooks`, `y_iterate`, `y_timers`, `y_va`):** Callback decomposition across modular files without monolithic bottlenecks, and $O(1)$ iterator pools replacing `for (new i = 0; i < MAX_PLAYERS; i++)` loops.

### 1.2. Repository Directory Structure (`Server/`)

```text
Server/
├── components/                 # C++ open.mp plugins and components (.so / .dll)
│   └── sarp_bridge/            # C++20 async HTTP bridge (libcurl + nlohmann-json + CP1251<->UTF-8)
├── models/                     # Custom .dff/.txd models (vehicles, skins, items)
├── scriptfiles/                # Local cache files, zone geo-data, backup dumps
│   └── sa_mapping.json         # Local SA-MP code_name -> GTA SA numeric ID mapping registry
├── config.json                 # open.mp configuration (ports, limits, artwork, logging)
├── CONTEXT_OF_PROJECT.md       # Game Design Document (GDD)
├── TECH_CONTEXT.MD             # Technical Architecture & System Specification
├── ROADMAP.md                  # Step-by-step Master Engineering Roadmap
├── AGENTS.MD                   # AI Agent Engineering Playbook and Coding Standards
└── gamemodes/
    ├── main.pwn                # Entry point: library and module include order
    └── modules/
        ├── core/               # Core constants, configuration, DB/Bridge layer, audit logger, anti-cheat
        │   ├── mod_config.pwn
        │   ├── mod_database.pwn
        │   ├── mod_utils.pwn
        │   ├── mod_audit.pwn
        │   ├── mod_bridge.pwn  # Non-blocking sarpEngine bridge & code_name -> GTA SA ID resolvers
        │   └── mod_anticheat.pwn
        ├── entities/           # Core domain entities and data management
        │   ├── mod_account.pwn
        │   ├── mod_character.pwn
        │   ├── mod_roles.pwn
        │   ├── mod_skills.pwn
        │   ├── mod_storage.pwn
        │   ├── mod_items.pwn
        │   ├── mod_vehicles.pwn
        │   └── mod_properties.pwn
        ├── systems/            # Gameplay and business systems
        │   ├── mod_survival.pwn
        │   ├── mod_medical.pwn
        │   ├── mod_weapons.pwn
        │   ├── mod_crafting.pwn
        │   ├── mod_economy.pwn
        │   ├── mod_ports.pwn
        │   ├── mod_logistics.pwn
        │   ├── mod_banking.pwn
        │   ├── mod_organizations.pwn
        │   ├── mod_justice.pwn
        │   ├── mod_forensics.pwn
        │   ├── mod_telecom.pwn
        │   └── mod_admin.pwn       # RBAC core, roles, punishments, and admin action auditing
        └── ui/                 # Text-First User Interface (100% English UI)
            ├── mod_dialogs.pwn
            ├── mod_commands.pwn
            ├── mod_hud.pwn
            ├── mod_main_menu.pwn   # /mm, /help codex, /gps, /settings, and /report queue
            └── mod_admin_panel.pwn # /apanel, /ahelp, /sp-HUD, and multi-level admin dialogs
```

### 1.3. Inter-Module Interaction Rules (Architectural Contracts)
1. **State Encapsulation:** Module data arrays (e.g., `gPlayerData[MAX_PLAYERS][E_PLAYER_DATA]`) are declared as `static stock` inside their owning module. Other modules never access internal arrays directly.
2. **Public API:** Cross-module communication occurs exclusively through public functions prefixed with the module name:
   - `Storage_GiveItem(storage_id, item_def_id, amount, ammo, ...)`
   - `Char_ModifyWantedLevel(playerid, delta, reason[])`
   - `Org_HasPermission(char_id, org_id, E_ORG_PERM:perm)`
3. **Event-Driven Model (`y_hooks`):** Every module subscribes independently to system events (`hook OnPlayerConnect`, `hook OnPlayerDisconnect`, `hook OnPlayerWeaponShot`, `hook OnPlayerKeyStateChange`).
4. **Server Ticks (`y_timers`):**
   - `Tick_Fast (250 ms)`: Anti-cheat checks, equipped weapon state, weapon jamming, vehicle position validation.
   - `Tick_Second (1000 ms)`: Bleeding ticks, pain shock timers, vehicle refueling, crafting/mining progress, active playtime counter (excluding AFK) for `Warrant Decay`.
   - `Tick_Minute (60000 ms)`: Hunger, thirst, encumbrance drain, port market quote recalculation, batched auto-save for modified entities (`dirty flag`), expired forensic evidence cleanup.

---

## 2. Full Relational Database Schema (MySQL / MariaDB)

All tables use the `InnoDB` storage engine, `utf8mb4_unicode_ci` collation, and strict referential integrity (`FOREIGN KEY`). Mass is always stored in **grams (`INT UNSIGNED`)**, volume in **milliliters (`INT UNSIGNED`)**, and money in **whole currency units (`INT` / `BIGINT` — `USD`, `EUR`, `CNY`)** (never in cents or floating-point `FLOAT` values) to eliminate floating-point rounding errors and prevent 32-bit signed cell overflow in Pawn (`> 2.14e9`).

### 2.1. Accounts and Security Sessions

```sql
CREATE TABLE `accounts` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `username` VARCHAR(32) NOT NULL,
    `password_hash` CHAR(60) NOT NULL,
    `email` VARCHAR(128) DEFAULT NULL,
    `admin_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'LEGACY: deprecated numeric level, never used for access control checks',
    `admin_role_id` INT UNSIGNED DEFAULT NULL COMMENT 'Active admin role; NULL = no privileges. Logical FK to admin_roles.id',
    `is_banned` TINYINT(1) NOT NULL DEFAULT 0,
    `ban_reason` VARCHAR(255) DEFAULT NULL,
    `ban_expires_at` DATETIME DEFAULT NULL,
    `reg_ip` VARCHAR(45) NOT NULL,
    `last_ip` VARCHAR(45) NOT NULL,
    `last_hwid` VARCHAR(64) DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `last_login_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_accounts_username` (`username`),
    KEY `idx_accounts_admin_role` (`admin_role_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `account_sessions` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `account_id` INT UNSIGNED NOT NULL,
    `char_id` INT UNSIGNED DEFAULT NULL,
    `ip_address` VARCHAR(45) NOT NULL,
    `hwid_hash` VARCHAR(64) DEFAULT NULL,
    `connected_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `disconnected_at` DATETIME DEFAULT NULL,
    `disconnect_reason` TINYINT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_sessions_account` (`account_id`),
    CONSTRAINT `fk_sessions_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.2. Characters, Skills, and Medical State

```sql
CREATE TABLE `characters` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `account_id` INT UNSIGNED NOT NULL,
    `rp_name` VARCHAR(24) NOT NULL,
    `gender` TINYINT UNSIGNED NOT NULL COMMENT '1=Male, 2=Female',
    `race` TINYINT UNSIGNED NOT NULL,
    `role_id` TINYINT UNSIGNED NOT NULL COMMENT '1..25 (25 starting roles)',
    `level` SMALLINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Character age = 17 + level',
    `exp_seconds` INT UNSIGNED NOT NULL DEFAULT 0,
    `citizenship` ENUM('CITIZEN', 'IMMIGRANT') NOT NULL DEFAULT 'CITIZEN',
    `ssn` CHAR(11) DEFAULT NULL COMMENT 'Format XXX-XX-XXXX, NULL for undocumented immigrants',
    `skin_id` INT UNSIGNED NOT NULL,
    `fighting_style` TINYINT UNSIGNED NOT NULL DEFAULT 4,
    
    -- Physiology and survival
    `hp` FLOAT NOT NULL DEFAULT 100.0,
    `armour` FLOAT NOT NULL DEFAULT 0.0,
    `hunger` FLOAT NOT NULL DEFAULT 100.0,
    `thirst` FLOAT NOT NULL DEFAULT 100.0,
    `stamina` FLOAT NOT NULL DEFAULT 100.0,
    `stress` FLOAT NOT NULL DEFAULT 0.0,
    `addiction_level` FLOAT NOT NULL DEFAULT 0.0,
    `last_drug_at` INT UNSIGNED NOT NULL DEFAULT 0,
    
    -- Legal and criminal status
    `wanted_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Scale 0..100',
    `active_play_seconds` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Counter for Warrant Decay (3600s = -1 wanted level)',
    `jail_seconds_left` INT UNSIGNED NOT NULL DEFAULT 0,
    `jail_type` ENUM('NONE', 'KPZ', 'STATE_PRISON', 'FEDERAL_SUPERMAX') NOT NULL DEFAULT 'NONE',
    `weapon_license_banned` TINYINT(1) NOT NULL DEFAULT 0,
    `is_ck_dead` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Permanent Death (Character Kill / CK)',
    
    -- Character storages (Two-Layer Inventory System)
    `layer1_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Outer layer (drops into CORPSE_LOOT upon death)',
    `layer2_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Concealed inner layer (retained upon death/respawn)',
    
    -- Finances and organization affiliation
    `org_id` INT UNSIGNED DEFAULT NULL,
    `org_rank_id` INT UNSIGNED DEFAULT NULL,
    `bank_debt_usd` BIGINT UNSIGNED NOT NULL DEFAULT 0,
    
    -- World position
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `pos_a` FLOAT NOT NULL,
    `interior` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_characters_name` (`rp_name`),
    UNIQUE KEY `uk_characters_ssn` (`ssn`),
    KEY `idx_characters_account` (`account_id`),
    CONSTRAINT `fk_characters_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Wide skill table (0..1000 scale) for O(1) single-row loading
CREATE TABLE `character_skills` (
    `char_id` INT UNSIGNED NOT NULL,
    -- Weapon skills
    `melee_blunt` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `melee_bladed` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `heavy_tools` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `pistol` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `pistol_silenced` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `desert_eagle` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `shotgun` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `sawnoff_shotgun` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `spas12_shotgun` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `micro_uzi` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `tec9_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `mp5` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `ak47` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `m4` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `country_rifle` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `sniper_rifle` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `heavy_ordnance` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `throwables` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    -- Physical and vehicle skills
    `stamina` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `muscle` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `driving_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `bike_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `cycling_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `flying_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `lung_capacity` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    -- Criminal skills
    `lockpicking` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `hotwiring` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `safe_cracking` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `pickpocketing` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `demolitions` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `stealth` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    -- Crafting and industrial skills
    `mechanics` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `gunsmithing` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `chemistry` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `mining_logging` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `metallurgy` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    -- Medical and survival skills
    `first_aid` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `surgery` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `survivalism` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `forensics` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `charisma_barter` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`char_id`),
    CONSTRAINT `fk_skills_char` FOREIGN KEY (`char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Detailed body-part trauma state
CREATE TABLE `character_injuries` (
    `char_id` INT UNSIGNED NOT NULL,
    `head_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `torso_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `left_arm_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `right_arm_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `left_leg_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `right_leg_hp` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `bleeding_type` ENUM('NONE', 'VENOUS', 'ARTERIAL') NOT NULL DEFAULT 'NONE',
    `arterial_timer_sec` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `pain_shock` TINYINT(1) NOT NULL DEFAULT 0,
    `fracture_flags` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Bitmask: 1=L_Arm, 2=R_Arm, 4=L_Leg, 8=R_Leg, 16=Ribs',
    PRIMARY KEY (`char_id`),
    CONSTRAINT `fk_injuries_char` FOREIGN KEY (`char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.3. Universal Architecture of Items, Storages, and Crafting

```sql
-- Static item definitions registry (91+ records, cached in RAM on server startup)
CREATE TABLE `item_definitions` (
    `id` SMALLINT UNSIGNED NOT NULL,
    `code_name` VARCHAR(48) NOT NULL,
    `display_name` VARCHAR(64) NOT NULL COMMENT 'English display name for UI',
    `category` ENUM('RAW', 'INTERMEDIATE', 'MELEE', 'FIREARM', 'HEAVY_THROWABLE', 'GEAR_ELECTRONICS', 'MEDICAL_FOOD', 'ILLEGAL', 'DOCUMENT_CURRENCY') NOT NULL,
    `base_weight_g` INT UNSIGNED NOT NULL COMMENT 'Base mass of 1 unit in grams',
    `base_volume_ml` INT UNSIGNED NOT NULL COMMENT 'Base volume of 1 unit in milliliters',
    `is_stackable` TINYINT(1) NOT NULL DEFAULT 1,
    `max_stack` INT UNSIGNED NOT NULL DEFAULT 1000,
    `gta_weapon_id` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0 if not a native GTA SA weapon',
    `ammo_unit_weight_g` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Mass of 1 loaded cartridge in grams (e.g. 12g for 5.56)',
    `inner_max_weight_g` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'If > 0, item is a portable container (backpack/duffle bag)',
    `inner_max_volume_ml` INT UNSIGNED NOT NULL DEFAULT 0,
    `can_layer2` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = allowed to be stored in concealed Layer 2',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_item_code` (`code_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Polymorphic Storage entity (pockets, trunks, tankers, vaults, corpses, buried stashes)
CREATE TABLE `storages` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `storage_type` ENUM(
        'PLAYER_LAYER1', 'PLAYER_LAYER2',
        'VEHICLE_GLOVEBOX', 'VEHICLE_TRUNK',
        'PROPERTY_STASH', 'ORG_VAULT',
        'ENTERPRISE_WAREHOUSE', 'NESTED_BAG',
        'WORLD_DROP', 'CORPSE_LOOT'
    ) NOT NULL,
    `owner_id` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Owner ID depending on storage_type',
    `max_weight_g` BIGINT UNSIGNED NOT NULL,
    `max_volume_ml` BIGINT UNSIGNED NOT NULL,
    `is_locked` TINYINT(1) NOT NULL DEFAULT 0,
    `lock_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0..5 lockpicking difficulty',
    `pos_x` FLOAT DEFAULT NULL,
    `pos_y` FLOAT DEFAULT NULL,
    `pos_z` FLOAT DEFAULT NULL,
    `interior` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL DEFAULT 0,
    `expires_at` DATETIME DEFAULT NULL COMMENT 'TTL for corpses and dropped world items',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_storage_owner` (`storage_type`, `owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Item instances inside storages
CREATE TABLE `storage_items` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `storage_id` BIGINT UNSIGNED NOT NULL,
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `amount` INT UNSIGNED NOT NULL DEFAULT 1,
    `durability` FLOAT NOT NULL DEFAULT 100.0 COMMENT '0.0..100.0 wear condition',
    `ammo_count` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Number of cartridges loaded inside the weapon',
    `nested_storage_id` BIGINT UNSIGNED DEFAULT NULL COMMENT 'Reference to internal storage of a backpack/bag',
    `meta_int1` BIGINT DEFAULT 0 COMMENT 'E.g. vehicle/property ID for keys, bank account ID, skin ID, or dirty cash flag',
    `meta_int2` BIGINT DEFAULT 0 COMMENT 'E.g. weapon serial number, currency code (1=USD, 2=EUR, 3=CNY), or clothing state',
    `meta_str` VARCHAR(64) DEFAULT NULL COMMENT 'E.g. SSN on passport, phone number on SIM card',
    PRIMARY KEY (`id`),
    KEY `idx_sitems_storage` (`storage_id`),
    CONSTRAINT `fk_sitems_storage` FOREIGN KEY (`storage_id`) REFERENCES `storages` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sitems_def` FOREIGN KEY (`item_def_id`) REFERENCES `item_definitions` (`id`),
    CONSTRAINT `fk_sitems_nested` FOREIGN KEY (`nested_storage_id`) REFERENCES `storages` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Crafting and industrial refining recipes
CREATE TABLE `craft_recipes` (
    `id` SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `output_item_id` SMALLINT UNSIGNED NOT NULL,
    `output_amount` INT UNSIGNED NOT NULL DEFAULT 1,
    `station_type` ENUM('HAND', 'WORKBENCH_WEAPON', 'WORKBENCH_CHEM', 'FACTORY_REFINERY', 'FACTORY_METALLURGY', 'FACTORY_ASSEMBLY') NOT NULL,
    `required_skill` VARCHAR(32) DEFAULT NULL,
    `min_skill_level` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `craft_time_sec` SMALLINT UNSIGNED NOT NULL DEFAULT 5,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_recipe_out` FOREIGN KEY (`output_item_id`) REFERENCES `item_definitions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `craft_recipe_inputs` (
    `recipe_id` SMALLINT UNSIGNED NOT NULL,
    `input_item_id` SMALLINT UNSIGNED NOT NULL,
    `input_amount` INT UNSIGNED NOT NULL,
    PRIMARY KEY (`recipe_id`, `input_item_id`),
    CONSTRAINT `fk_rinput_recipe` FOREIGN KEY (`recipe_id`) REFERENCES `craft_recipes` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_rinput_item` FOREIGN KEY (`input_item_id`) REFERENCES `item_definitions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.4. Unified Organization Engine (Gangs, Corporations, State Agencies)

```sql
CREATE TABLE `organizations` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(64) NOT NULL,
    `tag` VARCHAR(8) NOT NULL,
    `legal_status` ENUM('UNREGISTERED', 'PRIVATE_CORP', 'STATE_AGENCY') NOT NULL DEFAULT 'UNREGISTERED',
    `is_permanent` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Core permanent faction (21 total), cannot be deleted',
    `charter_flags` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Bitmask of state licenses and statutory powers',
    `vault_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Physical armored treasury vault storage',
    `bank_balance_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Non-cash bank balance in whole USD (CORP/STATE only)',
    `is_bank_frozen` TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Account freeze flag by court/FBI order',
    `radio_freq` INT UNSIGNED NOT NULL DEFAULT 0,
    `hq_x` FLOAT NOT NULL DEFAULT 0.0,
    `hq_y` FLOAT NOT NULL DEFAULT 0.0,
    `hq_z` FLOAT NOT NULL DEFAULT 0.0,
    `vault_x` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Physical vault safe pickup/object X (Phase 13)',
    `vault_y` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Physical vault safe pickup/object Y (Phase 13)',
    `vault_z` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Physical vault safe pickup/object Z (Phase 13)',
    `vault_interior` INT NOT NULL DEFAULT 0,
    `vault_vw` INT NOT NULL DEFAULT 0,
    `armory_x` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Armory equipment requisition marker X (Phase 13)',
    `armory_y` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Armory equipment requisition marker Y (Phase 13)',
    `armory_z` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Armory equipment requisition marker Z (Phase 13)',
    `armory_interior` INT NOT NULL DEFAULT 0,
    `armory_vw` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_org_name` (`name`),
    CONSTRAINT `fk_org_vault` FOREIGN KEY (`vault_storage_id`) REFERENCES `storages` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `organization_ranks` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `org_id` INT UNSIGNED NOT NULL,
    `rank_order` TINYINT UNSIGNED NOT NULL COMMENT '1..20 hierarchy order',
    `title` VARCHAR(48) NOT NULL,
    `salary_usd` INT UNSIGNED NOT NULL DEFAULT 0,
    `permissions_mask` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'RBAC permission matrix bitmask',
    PRIMARY KEY (`id`),
    KEY `idx_ranks_org` (`org_id`),
    CONSTRAINT `fk_ranks_org` FOREIGN KEY (`org_id`) REFERENCES `organizations` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.5. Zero-Faucet Economy, Enterprises, Ports, and Logistics

```sql
CREATE TABLE `enterprises` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(64) NOT NULL,
    `enterprise_type` ENUM('MINE_ORE', 'OIL_RIG', 'SAWMILL', 'FARM', 'REFINERY', 'METALLURGY', 'FACTORY', 'RETAIL_SHOP', 'GAS_STATION', 'CHOP_SHOP') NOT NULL,
    `ownership` ENUM('STATE', 'PRIVATE', 'UNOWNED') NOT NULL DEFAULT 'UNOWNED',
    `owner_char_id` INT UNSIGNED DEFAULT NULL,
    `owner_org_id` INT UNSIGNED DEFAULT NULL,
    `warehouse_storage_id` BIGINT UNSIGNED NOT NULL,
    `reserve_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Enterprise working capital reserve in whole USD',
    `wage_per_kg_usd` INT UNSIGNED NOT NULL DEFAULT 5,
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `auction_price_usd` BIGINT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_ent_storage` FOREIGN KEY (`warehouse_storage_id`) REFERENCES `storages` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Enterprise market orders for purchasing raw materials and selling finished goods
CREATE TABLE `enterprise_market_orders` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `enterprise_id` INT UNSIGNED NOT NULL,
    `order_type` ENUM('BUY_RAW', 'SELL_PRODUCT') NOT NULL,
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `price_per_unit_usd` INT UNSIGNED NOT NULL,
    `target_amount` INT UNSIGNED NOT NULL,
    `fulfilled_amount` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`),
    KEY `idx_orders_ent` (`enterprise_id`),
    CONSTRAINT `fk_orders_ent` FOREIGN KEY (`enterprise_id`) REFERENCES `enterprises` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_orders_item` FOREIGN KEY (`item_def_id`) REFERENCES `item_definitions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Global Trade Hubs (Ports of LS, SF, LV)
CREATE TABLE `port_market_quotes` (
    `port_id` TINYINT UNSIGNED NOT NULL COMMENT '1=LS Port, 2=SF Port, 3=LV Rail/Air Hub',
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `ref_price_usd` INT UNSIGNED NOT NULL COMMENT 'Reference price in whole USD',
    `current_stock` BIGINT UNSIGNED NOT NULL DEFAULT 10000,
    `target_stock` BIGINT UNSIGNED NOT NULL DEFAULT 10000,
    `spread_percent` FLOAT NOT NULL DEFAULT 0.12 COMMENT '12% buy/sell spread',
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`port_id`, `item_def_id`),
    CONSTRAINT `fk_port_item` FOREIGN KEY (`item_def_id`) REFERENCES `item_definitions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Freight hauling contracts for truckers
CREATE TABLE `logistics_contracts` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `source_ent_id` INT UNSIGNED NOT NULL,
    `dest_type` ENUM('ENTERPRISE', 'PORT') NOT NULL,
    `dest_id` INT UNSIGNED NOT NULL,
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `amount` INT UNSIGNED NOT NULL,
    `total_weight_g` BIGINT UNSIGNED NOT NULL,
    `trucker_char_id` INT UNSIGNED DEFAULT NULL,
    `status` ENUM('OPEN', 'IN_TRANSIT', 'COMPLETED', 'HIJACKED') NOT NULL DEFAULT 'OPEN',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.6. Vehicles, Properties, Banks, Telecom, and Forensics

```sql
CREATE TABLE `vehicles` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `model_id` INT UNSIGNED NOT NULL,
    `vin` CHAR(17) NOT NULL,
    `plate` VARCHAR(12) NOT NULL,
    `owner_type` ENUM('CHARACTER', 'ORGANIZATION', 'STATE_FLEET') NOT NULL,
    `owner_id` INT UNSIGNED NOT NULL,
    `fuel_type` ENUM('REGULAR', 'DIESEL', 'JET_FUEL') NOT NULL DEFAULT 'REGULAR',
    `fuel_ml` INT UNSIGNED NOT NULL DEFAULT 50000,
    `max_fuel_ml` INT UNSIGNED NOT NULL DEFAULT 60000,
    `engine_hp` FLOAT NOT NULL DEFAULT 1000.0,
    `body_hp` FLOAT NOT NULL DEFAULT 1000.0,
    `panels_dmg` INT NOT NULL DEFAULT 0,
    `doors_dmg` INT NOT NULL DEFAULT 0,
    `lights_dmg` INT NOT NULL DEFAULT 0,
    `tires_dmg` INT NOT NULL DEFAULT 0,
    `mileage_meters` BIGINT UNSIGNED NOT NULL DEFAULT 0,
    `glovebox_storage_id` BIGINT UNSIGNED NOT NULL,
    `trunk_storage_id` BIGINT UNSIGNED NOT NULL,
    `color1` SMALLINT NOT NULL DEFAULT 1,
    `color2` SMALLINT NOT NULL DEFAULT 1,
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `pos_a` FLOAT NOT NULL,
    `garage_property_id` INT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_veh_vin` (`vin`),
    CONSTRAINT `fk_veh_glovebox` FOREIGN KEY (`glovebox_storage_id`) REFERENCES `storages` (`id`),
    CONSTRAINT `fk_veh_trunk` FOREIGN KEY (`trunk_storage_id`) REFERENCES `storages` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `properties` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(64) NOT NULL DEFAULT 'Property' COMMENT 'Custom property title or address (Phase 13)',
    `prop_type` ENUM('TRAILER', 'APARTMENT', 'HOUSE', 'MANSION', 'COMMERCIAL', 'WAREHOUSE', 'GARAGE', 'ORG_HQ') NOT NULL,
    `ownership` ENUM('STATE_FOR_SALE', 'STATE_FOR_RENT', 'PRIVATE', 'ORG_OWNED') NOT NULL DEFAULT 'STATE_FOR_SALE',
    `owner_char_id` INT UNSIGNED DEFAULT NULL,
    `owner_org_id` INT UNSIGNED DEFAULT NULL,
    `preset_id` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1..22+ index in gInteriorPresets (Phase 13)',
    `purchase_price_usd` BIGINT UNSIGNED NOT NULL,
    `rent_per_day_usd` INT UNSIGNED NOT NULL DEFAULT 0,
    `utility_debt_usd` INT UNSIGNED NOT NULL DEFAULT 0,
    `utilities_active` TINYINT(1) NOT NULL DEFAULT 1,
    `lock_level` TINYINT UNSIGNED NOT NULL DEFAULT 1,
    `is_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `storage_id` BIGINT UNSIGNED NOT NULL,
    `garage_capacity` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `ext_x` FLOAT NOT NULL,
    `ext_y` FLOAT NOT NULL,
    `ext_z` FLOAT NOT NULL,
    `int_x` FLOAT NOT NULL,
    `int_y` FLOAT NOT NULL,
    `int_z` FLOAT NOT NULL,
    `interior_id` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL COMMENT 'Isolated instance virtual world = 10000 + property_db_id',
    `garage_x` FLOAT NOT NULL DEFAULT 0.0,
    `garage_y` FLOAT NOT NULL DEFAULT 0.0,
    `garage_z` FLOAT NOT NULL DEFAULT 0.0,
    `garage_a` FLOAT NOT NULL DEFAULT 0.0,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_prop_storage` FOREIGN KEY (`storage_id`) REFERENCES `storages` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `bank_accounts` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `iban` VARCHAR(20) NOT NULL,
    `owner_char_id` INT UNSIGNED NOT NULL,
    `balance_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Account balance in whole USD',
    `is_frozen` TINYINT(1) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_bank_iban` (`iban`),
    CONSTRAINT `fk_bank_char` FOREIGN KEY (`owner_char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `telecom_sims` (
    `phone_number` VARCHAR(12) NOT NULL,
    `sim_item_id` BIGINT UNSIGNED NOT NULL,
    `registered_ssn` CHAR(11) DEFAULT NULL COMMENT 'NULL for anonymous Burner SIM cards',
    `is_wiretapped` TINYINT(1) NOT NULL DEFAULT 0,
    `wiretap_org_id` INT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`phone_number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `forensic_evidence` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `evidence_type` ENUM('BULLET_CASING', 'BLOOD_DNA', 'BROKEN_GLASS', 'LOCKPICK_SCRATCH', 'FINGERPRINT') NOT NULL,
    `suspect_char_id` INT UNSIGNED DEFAULT NULL,
    `weapon_serial` BIGINT DEFAULT NULL,
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `interior` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL DEFAULT 0,
    `expires_at` DATETIME NOT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_evidence_expires` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `audit_logs` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `actor_char_id` INT UNSIGNED DEFAULT NULL,
    `admin_account_id` INT UNSIGNED DEFAULT NULL COMMENT 'Admin account ID (for ADMIN_* actions)',
    `target_account_id` INT UNSIGNED DEFAULT NULL COMMENT 'Target account ID',
    `target_char_id` INT UNSIGNED DEFAULT NULL COMMENT 'Target character ID',
    `action_type` VARCHAR(32) NOT NULL COMMENT 'ITEM_MOVE, CASH_TRANSFER, CRAFT, PORT_EXPORT, ADMIN_CMD, ADMIN_BAN, ADMIN_GIVE_ITEM, ADMIN_ROLE_CHANGE',
    `source_entity` VARCHAR(48) NOT NULL,
    `target_entity` VARCHAR(48) NOT NULL,
    `item_def_id` SMALLINT UNSIGNED DEFAULT NULL,
    `amount` BIGINT NOT NULL,
    `details` VARCHAR(255) DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_audit_actor` (`actor_char_id`),
    KEY `idx_audit_admin` (`admin_account_id`),
    KEY `idx_audit_target` (`target_account_id`, `target_char_id`),
    KEY `idx_audit_time` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.7. Dynamic Administrative System, RBAC Ranks, and Punishments (Phase 10)

The foundational set of 22 tables is preserved; migration `sql/003_admin_rbac.sql` (Phase 10) extends `accounts` (`admin_role_id` column) and `audit_logs` (admin and target columns) in a backward-compatible manner and adds the administrative contour: `admin_roles`, `admin_role_permissions`, and `admin_punishments`. The `accounts.admin_level` column remains strictly for legacy compatibility and **never participates** in access control checks.

```sql
-- Dynamic administrative roles. By default, only Root Administrator is seeded (level = 100, is_root = 1)
CREATE TABLE `admin_roles` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(48) NOT NULL COMMENT 'English role title for UI',
    `level` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1..99 for custom roles; 100 for Root. Used for sorting/display only',
    `is_root` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Root Administrator, full RBAC bypass',
    `is_system` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = system role, cannot be deleted',
    `permissions_mask` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Fast permission bitmask cache',
    `chat_color_hex` CHAR(6) NOT NULL DEFAULT 'FFFFFF' COMMENT 'Name color in admin chat',
    `created_by_account_id` INT UNSIGNED DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_admin_roles_name` (`name`),
    KEY `idx_admin_roles_root` (`is_root`),
    CONSTRAINT `fk_admin_roles_creator` FOREIGN KEY (`created_by_account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Granular string-based role permissions: one row = one permission_key
CREATE TABLE `admin_role_permissions` (
    `role_id` INT UNSIGNED NOT NULL,
    `permission_key` VARCHAR(48) NOT NULL COMMENT 'ADMIN_PANEL_ACCESS, MANAGE_ADMINS, PLAYER_BAN, INV_GIVE_ITEM, ...',
    `is_allowed` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = allowed, 0 = explicit deny',
    PRIMARY KEY (`role_id`, `permission_key`),
    CONSTRAINT `fk_admin_perm_role` FOREIGN KEY (`role_id`) REFERENCES `admin_roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Administrative punishment log (mute, warn, admin jail / demorgan, temporary/permanent ban)
CREATE TABLE `admin_punishments` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `target_account_id` INT UNSIGNED NOT NULL,
    `target_char_id` INT UNSIGNED DEFAULT NULL,
    `admin_account_id` INT UNSIGNED DEFAULT NULL,
    `punishment_type` ENUM('MUTE', 'WARN', 'DEMORGAN', 'BAN_TEMP', 'BAN_PERM') NOT NULL,
    `reason` VARCHAR(255) NOT NULL,
    `issued_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `expires_at` DATETIME DEFAULT NULL COMMENT 'NULL for permanent punishments',
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `revoked_by_account_id` INT UNSIGNED DEFAULT NULL,
    `revoked_at` DATETIME DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_punish_target` (`target_account_id`, `is_active`),
    KEY `idx_punish_expires` (`expires_at`),
    CONSTRAINT `fk_punish_target` FOREIGN KEY (`target_account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_punish_admin` FOREIGN KEY (`admin_account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

> **Important:** `accounts.admin_role_id` references `admin_roles.id` logically (without a circular `FOREIGN KEY` constraint during initial table creation). Referential integrity is enforced by the server-side `Admin_AssignRole` API and role existence checks prior to executing `UPDATE accounts SET admin_role_id = ...`.

---

## 3. Detailed Software Module Architecture

### 3.1. Modules `mod_storage` and `mod_items` (Universal Itemization)
This is the central subsystem of the server. All pockets, gloveboxes, trunks, faction vaults, factories, corpses, and buried forest stashes operate through a unified storage pool.

* **In-Memory Data Structures (RAM):**
  * `MAX_ACTIVE_STORAGES = 16384` (streamed/active storages: online players, spawned vehicles, vaults, world drops).
  * `MAX_STORAGE_ITEMS = 131072` (item instance pool indexed via `y_iterate`).
  * `bool:gStorageMutex[MAX_ACTIVE_STORAGES]` — transaction lock flag preventing item duplication when two players attempt to access a trunk or corpse simultaneously.

* **Recursive Weight Calculation Algorithm (`Storage_GetTotalWeight`):**
  Because backpacks and duffle bags are items referencing a `nested_storage_id`, total mass is calculated recursively with a strict nesting cap of `MAX_NESTING_DEPTH = 2`:
  $$W_{\text{storage}}(S) = \sum_{i \in S} \left[ N_i \times W_{\text{base}}(i) + N_{\text{ammo}}(i) \times W_{\text{round}}(i) + W_{\text{nested}}(i) \right]$$
  where $W_{\text{nested}}(i) = W_{\text{storage}}(\text{nested\_id})$ if the item is a container, and $0$ otherwise.

* **Item Transfer Algorithm (`Storage_TransferItem`):**
  1. Validate `src_storage` and `dst_storage` and verify the player's physical distance to both storages ($\le 3.5\text{ m}$).
  2. Check `gStorageMutex[src]` and `gStorageMutex[dst]`. If either is locked, abort (`"This storage is currently being accessed by another player."`).
  3. Acquire mutexes: `gStorageMutex[src] = true; gStorageMutex[dst] = true;`.
  4. If `dst_storage` has type `PLAYER_LAYER2`, verify `ItemDef[item_id][can_layer2] == true`.
  5. Verify mass and volume limits on `dst_storage`:
     $$W_{\text{current}}(\text{dst}) + W_{\text{transfer}} \le W_{\text{max}}(\text{dst}), \quad V_{\text{current}}(\text{dst}) + V_{\text{transfer}} \le V_{\text{max}}(\text{dst})$$
  6. Update RAM state, record the operation in `audit_logs`, and dispatch an atomic SQL transaction batch (`START TRANSACTION; UPDATE/DELETE/INSERT storage_items; COMMIT;`).
  7. Release mutexes.

### 3.1.1. Character Wardrobe and Clothing Outfits
* **Clothing Item:** `ITEM_ID_CLOTHING_OUTFIT` (`item_def_id = 91`, out of the 91+ item definitions in `item_definitions`). `meta_int1` stores the GTA SA skin model ID (`1..311`, excluding `74`), and `meta_int2` stores the equip state: `CLOTHING_STATE_BAG = 0` ("In Bag") or `CLOTHING_STATE_EQUIPPED = 1` ("Equipped").
* **Single Active Outfit:** A character's inventory may hold any number of clothing outfits, but `CLOTHING_STATE_EQUIPPED` is permitted on at most one item at a time. Equipping a new outfit automatically transitions the previously equipped outfit to `CLOTHING_STATE_BAG`.
* **Skin Mirroring:** `characters.skin_id` always reflects the model of the currently equipped outfit. If no outfit is equipped, the server applies the default underwear skin according to the character's gender (`252` for male, `140` for female).
* **Loss of Equipped Outfit:** When an equipped outfit is dropped (`WORLD_DROP`), handed to another player, seized during a search, or deleted, `mod_storage` triggers `OnStorageLostEquippedClothing`. The character module compares `storage_items.id` against `E_CHAR_EQUIPPED_OUTFIT_DB_ID`, immediately unequips the clothing, applies the underwear skin, and persists the update to the database.
* **Asynchronous Load Order:** Layer 1 and Layer 2 storage slots are allocated synchronously in RAM (`Storage_Load`), after which storage headers and items load sequentially from MySQL. Until both inventory layers finish loading (`E_CHAR_INVENTORY_PENDING_LOADS > 0`), the character module does not overwrite `skin_id`, ensuring a delayed DB callback cannot clobber the equipped skin.
* **Respawn:** `OnPlayerSpawn` invokes `Character_SyncInventorySkin`, ensuring that after death and hospital respawn the character wears their currently equipped outfit rather than the starting role template skin.

### 3.2. Module `mod_weapons` (Ammunition-Less Weapon Physics)
* **Integration with GTA SA / open.mp:**
  * Separate "ammo box" or "magazine" items **do not exist** in the database or inventory. A firearm is stored as an `item_def_id` instance (e.g., `M4`) with `ammo_count = 200`.
  * Item mass is dynamic: $W = 3400 + (200 \times 12) = 5800\text{ g}$ ($5.8\text{ kg}$).
  * When equipping a weapon from Layer 1 into the player's hands, the server calls `GivePlayerWeapon(playerid, gta_weapon_id, ammo_count)` and records the authoritative server counter `gPlayerSlotAmmo[playerid][slot] = ammo_count`.
  * **Shot Synchronization (`OnPlayerWeaponShot`):** Every shot decrements `gPlayerSlotAmmo` and reduces the firearm's `durability` by $0.05\% \times (1 - \text{Skill}_{\text{weapon}}/2000)$. If `durability < 30.0`, each shot has a $(30.0 - \text{durability}) \times 0.8\%$ probability of **jamming** (`TogglePlayerControllable` for 1.5 seconds + automatic English `/me` action indicating a jammed bolt).
  * **Commands `/unload` and `/combine`:** Allow players to split or merge loaded ammunition between two identical firearms with immediate recalculation of both items' weights.

### 3.3. Modules `mod_survival` and `mod_roles` (25 Starting Roles, Progression, and Encumbrance)
* **Age and Level Formula:** $\text{Age} = 17 + \text{Level}$. Leveling up occurs every 10 hours of active online gameplay.
* **Maximum Carry Weight Formula ($W_{\text{max}}$ in grams):**
  $$W_{\text{max}} = 25000 + (\text{Skill}_{\text{MUSCLE}} \times 35) + \Delta_{\text{role}}$$
  (For example, at `MUSCLE = 1000` the base limit is $60\text{ kg}$, and for *The Steroid Gym-Bro* role $\Delta_{\text{role}} = +25000\text{ g} \Rightarrow 85\text{ kg}$).
* **Encumbrance Penalties:**
  Load ratio $R = \frac{W_{\text{layer1}}}{W_{\text{max}}}$. When $R > 1.0$:
  * Sprinting is blocked (intercepting `KEY_SPRINT` in `OnPlayerKeyStateChange` with a fatigue animation).
  * Hunger and thirst drain rates are multiplied by $K_{\text{drain}} = 1.0 + 1.5 \times (R - 1.0)$.
  * Weapon recoil and spread increase.
* **25 Starting Roles Engine (`mod_roles`):**
  The configuration for all 25 roles is stored in a constant array `gRoleConfigs[25][E_ROLE_TEMPLATE]`, defining: `citizenship`, `start_cash_usd`, `start_bank_usd`, `start_debt_usd`, `start_wanted`, `spawn_xyz`, starting skill array, starting item array, and perk bitmask (`PERK_NO_POISON`, `PERK_DOUBLE_LAYER2`, `PERK_NO_BIKE_FALL`, `PERK_COP_SENSE`, etc.).

### 3.4. Module `mod_medical` (Trauma, Bleeding, PK, and CK)
* **Incoming Damage Processing (`OnPlayerTakeDamage`):**
  The server evaluates `bodypart` (`3=Torso, 4=Groin, 5=LeftArm, 6=RightArm, 7=LeftLeg, 8=RightLeg, 9=Head`):
  * **Head (`9`):** Damage multiplier $\times 3.5$. Without a helmet, causes instant death or critical knockout.
  * **Limbs (`5..8`):** When a limb's HP drops below $30\%$, a fracture flag (`fracture_flags`) is applied: leg fractures block jumping and sprinting; arm fractures force the equipped firearm to drop onto the ground (`WORLD_DROP`).
  * **Bleeding:** Single-hit damage $> 25\text{ HP}$ inflicts venous bleeding ($-1\text{ HP}$ every 5 seconds, stopped with a `Bandage`). Single-hit damage $> 55\text{ HP}$ inflicts arterial bleeding ($-3\text{ HP}$ every 2 seconds, requiring a `Tourniquet` within 90 seconds followed by stabilization with a `Surgical Kit`, or death occurs).
* **Instant Death (Player Kill / PK):**
  When total `HP <= 0.0`:
  1. At the death coordinates $(X, Y, Z)$, a new `CORPSE_LOOT` storage is created with a spawned corpse actor/object and 3D text label (TTL = 20 minutes).
  2. 100% of items from the player's `PLAYER_LAYER1` are immediately transferred into `CORPSE_LOOT`.
  3. Items in `PLAYER_LAYER2` (passport, bank cards, phone, equipped clothing outfit) **remain** with the player, who is respawned at the hospital.
* **Permanent Death (Character Kill / CK):** Executed by an authorized administrator, judge, or FBI/CIA agent: sets `is_ck_dead = 1`, invalidates bank accounts/licenses, and permanently locks the character on the selection screen.

### 3.5. Modules `mod_economy`, `mod_ports`, and `mod_logistics` (Zero-Faucet Loop)
* **Zero-Faucet Principle:** Not a single dollar or kilogram of raw material is generated out of thin air (apart from the initial `Seed Money` in the State Government treasury).
* **Dynamic Port Pricing (`mod_ports`):**
  Every minute, the port service recalculates prices for each commodity $i$ across the Ports of LS, SF, and LV based on current stock $Q_{\text{curr}}$ relative to target stock $Q_{\text{target}}$:
  $$P_{\text{mid}}(i) = P_{\text{ref}}(i) \times \text{clamp}\left(\frac{Q_{\text{target}}(i)}{Q_{\text{curr}}(i) + 1}, \; 0.35, \; 3.00\right)$$
  Import price (player buying from port) and export price (player selling to port) with a spread of $\delta = 0.12$:
  $$P_{\text{buy}} = \lceil P_{\text{mid}} \times (1 + \delta) \rceil, \quad P_{\text{sell}} = \lfloor P_{\text{mid}} \times (1 - \delta) \rfloor$$
* **Export Revenue Split Formula (`90 / 5 / 5`):**
  When delivering a cargo batch with total export value $V_{\text{total}} = N \times P_{\text{sell}}$ to a port:
  * **Enterprise Owner / State Treasury:** $V_{\text{owner}} = \lfloor V_{\text{total}} \times 0.90 \rfloor$
  * **Trucker (Logistics Payout):** $V_{\text{trucker}} = \lfloor V_{\text{total}} \times 0.05 \rfloor$ (*The Long-Haul Trucker* role receives an additional $+20\%$ bonus paid from the contracting enterprise's reserve).
  * **State Export Tariff (Government Treasury):** $V_{\text{tax}} = V_{\text{total}} - V_{\text{owner}} - V_{\text{trucker}}$ ($\approx 5\%$).

### 3.6. Modules `mod_organizations` and `mod_justice` (Factions, 100-Level Wanted System, and Forensics)
* **Unified Organization Engine:**
  Every organization (from a street gang to the FBI, CIA, or a Private Military Company) is represented by a record in `organizations`. Behavior and statutory powers are governed by `legal_status` and the `charter_flags` bitmask:
  * `FLAG_CAN_BANK` (0x01) — right to hold a non-cash corporate/state bank account.
  * `FLAG_LEGAL_HEAVY_WEAPONS` (0x02) — authorization for heavy assault weaponry (State Agencies + PMCs under government contract).
  * `FLAG_ISSUE_WARRANTS` (0x04) — authority to issue judicial warrants and search Layer 2 inventories.
  * `FLAG_WIRETAP` (0x08) — authority to wiretap phone calls/SMS and scan radio frequencies (FBI/CIA).
  * `FLAG_BORDER_CONTROL` (0x10) — authority to inspect SSN status and vehicle trunks at border checkpoints (ICE/Police).
  * `FLAG_EXTRALEGAL_OPS` (0x20) — sanctioned covert operations outside domestic statutory constraints (CIA).
* **100-Level Wanted Scale and Warrant Decay:**
  * Range: `0..100`. Upon arrest, the prison sentence equals $\text{WantedLevel} \times 3600\text{ seconds}$ (`1 wanted level = 1 real-time online hour`), reducible through penal labor at the prison quarry/sawmill.
  * **Warrant Decay:** In `Tick_Second`, the server verifies that the player is not AFK (`GetTickCount() - gLastPlayerPacketTick[playerid] < 15000`). While active, `active_play_seconds` increments. Once `active_play_seconds >= 3600` and `wanted_level > 0`, the counter resets to `0` and `wanted_level` decreases by `1`.
* **Physical Forensic Evidence (`mod_forensics`):**
  * Firing an unsuppressed weapon spawns a `BULLET_CASING` record at the shooter's position linked to `weapon_serial` (TTL = 45 minutes).
  * Smashing a vehicle window (`/breakwindow`) spawns `BROKEN_GLASS` and `BLOOD_DNA` (if the player is not wearing gloves) at the vehicle's position (TTL = 30 minutes).
  * A failed `/lockpick` attempt spawns `LOCKPICK_SCRATCH` on the door/lock (TTL = 30 minutes).
  * Players with `FORENSICS >= 300` and a `Forensics Kit` (or *The Burned Detective* role perk) see 3D evidence markers and can bag them for ballistic/DNA laboratory matching.

### 3.7. Modules `mod_admin` and `mod_admin_panel` (Dynamic RBAC and Admin Panel, Phase 10)
The administrative subsystem is split across two modules: **`systems/mod_admin.pwn`** (server-side RBAC core, role storage, permission evaluation, punishments, and auditing) and **`ui/mod_admin_panel.pwn`** (multi-level `/apanel` dialogs, `/ahelp`, and the `/sp` spectator HUD). The UI module never mutates world state directly — it only collects parameters and invokes the public `Admin_*` API.

* **In-Memory Data Structures (RAM):**
  * `MAX_ADMIN_ROLES = 64`; `MAX_ADMIN_PERMISSIONS = 64`.
  * `static stock sAdminRoles[MAX_ADMIN_ROLES][E_ADMIN_ROLE];`
  * `static stock sAdminRolePerms[MAX_ADMIN_ROLES][MAX_ADMIN_PERMISSIONS];` (`role_id -> permission_key -> bool` cache).
  * `static stock sPlayerAdminRole[MAX_PLAYERS];` (pool index of the player's role, `-1` = no admin privileges).
  * `static stock sPlayerAdminPermCache[MAX_PLAYERS][MAX_ADMIN_PERMISSIONS];` (recomputed on login, role assignment, and `/apanel` open).
  * `static stock sPlayerSpectateTarget[MAX_PLAYERS];`, `sPlayerApanelPage[MAX_PLAYERS];`, `sPlayerAdminDialogMap[MAX_PLAYERS][MAX_APANEL_ITEMS];` — UI state and `listitem` spoofing protection.
  * Because `permissions_mask` (`BIGINT UNSIGNED`) exceeds a 32-bit signed Pawn cell, it is read via `cache_get_value_name` as a string or split across two 32-bit halves. The authoritative source of truth remains the string keys in `admin_role_permissions`; the bitmask serves strictly as a fast cache.

* **Permission Enumeration (`E_ADMIN_PERM`):** `ADMIN_PERM_PANEL_ACCESS`, `ADMIN_PERM_HELP_ACCESS`, `ADMIN_PERM_MANAGE_ADMINS`, `ADMIN_PERM_MANAGE_ROLES`, `ADMIN_PERM_VIEW_AUDIT`, `ADMIN_PERM_VIEW_ANTICHEAT`, `ADMIN_PERM_PLAYER_TELEPORT`, `ADMIN_PERM_PLAYER_GET_HERE`, `ADMIN_PERM_PLAYER_SPECTATE`, `ADMIN_PERM_PLAYER_FREEZE`, `ADMIN_PERM_PLAYER_SLAP`, `ADMIN_PERM_PLAYER_SET_STATS`, `ADMIN_PERM_PLAYER_SET_SKIN`, `ADMIN_PERM_PLAYER_KICK`, `ADMIN_PERM_PLAYER_BAN`, `ADMIN_PERM_PLAYER_UNBAN`, `ADMIN_PERM_PLAYER_MUTE`, `ADMIN_PERM_PLAYER_WARN`, `ADMIN_PERM_PLAYER_JAIL`, `ADMIN_PERM_PLAYER_SET_WANTED`, `ADMIN_PERM_ORG_SET_LEADER`, `ADMIN_PERM_ORG_SET_MEMBER`, `ADMIN_PERM_ORG_MANAGE_RANKS`, `ADMIN_PERM_CHAR_SET_LEVEL`, `ADMIN_PERM_CHAR_SET_EXP`, `ADMIN_PERM_CHAR_SET_SKILLS`, `ADMIN_PERM_CHAR_SET_LICENSES`, `ADMIN_PERM_CHAR_SET_STATUS`, `ADMIN_PERM_ECON_GIVE_CASH`, `ADMIN_PERM_ECON_SET_BANK`, `ADMIN_PERM_ECON_CLEAR_DEBT`, `ADMIN_PERM_ECON_ISSUE_DEBT`, `ADMIN_PERM_INV_VIEW`, `ADMIN_PERM_INV_GIVE_ITEM`, `ADMIN_PERM_INV_EDIT_ITEM`, `ADMIN_PERM_INV_CLEAR`, `ADMIN_PERM_PROP_GIVE`, `ADMIN_PERM_PROP_REMOVE`, `ADMIN_PERM_PROP_CREATE`, `ADMIN_PERM_PROP_EDIT`, `ADMIN_PERM_VEH_SPAWN`, `ADMIN_PERM_VEH_DELETE`, `ADMIN_PERM_VEH_KEYS`, `ADMIN_PERM_VEH_REFUEL`, `ADMIN_PERM_VEH_REPAIR`, `ADMIN_PERM_VEH_TELEPORT`, `ADMIN_PERM_WORLD_TELEPORT`, `ADMIN_PERM_WORLD_WEATHER`, `ADMIN_PERM_WORLD_TIME`, `ADMIN_PERM_WORLD_ANNOUNCE`, `ADMIN_PERM_SERVER_SAVE`, `ADMIN_PERM_SERVER_RESTART`.

* **Public RBAC API:**
  * `Admin_LoadRoles()` — blocking load of `admin_roles` and `admin_role_permissions` into RAM **exclusively** inside `OnGameModeInit`.
  * `Admin_IsRoot(playerid)` — returns `true` if the account's assigned role has `admin_roles.is_root = 1`.
  * `Admin_HasPermission(playerid, E_ADMIN_PERM:perm)` — single authorization entry point; checks `Admin_IsRoot` first, then the role permission cache.
  * `Admin_GetRoleName(playerid, dest[], size)`, `Admin_GetRoleLevel(playerid)` — used for display and sorting only, never for access checks.
  * `Admin_AssignRole(admin_playerid, target_account_id, role_id)`, `Admin_RemoveRole(admin_playerid, target_account_id)` — staff roster changes guarded by `MANAGE_ADMINS`.
  * `Admin_CreateRole(admin_playerid, name[], level)`, `Admin_DeleteRole(admin_playerid, role_id)`, `Admin_SetRolePermission(admin_playerid, role_id, permission_key[], bool:allowed)` — role management guarded by `MANAGE_ROLES`; the Root role and any role with `is_system = 1` cannot be deleted.
  * `Admin_Punish(admin_playerid, target_account_id, E_PUNISHMENT:type, reason[], duration_sec)` — issues mutes, warns, admin jail sentences, and temporary/permanent bans; writes to `admin_punishments` and `audit_logs`.
  * `Admin_Audit(admin_playerid, target_id, action_type[], details[])` — unified wrapper over `Audit_Log` populating `admin_account_id`, `target_account_id`, `target_char_id`, action type, and parameters.

* **Mandatory Admin Command Execution Pipeline:**
  1. Verify `IsPlayerConnected` and the administrator's active session; verify the administrator is not restrained/incarcerated if the action requires physical freedom.
  2. Call `Admin_HasPermission(playerid, perm)`; if denied, send an English denial notification and log `ADMIN_DENIED` to `audit_logs` (aborting execution).
  3. Validate the target: existence of `target_account_id`/`char_id`, bounds of monetary amounts, quantities, `item_def_id` (`1..91+`), coordinates, and durations.
  4. Execute the mutation via the target domain module's public API (`Storage_GiveItem`, `Char_ModifyWantedLevel`, `Org_SetRank`, `Vehicle_SpawnTemporary`, `Survival_SetHunger`, etc.) without duplicating internal module logic.
  5. Invoke `Admin_Audit(...)` with exact before/after parameters and send confirmation feedback to the administrator.
  6. For offline targets, execute asynchronous `UPDATE`/`INSERT` queries via `mysql_tquery` verifying `gPlayerSessionToken` and ensuring the target account has not been taken over by another session.

* **Root Role and Initial Seeding:** `sql/003_admin_rbac.sql` seeds a single system role: `admin_roles (name = 'Root Administrator', level = 100, is_root = 1, is_system = 1, permissions_mask = 0xFFFFFFFFFFFFFFFF)`. Because `Admin_HasPermission` always returns `true` for Root, individual rows in `admin_role_permissions` are unnecessary for Root. Custom roles are created exclusively via `Admin_CreateRole` and start with zero permissions by default.

* **Punishments and Bans:** Mutes, warns, and admin jail sentences are stored in `admin_punishments`; temporary and permanent bans additionally update `accounts.is_banned`, `ban_reason`, and `ban_expires_at`. Offline bans by username/IP/HWID execute asynchronously and are always logged. Unbanning resets `is_banned = 0`, clears `ban_expires_at`, and marks the active `admin_punishments` record as `is_active = 0`.

* **Spectator Mode `/sp`:** The server stores `sPlayerSpectateTarget[playerid]`, switches the camera (`TogglePlayerSpectating` / `PlayerSpectatePlayer`), and updates the spectator HUD every `Tick_Fast` with the target's name, ID, HP, armour, ping, current vehicle, coordinates, interior, and virtual world. Quick-action buttons in the HUD invoke the same RBAC-validated handlers as `/apanel`. Exiting spectator mode restores the administrator's camera and pre-spectate state.

* **Invariants:** No admin module ever reads or writes `accounts.admin_level` for authorization; all UI strings are 100% English encoded in `Windows-1251`; every privileged operation goes through `Admin_HasPermission` + `Admin_Audit`.

### 3.8. Universal Real Estate Constructor, Interior Presets, Classic House Pickups, and Organization Vault/Armory Points (Phase 13)

* **Universal Property Entity & Classic GTA SA House Pickups (`entities/mod_properties.pwn`):**
  * All residential, commercial, industrial, and faction headquarters buildings (`TRAILER`, `APARTMENT`, `HOUSE`, `MANSION`, `COMMERCIAL`, `WAREHOUSE`, `GARAGE`, `ORG_HQ`) are managed through the unified `properties` entity.
  * Every property renders a classic GTA SA dynamic streamer house pickup at its exterior entrance `(ext_x, ext_y, ext_z)`:
    * **`model 1273` (Green House Pickup):** Displayed when the property is available on the market (`STATE_FOR_SALE` or `STATE_FOR_RENT`).
    * **`model 1272` (Blue/Owned House Pickup):** Displayed when the property is owned by a character (`PRIVATE`) or assigned to an organization (`ORG_OWNED`).
  * Alongside the pickup, a dynamic 3D text label displays the property title, `#ID`, type, ownership status (or price/rent in whole USD), and interaction command (`/property` or `/act`).
  * **Virtual World Isolation:** Every property instance is assigned an isolated `virtual_world = 10000 + property_db_id`, guaranteeing that two properties sharing the same GTA SA interior preset never collide.

* **Built-In GTA SA Interior Presets Registry (`gInteriorPresets`):**
  * `mod_properties.pwn` includes a constant registry of **22+ pre-configured GTA SA Interior Presets** (`gInteriorPresets[MAX_INTERIOR_PRESETS][E_INTERIOR_PRESET]`) storing the preset name, recommended property type, exact interior spawn coordinates `(int_x, int_y, int_z)`, and native `interior_id`:
    * Residential trailers, cheap/medium/luxury apartments and houses, Madd Dogg's Mansion, Colonel Fuhrberger's house, Ryder's / Sweet's houses, commercial storefronts (24/7, office suites), industrial warehouses, 1-to-10 car garages, and dedicated law enforcement / government headquarters interiors (`LSPD Precinct Int 6`, `SFPD Headquarters Int 10`, `LVPD Precinct Int 3`, `FBI / Government Command Int 3`).
  * Selecting a preset in the constructor automatically populates `(int_x, int_y, int_z, interior_id)` without requiring administrators to enter raw coordinates manually.

* **In-Game Admin Property Constructor (`/createprop`, `/editprop`, `/delprop`, `/setpropgarage`):**
  * Guarded by granular RBAC permissions `ADMIN_PERM_PROP_CREATE` and `ADMIN_PERM_PROP_EDIT` in `systems/mod_admin.pwn`.
  * **`/createprop`:** Opens an interactive dialog configurator at the administrator's current exterior position to configure: Custom Name, Property Type (`TRAILER`..`ORG_HQ`), Ownership Mode (`STATE_FOR_SALE`, `STATE_FOR_RENT`, `PRIVATE` character ID, or `ORG_OWNED` organization ID such as `LSPD`), Interior Preset (`1..22+` with a **Live Interior Preview** teleport option), Purchase/Rent Price (USD), Storage Weight (`g`) and Volume (`mL`) limits, Lock Level (`0..5`), Garage Capacity (`0..10`), and Exterior Garage Spawn coordinates (`/setpropgarage`).
  * **`/editprop [property_id?]` & `/delprop [property_id?]`:** Allow live modification of any property's preset, ownership, price, lock level, utilities status, entrance/exit position, or garage spawn point, or full deletion of a property with automatic vehicle release from its garage, immediate MySQL persistence (`sql/005_properties_and_armory.sql`), and mandatory `Admin_Audit` logging.

* **Organization Physical Vault & Armory Requisition Markers (`systems/mod_organizations.pwn`):**
  * Migration `sql/005_properties_and_armory.sql` extends `organizations` with dedicated coordinates and world/interior IDs for each faction's **Physical Vault Safe Pickup** (`vault_x`, `vault_y`, `vault_z`, `vault_interior`, `vault_vw`) and **Armory Equipment Marker** (`armory_x`, `armory_y`, `armory_z`, `armory_interior`, `armory_vw`).
  * **`/orgsetpoint [vault|armory]` (and `/org` menu integration):** Restricted by the rank RBAC permission `ORG_PERM_MANAGE_POINTS` (or faction leader / admin override), allowing leadership to place or relocate their physical vault safe object/pickup (`model 2332` / `1274`) and armory locker pickup (`model 1242` / `355`) inside their headquarters or any `ORG_OWNED` property.
  * **Zero-Faucet Armory Requisition (`/armory` or `/act` at Armory Marker):** Interacting with the Armory Marker opens a structured requisition dialog (`DIALOG_ORG_ARMORY_MAIN`) where members with `ORG_PERM_ARMORY` draw firearms (with loaded ammunition), heavy body armor (`ID 40`), walkie-talkies (`ID 53`), steel handcuffs (`ID 44`), pepper spray/tasers (`ID 34` / `ID 3`), first aid kits (`ID 56`), bandages (`ID 58`), and tourniquets (`ID 59`) **strictly out of the organization's physical `vault_storage_id`** via `Storage_TransferItem` (enforcing `gStorageMutex`, rank access checks, and `Audit_Log` recording with zero items conjured out of thin air).

### 3.9. Decoupled Caliber Ammunition, Tactical Weapon Modifications, Multi-Class Body Armor, and Mass-Scaled Explosives (Phase 14)

* **Physical Caliber Ammunition & Migration (`sql/006_ballistics_ammo_armor.sql`, `entities/mod_items.pwn`, `systems/mod_weapons.pwn`):**
  * Extends `item_definitions` (`item_def_id` `92..114`, `TOTAL_SEED_ITEM_DEFS = 114`) with 10 physical ammunition & ordnance types (`9x19mm Parabellum` 8g, `.50 Action Express` 20g, `12 Gauge Buckshot` 45g, `5.45x39mm Soviet` 11g, `7.62x39mm Soviet` 16g, `5.56x45mm NATO` 12g, `7.62x51mm NATO` 24g, `PG-7V Rocket` 2200g, `FIM-92 Missile` 3000g, `Napalm Fuel Can` 100g), the `AK-74 Assault Rifle` (`ID 102`, chambered in `5.45x39mm Soviet`), `Weapon Oil` (`ID 103`), 6 detachable weapon modifications (`ID 104..109`), 3 graded body armor classes (`ID 110..112`), `Ballistic Helmet` (`ID 113`), and `Ceramic Armor Plate` (`ID 114`).
  * `Character_SyncLayer1Weapons` and `Weapons_MigrateLegacyAmmoInStorage` automatically convert any legacy `ammo_count` on firearm rows into physical caliber stacks in `PLAYER_LAYER1`, sum matching caliber rounds (`Weapons_CountCaliberAmmo`), and call `GivePlayerWeapon`.
  * In `OnPlayerWeaponShot`, each shot consumes 1 physical round from `PLAYER_LAYER1` via `Weapons_ConsumeCaliberAmmo` and recalculates encumbrance. Reaching `0` rounds disarms the client model (`SetPlayerAmmo(..., 0)`) while preserving the empty firearm item in `PLAYER_LAYER1`.

* **Weapon Modification Bitmask (`E_WEAPON_MOD_FLAGS` in `meta_int1`) & `/inv` Firearm Sub-Menu (`ui/mod_dialogs.pwn`):**
  * `WEAPON_MOD_SUPPRESSOR` (`0x01`): Blocks `BULLET_CASING` forensic spawns in `mod_forensics.pwn` (`Weapons_IsFirearmSuppressed`) and switches `9mm Pistol` (`ID 13`) to the silenced client model (`weaponid = 23`).
  * `WEAPON_MOD_OPTICAL_SCOPE` (`0x02`): Enables `/scope` (`/optic`, `/zoom`) magnified optical aiming (`weaponid = 34`) and extends effective ballistic range by $+35\%$.
  * `WEAPON_MOD_TACTICAL_STOCK` (`0x04`) & `WEAPON_MOD_FOREGRIP` (`0x08`): Reduce recoil and lower arm-fracture weapon drop probability by $25\%$ and $30\%$ respectively (`Weapons_GetArmDropChancePercent`).
  * `WEAPON_MOD_EXTENDED_MAG` (`0x10`): Reduces bolt jam probability by $15\%$.
  * `WEAPON_MOD_TACTICAL_SLING` (`0x20`): Reduces effective firearm base weight by $25\%$ inside `Item_CalculateInstanceWeight`.
  * Clicking a firearm in `/inv` opens `DIALOG_INV_FIREARM_SUBMENU` with 7 actions: *Equip / Holster*, *Attach Modification*, *Detach Modification*, *Clean & Oil Weapon*, *Clear Jam* (`/clearjam`), *File Off Serial Number* (`GUNSMITHING >= 400` + `Gunsmith Kit`, setting `meta_int2 = 0` and `meta_str = "FILED_SERIAL"`), and *Disassemble for Parts* (`GUNSMITHING >= 500`, salvaging steel sheets and springs).

* **Caliber Ballistics, Multi-Class Armor, and Mass-Scaled Explosives (`systems/mod_medical.pwn`, `systems/mod_weapons.pwn`):**
  * **Caliber Base Torso Damage:** `9x19mm` ($24\text{ HP}$), `.50 AE` ($48\text{ HP}$, high limb fracture), `5.45x39mm` ($42\text{ HP}$, high velocity/arterial bleed), `5.56x45mm` ($48\text{ HP}$, high arterial bleed), `7.62x39mm` ($55\text{ HP}$, heavy penetration), `7.62x51mm` ($90\text{ HP}$, penetrates Class IV), `12 Gauge` ($8 \times 14\text{ HP} = 112\text{ HP}$ close range, sharp falloff $>35\text{ m}$).
  * **Headshots & Ballistic Helmet:** Unprotected headshots (`bodypart = 9`) deal instant lethal trauma. `Ballistic Helmet` (`ID 113`) absorbs pistol/buckshot and long-range hits with a concussion effect, whereas close-range high-velocity rifle rounds (`5.45`, `5.56`, `7.62`) penetrate.
  * **Graded Body Armor (`E_ARMOR_CLASS`):** `Class II` (`ID 110`, $2200\text{ g}$, `can_layer2 = 1`, $75\%$ pistol mitigation), `Class IIIA` (`ID 111`, $5500\text{ g}$, $85\%$ pistol / $55\%$ rifle mitigation), and `Class IV` (`ID 112`, $11500\text{ g}$, $88\%\text{–}95\%$ rifle mitigation, penetrated by `7.62x51mm NATO`).
  * **Mass-Scaled Explosives (`Weapons_DetonateExplosive` & `Medical_ApplyExplosionTrauma`):** Computes lethal blast and shrapnel/concussion radii from explosive charge mass in grams (Frag Grenade $400\text{ g} \rightarrow 9\text{ m}$ lethal / $35\text{ m}$ shrapnel; Satchel/C4 charges $2\text{ kg}..50\text{ kg}+ \rightarrow$ lethal blast radius up to $100\text{–}150\text{ m}$ and shrapnel/concussion radius up to $250\text{–}300\text{ m}$).

---

## 4. Critical Gameplay Data Pipelines

### 4.1. Connection and Character Creation Pipeline (25 Starting Roles)

```text
[Client Connect]
       │
       ▼
[mod_account]: Check IP/HWID bans -> Asynchronous SELECT from `accounts`
       │
       ├──► (Account exists) ──► Password Dialog ──► bcrypt_verify() ──► Character Selection
       │
       └──► (New account) ──► Registration ──► Character Creation Wizard:
                                               1. Enter RP Name (Regex: ^[A-Z][a-z]+_[A-Z][a-z]+$)
                                               2. Select gender, race, base casual skin
                                               3. Select one of the 25 starting roles (`mod_roles`)
                                                      │
                                                      ▼
                                         [Atomic SQL Transaction]:
                                         - INSERT `storages` (Layer 1 & Layer 2)
                                         - INSERT `characters` (Age=18, Level=1, Citizenship)
                                         - INSERT `character_skills` (role skill template)
                                         - INSERT `character_injuries` (100% HP across all zones)
                                         - INSERT `storage_items` (role starting equipment & outfit)
                                         - INSERT `bank_accounts` (if CITIZEN and not prohibited)
                                                      │
                                                      ▼
                                         [Spawn at role-specific lore coordinates]
```

### 4.2. Money Laundering Transaction Pipeline
1. A criminal player holds bundles of illicit cash in `PLAYER_LAYER1` (`item_def_id = 73`, `meta_int2 = 1 [USD]`, `meta_int1 = 1 [DIRTY_FLAG]`).
2. The player hands the dirty cash to the owner of a cash-intensive legal business (car wash, bar, gas station, casino) or deposits it into their own enterprise register.
3. The business owner initiates a laundering transaction through the enterprise register (`ENTERPRISE_WAREHOUSE` $\rightarrow$ `bank_accounts`).
4. The system deducts corporate income tax ($15\% - 25\%$), credits the net amount in whole USD to `bank_accounts`, and records an `audit_logs` entry with a suspicion score (if the enterprise's daily turnover exceeds $3\times$ the state average, FBI/Treasury analysts receive an automated financial anomaly alert).

---

## 5. Text-First User Interface, Command-First Architecture, and Command Standards (Phase 12)

The user interface is engineered around minimalism, responsiveness, **100% English UI localization**, and full feature parity between PC and mobile clients (`Command-First & Keybind-Wrapper`):

1. **UI Language and Character Encoding:**
   * All text displayed to players (`ShowPlayerDialog` headers and rows, `Select`/`Close` buttons, `SendClientMessage`, `GameText`, `3DTextLabel`, item `display_name` values, role, rank, and faction titles, and the `/mm`, `/help`, `/apanel`, and `/ahelp` interfaces) is written **exclusively in natural, idiomatic RP English** (e.g., *"Trunk"*, *"M4 Assault Rifle"*).
   * The **official working language** of state agencies, government, courts, police departments, military branches, media, and all legal proceedings is **English**.
   * **Freedom of RP Communication:** Players are free to communicate in IC/OOC chats in any language of their choice; artificial script restrictions, mute filters, or auto-bans for using other languages are strictly prohibited.
   * All `.pwn` source files are saved in **`Windows-1251` (`CP1251`)** encoding, and `mod_database.pwn` executes `mysql_set_charset("cp1251", gMySQL)` at startup to guarantee clean transmission of both English UI strings and Cyrillic chat messages between `omp-server` and MySQL.

2. **`Command-First & Keybind-Wrapper` Architectural Pattern (`ui/mod_dialogs.pwn`, `ui/mod_commands.pwn`, `ui/mod_main_menu.pwn`):**
   * No gameplay mechanic is bound exclusively to a hardware key. Every action provides a dedicated `CMD:` console command (`Pawn.CMD`) and short aliases for effortless typing on mobile clients (Android/iOS).
   * The `OnPlayerKeyStateChange` handler in `ui/mod_dialogs.pwn` contains zero business logic; it acts as a thin wrapper with an anti-flood cooldown (`KEYBIND_INTERACT_COOLDOWN_MS = 350 ms`):
     * **`KEY_YES` (`Y`)** $\rightarrow$ invokes `pc_cmd_act` (`/act`, `/interact`) — context scanner for nearby environment objects and players within a $3.0\text{ m}$ radius.
     * **`KEY_NO` (`N`)** $\rightarrow$ invokes `pc_cmd_inv` (`/inv`, `/i`) — two-layer character inventory (`Layer 1` + `Layer 2`).
     * **`KEY_CTRL_BACK` (`H`) / `KEY_WALK` (`LALT` on foot)** $\rightarrow$ invokes `pc_cmd_mm` (`/mm`, `/menu`) — main character and navigation menu (accounting for the GTA SA / `open.mp` hardware limitation where `OnPlayerKeyStateChange` does not expose arbitrary keys such as `M`).

3. **Contextual Environment Scanner `/act` (`Dialogs_OpenActMenu` in `ui/mod_dialogs.pwn`):**
   * Scans a $3.0\text{ m}$ radius around the player and dynamically builds a `DIALOG_STYLE_TABLIST_HEADERS` dialog with per-row server-side mapping in `sPlayerActTypeMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` and `sPlayerActTargetMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` (full protection against `listitem` spoofing):
     * **Nearby Players:** Opens the player interaction card (`DIALOG_ACT_PLAYER_CARD`: give item via `/inv`, hand over cash `/pay`, show passport `/showpass` and licenses `/showlic`, inspect injuries `/triage`, administer medical treatment `/treat`, pat down `/frisk`, full warrant search `/search`, pickpocket `/pickpocket`, apply/remove handcuffs `/cuff` / `/uncuff`, execute arrest `/arrest`).
     * **Vehicles (inside cabin or adjacent):** Toggle engine `/engine` (`/vengine`), door locks `/lock` (`/vlock`), trunk `/trunk`, glovebox `/glovebox`, refuel `/refuel`, field repair `/repair`, pick door lock `/lockpick`, smash window `/breakwindow`, hotwire ignition `/hotwire`, dismantle at chop shop `/chopshop` (`/chop`), vehicle dealership `/vbuy` (`/cars`).
     * **World Objects, Real Estate, Economy, and Forensics:** Loot corpse (`CORPSE_LOOT`) and dropped items (`WORLD_DROP`), manage property/rent `/house` (`/property`, `/rent`), toggle property lock `/plock`, pay utility bills `/paybills` (`/payutils`), garage `/vpark` and `/garage` (`/vunpark`), breach door `/kickdoor`, extract raw resources `/mine` and deliver to warehouse `/deliver`, craft items `/craft`, manage enterprise `/biz` and market orders `/market`, port terminal `/port`, logistics contracts `/contracts`, bank/ATM `/bank` (`/atm`), launder dirty cash `/launder`, faction vault `/orgvault` and safe cracking `/vaultbreak`, inspect forensic evidence `/evidence` (`/ev`).

4. **Character Main Menu `/mm`, Command Codex `/help`, GPS `/gps`, and Report System `/report` (`ui/mod_main_menu.pwn`):**
   * **`Character Statistics` (`/stats`):** RP name, Account ID, Character ID, level, age ($\text{Age} = 17 + \text{Level}$), citizenship (`US Citizen` / `Immigrant`), SSN, clean and dirty cash balances (`USD`, `EUR`, `CNY`), bank account (`IBAN`), balance, debt, wanted level (`0..100`) and `Warrant Decay` timer, organization and rank, mass (`kg`) and volume (`L`) of Layer 1 and Layer 2, and current HP, armour, stamina, hunger, thirst, stress, and addiction levels.
   * **`Skills & Role Perks` (`/skills`, `/roleinfo`):** Displays all 41 skills (`0..1000`) in an overview table or across 5 specialized categories, plus a detailed breakdown of the perks and modifiers of the character's chosen starting role (1..25).
   * **`Server Help & Command Codex` (`/help`, `/commands`, `/cmds`, `/faq`):** Multi-page reference manual across 7 categories (*Core Controls & Hotkeys*, *Roleplay & Chat*, *Inventory, Survival & Medical*, *Vehicles & Real Estate*, *Telecom & Radio*, *Jobs, Crafting, Ports & Economy*, plus a dynamic *Your Faction & Law Enforcement* section tailored to the player's current organization).
   * **`Contact Administration` (`/report`, `/ask`) and `/apanel` Integration:** Active ticket queue `sAdminReports[MAX_ADMIN_REPORTS]` with a `60 sec` anti-spam cooldown, instant broadcast to online administrators, a dedicated `Player Reports` section in `/apanel` (`/reports`), and direct replies via dialog or `/ans [id] [text]` (with quick actions to `/sp`, `/goto`, or close the ticket, all logged via `Admin_Audit`).
   * **`Interface & Account Settings` (`/settings`):** Toggles for the survival TextDraw HUD (`/hud`), newcomer hints, chat display options, and a two-step account password change flow (`bcrypt_verify` current password $\rightarrow$ `bcrypt_hash` new password with `cost = 12` saved to `accounts.password_hash`).
   * **`GPS & Key Locations` (`/gps`, `/nav`):** Sets a radar checkpoint to any of 20 key state locations grouped into 5 categories (City Hall, banks, vehicle dealerships, hospital, police departments, FBI headquarters, Ports of LS/SF/LV, quarry, oil field, sawmill, farm, steel mill) with automatic checkpoint clearing upon arrival (`OnPlayerEnterCheckpoint`).

---

## 6. Security, Anti-Cheat, and Operations (DevOps)

### 6.1. Multi-Layered Anti-Cheat (`mod_anticheat` + `Pawn.RakNet`)
* **Weapon and Ammunition Protection:** Any weapon appearing in a player's client slots that does not match the authoritative server array `gPlayerEquippedWeapon[playerid]` is immediately blocked via `RPC_GivePlayerWeapon` / `OnPlayerUpdate`, and the incident is logged to `audit_logs`.
* **Coordinate and Velocity Validation:** Checks the player's movement delta per tick (`250 ms`) accounting for vehicle velocity, parachute descent, or server-initiated teleports (`gPlayerExpectedTeleport[playerid]`).
* **Server-Authoritative Health and Armour:** Client-side HP and Armour values are ignored; damage is calculated exclusively by the server inside `OnPlayerTakeDamage` and forcibly synchronized via `SetPlayerHealth` / `SetPlayerArmour`.

### 6.2. Data Persistence and Backup Strategy
* **Dirty-Flag Pattern:** Every in-memory entity (`Character`, `Vehicle`, `Enterprise`, `Storage`) carries a boolean `is_dirty` flag. The minute timer flushes to MySQL **only** entities where `is_dirty == true`, staggering queries across frames to prevent frame-time spikes.
* **Critical Operations:** Transferring items between storages, buying/selling property or vehicles, bank transfers, and organization roster changes are committed to the database **immediately** inside an atomic SQL transaction.
* **Linux Database Backups:** A cron script executes `mysqldump --single-transaction --quick` every 6 hours with a 14-day rolling archive retention policy.

### 6.3. Administrative RBAC, Auditing, and Privilege Escalation Protection (Phase 10)
* **Single Authorization Point:** Every admin command, dialog handler, or HUD button must call `Admin_HasPermission(playerid, perm)`. Checks like `admin_level >= X`, `IsPlayerAdmin`, or direct `admin_role_id` comparisons in business logic are **forbidden**; only `Admin_IsRoot(playerid)` is permitted as the built-in bypass inside the authorization function itself.
* **Escalation Prevention:** Assigning roles requires `MANAGE_ADMINS`; editing role permissions requires `MANAGE_ROLES`. A role cannot grant another role a permission it does not possess itself (except Root). Deleting the Root role, removing the last Root administrator, or mutating `is_root`/`is_system` flags via the in-game UI is strictly blocked.
* **Comprehensive Auditing:** Every state-mutating admin action (giving/removing items or money, bans, mutes, warns, admin jail, changing skin/stats/skills/licenses, spawning vehicles/keys, modifying roles) is recorded in `audit_logs` via `Admin_Audit` with `admin_account_id`, `target_account_id`, `target_char_id`, `action_type`, `details`, and outcome. Access denials are logged as `ADMIN_DENIED`.
* **Asynchrony and Race Protection:** Offline operations execute via `mysql_tquery` with `gPlayerSessionToken` validation and target account re-verification prior to `COMMIT`; for online targets, trusting `playerid` without verifying `account_id`/`char_id` is forbidden.
* **Encoding and UI:** All admin panel strings, `/ahelp`, `/sp` HUD, punishment reasons, and announcements are written in idiomatic English; the official working language of state agencies and legal procedures is English, while players remain free to communicate in IC/OOC chats in any language. `.pwn` source files use `Windows-1251`, and the DB connection uses `cp1251`.

### 6.4. Containerized Infrastructure: Multi-Stage Docker, Docker Compose, `.env`, and Volumes (Phase 11)
* **Multi-Stage Build (`Dockerfile`):**
  * **Stage 1 (`builder`):** Based on `debian:bookworm-slim` with `i386` multiarch support (`libc6:i386`, `libstdc++6:i386`, `libgcc-s1:i386`), runs `./build.sh`: verifies the absence of UTF-8 multibyte sequences or BOM across all `.pwn`/`.inc` files (enforcing `Windows-1251 / CP1251`) and compiles `gamemodes/main.pwn` into `gamemodes/main.amx` via `qawno/pawncc` with flags `-O2 -d1 -;+ -(+ -t4 -Z+ -E` (failing the build on any `warning` or `error`).
  * **Stage 2 (`runtime`):** Clean production image containing zero `.pwn` source files, no `qawno` compiler, and no build artifacts. Ships only `omp-server`, `log-core.so`, `components/`, `plugins/`, `models/`, `scriptfiles/`, `config.json`, `docker-entrypoint.sh`, and the compiled `gamemodes/main.amx`. The server runs as an unprivileged user `ompuser` (`UID 1000`, `GID 1000`).
* **Dynamic Initialization (`docker-entrypoint.sh`):**
  * Prior to launching `./omp-server`, the entrypoint script (`set -euo pipefail`) injects environment variables (`OMP_SERVER_NAME`, `OMP_LANGUAGE`, `OMP_MAX_PLAYERS`, `OMP_PORT`, `OMP_RCON_ENABLE`, `OMP_RCON_PASSWORD`, etc.) into `config.json` via `jq` while preserving valid JSON structure.
  * Automatically generates `scriptfiles/mysql.ini` and `./mysql.ini` (permissions `0600`) from `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`, and `MYSQL_POOL_SIZE`. `mod_database.pwn` connects via `mysql_connect_file("mysql.ini")` with a fallback to `mysql_connect` + `mysql_init_options()`, then enforces `mysql_set_charset("cp1251", gMySQL)` and a `12`-thread asynchronous connection pool.
  * Waits for DBMS readiness via `mysqladmin ping` / `mariadb-admin ping` and hands over control via `exec ./omp-server` (PID 1) for clean `SIGTERM` handling and synchronous `DB_FlushAllDirtySync()` execution in `OnGameModeExit`.
* **Orchestration and Network Isolation (`docker-compose.yml`):**
  * The `db` service (`mariadb:10.11`, `utf8mb4_unicode_ci`) and `omp-server` communicate over an internal isolated bridge network `sar_network` (`sar_net`). Database port `3306` is never exposed to the host; only gameplay ports `${OMP_PORT:-7777}:7777/udp` and `${OMP_PORT:-7777}:7777/tcp` are published.
  * `omp-server` starts strictly after the `db` container passes its `healthcheck` (`mariadb-admin ping`, `depends_on: db: condition: service_healthy`) with file descriptor limits set to `ulimits.nofile = 65535`.
  * **Persistent Volumes and External Core Bridge (`sarp_core_net`):**
  * `samp/Server/docker-compose.yml` attaches `omp-server` (`container_name: sar_omp_server`) directly to the external Docker bridge network `sarp_core_net` created by `~/IT/Projects/sarpEngine/docker-compose.yml` (`sarp-postgres`, `sarp-engine`, `sarp-nginx`).
  * `docker-entrypoint.sh` generates `scriptfiles/sarp_bridge.ini` with `SARP_ENGINE_URL=http://sarp-nginx:80/api/v1` and `SARP_REALM_ID=sa_main`.
  * `./scriptfiles:/opt/omp-server/scriptfiles`, `./logs:/opt/omp-server/logs`, and `./backups:/backups` — persistent bind mounts for server files, logs, and backups.

### 6.5. Distributed Multi-Game Core Extraction (`sarpEngine` + `components/sarp_bridge`, Phase 16)
* **Standalone Core Repository (`~/IT/Projects/sarpEngine`):**
  * All game-agnostic domain persistence, 114 item definitions, 92 Zero-Faucet crafting recipes, 25 starting roles, 41 skills, polymorphic `Storage` weight/volume physics (`MAX_NESTING_DEPTH = 2`), 6-factor dynamic work-node yield calculations (`CalculateDynamicNodeYield`), `/foundbiz` / `/editbiz` / `/raidbiz`, banking & dirty-cash laundering, 21+ factions, 100-level wanted & `Warrant Decay`, properties, vehicles, telecom, and dynamic RBAC admin roles reside in **`sarpEngine`** (**C++20 + Drogon + PostgreSQL 16 + Nginx + Docker**).
  * **100% Game-Agnostic Schema (`sql/001_init_postgres.sql`, `sql/002_seed_world.sql`):** Replaces GTA-specific numeric IDs (`gta_weapon_id`, `skin_id`, numeric interior IDs, vehicle model IDs) with canonical string `code_name` identifiers (`WEAPON_M4`, `OUTFIT_VETERAN`, `INT_LSPD_HQ`, `VEH_SULTAN`) and GIN-indexed `meta JSONB`.
  * **Multi-World `realm_id` Isolation:** Global `accounts` and `admin_roles` span all games, while world-bound tables are isolated by `realm_id VARCHAR(24) NOT NULL` (`sa_main` for `open.mp` GTA SA, `gtav_main` for FiveM/RAGE:MP/alt:V GTA V, and `gtavi_main` for future GTA VI).
  * **PostgreSQL Row-Level Locking (`FOR UPDATE`):** Replaces in-memory RAM locks with deadlock-free PostgreSQL row-level locking (`SELECT ... FROM storages WHERE id IN ($1, $2) ORDER BY id ASC FOR UPDATE`).
* **Thin `open.mp` Bridge Adapter (`components/sarp_bridge/` & `gamemodes/modules/core/mod_bridge.pwn`):**
  * **Asynchronous Thread-Pooled HTTP Client (`http_worker_pool.cpp`):** Built on `libcurl` + `nlohmann::json`, authenticating requests via `X-Bridge-Secret` and tagging `X-Realm-Id: sa_main`.
  * **Bidirectional `CP1251 <-> UTF-8` Transcoder (`cp1251_transcoder.cpp`):** Losslessly converts Pawn `Windows-1251` strings into UTF-8 JSON requests and transcodes `sarpEngine` UTF-8 responses back into `Windows-1251` for the GTA SA client.
  * **Local GTA SA Mapping Registry (`scriptfiles/sa_mapping.json` & `sa_mapping_registry.cpp`):** Maps game-agnostic `code_name` identifiers (`WEAPON_M4 -> 31`, `OUTFIT_VETERAN -> 287`, `INT_LSPD_HQ -> 6`, `VEH_SULTAN -> 560`) to GTA SA numeric model IDs via `Bridge_ResolveWeaponId`, `Bridge_ResolveSkinId`, and `Bridge_ResolveInteriorId`.
