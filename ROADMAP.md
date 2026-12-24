# SAN ANDREAS RP — Master Engineering Roadmap (`ROADMAP.md`)

**Plan Version:** 1.2.0

**Target Platform:** open.mp Server v1.6.7+ (Linux x86/x64 Native Thin Game Server Node for Realm `sa_main`) + Distributed `sarpEngine` Core (`~/IT/Projects/sarpEngine`, C++20 / Drogon / PostgreSQL 16 / Nginx on `sarp_core_net`)

**Implementation Language:** Pawn (`qawno` compiler, flags `-O2 -d1`) + C++20 Bridge Component (`components/sarp_bridge/`) + C++20 Drogon Core (`sarpEngine`)

**User Interface Language:** English (`100% English UI`; `.pwn` source files and DB connection encoding — `Windows-1251 / CP1251`)

**Language Policy:** The server features a 100% English user interface. Every in-game UI element (dialogs, HUD, system notifications, 3D text labels, item names, role titles, rank titles, faction names, and the `/apanel` and `/ahelp` interfaces) is written strictly in natural, idiomatic RP English. The official working language of state agencies, government, courts, police departments, military branches, media, and legal proceedings is English. At the same time, players are guaranteed full freedom of language in RP communication: IC/OOC chats in any language are permitted without artificial script restrictions. Source `.pwn` files and the MySQL connection use `Windows-1251 (CP1251)` encoding so that both the English UI and Cyrillic characters in player chat messages render properly.

**Database:** MySQL 8.0+ / MariaDB 10.11+ (`InnoDB`, `utf8mb4_unicode_ci`)

**Architectural Pattern:** Modular monolith with an event-driven bus (`y_hooks`), strict state encapsulation (`static stock`), the `Dirty-Flag` persistence pattern, and a **Server-Authoritative** security model.

## Dependency Architecture Overview and Build Order

In Pawn, the entire gamemode compiles into a single binary file (`main.amx`). Consequently, development and `#include` ordering must proceed strictly **bottom-up** — from the foundational core and database layer up to domain entities, then gameplay systems, and finally the user interface layer:

```text
[Phase 0: Infrastructure, C++ Plugins, SQL Schema (22 Core Tables), and Seed Data]
                                      │
                                      ▼
[Phase 1: Core Layer (mod_config, mod_utils, mod_database, mod_audit)]
                                      │
                                      ▼
[Phase 2: Universal Itemization & Polymorphic Storage (mod_items, mod_storage)]
                                      │
                                      ▼
[Phase 3: Accounts, 25 Starting Roles, Skills & Characters (mod_account, mod_roles, mod_skills, mod_character)]
                                      │
                                      ▼
[Phase 4: Survival Physiology & Text-First UI (mod_survival, mod_hud, mod_dialogs, mod_commands)]
                                      │
                                      ▼
[Phase 5: Weapon Physics, PK/CK Trauma Medicine & Forensics (mod_weapons, mod_medical, mod_forensics)]
                                      │
                                      ▼
[Phase 6: Zero-Faucet Economy, Crafting, Ports & Logistics (mod_crafting, mod_economy, mod_ports, mod_logistics)]
                                      │
                                      ▼
[Phase 7: Banking, Money Laundering, 21+ Organizations & Justice (mod_banking, mod_organizations, mod_justice)]
                                      │
                                      ▼
[Phase 8: Vehicles, Real Estate & Telecommunications (mod_vehicles, mod_properties, mod_telecom)]
                                      │
                                      ▼
[Phase 9: Packet Anti-Cheat (Pawn.RakNet), Stress Testing & Linux DevOps]
                                      │
                                      ▼
[Phase 10: Dynamic Admin System, RBAC Ranks & Multi-Level Admin Panel (mod_admin, mod_admin_panel)]
                                      │
                                      ▼
[Phase 11: Docker Containerization, Multi-Stage Build, .env Configuration & Docker Compose]
                                      │
                                      ▼
[Phase 12: Unified Interaction System (Command-First UX), Context Menu /act (Y), Inventory /inv (N), Main Menu /mm (H/LALT), Codex /help, GPS & Reports /report]
                                      │
                                      ▼
[Phase 13: Universal Real Estate Constructor, Interior Presets, Green House Pickups & Organization Vault/Armory Points]
                                      │
                                      ▼
[Phase 14: Caliber-Based Ammunition, Tactical Weapon Modifications, Multi-Class Body Armor & Helmets, Caliber Ballistics & Mass-Scaled Explosives]
                                      │
                                      ▼
[Phase 15: Player-Driven Enterprise Constructor (/foundbiz), Non-Admin Work-Node Editor (/editbiz), Clandestine Raid System (/raidbiz) & Dynamic Work-Node Yield Physics]
                                      │
                                      ▼
[Phase 16: Distributed Multi-Game Core Extraction (sarpEngine C++20 / Drogon / PostgreSQL 16 / Nginx) & Thin open.mp Bridge Adapter (components/sarp_bridge + mod_bridge)]
```

## Phase 0: Infrastructure, Build Environment, SQL Schema, and Seed Data

**Phase Goal:** Prepare the `open.mp` runtime environment, configure the Pawn compiler, deploy all 22 core relational database tables, and seed the static world reference registries.

* \[x\] **0.1. `open.mp` Server Setup and `config.json` Configuration**

  * **Files:** `Server/config.json`, directory tree `Server/gamemodes/modules/{core,entities,systems,ui}/`.

  * **Tasks:**

    * Configure `config.json` for `omp-server` v1.6.7+: define `max_players` limits, network ports, logging parameters, custom model paths (`models/`), and streaming parameters.

    * Configure the `qawno` compiler with optimization flags `-O2 -d1`, stack/heap allocation `#pragma dynamic 131072`, and `Windows-1251 (CP1251)` encoding for `.pwn` source files to ensure proper display of the English UI and Cyrillic player chat messages in the client.

  * **Definition of Done (DoD):** `omp-server` starts cleanly on Linux with zero errors in `log.txt`, and a baseline `main.amx` compiles with zero warnings (`0 warnings`).

* \[x\] **0.2. Integrating and Verifying C++ Components and YSI Libraries**

  * **Files:** `Server/components/`, `Server/qawno/include/`, `Server/gamemodes/main.pwn`.

  * **Tasks:**

    * Load plugins/components: `mysql` (BlueG R41-4+), `streamer` (Incognito v2.9.6+), `Pawn.CMD`, `Pawn.RakNet`, `Pawn.Regex`, `bcrypt`.

    * Include `YSI-Includes`: `y_hooks`, `y_iterate`, `y_timers`, `y_va`.

    * Write an initialization self-check in `OnGameModeInit` verifying all libraries (MySQL version check, `bcrypt` initialization with `cost = 12`).

  * **Definition of Done (DoD):** Server startup console confirms all 6 components loaded and `YSI` timers are ticking properly.

* \[x\] **0.3. Deploying the Full MySQL Database Schema (22 Core Tables)**

  * **Files:** `sql/001_schema.sql`.

  * **Tasks:**

    * Create the database using `utf8mb4_unicode_ci` collation and the `InnoDB` engine.

    * Implement the DDL script for all 6 table groups defined in Section 2 of `TECH_CONTEXT.MD`:

      1. *Security:* `accounts`, `account_sessions`.

      2. *Characters:* `characters`, `character_skills` (41 skill columns), `character_injuries`.

      3. *Items & Storages:* `item_definitions`, `storages`, `storage_items`, `craft_recipes`, `craft_recipe_inputs`.

      4. *Organizations:* `organizations`, `organization_ranks`.

      5. *Economy:* `enterprises`, `enterprise_market_orders`, `port_market_quotes`, `logistics_contracts`.

      6. *Assets, Telecom & Forensics:* `vehicles`, `properties`, `bank_accounts`, `telecom_sims`, `forensic_evidence`, `audit_logs`.

    * Verify all `FOREIGN KEY`, `ON DELETE CASCADE` / `SET NULL` constraints, and composite indexes (`idx_storage_owner`, `idx_sitems_storage`, `idx_evidence_expires`).

  * **Definition of Done (DoD):** `001_schema.sql` applies cleanly from scratch on a fresh MariaDB/MySQL instance with zero foreign key errors.

* \[x\] **0.4. Seeding World Reference Data (`sql/002_seed_data.sql`)**

  * **Files:** `sql/002_seed_data.sql`.

  * **Tasks:**

    * **91+ Items (`item_definitions`):** Seed all 91+ item definitions (`item_def_id` `1..91+`) from Section 8 of `CONTEXT_OF_PROJECT.md` with English `display_name` values (12 melee weapons/tools `ID 1..12`, 13 firearms `ID 13..25` with `gta_weapon_id` and cartridge weight `ammo_unit_weight_g`, 14 heavy ordnance/throwables/special items `ID 26..39`, 16 gear/tools/electronics items `ID 40..55` with `inner_max_weight_g` for nested backpacks/bags, 12 medical/food/contraband items `ID 56..67`, 8 documents/currency/industrial commodity items `ID 68..75` with `can_layer2`, 6 primary raw materials `ID 76..81`, 9 factory intermediate components `ID 82..90`, and the physical character clothing outfit item `ID 91`).

    * **Recipes (`craft_recipes` + `craft_recipe_inputs`):** Populate all 69 refining and assembly recipes (crude oil $\rightarrow$ refined fuel + synthetic plastic; iron ore $\rightarrow$ steel sheets, springs, bearings, fasteners; weapon, tool, and medical assembly).

    * **21 Permanent Factions (`organizations` + `organization_ranks`):** Seed system records with `is_permanent = 1` for all 11 state agencies (Government, LSPD, SFPD, LVPD, SASD, LSa, SFA, LV Army, FBI, CIA, ICE), EMS, 3 corporations/agencies (PMC, Port Authority, SAN News), and 6 crime syndicates (Grove Street Families, Ballas Gang, Los Santos Vagos, Varrios Los Aztecas, San Fierro Triads, Las Venturas Crime Syndicate), binding each to a physical armored treasury storage (`ORG_VAULT`).

    * **Initial Economy:** Initialize `port_market_quotes` for the Ports of LS, SF, and LV, seed starting `enterprises` and market orders, and deposit initial `Seed Money` into the State Government treasury.

  * **Definition of Done (DoD):** After executing `002_seed_data.sql`, the database contains all 91+ item definitions, 21 permanent organizations, and starting industrial enterprises.

* \[x\] **0.5. Designing the Entry Point `gamemodes/main.pwn`**

  * **Files:** `gamemodes/main.pwn`.

  * **Tasks:**

    * Define the strict module `#include` hierarchy (`core` $\rightarrow$ `entities` $\rightarrow$ `systems` $\rightarrow$ `ui`).

    * Configure global `OnGameModeInit` and `OnGameModeExit` handlers (guaranteeing a synchronous flush of all `is_dirty` entities to MySQL upon server shutdown).

  * **Definition of Done (DoD):** The `main.pwn` entry point compiles cleanly and properly handles server initialization and graceful shutdown.

## Phase 1: Server Core, Audit Logging, and Asynchronous DB Layer (`core/`)

**Phase Goal:** Build the foundational layer for constants, cryptographic/string utilities, asynchronous MySQL persistence, and data-loss prevention.

* \[x\] **1.1. Constants and Configuration Module (`core/mod_config.pwn`)**

  * **Dependencies:** Phase 0.

  * **Tasks:**

    * Define pool limit constants: `MAX_ACTIVE_STORAGES = 16384`, `MAX_STORAGE_ITEMS = 131072`, `MAX_ITEM_DEFS = 128`, `MAX_ORGANIZATIONS = 256`, `MAX_ENTERPRISES = 512`, `MAX_VEHICLES_SERVER = 4096`, `MAX_PROPERTIES = 4096`.

    * Define enumerations (`enum`) for storage types (`E_STORAGE_TYPE`), item categories (`E_ITEM_CATEGORY`), organization legal statuses (`E_ORG_LEGAL_STATUS`), charter bitmasks (`E_CHARTER_FLAGS`), body damage zones, and fuel grades.

    * Define unit conversion macros: `KG_TO_GRAMS(%0)`, `GRAMS_TO_KG(%0)`, `LITERS_TO_ML(%0)`, `ML_TO_LITERS(%0)`.

  * **Definition of Done (DoD):** All limits and `enum` definitions are centralized in a single module with zero magic numbers scattered across the codebase.

* \[x\] **1.2. Utilities and Identifier Generators Module (`core/mod_utils.pwn`)**

  * **Dependencies:** `1.1`.

  * **Tasks:**

    * Implement high-entropy unique identifier generators:

      * `Utils_GenerateSSN(output[], len)` — format `XXX-XX-XXXX`.

      * `Utils_GenerateVIN(output[], len)` — 17-character unique vehicle identification number.

      * `Utils_GenerateIBAN(output[], len)` — format `SA00XXXX00000000`.

      * `Utils_GenerateWeaponSerial()` — unique 64-bit firearm serial number.

    * Implement 3D distance helpers (`Utils_IsPlayerNearPoint`, `Utils_GetDistanceBetweenPlayers`), whole-dollar currency formatting (`$1,250,000`), and coordinate parsers.

  * **Definition of Done (DoD):** Unit tests confirm valid string formatting and collision-free identifier generation.

* \[x\] **1.3. Asynchronous DB Layer and `Dirty-Flag` Pattern (`core/mod_database.pwn`)**

  * **Dependencies:** `1.1`, `1.2`.

  * **Tasks:**

    * Configure the MySQL connection (`mysql_connect_file` or parsing from a secured config) with auto-reconnect, `mysql_set_charset(gMySQL, "cp1251")`, and `OnQueryError` diagnostics.

    * Implement the `Dirty-Flag` deferred persistence subsystem:

      * Queue of modified in-memory entities (`Character`, `Vehicle`, `Enterprise`, `Storage`) flagged with `is_dirty = true`.

      * In the minute timer `Tick_Minute`, dispatch `UPDATE` queries in staggered batches (at most 20 queries per 100 ms) to prevent frame-time spikes.

    * Implement `DB_FlushAllDirtySync()` for emergency synchronous flushing prior to server restart/shutdown.

  * **Definition of Done (DoD):** Mutating character or vehicle state dispatches asynchronous DB updates without blocking the main thread; Cyrillic and English strings round-trip without corruption; server shutdown flushes all dirty records.

* \[x\] **1.4. Transaction Audit Logger Module (`core/mod_audit.pwn`)**

  * **Dependencies:** `1.3`.

  * **DB Tables:** `audit_logs`.

  * **Tasks:**

    * Implement the public API `Audit_Log(actor_char_id, const action_type[], const source[], const target[], item_def_id, amount, const details[])`.

    * Implement a batched insert buffer (`INSERT INTO audit_logs VALUES ...` flushed every 5 seconds or upon reaching 50 entries) to minimize disk I/O overhead.

  * **Definition of Done (DoD):** Every audited event is persisted to `audit_logs` with accurate timestamps and actor/target identifiers.

## Phase 2: Universal Itemization and Polymorphic Storages (`entities/mod_items.pwn` + `mod_storage.pwn`)

**Phase Goal:** Build the physical core of the game world — a unified item and storage subsystem (pockets, backpacks, trunks, safes, warehouses, corpses) hardened against duplication exploits.

* \[x\] **2.1. Item Definitions Registry (`entities/mod_items.pwn`)**

  * **Dependencies:** Phase 1.

  * **DB Tables:** `item_definitions`.

  * **Tasks:**

    * On server startup (`OnGameModeInit`), synchronously load the entire `item_definitions` table into the static RAM cache `gItemDefs[MAX_ITEM_DEFS][E_ITEM_DEF]`.

    * Implement public getters: `Item_IsValid(def_id)`, `Item_GetName(def_id)`, `Item_GetBaseWeight(def_id)`, `Item_GetBaseVolume(def_id)`, `Item_GetAmmoUnitWeight(def_id)`, `Item_IsContainer(def_id)`, `Item_CanStoreInLayer2(def_id)`, `Item_GetGtaWeaponId(def_id)`.

    * Implement the instance weight calculation function accounting for loaded ammunition:
      
      $$
      W_{\text{instance}} = N_{\text{amount}} \times W_{\text{base}} + N_{\text{ammo}} \times W_{\text{round}}
      $$

  * **Definition of Done (DoD):** The server loads all 91+ item definitions into RAM in $< 5\text{ ms}$ and accurately computes loaded firearm weights (e.g., `200 M4` = $5800\text{ g}$).

* \[x\] **2.2. Storage Core, Memory Pools, and Mutexes (`entities/mod_storage.pwn` — Part 1)**

  * **Dependencies:** `2.1`.

  * **DB Tables:** `storages`, `storage_items`.

  * **Tasks:**

    * Allocate static pools `gStorages[MAX_ACTIVE_STORAGES][E_STORAGE]` and `gStorageItems[MAX_STORAGE_ITEMS][E_STORAGE_ITEM]` managed by `Iter_Init` iterators (`StorageIter`, `StorageItemIter`).

    * Implement loading storages from MySQL into RAM (`Storage_Load(db_storage_id)`) and unloading inactive storages (`Storage_Unload(slot_id)`).

    * Implement transaction mutex locks `bool:gStorageMutex[MAX_ACTIVE_STORAGES]` with an automatic timeout release (protecting against stale locks if a player crashes).

  * **Definition of Done (DoD):** Simultaneous requests by two players to access the same `storage_id` cleanly lock out the second requester until the first transaction completes.

* \[x\] **2.3. Recursive Weight Physics, Nested Containers, and Atomic Transfers (`entities/mod_storage.pwn` — Part 2)**

  * **Dependencies:** `2.2`.

  * **DB Tables:** `storages`, `storage_items`, `audit_logs`.

  * **Tasks:**

    * Implement recursive weight and volume calculation `Storage_GetCurrentWeight(slot_id, depth = 0)` and `Storage_GetCurrentVolume(slot_id)` enforcing a strict nesting limit of `MAX_NESTING_DEPTH = 2` (preventing placing a backpack inside a backpack that is already inside another container):
      
      $$
      W_{\text{storage}}(S) = \sum_{i \in S} \left[ N_i \times W_{\text{base}}(i) + N_{\text{ammo}}(i) \times W_{\text{round}}(i) + W_{\text{nested}}(i) \right]
      $$

    * Implement `Storage_Create(type, owner_id, max_weight_g, max_volume_ml, ...)`. When creating a container item (hiking backpack, duffle bag, wrench kit), automatically create its child `NESTED_BAG` storage and link its ID in `nested_storage_id`.

    * Implement the atomic transfer method `Storage_TransferItem(playerid, src_slot, item_slot, dst_slot, amount)`:

      1. Validate the player's distance to both storages ($\le 3.5\text{ m}$).

      2. Acquire `gStorageMutex` locks for both `src` and `dst`.

      3. Validate `can_layer2` when transferring into `PLAYER_LAYER2`.

      4. Verify $W_{\text{max}}$ and $V_{\text{max}}$ capacity limits on the destination storage.

      5. Merge item stacks (if `is_stackable == 1` and `durability`/`meta` match) or allocate a new item row.

      6. Execute the atomic SQL transaction and write an `Audit_Log` record.

      7. Release both mutexes across all return paths.

  * **Definition of Done (DoD):** A backpack containing items dynamically updates its total weight inside the player's inventory; exceeding a trunk's mass or volume limit is rejected by the server.

* \[x\] **2.4. Field Storages and World Drop Objects (`WORLD_DROP` and `CORPSE_LOOT`)**

  * **Dependencies:** `2.3`.

  * **Tasks:**

    * Integrate `streamer`: when dropping an item on the ground or burying a stash in the forest, create a `WORLD_DROP` storage at $(X, Y, Z)$, spawn a 3D world object model, and attach a $2.0\text{ m}$ `DynamicArea`.

    * Implement a background garbage collector in `Tick_Minute` that purges expired temporary storages (`expires_at < NOW()`) and destroys their streamer objects.

  * **Definition of Done (DoD):** Dropped items appear physically on the ground, can be picked up by other players, and automatically despawn once their TTL expires.

## Phase 3: Accounts, 25 Starting Roles, Skills, and Characters

**Phase Goal:** Implement the complete authentication lifecycle, selection from 25 unique starting roles with their economic and physical modifiers, and character persistence.

* \[x\] **3.1. Account and Security Module (`entities/mod_account.pwn`)**

  * **Dependencies:** Phase 1.

  * **DB Tables:** `accounts`, `account_sessions`.

  * **Tasks:**

    * On `OnPlayerConnect`, check for active IP/HWID bans and dispatch an asynchronous `SELECT` by player username.

    * Validate the RP name format (`^[A-Z][a-z]+_[A-Z][a-z]+$`) via `Pawn.Regex`.

    * Implement account registration and login using `bcrypt_hash` / `bcrypt_verify` (`cost = 12`) with 100% English dialogs.

    * Record session start and disconnect events in `account_sessions` (including disconnect reason code).

  * **Definition of Done (DoD):** Players can register, passwords are stored exclusively as 60-character bcrypt hashes, and subsequent logins authenticate properly.

* \[x\] **3.2. 41-Skill Matrix (`entities/mod_skills.pwn`)**

  * **Dependencies:** `3.1`.

  * **DB Tables:** `character_skills`.

  * **Tasks:**

    * Define `E_SKILL_TYPE` covering all 41 skills from Section 7 of `CONTEXT_OF_PROJECT.md` (18 weapon skills, 7 physical/vehicle skills, 6 criminal skills, 5 crafting/industrial skills, 5 medical/survival skills).

    * Implement `Skills_SyncNative(playerid)` to synchronize native GTA SA weapon skills (`SetPlayerSkillLevel` for `WEAPONSKILL_PISTOL`, `AK47`, `M4`, `MP5`, `SHOTGUN`, `SAWNOFF`, `SPAS12`, `DESERT_EAGLE`, `SNIPER_RIFLE`, `MICRO_UZI`, etc.) and fighting style (`SetPlayerFightingStyle`).

    * Implement `Skills_Get(playerid, E_SKILL_TYPE:skill)` and `Skills_Add(playerid, E_SKILL_TYPE:skill, delta)` clamped to `0..1000` with automatic progression on successful actions (shooting, lockpicking, crafting, medical treatment).

  * **Definition of Done (DoD):** An `AK47 = 950` skill level grants Hitman-level native movement/aiming in the GTA SA client, while server-side skills (such as `LOCKPICKING`) are accurately queried by other modules.

* \[x\] **3.3. 25 Starting Roles Configurator (`entities/mod_roles.pwn`)**

  * **Dependencies:** `2.3`, `3.2`.

  * **Tasks:**

    * Build the constant table `gRoleConfigs[25][E_ROLE_TEMPLATE]` implementing all 25 starting roles from Section 9 of `CONTEXT_OF_PROJECT.md` with English titles and UI descriptions (from Role #1 *The Gutter Rat* to Role #25 *The Spoiled Trust-Fund Kid*):

      * Citizenship status (`CITIZEN` / `IMMIGRANT`).

      * Starting cash in whole USD, bank balance, starting bank debt (e.g., `$10,000` for *The Smuggler Pilot*), and starting wanted level (`Level 5` for *The Desert Radical*).

      * Starting skill values (`character_skills`) and hard skill caps (e.g., `MUSCLE` capped at 300 for *The Streetwalker*, `STAMINA` capped at 400 for *The Grease Monkey*).

      * Starting item loadout (firearms with exact loaded cartridge counts: `200 M4`, `150 AK-47`, `15 Pistol 9mm`, `120 MP5`, licenses, tools, narcotics, clothing outfits).

      * Unique perk/debuff bitmask (`PERK_NO_POISON`, `PERK_DOUBLE_LAYER2`, `PERK_NO_WEAPON_LIC`, `PERK_SPEED_BONUS_10`, `PERK_NO_BIKE_FALL`, `PERK_COP_SENSE`, `PERK_FAST_REVIVE`, `PERK_HIGH_METABOLISM`, etc.).

      * Lore spawn coordinates for each role.

  * **Definition of Done (DoD):** All 25 roles are implemented with zero stubs; `Roles_ApplyTemplate(playerid, role_id)` grants the exact asset loadout, skill matrix, and perk bitmask.

* \[x\] **3.4. Character Module and Two-Layer Inventory (`entities/mod_character.pwn`)**

  * **Dependencies:** `3.1`, `3.2`, `3.3`.

  * **DB Tables:** `characters`, `storages`, `storage_items`, `bank_accounts`.

  * **Tasks:**

    * Implement the step-by-step character creation wizard in English: gender, race, initial casual skin, and selection of 1 of the 25 starting roles.

    * Automatically enforce upon creation: `level = 1`, age formula $\text{Age} = 17 + \text{Level}$ ($18\text{ years old}$), SSN generation (if `CITIZEN`), creation of two personal storages (`PLAYER_LAYER1` and `PLAYER_LAYER2` — with doubled capacity for *The Streetwalker*), and bank account creation (if `CITIZEN` and not prohibited as for *The Doomsday Cultist*).

    * Implement position/state saving and the level progression timer (10 hours of active online gameplay = `+1 Level` / `+1 year of age`).

    * Implement the inventory wardrobe: clothing outfits (`ITEM_ID_CLOTHING_OUTFIT`, `item_def_id = 91`) are physical items with "Equipped" / "In Bag" states; at most one outfit can be equipped at a time, and losing the equipped outfit (via drop, transfer, or search seizure) immediately reverts the character to the base underwear skin (`252` / `140`).

  * **Definition of Done (DoD):** New characters are created inside a single atomic SQL transaction and spawn at their role's lore coordinates with their gear populated in Layer 1 and Layer 2; equipped clothing outfits persist across death and reconnection.

## Phase 4: Survival Physiology and Text-First UI

**Phase Goal:** Implement hunger, thirst, addiction, physical encumbrance, and a minimalist 100% English Text-First user interface.

* \[x\] **4.1. Survival Physiology and Encumbrance (`systems/mod_survival.pwn`)**

  * **Dependencies:** Phase 3.

  * **Tasks:**

    * In the minute timer `Tick_Minute`, update `hunger`, `thirst`, and `stress` accounting for role modifiers ($-60\%$ drain for *The Gutter Rat*, $\times 1.5$ drain for *The Steroid Gym-Bro*, metropolitan stress accumulation for *The Swamp Redneck*).

    * Implement drug addiction and withdrawal ticks (every 40 minutes for addicted characters / high `addiction_level`) with camera shake effects and HP loss.

    * Implement the maximum carry weight formula:
      
      $$
      W_{\text{max}} = 25000 + (\text{Skill}_{\text{MUSCLE}} \times 35) + \Delta_{\text{role}}
      $$

    * When $W_{\text{layer1}} > W_{\text{max}}$: block sprinting (`KEY_SPRINT` in `OnPlayerKeyStateChange`), accelerate food/water drain, and increase firearm recoil.

  * **Definition of Done (DoD):** Overencumbered characters cannot sprint, and their hunger/thirst drain accelerates proportionally to the excess weight.

* \[x\] **4.2. Text-First Survival HUD (`ui/mod_hud.pwn`)**

  * **Dependencies:** `4.1`.

  * **Tasks:**

    * Build a clean, unobtrusive English TextDraw HUD in the corner of the screen: current weight/limit (`Weight: 14.2 / 35.0 kg`), hunger/thirst (`%`), active bleeding/overweight alerts, wanted level (`Wanted: 0..100`), and active radio frequency.

  * **Definition of Done (DoD):** The HUD updates reactively on state changes (weight change, damage taken, or once per minute) without flickering or client lag.

* \[x\] **4.3. Unified Dialog Router and Inventory UI (`ui/mod_dialogs.pwn`)**

  * **Dependencies:** `2.3`, `3.4`, `4.1`.

  * **Tasks:**

    * Implement an English `DIALOG_STYLE_TABLIST_HEADERS` dialog for `/inv` (`/i`):

      * Switching between **Layer 1 (Outer Gear)** and **Layer 2 (Concealed Pocket)**.

      * Displaying each item: Name, Qty / Loaded Ammo, Condition (`%`), Weight (`kg`), Volume (`L`).

      * Context actions on click: *Use / Equip*, *Open (for nested backpacks/bags)*, *Unload / Combine Ammo*, *Move to Layer 2 / Layer 1*, *Drop on Ground*.

    * Implement the contextual interaction key `KEY_YES` (`Y`): scanning the surrounding radius (vehicle trunk, corpse, world drop, workbench, warehouse, property door, hood) and displaying available interactions in English.

  * **Definition of Done (DoD):** Players can manage their two-layer inventory, open nested backpacks, transfer items into vehicle trunks, and loot corpses seamlessly via tabular dialogs.

* \[x\] **4.4. Core Console and Roleplay Commands (`ui/mod_commands.pwn`)**

  * **Dependencies:** `4.3`.

  * **Tasks:**

    * Implement via `Pawn.CMD`:

      * Proximity roleplay chats with auto-formatting: `/me`, `/do`, `/try`, `/todo`, `/b`, `/s` (shout), `/w` (whisper).

      * Frisking, searching, and pickpocketing: `/frisk [id]` (inspects Layer 1 only), `/search [id]` (full confiscation-capable search of Layer 1 + Layer 2 — requires handcuffs or a judicial warrant), `/pickpocket [id]` (governed by the `PICKPOCKETING` skill).

      * Item and cash handover: `/give [id]`, `/pay [id] [amount]`.

  * **Definition of Done (DoD):** `/frisk` and `/search` properly enforce the boundary between Layer 1 and Layer 2 (including *The Streetwalker*'s doubled Layer 2 perk).

## Phase 5: Weapon Physics, PK/CK Trauma Medicine, and Forensics

**Phase Goal:** Implement hardcore combat physics without separate ammo items, zonal body-part trauma triage, and physical crime-scene evidence.

* \[x\] **5.1. Ammunition-Less Weapon Physics (`systems/mod_weapons.pwn`)**

  * **Dependencies:** Phase 2, Phase 3.

  * **Tasks:**

    * Bind GTA SA weapon slots to firearm item instances in `PLAYER_LAYER1`.

    * On every shot (`OnPlayerWeaponShot`):

      * Decrement `ammo_count` on the item instance and in the authoritative server buffer.

      * Recalculate inventory mass (each shot reduces weight by `ammo_unit_weight_g`, e.g., $-12\text{ g}$ for `5.56`).

      * Degrade `durability` scaled by the player's weapon skill and role perks (e.g., $-30\%$ wear for *The Shell-Shocked Veteran*).

      * When `durability < 30.0`, evaluate weapon jamming probability (freezing firing for 1.5 seconds + automatic English `/me` message indicating a jammed bolt).

    * Implement `/unload` (unload or split ammunition between two identical firearms) and `/combine` (merge ammunition).

  * **Definition of Done (DoD):** Firing all 200 rounds from an M4 physically lightens the character by $2.4\text{ kg}$; upon reaching zero rounds, the weapon remains in the inventory as an empty firearm (`0 M4`).

* \[x\] **5.2. Zonal Body-Part Damage and Trauma Medicine (`systems/mod_medical.pwn` — Part 1)**

  * **Dependencies:** `3.2`, `4.1`.

  * **DB Tables:** `character_injuries`.

  * **Tasks:**

    * Intercept `OnPlayerTakeDamage` and make all damage calculation 100% server-authoritative:

      * `Head (9)`: $\times 3.5$ damage multiplier (instant lethality without head protection).

      * `Arms (5, 6)`: when arm HP drops $< 30\%$, apply an arm fracture (forcing the equipped weapon to drop into a `WORLD_DROP` container and applying aim shake).

      * `Legs (7, 8)`: when leg HP drops $< 30\%$, apply a leg fracture (blocking jumping and sprinting and triggering a limping animation).

    * Implement bleeding ticks in `Tick_Second`:

      * *Venous:* $-1\text{ HP}$ every 5 seconds (stopped with a `Sterile Bandage`).

      * *Arterial:* $-3\text{ HP}$ every 2 seconds + a 90-second lethal countdown (requires a `Tourniquet` followed by stabilization with a `Surgical Kit`).

    * Implement pain shock suppression via `Morphine Syringe` and medical commands `/triage [id]` / `/treat [id]` gated by `FIRST_AID` and `SURGERY` skills.

  * **Definition of Done (DoD):** A shot to the arm knocks the firearm onto the ground, a shot to the leg causes limping, and untreated arterial bleeding kills the character in 90 seconds.

* \[x\] **5.3. Instant Death (PK) and Permanent Death (CK) (`systems/mod_medical.pwn` — Part 2)**

  * **Dependencies:** `2.4`, `5.2`.

  * **Tasks:**

    * When `HP <= 0.0`:

      1. Create a `CORPSE_LOOT` storage container at the death coordinates $(X, Y, Z)$ (TTL = 20 minutes) and spawn a corpse actor/object.

      2. Transfer 100% of `PLAYER_LAYER1` contents into `CORPSE_LOOT`.

      3. Preserve `PLAYER_LAYER2` intact and respawn the player at the hospital with baseline vitals.

    * Implement **Character Kill (CK)**: setting `is_ck_dead = 1`, invalidating bank accounts and licenses, and permanently locking the character on the selection menu (triggered by court sentence, federal FBI/CIA order, or voluntary `/ck`).

  * **Definition of Done (DoD):** Upon dying in a shootout, all firearms, cash bundles, and backpacks remain in the corpse container on the ground, while the player's passport, phone, bank card, and equipped outfit in Layer 2 are retained at hospital respawn.

* \[x\] **5.4. Crime-Scene Forensics and Physical Evidence (`systems/mod_forensics.pwn`)**

  * **Dependencies:** `5.1`, `5.2`.

  * **DB Tables:** `forensic_evidence`.

  * **Tasks:**

    * Automatically spawn forensic evidence records in the database and streamer zones:

      * `BULLET_CASING` — when firing without a suppressor (records `weapon_serial`, TTL = 45 minutes).

      * `BLOOD_DNA` — when bleeding or smashing a window without gloves (records `suspect_char_id`, TTL = 30 minutes).

      * `BROKEN_GLASS` / `LOCKPICK_SCRATCH` — when breaking into vehicles or doors (TTL = 30 minutes).

    * Implement evidence inspection mode when using a `Forensics Kit` or via *The Burned Detective*'s passive perk (`FORENSICS >= 300`): highlighting evidence with English 3D text labels and bagging it for ballistic/DNA comparison.

  * **Definition of Done (DoD):** A detective using a Forensics Kit recovers spent shell casings at a shootout scene and matches their serial number against a seized firearm.

## Phase 6: Zero-Faucet Economy, Manufacturing, Ports, and Logistics

**Phase Goal:** Launch a closed-loop economy where zero resources are conjured out of thin air: from swinging a pickaxe in a quarry to factory assembly lines, freight trucking, and global port exchanges.

* \[x\] **6.1. Raw Material Extraction and Crafting System (`systems/mod_crafting.pwn`)**

  * **Dependencies:** Phase 2, Phase 3.

  * **DB Tables:** `enterprises`, `craft_recipes`, `craft_recipe_inputs`.

  * **Tasks:**

    * Load all `craft_recipes` into RAM on server startup.

    * Implement primary extraction at resource enterprises (`MINE_ORE`, `OIL_RIG`, `SAWMILL`, `FARM`):

      * Verify required tools (`Mining Pickaxe`, container, etc.) and the `MINING_LOGGING` skill.

      * Apply the $+35\%$ extraction yield bonus for *The Coal Miner* role.

      * When a worker delivers extracted raw materials to the enterprise warehouse (`warehouse_storage_id`), pay `weight_kg * wage_per_kg_usd` **strictly out of the enterprise's `reserve_usd`** (if the reserve is empty, the cash payout is blocked).

    * Implement refining and crafting at workbenches (`WORKBENCH_WEAPON`, `WORKBENCH_CHEM`) and industrial factories (`FACTORY_REFINERY`, `FACTORY_METALLURGY`, `FACTORY_ASSEMBLY`): consuming input ingredients, running skill-scaled production timers (`GUNSMITHING`, `CHEMISTRY`, `METALLURGY`), and outputting finished goods.

  * **Definition of Done (DoD):** The full production chain (Iron Ore $\rightarrow$ Steel Sheet $\rightarrow$ M4 Assault Rifle) operates end-to-end without generating items out of thin air.

* \[x\] **6.2. Enterprise Management, Retail Shops, and Auctions (`systems/mod_economy.pwn`)**

  * **Dependencies:** `6.1`.

  * **DB Tables:** `enterprises`, `enterprise_market_orders`.

  * **Tasks:**

    * Implement the enterprise management panel for owners (players or organizations):

      * Posting raw material buy orders (`BUY_RAW`) and finished product sell orders (`SELL_PRODUCT`).

      * Depositing/withdrawing working capital (`reserve_usd`) and configuring extraction wages per kilogram.

    * Implement retail shop and gas station logic (`RETAIL_SHOP`, `GAS_STATION`): customers purchase goods directly from the enterprise's `warehouse_storage_id`; if the warehouse runs dry, store shelves are empty.

    * Implement public auctions for unowned (`UNOWNED`) enterprises.

  * **Definition of Done (DoD):** A factory owner can post a buy order for iron ore, and a miner can deliver ore to the factory warehouse and receive immediate payment from the factory's reserve.

* \[x\] **6.3. Global Trade Hubs and Ports (`systems/mod_ports.pwn`)**

  * **Dependencies:** `6.2`.

  * **DB Tables:** `port_market_quotes`.

  * **Tasks:**

    * Implement trade terminals at the Ports of LS, SF, and LV.

    * In `Tick_Minute`, recalculate commodity quotes according to the supply-and-demand formula:
      
      $$
      P_{\text{mid}}(i) = P_{\text{ref}}(i) \times \text{clamp}\left(\frac{Q_{\text{target}}(i)}{Q_{\text{curr}}(i) + 1}, \; 0.35, \; 3.00\right)
      $$

      computing the import price $P_{\text{buy}}$ and export price $P_{\text{sell}}$ with a spread of $\delta = 12\%$.

    * Implement the automatic `90 / 5 / 5` export revenue split:

      * $90\%$ — credited to the exporting enterprise's reserve/account.

      * $5\%$ — paid to the delivering trucker (plus a $+20\%$ bonus for *The Long-Haul Trucker* role).

      * $5\%$ — state export tariff deposited into the State Government (`Government`) treasury.

  * **Definition of Done (DoD):** Mass-exporting steel to the Port of LS drives down the LS steel purchase quote, and export proceeds are distributed strictly in the 90% / 5% / 5% ratio.

* \[x\] **6.4. Freight Logistics and Trucking Exchange (`systems/mod_logistics.pwn`)**

  * **Dependencies:** `6.2`, `6.3`.

  * **DB Tables:** `logistics_contracts`.

  * **Tasks:**

    * Implement freight contract generation between extraction sites, factories, and ports.

    * Bind cargo loading and unloading directly to the physical mass and volume limits of the truck's cargo bed or tanker (`VEHICLE_TRUNK`).

    * Implement cargo hijacking (`HIJACKED`): if a freight truck is stolen or breached, criminals can physically unload the cargo from `VEHICLE_TRUNK` and fence it on the black market.

  * **Definition of Done (DoD):** A trucker accepts a contract, loads 10 tons of iron ore into their truck's cargo storage (physically increasing the truck's weight), delivers it to a steel mill, and receives their freight payout.

## Phase 7: Financial System, Unified Organizations, and Justice

**Phase Goal:** Implement the banking system, dirty-cash laundering, the unified engine for all 21+ factions with physical armored vaults, and the 100-level wanted system.

* \[x\] **7.1. Banking, Multi-Currency Cash, and Money Laundering (`systems/mod_banking.pwn`)**

  * **Dependencies:** Phase 2, Phase 6.

  * **DB Tables:** `bank_accounts`, `audit_logs`.

  * **Tasks:**

    * Implement whole-USD banking operations: opening an account (requires a valid SSN passport and no role prohibition such as *The Doomsday Cultist*), IBAN wire transfers, and withdrawing/depositing physical cash bundles (`item_def_id = 73`).

    * Support multi-currency physical cash bundles (`USD`, `EUR`, `CNY`) for barter and black-market trade.

    * Implement the **Money Laundering Pipeline**:

      * Illicit cash carries `meta_int1 = 1 (DIRTY)` and is rejected by standard ATMs.

      * The owner of a cash-intensive legal enterprise (bar, car wash, gas station, casino) can funnel dirty cash through the enterprise register with a $15\% - 25\%$ tax deduction, converting it into clean non-cash bank balance.

      * If an enterprise's daily laundering turnover exceeds $3\times$ the state average, dispatch an automatic financial anomaly alert to FBI/Treasury analysts.

  * **Definition of Done (DoD):** Dirty cash bundles cannot be deposited at an ATM, but can be laundered through a car wash register with tax withholding and FBI financial audit alerts.

* \[x\] **7.2. Unified Organization Engine and RBAC (`systems/mod_organizations.pwn`)**

  * **Dependencies:** `2.3`, `7.1`.

  * **DB Tables:** `organizations`, `organization_ranks`.

  * **Tasks:**

    * Load all 21 permanent factions and player-created organizations into RAM.

    * Implement in-game registration of new organizations (applying the $-25\%$ registration discount for *The Oligarch Exile*) and creation of internal tactical sub-units (SWAT, DEA).

    * Implement the custom rank builder (`organization_ranks`) with configurable RBAC permission bitmasks (vault access, armory access, fleet access, hiring/firing, radio management, corporate bank account access).

    * Implement physical armored treasury safes (`ORG_VAULT`): breaching a vault with explosives or lockpicks (`SAFE_CRACKING`) allows raiders to physically haul cash bundles and weapons out of a faction's treasury.

    * Enforce statutory jurisdiction via `legal_status` and `charter_flags` (including **FBI** domestic legal authority vs. **CIA** extralegal operations).

  * **Definition of Done (DoD):** Any organization leader can create a custom rank and grant it vault access, and a rival gang can physically breach and rob a cartel or corporate vault.

* \[x\] **7.3. 100-Level Wanted System, Prisons, and Warrant Decay (`systems/mod_justice.pwn`)**

  * **Dependencies:** `7.2`.

  * **DB Tables:** `characters`.

  * **Tasks:**

    * Implement the `0..100` wanted scale accounting for role modifiers (e.g., 50% reduction up to Level 10 for *The Spoiled Trust-Fund Kid*, double sentence for illegal arms possession for *The Gunrunner*).

    * Implement arrest processing and penal facility routing: `KPZ` (Levels $1\text{–}5$), `STATE_PRISON` (Levels $6\text{–}25$), `FEDERAL_SUPERMAX` (Levels $26\text{–}100$). Sentence duration = $\text{WantedLevel} \times 3600\text{ sec}$ of active online playtime.

    * Implement sentence reduction through penal labor (mining ore / cutting timber inside the prison yard).

    * Implement **Warrant Decay** in `Tick_Second`: verify non-AFK activity (`GetTickCount() - gLastPacketTick < 15000`); every $3600\text{ sec}$ of active online play while free automatically reduces `wanted_level` by `1`.

  * **Definition of Done (DoD):** An active wanted player loses 1 wanted level for every real-time hour of non-AFK gameplay; upon arrest, they are incarcerated for the exact number of hours matching their wanted level.

## Phase 8: Vehicles, Real Estate, and Telecommunications

**Phase Goal:** Complete the physical world environment: physical vehicle keys, multi-grade fuel, grand theft auto and chop shops, real estate with utility bills, and wiretappable telecommunications.

* \[x\] **8.1. Vehicles, Fuel Grades, and Maintenance (`entities/mod_vehicles.pwn` — Part 1)**

  * **Dependencies:** Phase 2, Phase 6.

  * **DB Tables:** `vehicles`.

  * **Tasks:**

    * Load and spawn vehicles bound to two persistent storages (`VEHICLE_GLOVEBOX` at $5\text{–}10\text{ L}$ and `VEHICLE_TRUNK` scaling from $300\text{ L}$ up to $100+\text{ tons}$ for freight trucks and tankers).

    * Enforce physical key verification (`item_def_id = 72`, `meta_int1 == vehicle_db_id`) for unlocking doors and starting the engine, plus key duplication.

    * Implement consumption and refueling across 3 fuel grades (`REGULAR`, `DIESEL`, `JET_FUEL`) at gas stations, accounting for *The Long-Haul Trucker*'s $-15\%$ fuel burn bonus and *The Grease Monkey*'s $+10\text{ km/h}$ top speed bonus.

    * Implement engine/body wear and field repairs using a `Mechanic's Wrench Kit`.

  * **Definition of Done (DoD):** A vehicle engine cannot be started without its matching physical key in inventory; pumping `REGULAR` gasoline into a `DIESEL` truck stalls and damages the engine.

* \[x\] **8.2. Vehicle Theft and Underground Chop Shops (`entities/mod_vehicles.pwn` — Part 2)**

  * **Dependencies:** `5.4`, `8.1`.

  * **Tasks:**

    * Implement `/lockpick` (picking vehicle door locks checked against `LOCKPICKING` and role perks) and `/breakwindow` (smashing a window and spawning `BROKEN_GLASS` and `BLOOD_DNA` forensic evidence).

    * Implement ignition hotwiring `/hotwire` (interactive text-dialog procedure governed by the `HOTWIRING` skill).

    * Implement underground chop shops (`CHOP_SHOP`): dismantling stolen vehicles into steel sheets, springs, and bearings deposited into the chop shop warehouse.

  * **Definition of Done (DoD):** A player without keys can smash a vehicle window, hotwire the ignition, drive the stolen car to a chop shop, and strip it down into industrial parts.

* \[x\] **8.3. Real Estate, Locks, and Municipal Utilities (`entities/mod_properties.pwn`)**

  * **Dependencies:** Phase 2, `7.1`.

  * **DB Tables:** `properties`.

  * **Tasks:**

    * Implement purchasing and renting residential and commercial properties (`TRAILER`, `APARTMENT`, `HOUSE`, `MANSION`, `COMMERCIAL`, `WAREHOUSE`, `GARAGE`).

    * Bind stationary storages (`PROPERTY_STASH`), door lockpicking (`/lockpick`), and single-kick door breaching (`/kickdoor`) for *The Ex-SWAT Breacher* role.

    * Implement daily electricity and water utility billing, utility shutoff upon delinquency, and state foreclosure after prolonged non-payment.

    * Implement vehicle garages for secure off-street parking.

  * **Definition of Done (DoD):** Failing to pay utility bills cuts off power in the house, and exceeding the debt threshold forecloses the property back to the state.

* \[x\] **8.4. Telephony, Burner Phones, and Radio Interception (`systems/mod_telecom.pwn`)**

  * **Dependencies:** `7.2`.

  * **DB Tables:** `telecom_sims`.

  * **Tasks:**

    * Implement mobile phone operation requiring an inserted SIM card (`meta_str` = phone number).

    * Differentiate standard SIM cards (linked to the buyer's `SSN` at purchase) from anonymous `Burner Phones` (`registered_ssn = NULL`, disposable after a call).

    * Implement portable transceivers (`Walkie-Talkie`) with tunable frequencies (`100.0 - 999.9 MHz`).

    * Implement wiretapping and radio interception for **FBI** and **CIA** agents (`FLAG_WIRETAP`): placing a target number under warrant wiretap and scanning active radio frequencies.

  * **Definition of Done (DoD):** Calls and SMS sent from a registered SIM card reveal the owner's SSN on FBI billing records, whereas a Burner Phone remains completely anonymous.

## Phase 9: Packet Anti-Cheat, Load Testing, and Linux DevOps

**Phase Goal:** Secure the server at the `Pawn.RakNet` network packet layer, validate closed-loop economic invariants under load, and prepare production Linux deployment infrastructure.

* \[x\] **9.1. Network Packet Anti-Cheat via `Pawn.RakNet` (`core/mod_anticheat.pwn`)**

  * **Dependencies:** All preceding phases.

  * **Tasks:**

    * Intercept incoming synchronization packets (`OnPlayerUpdate`, `IPacket:207` OnFoot, `IPacket:200` InCar, `IPacket:203` Aim):

      * **Anti-Weapon / Anti-Ammo Hack:** Immediate block/kick/ban upon detecting a client weapon or ammo count that does not match `gPlayerEquippedWeapon` and `ammo_count` in Layer 1.

      * **Anti-Teleport / AirBreak / SpeedHack:** Validate velocity vectors and coordinate deltas over $250\text{ ms}$ ticks accounting for vehicle model limits and server-authorized teleports.

      * **Anti-GodMode / NOP Damage:** Enforce server-authoritative HP and Armour synchronization.

      * **Anti-Packet Flood:** Rate-limit `OnDialogResponse` and command execution packets.

  * **Definition of Done (DoD):** Any attempt to spawn a weapon via cheat tools or teleport across the map is intercepted and blocked within $< 250\text{ ms}$ and logged to `audit_logs`.

* \[x\] **9.2. Integration and Economic Balance Testing**

  * **Tasks:**

    * Execute automated and manual test suites across all 25 starting roles (verifying starting capital, carry weight limits, perks, and drawbacks).

    * Verify closed-loop Zero-Faucet economy conservation (balancing raw extraction wages, crafting consumption, and port export payouts).

    * Run concurrency stress tests with 20+ players simultaneously accessing the same storage/corpse/trunk (verifying `gStorageMutex` locking).

  * **Definition of Done (DoD):** Zero memory leaks, zero item duplication under concurrent stress testing, and a stable server tickrate.

* \[x\] **9.3. Production Linux Environment Setup (DevOps)**

  * **Tasks:**

    * Configure the `systemd` unit `omp-server.service` with automatic crash recovery and raised file descriptor limits (`ulimit -n 65535`).

    * Configure a `cron` job for automated database backups every 6 hours (`mysqldump --single-transaction --quick | gzip`) with a 14-day rolling retention policy.

    * Configure log rotation for `log.txt` and `audit_logs`.

  * **Definition of Done (DoD):** The server runs as a managed Linux system service with automated periodic database backups.

## Phase 10: Dynamic Admin System, RBAC Ranks, and Multi-Level Admin Panel

**Phase Goal:** Replace the legacy numeric `admin_level` with a dynamic MySQL-backed RBAC system, seed a single system Root role with unrestricted authority, and implement a comprehensive 100% English admin panel (`/apanel` / `/ahelp`) for managing players, organizations, economy, inventories, vehicles, and world state — with mandatory auditing of every action.

**Phase Dependencies:** Phase 1 (`mod_audit`, `mod_database`, `mod_config`), Phase 2 (`mod_storage`, `mod_items`), Phase 3 (`mod_account`, `mod_character`, `mod_roles`, `mod_skills`), Phase 7 (`mod_organizations`, `mod_banking`), Phase 8 (`mod_vehicles`, `mod_properties`), Phase 9 (`mod_anticheat`), `0.3` (DB schema).

* \[x\] **10.1. Database Schema, RBAC Core, and System Root Role (`sql/003_admin_rbac.sql`, `systems/mod_admin.pwn`)**

  * **Dependencies:** `0.3`, `1.2`, `1.4`, Phase 3.

  * **Files:** `sql/003_admin_rbac.sql`, `systems/mod_admin.pwn`.

  * **DB Tables:** `admin_roles`, `admin_role_permissions`, `admin_punishments`, `accounts.admin_role_id`, extended `audit_logs` (`admin_account_id`, `target_account_id`, `target_char_id`).

  * **Tasks:**

    * Implement the administrative DDL from Section 2.7 of `TECH_CONTEXT.MD`: `admin_roles` (`name`, `level`, `is_root`, `is_system`, `permissions_mask`, `chat_color_hex`), `admin_role_permissions` (string `permission_key` + `is_allowed`), and `admin_punishments` (mute, warn, demorgan / admin jail, temporary/permanent ban).

    * In `sql/003_admin_rbac.sql`, seed **exactly one** system role — `Root Administrator` (`level = 100`, `is_root = 1`, `is_system = 1`, full permission bitmask). Prohibit creating additional Root roles at both the API and DB validation layers.

    * Implement in `systems/mod_admin.pwn` the RAM pools `sAdminRoles[MAX_ADMIN_ROLES]` and `sAdminRolePerms[MAX_ADMIN_ROLES][MAX_ADMIN_PERMISSIONS]`, per-player role caches, and the `E_ADMIN_PERM` enumeration covering all permission categories.

    * Implement the public API: `Admin_LoadRoles`, `Admin_IsRoot`, `Admin_HasPermission`, `Admin_GetRoleName`, `Admin_GetRoleLevel`, `Admin_AssignRole`, `Admin_RemoveRole`, `Admin_CreateRole`, `Admin_DeleteRole`, `Admin_SetRolePermission`, `Admin_Punish`, `Admin_Audit`.

    * Ban `admin_level >= X` checks in business logic; keep `accounts.admin_level` strictly as a legacy column with zero impact on authorization. The only RBAC bypass is `is_root = 1` inside `Admin_HasPermission`.

    * Load roles via blocking `mysql_query` exclusively in `OnGameModeInit`; execute all staff and permission mutations asynchronously via `mysql_tquery` with `gPlayerSessionToken` validation and target re-verification.

  * **Definition of Done (DoD):** A clean database contains only the `Root Administrator` role; an account with `is_root = 1` passes every permission check while an account without a role is denied; creating a custom role, granting it a single permission, and assigning it to an offline account persists in MySQL across server restarts.

* \[x\] **10.2. Multi-Level Dialog / TUI-Style Admin Panel `/apanel` (`ui/mod_admin_panel.pwn`)**

  * **Dependencies:** `10.1`, Phase 4 (`mod_dialogs`, `mod_commands`).

  * **DB Tables:** `admin_roles`, `admin_role_permissions`, `admin_punishments`, `audit_logs`.

  * **Tasks:**

    * Implement `/apanel` (main dashboard) and `/ahelp` (command and permission reference for the caller's current role) via `Pawn.CMD`; all titles, menu items, buttons, and notifications must be strictly in idiomatic English encoded in `Windows-1251`.

    * Build multi-level navigation: Main Menu $\rightarrow$ Categories (*Players*, *Organizations & Statuses*, *Economy*, *Inventory & Assets*, *Vehicles*, *World & Server*, *Roles & Staff*, *Audit & Anti-Cheat*) $\rightarrow$ Target Lists $\rightarrow$ Action Card $\rightarrow$ Confirmation. Store a server-side mapping `sPlayerAdminDialogMap[playerid][listitem]` for every page, never trusting raw client `listitem` indices.

    * Implement the in-game role editor (restricted to Root / `MANAGE_ADMINS` / `MANAGE_ROLES`): creating, renaming, changing `level`, and deleting custom roles, toggling category permissions via checkboxes, and viewing/modifying online and offline administrative staff.

    * Implement target search by ID, RP name, account username, and faction, paginated list views (`sPlayerApanelPage`), dialog anti-flood cooldowns (`300–500 ms`), and clean `Y_HOOKS_CONTINUE_RETURN_1` returns in `OnDialogResponse`.

    * Display the caller's active role title, `level`, and granted permissions in the `/apanel` header; hide or lock unauthorized items with an `"Insufficient permissions"` notice.

  * **Definition of Done (DoD):** A player without an admin role cannot open `/apanel`; a role with `ADMIN_PANEL_ACCESS` accesses only its permitted categories; Root can create a new role, configure its permission matrix, and appoint an administrator entirely through in-game dialogs without editing code.

* \[x\] **10.3. Player, Faction, Inventory, and Vehicle Management Tools**

  * **Dependencies:** `10.1`, `10.2`, Phase 2, Phase 3, Phase 7, Phase 8.

  * **DB Tables:** `accounts`, `characters`, `character_skills`, `organizations`, `organization_ranks`, `storages`, `storage_items`, `vehicles`, `properties`, `bank_accounts`, `audit_logs`.

  * **Tasks:**

    * **Players:** `/goto`, `/gethere`, `/freeze`, `/unfreeze`, `/slap`, `/setstat` (HP, Armour, hunger, thirst, stamina, stress), `/setskin`, `/kick`, `/quietkick`, `/mute`, `/warn`, `/jail` (admin jail / demorgan), `/setwanted`, `/skills`, `/setlicenses`, `/setlevel`, `/setexp`, `/setstatus`, `/setcash`, `/setbank`, `/cleardebt`, `/setdebt`.

    * **Organizations:** `/setleader` and `/setfrac` — assigning oneself or any player to any of the 21 permanent factions (or dynamic organizations) at any rank gated by `ORG_SET_LEADER` / `ORG_SET_MEMBER` and updating `characters.org_id` / `org_rank_id`; managing organization ranks via `ORG_MANAGE_RANKS`.

    * **Inventory & Assets:** Inspecting and editing any player's inventory, vehicle trunk, glovebox, faction vault, or enterprise warehouse; `/giveitem` for any of the **91+ items** (`item_def_id` `1..91+`) with custom quantity, durability, loaded ammo, and `meta_int1` / `meta_int2` / `meta_str`; clearing inventories; granting/revoking properties and enterprises. All storage mutations must execute exclusively through `Storage_GiveItem` / `Storage_TransferItem` / `Storage_RemoveItem` while holding `gStorageMutex`.

    * **Vehicles:** Spawning temporary or persistent vehicles by model/ID, issuing physical keys (`item_def_id = 72`, `meta_int1 = vehicle_db_id`), refueling, repairing, flipping, teleporting vehicles to oneself or oneself into a vehicle, deleting and respawning vehicles — all guarded by `VEH_*` permissions and logged to `audit_logs`.

    * **World & Server:** Teleporting by coordinates/waypoint/interior/virtual world, changing weather and world time, broadcasting global announcements `/ao`, browsing audit and anti-cheat logs, and triggering an emergency synchronous DB save (`/asave`).

    * Every operation must verify its specific permission key via `Admin_HasPermission` and invoke `Admin_Audit` recording `admin_id`, `target_id`, action type, and parameters (amounts, `item_def_id`, quantity, and outcome).

  * **Definition of Done (DoD):** An administrator with `INV_GIVE_ITEM` spawns an item into a trunk and sees the corresponding entry in `audit_logs`; an administrator lacking `ORG_SET_LEADER` is denied; granting cash or items never causes duplication bugs or bypasses audit logging.

* \[x\] **10.4. Spectator Mode `/sp`, Punishments/Bans, and Full Action Auditing**

  * **Dependencies:** `10.1`, `10.2`, `10.3`, Phase 9 (`mod_anticheat`).

  * **DB Tables:** `admin_punishments`, `accounts` (`is_banned`, `ban_reason`, `ban_expires_at`, `last_ip`, `last_hwid`), `characters` (`jail_seconds_left`, `jail_type`, `wanted_level`), `audit_logs`.

  * **Tasks:**

    * Implement `/sp [id]` — spectator mode using `PlayerSpectatePlayer`, tracking `sPlayerSpectateTarget`, safe camera restoration on exit, and a real-time spectator HUD displaying the target's name, ID, HP, armour, ping, vehicle, coordinates, interior, virtual world, and quick-action buttons (freeze, slap, kick, ban, heal).

    * Implement temporary and permanent online and offline bans by username, IP, and HWID: writing to `accounts`, `admin_punishments`, and `audit_logs`; unbanning (`/unban`) guarded by `PLAYER_UNBAN`; silent kicking without public chat broadcasts.

    * Implement mutes, warns, and admin jail (demorgan) with TTL countdowns and automatic expiration in `Tick_Second`; all active punishments appear under `/apanel` $\rightarrow$ *Audit & Anti-Cheat* and can be revoked by authorized roles.

    * Implement in-game browsing of audit and anti-cheat logs filtered by administrator, target, action type, and timestamp, with pagination and SQL-injection-safe output.

    * Guarantee that every privileged action (including access denials) writes an immutable record to `audit_logs`; restrict `/asave` exclusively to roles with `SERVER_SAVE`.

  * **Definition of Done (DoD):** `/sp` displays live HP, ping, and vehicle telemetry for the target and exits cleanly without camera lockups; offline HWID bans block connection attempts; mutes expire automatically on TTL; every admin action is traceable in `audit_logs`.

## Phase 11: Docker Containerization, Multi-Stage Build, `.env` Configuration, and Docker Compose

**Phase Goal:** Transition the build and deployment pipeline of **SAN ANDREAS RP** into a fully reproducible containerized workflow featuring a two-stage (`Multi-Stage`) `main.amx` build, an isolated `Docker Compose` network (`open.mp` + `MariaDB 10.11`), dynamic `.env` configuration with zero hardcoded secrets, and persistent `Docker Volumes`.

**Phase Dependencies:** Phase 0 (`config.json`, `build.sh`, `sql/001_schema.sql`, `sql/002_seed_data.sql`), Phase 1 (`core/mod_database.pwn`), Phase 9 (`deploy/`), Phase 10 (`sql/003_admin_rbac.sql`).

* \[x\] **11.1. Multi-Stage `Dockerfile`, `.dockerignore`, and `docker-entrypoint.sh`**

  * **Dependencies:** `0.1`, `0.2`, `9.3`.

  * **Files:** `Dockerfile`, `.dockerignore`, `docker-entrypoint.sh`.

  * **Tasks:**

    * Implement the **`builder`** stage (`debian:bookworm-slim` + `i386` runtime): copy `qawno/`, `build.sh`, and `gamemodes/`, verify `Windows-1251 (CP1251)` encoding without UTF-8 BOM, and compile `gamemodes/main.pwn` $\rightarrow$ `gamemodes/main.amx` with flags `-O2 -d1` (failing the image build on any compiler `warning` or `error`).

    * Implement the minimal **`runtime`** stage (`debian:bookworm-slim` with 32-bit libraries `libc6:i386`, `libstdc++6:i386`, `libgcc-s1:i386`, `libatomic1:i386`, `libmariadb3:i386`, `libssl3:i386`, plus `jq` and `mariadb-client`), copying **only** `omp-server`, `log-core.so`, `components/`, `plugins/`, `models/`, `scriptfiles/`, `config.json`, and the compiled `gamemodes/main.amx` — excluding all `.pwn` source files and the compiler.

    * Configure the `runtime` container to run as an unprivileged user `ompuser` (`UID 1000`, `GID 1000`).

    * Implement `docker-entrypoint.sh` (`set -euo pipefail`): inject `OMP_*` environment variables into `config.json` via `jq`, generate `scriptfiles/mysql.ini` and `./mysql.ini` (`chmod 0600`), wait for database readiness (`mysqladmin ping` / `mariadb-admin ping`), and hand over execution via `exec ./omp-server` (PID 1).

  * **Definition of Done (DoD):** The image builds cleanly via `docker build`, the final runtime layer contains zero `.pwn` files or `qawno/`, and `omp-server` launches under `ompuser` with dynamically generated `config.json` and `mysql.ini`.

* \[x\] **11.2. `docker-compose.yml` Orchestration, MariaDB 10.11, and Persistent Volumes**

  * **Dependencies:** `0.3`, `0.4`, `10.1`, `11.1`.

  * **Files:** `docker-compose.yml`.

  * **Tasks:**

    * Define the `db` (`mariadb:10.11`, `--character-set-server=utf8mb4`, `--collation-server=utf8mb4_unicode_ci`) and `omp-server` services connected over an internal isolated bridge network `sar_network` (`sar_net`) without exposing port `3306` to the host machine.

    * Configure a `healthcheck` on `db` (`mariadb-admin ping`), `depends_on: db: condition: service_healthy` on `omp-server`, `restart: unless-stopped`, `ulimits` (`nofile: 65535`), and port mappings `${OMP_PORT:-7777}:7777/udp` and `${OMP_PORT:-7777}:7777/tcp`.

    * Mount the named volume `sar_mysql_data:/var/lib/mysql`, automatic schema and seed initialization scripts in `/docker-entrypoint-initdb.d/` (`001_schema.sql`, `002_seed_data.sql`, `003_admin_rbac.sql`, `004_english_localization_update.sql` in `:ro` mode), and persistent bind mounts `./scriptfiles:/opt/omp-server/scriptfiles`, `./logs:/opt/omp-server/logs`, and `./backups:/backups`.

  * **Definition of Done (DoD):** `docker compose config --quiet` validates with zero errors; on first launch against an empty volume, MariaDB automatically initializes all 25 tables, 91+ item definitions, 21 permanent factions, and the `Root Administrator` role.

* \[x\] **11.3. Environment Configuration via `.env` and `mod_database.pwn` Integration**

  * **Dependencies:** `1.3`, `11.1`, `11.2`.

  * **Files:** `.env.example`, `.gitignore`, `gamemodes/modules/core/mod_database.pwn`.

  * **Tasks:**

    * Create a comprehensive `.env.example` template documenting all DBMS variables (`MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`, `MYSQL_ROOT_PASSWORD`, `MYSQL_CHARSET=cp1251`, `MYSQL_POOL_SIZE=12`), `open.mp` server variables (`OMP_SERVER_NAME`, `OMP_LANGUAGE`, `OMP_MAX_PLAYERS`, `OMP_PORT`, `OMP_RCON_ENABLE`, `OMP_RCON_PASSWORD`), and backup settings (`SARP_BACKUP_DIR`, `SARP_BACKUP_RETENTION_DAYS`).

    * Ensure `.env`, `.env.*` (except `!.env.example`), `mysql.ini`, `scriptfiles/mysql.ini`, `*.amx`, `logs/`, and `backups/` are excluded in `.gitignore`.

    * Update `gamemodes/modules/core/mod_database.pwn` to load `mysql.ini` via `mysql_connect_file("mysql.ini")` and the `Internal_LoadDbConfigFromIni` parser (including `pool_size` / `MYSQL_POOL_SIZE`) with a fallback to `mysql_connect`, preserving the mandatory `mysql_set_charset("cp1251", gMySQL)` call and 12-thread asynchronous pool.

  * **Definition of Done (DoD):** Zero hardcoded production secrets exist in the repository; `mod_database.pwn` compiles in `CP1251` with `0 errors, 0 warnings` and connects to MySQL using parameters injected from `.env` / `mysql.ini`.

* \[x\] **11.4. CI/CD Build and Container Verification Pipeline (`.github/workflows/ci.yml`)**

  * **Dependencies:** `11.1`, `11.2`, `11.3`.

  * **Files:** `.github/workflows/ci.yml`.

  * **Tasks:**

    * Configure an automated GitHub Actions workflow triggered on `push` and `pull_request`: verify `CP1251` source encoding, compile via `./build.sh` (`0 warnings`), apply `sql/001..004_*.sql` against a `mariadb:10.11` service container, validate `docker compose config --quiet`, and test-build both `builder` and `runtime` Docker stages.

  * **Definition of Done (DoD):** Any `CP1251` encoding violation, SQL schema error, or broken `Dockerfile` / `docker-compose.yml` is automatically caught and blocked by CI.

## Phase 12: Unified Interaction System (Command-First UX), Context Menu `/act` (`Y`), Inventory `/inv` (`N`), Main Menu `/mm`, Command Codex `/help`, and Reports `/report`

**Phase Goal:** Implement the **Command-First & Keybind-Wrapper** architecture (100% feature parity between PC and Android/iOS mobile clients), bind hardware shortcut keys (`Y` $\rightarrow$ `/act`, `N` $\rightarrow$ `/inv`, `H`/`LALT` $\rightarrow$ `/mm`), and build the intelligent $3.0\text{ m}$ contextual environment scanner `/act`, the character main menu `/mm`, the multi-page command codex `/help`, the `/gps` navigator, `/settings` with `bcrypt` password changing, and the `/report` ticket queue integrated into `/apanel`.

**Phase Dependencies:** Phase 1 (`mod_config`, `mod_utils`, `mod_audit`), Phase 2 (`mod_items`, `mod_storage`), Phase 3 (`mod_account`, `mod_character`, `mod_roles`, `mod_skills`), Phase 4 (`mod_survival`, `mod_hud`, `mod_dialogs`, `mod_commands`), Phases 5–8 (`mod_medical`, `mod_forensics`, `mod_crafting`, `mod_economy`, `mod_ports`, `mod_logistics`, `mod_banking`, `mod_organizations`, `mod_justice`, `mod_vehicles`, `mod_properties`, `mod_telecom`), Phase 10 (`mod_admin`, `mod_admin_panel`).

* \[x\] **12.1. Command-First Audit Across All Modules and Unified Keybindings (`Y` / `N` / `H` / `LALT`)**

  * **Dependencies:** Phases 2–10.

  * **Files:** `ui/mod_commands.pwn`, `ui/mod_dialogs.pwn`, `entities/mod_vehicles.pwn`, `entities/mod_properties.pwn`, `entities/mod_account.pwn`, `entities/mod_character.pwn`.

  * **Tasks:**

    * Audit all modules and guarantee dedicated console commands (`Pawn.CMD`) and short mobile-friendly aliases for every gameplay action: `/give`, `/pay`, `/frisk`, `/search`, `/pickpocket`, `/triage`, `/treat`, `/cuff`, `/uncuff`, `/arrest`, `/showpass` (`/pass`), `/showlic` (`/lic`), `/engine` (`/vengine`, `/en`), `/lock` (`/vlock`), `/trunk`, `/glovebox`, `/refuel`, `/repair`, `/lockpick`, `/breakwindow`, `/hotwire`, `/chopshop` (`/chop`), `/house` (`/property`, `/prop`, `/rent`), `/paybills` (`/payutils`), `/garage` (`/vunpark`), `/vpark`, `/mine`, `/deliver`, `/craft`, `/biz`, `/market`, `/port`, `/contracts`, `/bank`, `/launder`, `/phone`, `/call`, `/sms`, `/radio`, `/sim`, `/evidence`.

    * Configure thin keybind wrappers in `OnPlayerKeyStateChange` (`ui/mod_dialogs.pwn`) with an anti-flood cooldown (`350 ms`): `KEY_YES` (`Y`) $\rightarrow$ `/act`, `KEY_NO` (`N`) $\rightarrow$ `/inv`, `KEY_CTRL_BACK` (`H`) / `KEY_WALK` (`LALT` on foot) $\rightarrow$ `/mm`.

  * **Definition of Done (DoD):** Every gameplay action on the server can be triggered both via hardware hotkeys/menus on PC and via direct text commands on mobile clients.

* \[x\] **12.2. Contextual Environment and Player Interaction Scanner `/act` (`ui/mod_dialogs.pwn`)**

  * **Dependencies:** `12.1`.

  * **Files:** `ui/mod_dialogs.pwn`.

  * **Tasks:**

    * Implement `/act` (`/interact`, hotkey `Y`) scanning the player's surroundings within a $3.0\text{ m}$ radius and building a dynamic English `DIALOG_STYLE_TABLIST_HEADERS` menu.

    * Include in the scanner: nearby players (opening the player interaction card `DIALOG_ACT_PLAYER_CARD`), vehicles (from inside the cabin or outside), world containers (`CORPSE_LOOT`, `WORLD_DROP`), property doors and interiors, garages, quarries/oil rigs/sawmills/farms, workbenches and factories, port terminals, bank branches, faction vaults (`ORG_VAULT`), and physical forensic evidence (`forensic_evidence`).

    * Enforce strict server-side row mapping via `sPlayerActTypeMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` and `sPlayerActTargetMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` with distance and state re-validation inside `OnDialogResponse`.

  * **Definition of Done (DoD):** Pressing `Y` or typing `/act` lists only genuinely reachable targets within $3.0\text{ m}$ and dispatches the exact same authoritative handlers as the dedicated commands.

* \[x\] **12.3. Character Main Menu `/mm`, Dynamic Command Codex `/help`, Settings `/settings`, and GPS `/gps` (`ui/mod_main_menu.pwn`)**

  * **Dependencies:** `12.1`, `12.2`.

  * **Files:** `ui/mod_main_menu.pwn`, `gamemodes/main.pwn`.

  * **Tasks:**

    * Implement `/mm` (`/menu`) in English featuring 8 root entries: `Character Statistics` (`/stats`), `Skills & Role Perks` (`/skills`), `Server Help & Command Codex` (`/help`), `Contact Administration` (`/report`), `Interface & Account Settings` (`/settings`), `GPS & Key Locations` (`/gps`), plus quick shortcuts to `/act` and `/inv`.

    * Implement the multi-page command manual `/help` (`/commands`, `/cmds`, `/codex`, `/faq`) organized into 7 categories, including a dynamic section displaying commands specific to the player's current organization.

    * Implement `/settings`: toggling the survival TextDraw HUD (`/hud`), newcomer hints, chat display options, and a two-step account password change flow via `bcrypt_verify` and `bcrypt_hash` (`cost = 12`).

    * Implement `/gps` (`/nav`): radar navigator covering 20 key state locations across 5 categories (plus a clear-checkpoint option) with automatic waypoint clearing in `OnPlayerEnterCheckpoint`.

  * **Definition of Done (DoD):** Players open `/mm` via command or `H`/`LALT`, inspect full character stats and all 41 skills by category, browse `/help`, set GPS waypoints, and change their account password persisted as a new bcrypt hash in MySQL.

* \[x\] **12.4. Player Report Queue `/report` and `/apanel` Integration (`ui/mod_main_menu.pwn`, `ui/mod_admin_panel.pwn`)**

  * **Dependencies:** `10.2`, `12.3`.

  * **Files:** `ui/mod_main_menu.pwn`, `ui/mod_admin_panel.pwn`.

  * **Tasks:**

    * Implement `/report` (`/ask`, `/rep`) and the report submission dialog in `/mm` with anti-spam cooldown protection (`60 sec`) and message length validation (`4..130` characters).

    * Create the active report queue `sAdminReports[MAX_ADMIN_REPORTS]` with instant broadcasts to online administrators.

    * Integrate the `Player Reports` section into `/apanel` (`ui/mod_admin_panel.pwn`) and the `/reports` command: viewing queued tickets, replying to the player via dialog or `/ans [id] [text]` (`/pm`), jumping directly into `/sp` spectate mode or `/goto` teleporting to the reporter, closing tickets, and recording every action in `Admin_Audit`.

  * **Definition of Done (DoD):** A player submits a ticket via `/report`, an administrator opens it in `/apanel` $\rightarrow$ `Player Reports` (or `/reports`), replies via dialog or `/ans`, and the entire lifecycle is logged in `audit_logs`.

## Phase 13: Universal Real Estate Constructor, Interior Presets & Organization Vault/Armory Points

**Phase Goal:** Upgrade the real estate and faction headquarters architecture with classic GTA SA green/blue house pickups (`model 1273` / `1272`), a built-in registry of 22+ GTA SA interior presets (`gInteriorPresets`) with isolated virtual worlds (`10000 + property_db_id`), an in-game admin property constructor (`/createprop`, `/editprop`, `/delprop`, `/setpropgarage`), and dynamic Organization Vault & Zero-Faucet Armory Requisition markers (`/orgsetpoint`, `/armory`).

**Phase Dependencies:** Phase 1 (`mod_config`, `mod_database`, `mod_audit`), Phase 2 (`mod_items`, `mod_storage`), Phase 7 (`mod_organizations`), Phase 8 (`mod_properties`, `mod_vehicles`), Phase 10 (`mod_admin`, `mod_admin_panel`), Phase 12 (`mod_dialogs`).

* \[x\] **13.1. SQL Migration for Extended Properties and Organization Vault/Armory Coordinates (`sql/005_properties_and_armory.sql`)**

  * **Dependencies:** `0.3`, `10.1`.

  * **Files:** `sql/005_properties_and_armory.sql`, `docker-compose.yml`.

  * **DB Tables:** `properties`, `organizations`.

  * **Tasks:**

    * Create an idempotent SQL migration `sql/005_properties_and_armory.sql` extending `properties` with `name` (`VARCHAR(64)`), `preset_id` (`TINYINT UNSIGNED`), `garage_x`, `garage_y`, `garage_z`, `garage_a`, and expanding `prop_type` (`ORG_HQ`) and `ownership` (`ORG_OWNED`).

    * Extend `organizations` with physical Vault Safe coordinates (`vault_x`, `vault_y`, `vault_z`, `vault_interior`, `vault_vw`) and Armory Equipment Marker coordinates (`armory_x`, `armory_y`, `armory_z`, `armory_interior`, `armory_vw`), initializing default coordinates from each organization's headquarters.

  * **Definition of Done (DoD):** `sql/005_properties_and_armory.sql` executes cleanly on MariaDB 10.11 / MySQL 8.0+ without breaking existing rows.

* \[x\] **13.2. Classic Green House Pickups, 22+ GTA SA Interior Presets, and Isolated Virtual Worlds (`entities/mod_properties.pwn`)**

  * **Dependencies:** `13.1`, `8.3`.

  * **Files:** `entities/mod_properties.pwn`.

  * **Tasks:**

    * Render a classic GTA SA dynamic house pickup at every property's exterior `(ext_x, ext_y, ext_z)` via `CreateDynamicPickup`: `model 1273` (green house) when `STATE_FOR_SALE` or `STATE_FOR_RENT`, and `model 1272` (blue house) when `PRIVATE` or `ORG_OWNED`, paired with an informative English 3D text label.

    * Implement the constant table `gInteriorPresets` containing 22+ pre-configured GTA SA interiors (trailers, houses, mansions, 24/7 & office commercial interiors, warehouses, garages, and LSPD/SFPD/LVPD/FBI command interiors) with exact `(int_x, int_y, int_z, interior_id)` coordinates.

    * Assign an isolated `virtual_world = 10000 + property_db_id` to every property instance so identical interior presets never collide.

  * **Definition of Done (DoD):** Every property displays a green (`1273`) or blue (`1272`) house pickup that updates dynamically when purchased, rented, or assigned to an organization, and players entering two properties with the same interior preset are isolated in separate virtual worlds.

* \[x\] **13.3. In-Game Admin Property Constructor (`/createprop`, `/editprop`, `/delprop`, `/setpropgarage`) (`systems/mod_admin.pwn`, `entities/mod_properties.pwn`, `ui/mod_admin_panel.pwn`)**

  * **Dependencies:** `10.1`, `10.2`, `13.2`.

  * **Files:** `systems/mod_admin.pwn`, `entities/mod_properties.pwn`, `ui/mod_admin_panel.pwn`.

  * **Tasks:**

    * Add `ADMIN_PERM_PROP_CREATE` and `ADMIN_PERM_PROP_EDIT` to `E_ADMIN_PERM` and `sAdminPermMeta` in `systems/mod_admin.pwn`.

    * Implement `/createprop` with an interactive dialog builder allowing an authorized admin standing at any exterior door to configure: Property Name, Property Type (`TRAILER`, `APARTMENT`, `HOUSE`, `MANSION`, `COMMERCIAL`, `WAREHOUSE`, `GARAGE`, `ORG_HQ`), Ownership (`STATE_FOR_SALE`, `STATE_FOR_RENT`, `PRIVATE` character ID, or `ORG_OWNED` faction ID), Interior Preset (`1..22+` with a live preview teleport option), Purchase/Rent Price, Storage Weight/Volume limits, Lock Level (`0..5`), Garage Capacity, and Garage Spawn point (`/setpropgarage`).

    * Implement `/editprop` and `/delprop` for live in-game modification or removal of properties with immediate MySQL persistence and `Admin_Audit` logging.

  * **Definition of Done (DoD):** An admin with `ADMIN_PERM_PROP_CREATE` creates a new LSPD precinct or residential house via `/createprop`, previews its interior preset, saves it to MySQL, and modifies it via `/editprop` with full audit trail entries.

* \[x\] **13.4. Organization Vault & Zero-Faucet Armory Requisition Markers (`/orgsetpoint`, `/armory`, `/act`) (`systems/mod_organizations.pwn`, `ui/mod_dialogs.pwn`)**

  * **Dependencies:** `7.2`, `12.2`, `13.1`.

  * **Files:** `systems/mod_organizations.pwn`, `ui/mod_dialogs.pwn`.

  * **Tasks:**

    * Add rank permission `ORG_PERM_MANAGE_POINTS` to `E_ORG_PERM` in `systems/mod_organizations.pwn` and expose it in the `/org` rank permissions matrix.

    * Render dynamic streamer pickups and 3D text labels for each organization's physical **Vault Safe** (`vault_x/y/z`, `vault_interior`, `vault_vw`) and **Armory Equipment Marker** (`armory_x/y/z`, `armory_interior`, `armory_vw`).

    * Implement `/orgsetpoint [vault|armory]` (and `/org` menu actions) allowing faction leaders/authorized officers to place or relocate their physical vault safe and armory locker inside their HQ or `ORG_OWNED` property, updating `storages` world coordinates and MySQL immediately.

    * Implement `/armory` and integrate it into `/act`: interacting at the Armory Marker opens a Zero-Faucet equipment requisition dialog where faction members draw weapons (with loaded ammo), body armor, walkie-talkies, handcuffs, tasers/nightsticks, and medical kits **directly from the organization's `vault_storage_id`** via `Storage_TransferItem` with `gStorageMutex` safety and `Audit_Log` tracking.

  * **Definition of Done (DoD):** A faction leader relocates their vault and armory inside their HQ using `/orgsetpoint`, and officers draw equipment at the armory marker via `/act` or `/armory` strictly from the faction's `vault_storage_id`.

## Phase 14: Caliber-Based Ammunition, Tactical Weapon Modifications, Multi-Class Body Armor & Helmets, Caliber Ballistics, and Mass-Scaled Explosives

**Phase Goal:** Transition firearms to physical caliber ammunition stacks in `PLAYER_LAYER1`, introduce the `AK-74` (`5.45x39mm Soviet`), implement an interactive Firearm Sub-Menu in `/inv` for installing/detaching tactical weapon modifications (`meta_int1` bitmask), cleaning, unjamming, filing off serial numbers, and disassembling firearms, replace flat weapon damage with caliber-driven ballistics and multi-class body armor (`Class II`, `Class IIIA`, `Class IV`, and `Ballistic Helmet`), and implement mass-scaled explosive shockwave & shrapnel physics (`35m` up to `300m`).

**Phase Dependencies:** Phase 1 (`mod_config`, `mod_audit`), Phase 2 (`mod_items`, `mod_storage`), Phase 3 (`mod_roles`, `mod_character`, `mod_skills`), Phase 4 (`mod_survival`, `mod_dialogs`), Phase 5 (`mod_weapons`, `mod_medical`, `mod_forensics`), Phase 6 (`mod_crafting`), Phase 7 (`mod_organizations`), Phase 11 (`docker-compose.yml`).

* \[x\] **14.1. Database Migration for Physical Caliber Ammunition, `AK-74`, Attachments, and Multi-Class Armor (`sql/006_ballistics_ammo_armor.sql`, `docker-compose.yml`, `entities/mod_items.pwn`)**

  * **Dependencies:** `0.4`, `2.1`, `6.1`, `11.2`.

  * **Files:** `sql/006_ballistics_ammo_armor.sql`, `docker-compose.yml`, `core/mod_config.pwn`, `entities/mod_items.pwn`, `systems/mod_crafting.pwn`.

  * **DB Tables:** `item_definitions`, `craft_recipes`, `craft_recipe_inputs`, `port_market_quotes`, `storage_items`.

  * **Tasks:**

    * Seed 10 physical ammunition & ordnance items (`item_def_id` `92..101`): `9x19mm Parabellum` (8g), `.50 Action Express` (20g), `12 Gauge Buckshot` (45g), `5.45x39mm Soviet` (11g), `7.62x39mm Soviet` (16g), `5.56x45mm NATO` (12g), `7.62x51mm NATO` (24g), `PG-7V Rocket` (2200g), `FIM-92 Missile` (3000g), and `Napalm Fuel Can` (100g).

    * Seed the `AK-74 Assault Rifle` (`ID 102`, chambered in `5.45x39mm Soviet`), `Weapon Oil` (`ID 103`), and 6 detachable tactical modifications (`ID 104..109`): `Suppressor (9mm / 5.45 / 5.56 / 7.62)`, `4x ACOG / PSO-1 Optical Scope`, `Tactical Stock`, `Vertical Foregrip`, `Extended 45-Rnd Magazine`, and `Tactical Sling`.

    * Seed graded ballistic protection items (`ID 110..114`): `Concealed Kevlar Vest (Class II, 2200g, can_layer2 = 1)`, `Tactical Plate Carrier (Class IIIA, 5500g)`, `Heavy Ceramic Armor (Class IV, 11500g)`, `Ballistic Helmet (2000g)`, and `Ceramic Armor Plate (1500g)`, plus Zero-Faucet crafting recipes (`ID 70..92`) and faction armory stocks.

    * Mount `sql/006_ballistics_ammo_armor.sql` into `/docker-entrypoint-initdb.d/` in `docker-compose.yml`.

  * **Definition of Done (DoD):** All 114 item definitions and 92 crafting recipes load cleanly into RAM and MySQL, and `docker compose config --quiet` validates with zero errors.

* \[x\] **14.2. Decoupled Caliber Ammunition & Interactive Firearm Modification Sub-Menu (`systems/mod_weapons.pwn`, `ui/mod_dialogs.pwn`, `entities/mod_character.pwn`, `entities/mod_roles.pwn`)**

  * **Dependencies:** `14.1`, `4.3`, `5.1`, `5.4`.

  * **Files:** `systems/mod_weapons.pwn`, `ui/mod_dialogs.pwn`, `entities/mod_character.pwn`, `entities/mod_roles.pwn`, `systems/mod_forensics.pwn`.

  * **Tasks:**

    * Transition firearms from internal `ammo_count` to physical caliber stacks in `PLAYER_LAYER1`: `Character_SyncLayer1Weapons` sums matching caliber rounds in `PLAYER_LAYER1` and calls `GivePlayerWeapon`; every shot in `OnPlayerWeaponShot` consumes 1 physical round from `PLAYER_LAYER1` and recalculates weight. When caliber rounds reach `0`, disarm the client weapon model while keeping the empty firearm item intact in `PLAYER_LAYER1`.

    * Store installed attachment bitflags in `meta_int1` (`E_WEAPON_MOD_FLAGS`: Suppressor, Optical Scope, Tactical Stock, Vertical Foregrip, Extended Mag, Tactical Sling).

    * Implement the interactive Firearm Sub-Menu in `/inv` (`DIALOG_INV_FIREARM_SUBMENU`): *Equip / Holster*, *Attach Modification*, *Detach Modification*, *Clean & Oil Weapon* (consumes `Weapon Oil` or `Gunsmith Kit` durability), *Clear Jam* (`/clearjam`), *File Off Serial Number* (`GUNSMITHING >= 400` + `Gunsmith Kit`, zeroing `meta_int2`), and *Disassemble for Parts* (`GUNSMITHING >= 500`, salvaging steel sheets and springs).

    * Implement attachment mechanics: Suppressors block `BULLET_CASING` forensic spawns; Optical Scopes toggle zoomed aiming via `/scope` (`/optic`, `/zoom`) and extend effective range by $+35\%$; Stocks and Foregrips reduce recoil and arm-fracture weapon drop probability; Tactical Slings reduce carried firearm weight by $25\%$.

  * **Definition of Done (DoD):** Firing rounds consumes physical caliber cartridges from `PLAYER_LAYER1`; attaching a Suppressor stops shell casing evidence; attaching a Tactical Sling reduces an AK-74's weight from $3600\text{ g}$ to $2700\text{ g}$; filing off a serial number marks the weapon as untraceable contraband.

* \[x\] **14.3. Server-Authoritative Caliber Ballistics, Multi-Class Body Armor & Helmets, and Mass-Scaled Explosives (`systems/mod_medical.pwn`, `systems/mod_weapons.pwn`, `systems/mod_survival.pwn`)**

  * **Dependencies:** `14.1`, `14.2`, `5.2`.

  * **Files:** `systems/mod_medical.pwn`, `systems/mod_weapons.pwn`, `systems/mod_survival.pwn`, `systems/mod_organizations.pwn`.

  * **Tasks:**

    * Replace flat damage in `OnPlayerTakeDamage` with caliber-based ballistics: unprotected `Head (9)` shots deal instant lethal headshot damage; `Ballistic Helmet` absorbs pistol/buckshot and long-range hits with a concussion effect while close-range high-velocity rifle rounds (`5.45`, `5.56`, `7.62`) penetrate.

    * Implement caliber torso damage and penetration profiles (`9x19mm` 24 HP, `.50 AE` 48 HP, `5.45x39mm` 42 HP, `5.56x45mm` 48 HP, `7.62x39mm` 55 HP, `7.62x51mm` 90 HP, `12 Gauge` $8 \times 14\text{ HP}$ close range with $>35\text{ m}$ falloff) against graded `Class II`, `Class IIIA`, and `Class IV` body armors.

    * Implement `Weapons_DetonateExplosive` and `Medical_ApplyExplosionTrauma` with mass-scaled blast and shrapnel radii up to `100m–300m` based on explosive charge mass in grams (Frag Grenade `0.4kg` $\rightarrow$ `35m`; Satchel/C4 charges `2kg..50kg+` $\rightarrow$ `100–150m` lethal blast radius and `250–300m` shrapnel/concussion radius).

  * **Definition of Done (DoD):** Armor classes mitigate incoming caliber damage according to ballistic ratings; headshots without a helmet are lethal; explosive detonations apply distance-scaled barotrauma, shrapnel bleeding, and concussion across their mass-scaled radius.

## Phase 15: Player-Driven Enterprise Constructor, Non-Admin Work-Node Configurator & Dynamic Work-Node Yield System

**Phase Goal:** Empower players and organizations to found both state-registered legal enterprises and unregistered clandestine underground labs/plantations (`/foundbiz`), configure their spatial layout, pickup models, and physical work nodes without administrator privileges (`/editbiz`), enforce Law Enforcement contraband raids on unregistered operations (`/raidbiz`), and replace static resource extraction amounts with a deterministic-yet-dynamic circumstance-driven work-node yield engine (`Crafting_CalculateDynamicNodeYield`).

**Phase Dependencies:** Phase 1 (`mod_config`, `mod_database`, `mod_audit`), Phase 2 (`mod_items`, `mod_storage`), Phase 3 (`mod_roles`, `mod_skills`, `mod_character`), Phase 4 (`mod_survival`, `mod_dialogs`, `mod_commands`), Phase 6 (`mod_crafting`, `mod_economy`), Phase 7 (`mod_organizations`), Phase 8 (`mod_properties`), Phase 11 (`docker-compose.yml`), Phase 12 (`mod_main_menu`).

* \[x\] **15.1. Database Schema Extensions for Player Enterprises and Custom Work Nodes (`sql/010_player_enterprises.sql`, `docker-compose.yml`, `core/mod_config.pwn`)**

  * **Dependencies:** `0.3`, `6.1`, `6.2`, `11.2`.

  * **Files:** `sql/010_player_enterprises.sql`, `docker-compose.yml`, `core/mod_config.pwn`, `entities/mod_properties.pwn`.

  * **DB Tables:** `enterprises`, `enterprise_work_points`.

  * **Tasks:**

    * Create an idempotent SQL migration `sql/010_player_enterprises.sql` extending `enterprises` with `is_registered TINYINT(1) NOT NULL DEFAULT 1` (`1` = legal state-registered enterprise, `0` = clandestine underground lab / street plantation), `property_id INT UNSIGNED DEFAULT NULL` (optional link to an owned/rented `properties.id`), `max_work_nodes TINYINT UNSIGNED NOT NULL DEFAULT 6`, `interior INT NOT NULL DEFAULT 0`, `virtual_world INT NOT NULL DEFAULT 0`, `pickup_model SMALLINT UNSIGNED NOT NULL DEFAULT 1274`, and adding `'WORKBENCH_CHEM'` to the `enterprise_type` ENUM.

    * Extend `enterprise_work_points` with `object_model SMALLINT UNSIGNED NOT NULL DEFAULT 0` and `output_item_id SMALLINT UNSIGNED NOT NULL DEFAULT 0` so player-configured work nodes persist custom 3D prop models and output commodities across server restarts.

    * Mount `./sql/010_player_enterprises.sql:/docker-entrypoint-initdb.d/010_player_enterprises.sql:ro` in `docker-compose.yml` and centralize Phase 15 ownership caps, clearance distances, state registration fees, clandestine setup costs, and upgrade constants in `core/mod_config.pwn`.

  * **Definition of Done (DoD):** `sql/010_player_enterprises.sql` executes cleanly on MariaDB 10.11 / MySQL 8.0+, `docker compose config --quiet` validates with zero errors, and `enterprises` / `enterprise_work_points` load all extended columns into RAM on startup.

* \[x\] **15.2. Player Enterprise Constructor `/foundbiz` — Legal State-Registered vs. Clandestine Underground Operations & Law Enforcement Raids `/raidbiz` (`systems/mod_economy.pwn`, `systems/mod_crafting.pwn`)**

  * **Dependencies:** `15.1`, `6.2`, `7.2`, `8.3`.

  * **Files:** `systems/mod_economy.pwn`, `systems/mod_crafting.pwn`.

  * **DB Tables:** `enterprises`, `storages`, `storage_items`, `organizations`, `audit_logs`.

  * **Tasks:**

    * Implement `/foundbiz` with a full-featured interactive constructor (`DIALOG_FOUNDBIZ_MAIN`) allowing characters (up to `MAX_PLAYER_ENTERPRISES = 2`) and organization leaders (up to `MAX_ORG_ENTERPRISES = 3`) to select registration mode, enterprise type, ownership, custom name, pickup model (`1274`, `1271`, `1210`, `3096`, `1225`, `804`), work mode (`MANUAL_EXTRACT` vs. `CARRY_PROP`), and initial `reserve_usd`, enforcing a minimum `25.0 m` clearance from existing enterprises and work nodes.

    * **Mode 1 — Legal State-Registered Enterprise (`is_registered = 1`):** Require `CITIZEN` status with a valid `SSN`, validate placement inside an owned/rented `COMMERCIAL`, `WAREHOUSE`, `GARAGE`, or `ORG_HQ` property (or rural outdoor placement $\ge 60.0\text{ m}$ outside city centers for `FARM`, `SAWMILL`, `MINE_ORE`, `OIL_RIG`), collect the `$10,000 USD` state registration fee (`-25%` discount to `$7,500 USD` for *The Oligarch Exile*, credited directly to the State `Government` treasury), and broadcast an official `[State Registry]` dispatch to online `Government` and `FBI` members.

    * **Mode 2 — Clandestine / Underground Operation (`is_registered = 0`):** Open to all characters including undocumented `IMMIGRANT` roles with zero notification to `Government` or `FBI`. Enforce indoor placement inside an owned/rented `GARAGE`, `TRAILER`, `HOUSE`, `WAREHOUSE`, or `APARTMENT` (`virtual_world > 0`) for indoor labs (`FACTORY`, `REFINERY`, `WORKBENCH_CHEM`, `CHOP_SHOP`), or outdoor placement $\ge 80.0\text{ m}$ from Government, Police, Hospital, Bank, and Port hubs for illegal outdoor plantations (`FARM`, `SAWMILL`), consuming `$2,500 USD` setup cash plus physical building materials (`2x Steel Sheet` + `2x Synthetic Plastic` for indoor labs, or `2x Planks` + `2x Raw Water` for outdoor plantations) atomically under `gStorageMutex`.

    * **Law Enforcement Raid Mechanic (`/raidbiz`):** Authorize on-duty `LSPD`, `SFPD`, `LVPD`, `SASD`, and `FBI` officers standing within `4.0 m` of an unregistered (`is_registered == 0`) enterprise to seize contraband and `reserve_usd` into the agency's `ORG_VAULT` and dismantle/destroy the illegal operation with full `Audit_Log` recording.

  * **Definition of Done (DoD):** Citizens can legally register enterprises with state treasury fees and registry dispatches, undocumented immigrants can build hidden indoor labs or wilderness plantations using physical materials, and police/FBI officers can raid and dismantle unregistered operations via `/raidbiz`.

* \[x\] **15.3. Non-Admin Enterprise & Work-Node Configurator `/editbiz` and `/biz` Parity (`systems/mod_economy.pwn`, `ui/mod_dialogs.pwn`, `ui/mod_commands.pwn`, `ui/mod_main_menu.pwn`)**

  * **Dependencies:** `15.2`, `6.1`, `6.2`, `12.2`, `12.3`.

  * **Files:** `systems/mod_economy.pwn`, `systems/mod_crafting.pwn`, `ui/mod_dialogs.pwn`, `ui/mod_commands.pwn`, `ui/mod_main_menu.pwn`.

  * **DB Tables:** `enterprises`, `enterprise_work_points`, `storages`, `audit_logs`.

  * **Tasks:**

    * Implement `/editbiz` (`DIALOG_EDITBIZ_MAIN`) for enterprise owners and authorized faction leaders (`ORG_PERM_MANAGE_POINTS`) providing non-admin spatial and operational configuration:
      1. *Rename Enterprise* (updating 3D text labels and `enterprises.name`).
      2. *Relocate Main Pickup to My Position* (enforcing same property/zone and $\ge 25.0\text{ m}$ clearance from other enterprises).
      3. *Change Main Pickup Model* (`1274`, `1271`, `1210`, `3096`, `1225`, `804`).
      4. *Configure Work Mode* (`MANUAL_EXTRACT` vs. `CARRY_PROP`).
      5. *Manage Work Nodes (`enterprise_work_points`)*: Add Work Node at current position (up to `max_work_nodes = 6`, within `45.0 m` and same `interior`/`virtual_world`, costing `$250 USD` from `reserve_usd` or pocket cash), Move Existing Node to current `(X, Y, Z)`, Change Node 3D Object Model & Output Item (validated against the enterprise type and legal/clandestine status), Set Node Cooldown (`15..300 sec`), and Delete Work Node.
      6. *Upgrade Warehouse Storage Capacity* (spending `$2,500 USD` + `2x Steel Sheet` to expand `max_weight_g` by `+250 kg` and `max_volume_ml` by `+250 L`, up to `5,000 kg`).

    * Keep `/biz` as the unified operational dashboard for all owned enterprises (displaying `State-Registered` vs. `Clandestine / Unregistered` status and a direct shortcut to `/editbiz`), and integrate `/foundbiz`, `/editbiz`, and `/raidbiz` into `/act` (`Y`) and the `/help` command codex.

  * **Definition of Done (DoD):** An enterprise owner can add, relocate, customize, and delete work nodes and upgrade warehouse capacity via `/editbiz` without admin permissions, and manage daily finances and market orders seamlessly via `/biz`.

* \[x\] **15.4. Dynamic / Circumstance-Driven Work-Node Yield Physics (`systems/mod_crafting.pwn`)**

  * **Dependencies:** `15.1`, `15.3`, `3.2`, `3.3`, `4.1`, `6.1`.

  * **Files:** `systems/mod_crafting.pwn`.

  * **Tasks:**

    * Implement `Crafting_CalculateDynamicNodeYield(playerid, ent_slot, node_slot, breakdown[], breakdown_len)` replacing flat extraction quantities across both `MANUAL_EXTRACT` and `CARRY_PROP` modes with a 6-factor circumstance calculation:
      1. *Base Node Roll:* Random base roll between `6` and `14` units scaled by the enterprise's configured node efficiency.
      2. *Character Skill (`MINING_LOGGING`, `CHEMISTRY`, `SURVIVALISM`, `0..1000`):* Adds `0%` to `+40%` yield (`+0.04%` per skill point).
      3. *Tool Quality & Condition (`durability` `0.0..100.0`):* Working with a pristine tool (`> 80%` durability) grants `+15%` yield; a worn tool (`< 30%` durability) penalizes yield by `-25%`, and every harvest degrades tool durability by `1.5%`.
      4. *Character Physical & Survival State:* Well-fed & hydrated (`hunger > 70% && thirst > 70%`) grants `+10%` yield; exhausted/dehydrated (`hunger < 25% || thirst < 25%`) penalizes yield by `-20%`; overencumbered (`W_layer1 > W_max`) penalizes yield by `-25%`.
      5. *Role Perks & Environmental Context:* *The Coal Miner* (`+35%` on ore/timber), *The Trailer Park Chemist* (`+40%` on chemical/clandestine lab nodes), *The Swamp Redneck* (`+20%` on outdoor rural/forest nodes), plus time-of-day and weather modifiers (outdoor `FARM` `-15%` during heavy rain/storm weather IDs `8, 16` or night hours `00:00..05:00`; indoor clandestine labs `+10%` night stealth efficiency).
      6. *Rich Vein / Poor Seam Roll & Capacity Cap:* `10%` chance of a *Rich Vein / Bumper Crop* (`1.5x` yield) and `10%` chance of a *Poor Seam / Low Purity* (`0.7x` yield), clamped to at least `1` unit and capped by the player's remaining `PLAYER_LAYER1` weight and volume capacity.

    * Display a detailed English modifier breakdown message upon every harvest completion.

  * **Definition of Done (DoD):** Every harvest dynamically computes yield from character skills, tool condition, survival vitals, role perks, weather/time, and crit rolls, degrades tool durability by `1.5%`, caps output to remaining `PLAYER_LAYER1` capacity, and prints a clear English breakdown string.

## Phase 16: Distributed Multi-Game Core Extraction (`sarpEngine`) & Thin `open.mp` Bridge Adapter

**Phase Goal:** Decouple all game-agnostic domain persistence, integer physics, Zero-Faucet economics, and RBAC administration into a standalone **`~/IT/Projects/sarpEngine`** repository (**C++20 + Drogon + PostgreSQL 16 + Nginx + Docker** on external bridge network `sarp_core_net`), and connect **`~/IT/Projects/samp/Server`** as a thin `open.mp` GTA SA node (`SARP_REALM_ID=sa_main`) via an asynchronous thread-pooled C++ bridge component (`components/sarp_bridge/`) and `gamemodes/modules/core/mod_bridge.pwn` using the Strangler Fig pattern.

* \[x\] **16.1. Standalone `sarpEngine` Repository, PostgreSQL 16 Schema & Multi-Realm Isolation (`~/IT/Projects/sarpEngine`)**

  * **Files:** `sarpEngine/CMakeLists.txt`, `sarpEngine/Dockerfile`, `sarpEngine/docker-compose.yml`, `sarpEngine/nginx/nginx.conf`, `sarpEngine/sql/001_init_postgres.sql`, `sarpEngine/sql/002_seed_world.sql`.

  * **Tasks:**

    * Initialize a standalone Git repository at `~/IT/Projects/sarpEngine` (`git init -b main`) and configure `sarp-postgres` (`postgres:16-alpine`), `sarp-engine` (C++20 Drogon), and `sarp-nginx` (`nginx:1.27-alpine`) on the external Docker network `sarp_core_net`.

    * Replace all GTA-specific numeric IDs (`gta_weapon_id`, `skin_id`, numeric interior IDs, vehicle model IDs) with string `code_name` identifiers (`WEAPON_M4`, `OUTFIT_VETERAN`, `INT_LSPD_HQ`, `VEH_SULTAN`) and GIN-indexed `meta JSONB`.

    * Add `realm_id VARCHAR(24) NOT NULL` isolation across all world-bound tables (`sa_main`, `gtav_main`, `gtavi_main`), replace RAM mutexes with PostgreSQL row-level locking (`SELECT ... FOR UPDATE`), and range-partition `audit_logs` by `created_at`.

  * **Definition of Done (DoD):** `sarpEngine` compiles with `0 errors, 0 warnings` (`-Wall -Wextra -Werror`) and `docker compose config --quiet` validates cleanly.

* \[x\] **16.2. Complete Domain Extraction into C++20 Drogon Services & Controllers (`sarpEngine/src/`)**

  * **Files:** `sarpEngine/src/core/*`, `sarpEngine/src/domain/*`, `sarpEngine/src/services/*`, `sarpEngine/src/controllers/*`.

  * **Tasks:**

    * Extract Auth & Dynamic RBAC Admin (Argon2id/PBKDF2, IP/HWID bans, sessions, roles/permissions with `is_root` bypass, punishments, audit queries).

    * Extract Characters, 25 Starting Roles, 41 Skills (`0..1000`), `Age = 17 + Level`, survival & non-AFK `Warrant Decay` ticks, caliber ballistics against Class II/IIIA/IV armor & Ballistic Helmet, mass-scaled explosives, PK/CK, and firearm attachments.

    * Extract Universal Polymorphic `Storage` Engine (`MAX_NESTING_DEPTH = 2`, deadlock-free `FOR UPDATE` transfers, `CORPSE_LOOT`, `WORLD_DROP`, `NESTED_BAG`, wardrobe outfit toggling).

    * Extract Zero-Faucet Economy (`CalculateDynamicNodeYield`, 92 crafting recipes, port quotes with `90/5/5` split, logistics contracts, `/foundbiz`, `/editbiz`, `/raidbiz`) and World Systems (banking, dirty-cash laundering + FBI anomaly alerts, 21+ factions, `/orgsetpoint`, Zero-Faucet `/armory`, 100-level wanted, property constructor, vehicles/keys/fuel/chop shops, telecom SIMs/Burner phones/wiretaps, and forensics).

  * **Definition of Done (DoD):** All `/api/v1/...` endpoints are exposed and protected by `X-Bridge-Secret` and JWT HS256.

* \[x\] **16.3. Thin `open.mp` C++ Bridge Component, `sa_mapping.json` & Documentation Sync (`~/IT/Projects/samp/Server`)**

  * **Files:** `docker-compose.yml`, `.env.example`, `docker-entrypoint.sh`, `components/sarp_bridge/*`, `scriptfiles/sa_mapping.json`, `qawno/include/sarp_bridge.inc`, `gamemodes/modules/core/mod_bridge.pwn`, `gamemodes/main.pwn`, `AGENTS.md`, `TECH_CONTEXT.MD`, `CONTEXT_OF_PROJECT.md`, `ROADMAP.md`, `README.md`.

  * **Tasks:**

    * Update `samp/Server/docker-compose.yml` to remove local `mariadb`, attach `omp-server` to external network `sarp_core_net`, and configure `SARP_ENGINE_URL=http://sarp-nginx:80/api/v1` and `SARP_REALM_ID=sa_main`.

    * Implement `components/sarp_bridge/` (`libcurl` + `nlohmann::json` thread pool, `UTF-8 <-> CP1251` transcoder, `sa_mapping.json` loader) and wire `gamemodes/modules/core/mod_bridge.pwn` (`Engine_RequestAsync`, `Bridge_ResolveWeaponId`, `Bridge_ResolveSkinId`, `Bridge_ResolveInteriorId`) into `gamemodes/main.pwn`.

    * Synchronize all `.md` specification files across both `~/IT/Projects/samp/Server` and `~/IT/Projects/sarpEngine`.

  * **Definition of Done (DoD):** `./build.sh` in `samp/Server` compiles `gamemodes/main.amx` with `0 errors, 0 warnings`, `components/sarp_bridge` compiles with `0 errors, 0 warnings`, and `docker compose config --quiet` validates cleanly in both repositories.

* \[x\] **16.4. Full Live Pawn Persistence Migration to `sarpEngine` & Legacy MySQL / RAM-Fallback Elimination (`Dockerfile`, `docker-entrypoint.sh`, `config.json`, `components/sarp_bridge/*`, `gamemodes/main.pwn`, `gamemodes/modules/**`)**

  * **Files:** `Dockerfile`, `docker-entrypoint.sh`, `config.json`, `qawno/include/sarp_bridge.inc`, `components/sarp_bridge/src/*`, `gamemodes/main.pwn`, `gamemodes/modules/core/{mod_bridge,mod_database,mod_audit,mod_config}.pwn`, `gamemodes/modules/entities/{mod_account,mod_character,mod_items,mod_properties,mod_skills,mod_storage,mod_vehicles}.pwn`, `gamemodes/modules/systems/{mod_admin,mod_banking,mod_crafting,mod_economy,mod_forensics,mod_logistics,mod_medical,mod_organizations,mod_ports,mod_telecom}.pwn`, `gamemodes/modules/ui/mod_admin_panel.pwn`.

  * **Tasks:**

    * Compile 32-bit `libsarp_bridge.so` (`-m32`, linking `libcurl4:i386` + `nlohmann::json`) in the `Dockerfile` `builder` stage, deploy it into `/opt/omp-server/components/libsarp_bridge.so` (and `/opt/omp-server/plugins/sarp_bridge.so`) in the `runtime` stage, remove legacy `mysql.so`, and verify `GET /api/v1/health` on startup (`[SA:RP] [Bridge] Connected to sarpEngine (realm=sa_main): OK`).

    * Convert `core/mod_database.pwn` into a thin Dirty-Flag persistence facade delegating to `core/mod_bridge.pwn` (`Engine_RequestAsync` / `Engine_CallSyncInit`) with causal write ordering (Lane 0 FIFO mutation lane + concurrent read lanes) and automatic `Windows-1251 <-> UTF-8` transcoding.

    * Migrate all Pawn persistence modules (`mod_account`, `mod_admin`, `mod_character`, `mod_skills`, `mod_items`, `mod_storage`, `mod_crafting`, `mod_economy`, `mod_ports`, `mod_logistics`, `mod_banking`, `mod_organizations`, `mod_properties`, `mod_vehicles`, `mod_telecom`, `mod_forensics`, `mod_medical`, `mod_audit`, `mod_admin_panel`) from `mysql_tquery` / `mysql_query` to `sarpEngine` `/api/v1/*` REST endpoints and eliminate legacy RAM-only startup fallbacks.

  * **Definition of Done (DoD):** `./build.sh` compiles `gamemodes/main.amx` with `0 errors, 0 warnings` and zero `mysql_*` references; `sarp-engine` and `sar_omp_server` containers build and start cleanly on `sarp_core_net`, `GET /api/v1/health` returns `200 OK`, and `sar_omp_server` loads all world entities live from PostgreSQL via `sarpEngine` with zero `"MySQL is unavailable"` warnings.

## AI Assistant Workflow Protocol for This Roadmap

When generating code for any roadmap item in your IDE (Cursor / Windsurf / VS Code / Antigravity), follow this standard execution loop:

1. **Context:** Provide the AI with `AGENTS.md`, `CONTEXT_OF_PROJECT.md`, `TECH_CONTEXT.MD`, and this `ROADMAP.md`.

2. **Targeted Prompt (1 Item per Session):**

   > *"Implement item **\[Item number, e.g. 2.3\]** from `ROADMAP.md` in file **\[File path\]** 100% completely with zero stubs or `TODO`s. Strictly adhere to the table and column names in `TECH_CONTEXT.MD` and the domain rules in `CONTEXT_OF_PROJECT.md`, using `y_hooks`, `Pawn.CMD`, and asynchronous `mysql_tquery`. All user interface strings (dialogs, messages, HUD, 3D labels) must be written strictly in natural, idiomatic English encoded in `Windows-1251`."*

3. **Verification:** Compile `main.pwn` via `./build.sh` (`qawno`). If any compiler warnings or errors appear, pass the log to the AI to fix the root cause.

4. **Commit:** Mark the completed item with `[x]` in `ROADMAP.md`, commit the changes to Git, and proceed to the next item.
