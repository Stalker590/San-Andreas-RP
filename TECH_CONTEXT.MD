# SAN ANDREAS RP — Технічна архітектура та системна специфікація (`TECH_CONTEXT.MD`)

**Версія документа:** 1.2.0  
**Платформа:** open.mp Server v1.6.7+ (нативний тонкий ігровий сервер Linux x86/x64 для світу `sa_main`)  
**Розподілене ядро:** `~/IT/Projects/sarpEngine` (C++20 + Drogon + PostgreSQL 16 + Nginx API Gateway у зовнішній Docker-мережі `sarp_core_net`)  
**Основна мова розробки:** Pawn (компілятор `qawno` з оптимізацією `-O2 -d1`) + C++20 Bridge-компонент (`components/sarp_bridge/` на базі `libcurl` + `nlohmann::json`)  
**Мова інтерфейсу користувача:** Мова інтерфейсу сервера та офіційних повідомлень — українська (`CP1251 <-> UTF-8`); гравцям не заборонено спілкуватися в IC/OOC чатах будь-якою іншою мовою, включно з англійською або російською.  
**СКБД:** PostgreSQL 16 (`sarp-postgres` у `sarpEngine`, `UTF-8`, `JSONB`, блокування рядків `FOR UPDATE`) + шар сумісності MySQL/MariaDB за патерном Strangler Fig  
**Архітектурний стиль:** Розподілене ігронезалежне ядро (`sarpEngine`) + подієво-орієнтований адаптер ігрового сервера `open.mp` (`y_hooks`), сувора інкапсуляція стану та серверно-авторитативна модель виконання.

---

## 1. Системна архітектура та технологічний стек

### 1.1. Конфігурація ядра сервера (`config.json` та C++ компоненти)
Сервер працює як однопотоковий ігровий цикл (`main thread` для ігрової логіки Pawn) у поєднанні з багатопотоковими C++ компонентами для мережевого вводу-виводу та операцій із базою даних:

1. **`omp-server` (Core Engine v1.6.7+):** Керує сутностями ігрового світу, синхронізацією гравців і транспорту, нативними зворотними викликами та кастомними клієнтськими моделями (`models/`).
2. **`mysql` (BlueG R41-4+):** Асинхронне виконання SQL-запитів (`mysql_tquery`, `mysql_pquery`) у фоновому пулі з 12 робочих потоків. Блокуючі запити (`mysql_query`) **суворо заборонені** під час активних ігрових сесій (дозволені лише всередині `OnGameModeInit` під час завантаження статичних довідкових таблиць). Після ініціалізації з'єднання обов'язково встановлюється кодування клієнта через `mysql_set_charset(gMySQL, "cp1251")`.
3. **`streamer` (Incognito Streamer v2.9.6+):** Динамічний стрімінг об'єктів, пікапів, 3D-текстів і сферичних/полігональних зон (`DynamicArea`) для шахт, портів, прикордонних пунктів пропуску, місць злочинів та викинутих у світі предметів.
4. **`Pawn.CMD`:** Високошвидкісний командний процесор на базі хеш-таблиць із підтримкою прапорів доступу та псевдонімів команд (`alias`).
5. **`Pawn.RakNet`:** Перехоплення та валідація сирих мережевих пакетів (`RPC` та `Packet`) на рівні мережі для античит-захисту від спавну зброї/боєприпасів, телепортації, підміни швидкості транспорту та фейкових пакетів куль.
6. **`Pawn.Regex`:** Валідація введених даних (RP-імена у форматі `First_Last`, номери телефонів, рядки SSN).
7. **`bcrypt`:** Асинхронне хешування паролів (фактор складності = `12`).
8. **`YSI-Includes` (`y_hooks`, `y_iterate`, `y_timers`, `y_va`):** Декомпозиція зворотних викликів по модульних файлах без монолітних вузьких місць та пули ітераторів за $O(1)$, що замінюють цикли `for (new i = 0; i < MAX_PLAYERS; i++)`.

### 1.2. Структура каталогів репозиторію (`Server/`)

```text
Server/
├── components/                 # C++ плагіни та компоненти open.mp (.so / .dll)
│   └── sarp_bridge/            # Асинхронний C++20 HTTP-міст (libcurl + nlohmann-json + CP1251<->UTF-8)
├── models/                     # Кастомні .dff/.txd моделі (транспорт, скіни, предмети)
├── scriptfiles/                # Локальні файли кешу, геодані зон, резервні дампи
│   └── sa_mapping.json         # Локальний реєстр зіставлення SA-MP code_name -> числові ID GTA SA
├── config.json                 # Конфігурація open.mp (порти, ліміти, artwork, логування)
├── CONTEXT_OF_PROJECT.md       # Документ ігрового дизайну (GDD)
├── TECH_CONTEXT.MD             # Технічна архітектура та системна специфікація
├── ROADMAP.md                  # Покрокова інженерна дорожня карта
├── AGENTS.MD                   # Посібник для AI-агентів та стандарти кодування
└── gamemodes/
    ├── main.pwn                # Точка входу: порядок підключення бібліотек і модулів
    └── modules/
        ├── core/               # Базові константи, конфігурація, шар БД/мосту, аудит-логер, античит
        │   ├── mod_config.pwn
        │   ├── mod_database.pwn
        │   ├── mod_utils.pwn
        │   ├── mod_audit.pwn
        │   ├── mod_bridge.pwn  # Неблокуючий міст sarpEngine та резолвери code_name -> GTA SA ID
        │   └── mod_anticheat.pwn
        ├── entities/           # Основні доменні сутності та керування даними
        │   ├── mod_account.pwn
        │   ├── mod_character.pwn
        │   ├── mod_roles.pwn
        │   ├── mod_skills.pwn
        │   ├── mod_storage.pwn
        │   ├── mod_items.pwn
        │   ├── mod_vehicles.pwn
        │   └── mod_properties.pwn
        ├── systems/            # Ігрові та бізнес-системи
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
        │   └── mod_admin.pwn       # Ядро RBAC, ролі, покарання та аудит дій адміністраторів
        └── ui/                 # Текстовий інтерфейс користувача (100% український UI)
            ├── mod_dialogs.pwn
            ├── mod_commands.pwn
            ├── mod_hud.pwn
            ├── mod_main_menu.pwn   # /mm, кодекс /help, /gps, /settings та черга /report
            └── mod_admin_panel.pwn # /apanel, /ahelp, /sp-HUD та багаторівневі адмін-діалоги
```

### 1.3. Правила міжмодульної взаємодії (архітектурні контракти)
1. **Інкапсуляція стану:** Масиви даних модулів (наприклад, `gPlayerData[MAX_PLAYERS][E_PLAYER_DATA]`) оголошуються як `static stock` всередині відповідного модуля-власника. Інші модулі ніколи не звертаються до внутрішніх масивів напряму.
2. **Публічний API:** Міжмодульна взаємодія відбувається виключно через публічні функції з префіксом назви модуля:
   - `Storage_GiveItem(storage_id, item_def_id, amount, ammo, ...)`
   - `Char_ModifyWantedLevel(playerid, delta, reason[])`
   - `Org_HasPermission(char_id, org_id, E_ORG_PERM:perm)`
3. **Подієво-орієнтована модель (`y_hooks`):** Кожен модуль незалежно підписується на системні події (`hook OnPlayerConnect`, `hook OnPlayerDisconnect`, `hook OnPlayerWeaponShot`, `hook OnPlayerKeyStateChange`).
4. **Серверні тіки (`y_timers`):**
   - `Tick_Fast (250 ms)`: Перевірки античиту, стан екіпірованої зброї, заклинювання зброї, валідація позиції транспорту.
   - `Tick_Second (1000 ms)`: Тіки кровотечі, таймери больового шоку, заправка транспорту, прогрес крафту/видобутку, лічильник активного часу гри (без урахування AFK) для `Warrant Decay`.
   - `Tick_Minute (60000 ms)`: Голод, спрага, витрата енергії від перевантаження, перерахунок ринкових котирувань портів, пакетне автозбереження змінених сутностей (`dirty flag`), очищення прострочених криміналістичних доказів.

---

## 2. Повна реляційна схема бази даних (MySQL / MariaDB)

Усі таблиці використовують рушій зберігання `InnoDB`, зіставлення `utf8mb4_unicode_ci` та сувору посилальну цілісність (`FOREIGN KEY`). Маса завжди зберігається в **грамах (`INT UNSIGNED`)**, об'єм — у **мілілітрах (`INT UNSIGNED`)**, а гроші — у **цілих грошових одиницях (`INT` / `BIGINT` — `USD`, `EUR`, `CNY`)** (ніколи в центах або числах із рухомою комою `FLOAT`), щоб унеможливити похибки округлення та запобігти переповненню 32-бітних знакових комірок у Pawn (`> 2.14e9`).

### 2.1. Акаунти та сесії безпеки

```sql
CREATE TABLE `accounts` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `username` VARCHAR(32) NOT NULL,
    `password_hash` CHAR(60) NOT NULL,
    `email` VARCHAR(128) DEFAULT NULL,
    `admin_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'LEGACY: застарілий числовий рівень, ніколи не використовується для перевірки доступу',
    `admin_role_id` INT UNSIGNED DEFAULT NULL COMMENT 'Активна адмін-роль; NULL = без привілеїв. Логічний FK на admin_roles.id',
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

### 2.2. Персонажі, навички та медичний стан

```sql
CREATE TABLE `characters` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `account_id` INT UNSIGNED NOT NULL,
    `rp_name` VARCHAR(24) NOT NULL,
    `gender` TINYINT UNSIGNED NOT NULL COMMENT '1=Чоловік, 2=Жінка',
    `race` TINYINT UNSIGNED NOT NULL,
    `role_id` TINYINT UNSIGNED NOT NULL COMMENT '1..25 (25 стартових ролей)',
    `level` SMALLINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Вік персонажа = 17 + level',
    `exp_seconds` INT UNSIGNED NOT NULL DEFAULT 0,
    `citizenship` ENUM('CITIZEN', 'IMMIGRANT') NOT NULL DEFAULT 'CITIZEN',
    `ssn` CHAR(11) DEFAULT NULL COMMENT 'Формат XXX-XX-XXXX, NULL для нелегальних іммігрантів',
    `skin_id` INT UNSIGNED NOT NULL,
    `fighting_style` TINYINT UNSIGNED NOT NULL DEFAULT 4,
    
    -- Фізіологія та виживання
    `hp` FLOAT NOT NULL DEFAULT 100.0,
    `armour` FLOAT NOT NULL DEFAULT 0.0,
    `hunger` FLOAT NOT NULL DEFAULT 100.0,
    `thirst` FLOAT NOT NULL DEFAULT 100.0,
    `stamina` FLOAT NOT NULL DEFAULT 100.0,
    `stress` FLOAT NOT NULL DEFAULT 0.0,
    `addiction_level` FLOAT NOT NULL DEFAULT 0.0,
    `last_drug_at` INT UNSIGNED NOT NULL DEFAULT 0,
    
    -- Правовий та кримінальний статус
    `wanted_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Шкала 0..100',
    `active_play_seconds` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Лічильник для Warrant Decay (3600 с = -1 рівень розшуку)',
    `jail_seconds_left` INT UNSIGNED NOT NULL DEFAULT 0,
    `jail_type` ENUM('NONE', 'KPZ', 'STATE_PRISON', 'FEDERAL_SUPERMAX') NOT NULL DEFAULT 'NONE',
    `weapon_license_banned` TINYINT(1) NOT NULL DEFAULT 0,
    `is_ck_dead` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Перманентна смерть (Character Kill / CK)',
    
    -- Сховища персонажа (двошарова система інвентарю)
    `layer1_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Зовнішній шар (випадає у CORPSE_LOOT після смерті)',
    `layer2_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Прихований внутрішній шар (зберігається після смерті/респавну)',
    
    -- Фінанси та належність до організації
    `org_id` INT UNSIGNED DEFAULT NULL,
    `org_rank_id` INT UNSIGNED DEFAULT NULL,
    `bank_debt_usd` BIGINT UNSIGNED NOT NULL DEFAULT 0,
    
    -- Позиція у світі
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

-- Широка таблиця навичок (шкала 0..1000) для завантаження одного рядка за O(1)
CREATE TABLE `character_skills` (
    `char_id` INT UNSIGNED NOT NULL,
    -- Збройові навички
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
    -- Фізичні та транспортні навички
    `stamina` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `muscle` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `driving_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `bike_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `cycling_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    `flying_skill` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `lung_capacity` SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    -- Кримінальні навички
    `lockpicking` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `hotwiring` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `safe_cracking` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `pickpocketing` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `demolitions` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `stealth` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    -- Ремесло та промислові навички
    `mechanics` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `gunsmithing` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `chemistry` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `mining_logging` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `metallurgy` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    -- Медичні навички та виживання
    `first_aid` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `surgery` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `survivalism` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `forensics` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `charisma_barter` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`char_id`),
    CONSTRAINT `fk_skills_char` FOREIGN KEY (`char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Деталізований стан травм за частинами тіла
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
    `fracture_flags` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Бітова маска: 1=L_Arm, 2=R_Arm, 4=L_Leg, 8=R_Leg, 16=Ribs',
    PRIMARY KEY (`char_id`),
    CONSTRAINT `fk_injuries_char` FOREIGN KEY (`char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.3. Універсальна архітектура предметів, сховищ і крафту

```sql
-- Статичний реєстр визначень предметів (91+ записів, кешується в RAM при старті сервера)
CREATE TABLE `item_definitions` (
    `id` SMALLINT UNSIGNED NOT NULL,
    `code_name` VARCHAR(48) NOT NULL,
    `display_name` VARCHAR(64) NOT NULL COMMENT 'Українська назва для відображення в інтерфейсі',
    `category` ENUM('RAW', 'INTERMEDIATE', 'MELEE', 'FIREARM', 'HEAVY_THROWABLE', 'GEAR_ELECTRONICS', 'MEDICAL_FOOD', 'ILLEGAL', 'DOCUMENT_CURRENCY') NOT NULL,
    `base_weight_g` INT UNSIGNED NOT NULL COMMENT 'Базова маса 1 одиниці в грамах',
    `base_volume_ml` INT UNSIGNED NOT NULL COMMENT 'Базовий обʼєм 1 одиниці в мілілітрах',
    `is_stackable` TINYINT(1) NOT NULL DEFAULT 1,
    `max_stack` INT UNSIGNED NOT NULL DEFAULT 1000,
    `gta_weapon_id` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0, якщо не є нативною зброєю GTA SA',
    `ammo_unit_weight_g` SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Маса 1 зарядженого набою в грамах (напр., 12 г для 5.56)',
    `inner_max_weight_g` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Якщо > 0, предмет є переносним контейнером (рюкзак/сумка)',
    `inner_max_volume_ml` INT UNSIGNED NOT NULL DEFAULT 0,
    `can_layer2` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = дозволено зберігати у прихованому Layer 2',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_item_code` (`code_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Поліморфна сутність Storage (кишені, багажники, цистерни, сейфи, трупи, закопані схрони)
CREATE TABLE `storages` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `storage_type` ENUM(
        'PLAYER_LAYER1', 'PLAYER_LAYER2',
        'VEHICLE_GLOVEBOX', 'VEHICLE_TRUNK',
        'PROPERTY_STASH', 'ORG_VAULT',
        'ENTERPRISE_WAREHOUSE', 'NESTED_BAG',
        'WORLD_DROP', 'CORPSE_LOOT'
    ) NOT NULL,
    `owner_id` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'ID власника залежно від storage_type',
    `max_weight_g` BIGINT UNSIGNED NOT NULL,
    `max_volume_ml` BIGINT UNSIGNED NOT NULL,
    `is_locked` TINYINT(1) NOT NULL DEFAULT 0,
    `lock_level` TINYINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Складність зламу 0..5',
    `pos_x` FLOAT DEFAULT NULL,
    `pos_y` FLOAT DEFAULT NULL,
    `pos_z` FLOAT DEFAULT NULL,
    `interior` INT NOT NULL DEFAULT 0,
    `virtual_world` INT NOT NULL DEFAULT 0,
    `expires_at` DATETIME DEFAULT NULL COMMENT 'TTL для трупів і викинутих у світі предметів',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_storage_owner` (`storage_type`, `owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Екземпляри предметів усередині сховищ
CREATE TABLE `storage_items` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `storage_id` BIGINT UNSIGNED NOT NULL,
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `amount` INT UNSIGNED NOT NULL DEFAULT 1,
    `durability` FLOAT NOT NULL DEFAULT 100.0 COMMENT 'Стан зносу 0.0..100.0',
    `ammo_count` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Кількість набоїв, заряджених у зброю',
    `nested_storage_id` BIGINT UNSIGNED DEFAULT NULL COMMENT 'Посилання на внутрішнє сховище рюкзака/сумки',
    `meta_int1` BIGINT DEFAULT 0 COMMENT 'Напр., ID транспорту/нерухомості для ключів, ID банківського рахунку, ID скіну або прапор брудних грошей',
    `meta_int2` BIGINT DEFAULT 0 COMMENT 'Напр., серійний номер зброї, код валюти (1=USD, 2=EUR, 3=CNY) або стан одягу',
    `meta_str` VARCHAR(64) DEFAULT NULL COMMENT 'Напр., SSN у паспорті, номер телефону на SIM-картці',
    PRIMARY KEY (`id`),
    KEY `idx_sitems_storage` (`storage_id`),
    CONSTRAINT `fk_sitems_storage` FOREIGN KEY (`storage_id`) REFERENCES `storages` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sitems_def` FOREIGN KEY (`item_def_id`) REFERENCES `item_definitions` (`id`),
    CONSTRAINT `fk_sitems_nested` FOREIGN KEY (`nested_storage_id`) REFERENCES `storages` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Рецепти крафту та промислової переробки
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

### 2.4. Уніфікований рушій організацій (банди, корпорації, державні відомства)

```sql
CREATE TABLE `organizations` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(64) NOT NULL,
    `tag` VARCHAR(8) NOT NULL,
    `legal_status` ENUM('UNREGISTERED', 'PRIVATE_CORP', 'STATE_AGENCY') NOT NULL DEFAULT 'UNREGISTERED',
    `is_permanent` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Базова постійна фракція (усього 21), не підлягає видаленню',
    `charter_flags` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Бітова маска державних ліцензій і статутних повноважень',
    `vault_storage_id` BIGINT UNSIGNED NOT NULL COMMENT 'Фізичне броньоване сховище-скарбниця',
    `bank_balance_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Безготівковий банківський баланс у цілих USD (лише CORP/STATE)',
    `is_bank_frozen` TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Прапор замороження рахунку за рішенням суду/ФБР',
    `radio_freq` INT UNSIGNED NOT NULL DEFAULT 0,
    `hq_x` FLOAT NOT NULL DEFAULT 0.0,
    `hq_y` FLOAT NOT NULL DEFAULT 0.0,
    `hq_z` FLOAT NOT NULL DEFAULT 0.0,
    `vault_x` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата X фізичного сейфа-пікапа/обʼєкта (Фаза 13)',
    `vault_y` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата Y фізичного сейфа-пікапа/обʼєкта (Фаза 13)',
    `vault_z` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата Z фізичного сейфа-пікапа/обʼєкта (Фаза 13)',
    `vault_interior` INT NOT NULL DEFAULT 0,
    `vault_vw` INT NOT NULL DEFAULT 0,
    `armory_x` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата X маркера видачі спорядження зброярні (Фаза 13)',
    `armory_y` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата Y маркера видачі спорядження зброярні (Фаза 13)',
    `armory_z` FLOAT NOT NULL DEFAULT 0.0 COMMENT 'Координата Z маркера видачі спорядження зброярні (Фаза 13)',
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
    `rank_order` TINYINT UNSIGNED NOT NULL COMMENT 'Порядок ієрархії 1..20',
    `title` VARCHAR(48) NOT NULL,
    `salary_usd` INT UNSIGNED NOT NULL DEFAULT 0,
    `permissions_mask` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Бітова маска матриці прав RBAC',
    PRIMARY KEY (`id`),
    KEY `idx_ranks_org` (`org_id`),
    CONSTRAINT `fk_ranks_org` FOREIGN KEY (`org_id`) REFERENCES `organizations` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.5. Економіка Zero-Faucet, підприємства, порти та логістика

```sql
CREATE TABLE `enterprises` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(64) NOT NULL,
    `enterprise_type` ENUM('MINE_ORE', 'OIL_RIG', 'SAWMILL', 'FARM', 'REFINERY', 'METALLURGY', 'FACTORY', 'RETAIL_SHOP', 'GAS_STATION', 'CHOP_SHOP') NOT NULL,
    `ownership` ENUM('STATE', 'PRIVATE', 'UNOWNED') NOT NULL DEFAULT 'UNOWNED',
    `owner_char_id` INT UNSIGNED DEFAULT NULL,
    `owner_org_id` INT UNSIGNED DEFAULT NULL,
    `warehouse_storage_id` BIGINT UNSIGNED NOT NULL,
    `reserve_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Обіговий резерв підприємства в цілих USD',
    `wage_per_kg_usd` INT UNSIGNED NOT NULL DEFAULT 5,
    `pos_x` FLOAT NOT NULL,
    `pos_y` FLOAT NOT NULL,
    `pos_z` FLOAT NOT NULL,
    `auction_price_usd` BIGINT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_ent_storage` FOREIGN KEY (`warehouse_storage_id`) REFERENCES `storages` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Ринкові ордери підприємств на закупівлю сировини та продаж готової продукції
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

-- Глобальні торговельні вузли (порти LS, SF, LV)
CREATE TABLE `port_market_quotes` (
    `port_id` TINYINT UNSIGNED NOT NULL COMMENT '1=Порт LS, 2=Порт SF, 3=Залізничний/авіавузол LV',
    `item_def_id` SMALLINT UNSIGNED NOT NULL,
    `ref_price_usd` INT UNSIGNED NOT NULL COMMENT 'Орієнтовна ціна в цілих USD',
    `current_stock` BIGINT UNSIGNED NOT NULL DEFAULT 10000,
    `target_stock` BIGINT UNSIGNED NOT NULL DEFAULT 10000,
    `spread_percent` FLOAT NOT NULL DEFAULT 0.12 COMMENT 'Спред купівлі/продажу 12%',
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`port_id`, `item_def_id`),
    CONSTRAINT `fk_port_item` FOREIGN KEY (`item_def_id`) REFERENCES `item_definitions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Контракти на вантажоперевезення для далекобійників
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

### 2.6. Транспорт, нерухомість, банки, телекомунікації та криміналістика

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
    `name` VARCHAR(64) NOT NULL DEFAULT 'Property' COMMENT 'Власна назва або адреса нерухомості (Фаза 13)',
    `prop_type` ENUM('TRAILER', 'APARTMENT', 'HOUSE', 'MANSION', 'COMMERCIAL', 'WAREHOUSE', 'GARAGE', 'ORG_HQ') NOT NULL,
    `ownership` ENUM('STATE_FOR_SALE', 'STATE_FOR_RENT', 'PRIVATE', 'ORG_OWNED') NOT NULL DEFAULT 'STATE_FOR_SALE',
    `owner_char_id` INT UNSIGNED DEFAULT NULL,
    `owner_org_id` INT UNSIGNED DEFAULT NULL,
    `preset_id` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Індекс 1..22+ у gInteriorPresets (Фаза 13)',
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
    `virtual_world` INT NOT NULL COMMENT 'Ізольований віртуальний світ екземпляра = 10000 + property_db_id',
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
    `balance_usd` BIGINT NOT NULL DEFAULT 0 COMMENT 'Баланс рахунку в цілих USD',
    `is_frozen` TINYINT(1) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_bank_iban` (`iban`),
    CONSTRAINT `fk_bank_char` FOREIGN KEY (`owner_char_id`) REFERENCES `characters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `telecom_sims` (
    `phone_number` VARCHAR(12) NOT NULL,
    `sim_item_id` BIGINT UNSIGNED NOT NULL,
    `registered_ssn` CHAR(11) DEFAULT NULL COMMENT 'NULL для анонімних одноразових SIM-карток (Burner SIM)',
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
    `admin_account_id` INT UNSIGNED DEFAULT NULL COMMENT 'ID акаунта адміністратора (для дій ADMIN_*)',
    `target_account_id` INT UNSIGNED DEFAULT NULL COMMENT 'ID цільового акаунта',
    `target_char_id` INT UNSIGNED DEFAULT NULL COMMENT 'ID цільового персонажа',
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

### 2.7. Динамічна адміністративна система, ранги RBAC та покарання (Фаза 10)

Базовий набір із 22 таблиць зберігається; міграція `sql/003_admin_rbac.sql` (Фаза 10) зворотно-сумісно розширює таблиці `accounts` (стовпець `admin_role_id`) та `audit_logs` (стовпці адміністратора та цілі) і додає адміністративний контур: `admin_roles`, `admin_role_permissions` і `admin_punishments`. Стовпець `accounts.admin_level` залишається виключно для зворотної сумісності та **ніколи не бере участі** в перевірках контролю доступу.

```sql
-- Динамічні адміністративні ролі. За замовчуванням створюється лише Root Administrator (level = 100, is_root = 1)
CREATE TABLE `admin_roles` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(48) NOT NULL COMMENT 'Українська назва ролі для інтерфейсу',
    `level` TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1..99 для кастомних ролей; 100 для Root. Лише для сортування/відображення',
    `is_root` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Root Administrator, повний обхід перевірок RBAC',
    `is_system` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = системна роль, не підлягає видаленню',
    `permissions_mask` BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Швидкий кеш бітової маски прав',
    `chat_color_hex` CHAR(6) NOT NULL DEFAULT 'FFFFFF' COMMENT 'Колір імені в адмін-чаті',
    `created_by_account_id` INT UNSIGNED DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_admin_roles_name` (`name`),
    KEY `idx_admin_roles_root` (`is_root`),
    CONSTRAINT `fk_admin_roles_creator` FOREIGN KEY (`created_by_account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Гранулярні рядкові права ролей: один рядок = один permission_key
CREATE TABLE `admin_role_permissions` (
    `role_id` INT UNSIGNED NOT NULL,
    `permission_key` VARCHAR(48) NOT NULL COMMENT 'ADMIN_PANEL_ACCESS, MANAGE_ADMINS, PLAYER_BAN, INV_GIVE_ITEM, ...',
    `is_allowed` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = дозволено, 0 = явна заборона',
    PRIMARY KEY (`role_id`, `permission_key`),
    CONSTRAINT `fk_admin_perm_role` FOREIGN KEY (`role_id`) REFERENCES `admin_roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Журнал адміністративних покарань (мут, попередження, адмін-вʼязниця / деморган, тимчасовий/перманентний бан)
CREATE TABLE `admin_punishments` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `target_account_id` INT UNSIGNED NOT NULL,
    `target_char_id` INT UNSIGNED DEFAULT NULL,
    `admin_account_id` INT UNSIGNED DEFAULT NULL,
    `punishment_type` ENUM('MUTE', 'WARN', 'DEMORGAN', 'BAN_TEMP', 'BAN_PERM') NOT NULL,
    `reason` VARCHAR(255) NOT NULL,
    `issued_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `expires_at` DATETIME DEFAULT NULL COMMENT 'NULL для перманентних покарань',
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

> **Важливо:** `accounts.admin_role_id` посилається на `admin_roles.id` логічно (без циклічного обмеження `FOREIGN KEY` під час первинного створення таблиць). Посилальна цілісність забезпечується серверним API `Admin_AssignRole` і перевірками існування ролі перед виконанням `UPDATE accounts SET admin_role_id = ...`.

---

## 3. Детальна архітектура програмних модулів

### 3.1. Модулі `mod_storage` та `mod_items` (Універсальна ітемізація)
Це центральна підсистема сервера. Усі кишені, бардачки, багажники, фракційні сейфи, заводи, трупи та закопані лісові схрони працюють через єдиний пул сховищ.

* **Структури даних в оперативній пам'яті (RAM):**
  * `MAX_ACTIVE_STORAGES = 16384` (стрімінгові/активні сховища: онлайн-гравці, заспавнений транспорт, сейфи, предмети на землі).
  * `MAX_STORAGE_ITEMS = 131072` (пул екземплярів предметів, індексований через `y_iterate`).
  * `bool:gStorageMutex[MAX_ACTIVE_STORAGES]` — прапор транзакційного блокування, що запобігає дюпу предметів при одночасній спробі двох гравців взаємодіяти з багажником або трупом.

* **Алгоритм рекурсивного розрахунку ваги (`Storage_GetTotalWeight`):**
  Оскільки рюкзаки та спортивні сумки є предметами, що посилаються на `nested_storage_id`, загальна маса обчислюється рекурсивно із суворим обмеженням глибини вкладеності `MAX_NESTING_DEPTH = 2`:
  $$W_{\text{storage}}(S) = \sum_{i \in S} \left[ N_i \times W_{\text{base}}(i) + N_{\text{ammo}}(i) \times W_{\text{round}}(i) + W_{\text{nested}}(i) \right]$$
  де $W_{\text{nested}}(i) = W_{\text{storage}}(\text{nested\_id})$, якщо предмет є контейнером, і $0$ в іншому разі.

* **Алгоритм передачі предметів (`Storage_TransferItem`):**
  1. Валідація `src_storage` і `dst_storage` та перевірка фізичної відстані гравця до обох сховищ ($\le 3.5\text{ м}$).
  2. Перевірка `gStorageMutex[src]` і `gStorageMutex[dst]`. Якщо хоча б одне заблоковане — скасування операції (`"Це сховище зараз використовується іншим гравцем."`).
  3. Захоплення м'ютексів: `gStorageMutex[src] = true; gStorageMutex[dst] = true;`.
  4. Якщо `dst_storage` має тип `PLAYER_LAYER2`, перевірка `ItemDef[item_id][can_layer2] == true`.
  5. Перевірка лімітів маси та об'єму для `dst_storage`:
     $$W_{\text{current}}(\text{dst}) + W_{\text{transfer}} \le W_{\text{max}}(\text{dst}), \quad V_{\text{current}}(\text{dst}) + V_{\text{transfer}} \le V_{\text{max}}(\text{dst})$$
  6. Оновлення стану в RAM, запис операції до `audit_logs` і відправлення атомарного пакету SQL-транзакції (`START TRANSACTION; UPDATE/DELETE/INSERT storage_items; COMMIT;`).
  7. Звільнення м'ютексів.

### 3.1.1. Гардероб персонажа та комплекти одягу
* **Предмет одягу:** `ITEM_ID_CLOTHING_OUTFIT` (`item_def_id = 91` серед 91+ визначень предметів у `item_definitions`). Поле `meta_int1` зберігає ID моделі скіну GTA SA (`1..311`, за винятком `74`), а `meta_int2` — стан екіпірування: `CLOTHING_STATE_BAG = 0` («У сумці») або `CLOTHING_STATE_EQUIPPED = 1` («Одягнуто»).
* **Один активний комплект:** Інвентар персонажа може містити будь-яку кількість комплектів одягу, проте стан `CLOTHING_STATE_EQUIPPED` дозволений щонайбільше для одного предмета одночасно. Одягання нового комплекту автоматично переводить попередній екіпірований комплект у стан `CLOTHING_STATE_BAG`.
* **Дзеркалювання скіну:** `characters.skin_id` завжди відображає модель поточного екіпірованого комплекту. Якщо жоден комплект не одягнуто, сервер застосовує стандартний скін у білизні відповідно до статі персонажа (`252` для чоловіків, `140` для жінок).
* **Втрата екіпірованого комплекту:** Коли одягнутий комплект викидається на землю (`WORLD_DROP`), передається іншому гравцеві, вилучається під час обшуку або видаляється, `mod_storage` викликає `OnStorageLostEquippedClothing`. Модуль персонажа порівнює `storage_items.id` із `E_CHAR_EQUIPPED_OUTFIT_DB_ID`, негайно знімає одяг, застосовує скін у білизні та зберігає оновлення в базу даних.
* **Порядок асинхронного завантаження:** Слоти сховищ Layer 1 і Layer 2 виділяються синхронно в RAM (`Storage_Load`), після чого заголовки сховищ і предмети завантажуються послідовно з MySQL. Доки обидва шари інвентарю не завершать завантаження (`E_CHAR_INVENTORY_PENDING_LOADS > 0`), модуль персонажа не перезаписує `skin_id`, гарантуючи, що затриманий зворотний виклик БД не перезатре екіпірований скін.
* **Респавн:** `OnPlayerSpawn` викликає `Character_SyncInventorySkin`, гарантуючи, що після смерті та респавну в лікарні персонаж з'являється у своєму поточному екіпірованому комплекті, а не у стартовому скіні шаблону ролі.

### 3.2. Модуль `mod_weapons` (Безмагазина фізика зброї)
* **Інтеграція з GTA SA / open.mp:**
  * Окремі предмети «коробка набоїв» або «магазин» у базовій безмагазиній моделі **не існують** у базі даних чи інвентарі. Вогнепальна зброя зберігається як екземпляр `item_def_id` (наприклад, `M4`) з `ammo_count = 200`.
  * Маса предмета є динамічною: $W = 3400 + (200 \times 12) = 5800\text{ г}$ ($5.8\text{ кг}$).
  * Під час взяття зброї з Layer 1 до рук гравця сервер викликає `GivePlayerWeapon(playerid, gta_weapon_id, ammo_count)` і записує авторитативний серверний лічильник `gPlayerSlotAmmo[playerid][slot] = ammo_count`.
  * **Синхронізація пострілів (`OnPlayerWeaponShot`):** Кожен постріл зменшує `gPlayerSlotAmmo` і знижує `durability` зброї на $0.05\% \times (1 - \text{Skill}_{\text{weapon}}/2000)$. Якщо `durability < 30.0`, кожен постріл має ймовірність $(30.0 - \text{durability}) \times 0.8\%$ **заклинювання** (`TogglePlayerControllable` на 1.5 секунди + автоматична `/me`-дія українською мовою про заклинений затвор).
  * **Команди `/unload` та `/combine`:** Дозволяють гравцям розділяти або об'єднувати заряджені набої між двома однаковими одиницями зброї з миттєвим перерахунком ваги обох предметів.

### 3.3. Модулі `mod_survival` та `mod_roles` (25 стартових ролей, прогресія та перевантаження)
* **Формула віку та рівня:** $\text{Age} = 17 + \text{Level}$. Підвищення рівня відбувається кожні 10 годин активної онлайн-гри.
* **Формула максимальної переносимої ваги ($W_{\text{max}}$ у грамах):**
  $$W_{\text{max}} = 25000 + (\text{Skill}_{\text{MUSCLE}} \times 35) + \Delta_{\text{role}}$$
  (Наприклад, при `MUSCLE = 1000` базовий ліміт становить $60\text{ кг}$, а для ролі *The Steroid Gym-Bro* $\Delta_{\text{role}} = +25000\text{ г} \Rightarrow 85\text{ кг}$).
* **Штрафи за перевантаження:**
  Коефіцієнт навантаження $R = \frac{W_{\text{layer1}}}{W_{\text{max}}}$. При $R > 1.0$:
  * Блокується спринт (перехоплення `KEY_SPRINT` у `OnPlayerKeyStateChange` з анімацією втоми).
  * Швидкість витрати голоду та спраги множиться на $K_{\text{drain}} = 1.0 + 1.5 \times (R - 1.0)$.
  * Збільшуються віддача та розкид зброї.
* **Рушій 25 стартових ролей (`mod_roles`):**
  Конфігурація всіх 25 ролей зберігається в константному масиві `gRoleConfigs[25][E_ROLE_TEMPLATE]`, що визначає: `citizenship`, `start_cash_usd`, `start_bank_usd`, `start_debt_usd`, `start_wanted`, `spawn_xyz`, масив стартових навичок, масив стартових предметів і бітову маску перків (`PERK_NO_POISON`, `PERK_DOUBLE_LAYER2`, `PERK_NO_BIKE_FALL`, `PERK_COP_SENSE` тощо).

### 3.4. Модуль `mod_medical` (Травми, кровотечі, PK та CK)
* **Обробка вхідного урону (`OnPlayerTakeDamage`):**
  Сервер оцінює `bodypart` (`3=Torso, 4=Groin, 5=LeftArm, 6=RightArm, 7=LeftLeg, 8=RightLeg, 9=Head`):
  * **Голова (`9`):** Множник урону $\times 3.5$. Без шолома призводить до миттєвої смерті або критичного нокауту.
  * **Кінцівки (`5..8`):** Коли HP кінцівки падає нижче $30\%$, накладається прапор перелому (`fracture_flags`): переломи ніг блокують стрибки та спринт; переломи рук змушують екіпіровану вогнепальну зброю випасти на землю (`WORLD_DROP`).
  * **Кровотеча:** Одиночний урон $> 25\text{ HP}$ спричиняє венозну кровотечу ($-1\text{ HP}$ кожні 5 секунд, зупиняється бинтом `Bandage`). Одиночний урон $> 55\text{ HP}$ спричиняє артеріальну кровотечу ($-3\text{ HP}$ кожні 2 секунди, вимагає накладання турнікета `Tourniquet` протягом 90 секунд із подальшою стабілізацією хірургічним набором `Surgical Kit`, інакше настає смерть).
* **Миттєва смерть (Player Kill / PK):**
  Коли загальне `HP <= 0.0`:
  1. У координатах смерті $(X, Y, Z)$ створюється нове сховище `CORPSE_LOOT` зі спавном актора/об'єкта трупа та 3D-текстом (TTL = 20 хвилин).
  2. 100% предметів із `PLAYER_LAYER1` гравця негайно переносяться до `CORPSE_LOOT`.
  3. Предмети у `PLAYER_LAYER2` (паспорт, банківські картки, телефон, екіпірований комплект одягу) **залишаються** у гравця, який респавниться в лікарні.
* **Перманентна смерть (Character Kill / CK):** Виконується уповноваженим адміністратором, суддею або агентом ФБР/ЦРУ: встановлює `is_ck_dead = 1`, анулює банківські рахунки/ліцензії та назавжди блокує персонажа на екрані вибору.

### 3.5. Модулі `mod_economy`, `mod_ports` та `mod_logistics` (Цикл Zero-Faucet)
* **Принцип Zero-Faucet:** Жоден долар і жоден кілограм сировини не генеруються з повітря (за винятком початкового `Seed Money` у скарбниці уряду штату).
* **Динамічне ціноутворення портів (`mod_ports`):**
  Щохвилини портовий сервіс перераховує ціни для кожного товару $i$ в портах LS, SF та LV на основі поточного запасу $Q_{\text{curr}}$ відносно цільового запасу $Q_{\text{target}}$:
  $$P_{\text{mid}}(i) = P_{\text{ref}}(i) \times \text{clamp}\left(\frac{Q_{\text{target}}(i)}{Q_{\text{curr}}(i) + 1}, \; 0.35, \; 3.00\right)$$
  Ціна імпорту (гравець купує у порту) та ціна експорту (гравець продає порту) зі спредом $\delta = 0.12$:
  $$P_{\text{buy}} = \lceil P_{\text{mid}} \times (1 + \delta) \rceil, \quad P_{\text{sell}} = \lfloor P_{\text{mid}} \times (1 - \delta) \rfloor$$
* **Формула розподілу експортної виручки (`90 / 5 / 5`):**
  При доставці партії вантажу із загальною експортною вартістю $V_{\text{total}} = N \times P_{\text{sell}}$ до порту:
  * **Власник підприємства / державна скарбниця:** $V_{\text{owner}} = \lfloor V_{\text{total}} \times 0.90 \rfloor$
  * **Далекобійник (виплата за логістику):** $V_{\text{trucker}} = \lfloor V_{\text{total}} \times 0.05 \rfloor$ (роль *The Long-Haul Trucker* отримує додатковий бонус $+20\%$, який виплачується з резерву підприємства-замовника).
  * **Державне експортне мито (урядова скарбниця):** $V_{\text{tax}} = V_{\text{total}} - V_{\text{owner}} - V_{\text{trucker}}$ ($\approx 5\%$).

### 3.6. Модулі `mod_organizations` та `mod_justice` (Фракції, 100-рівнева система розшуку та криміналістика)
* **Уніфікований рушій організацій:**
  Кожна організація (від вуличної банди до ФБР, ЦРУ або приватної військової компанії) представлена записом у `organizations`. Поведінка та статутні повноваження регулюються полем `legal_status` і бітовою маскою `charter_flags`:
  * `FLAG_CAN_BANK` (0x01) — право мати безготівковий корпоративний/державний банківський рахунок.
  * `FLAG_LEGAL_HEAVY_WEAPONS` (0x02) — дозвіл на важке штурмове озброєння (державні відомства + ПВК за державним контрактом).
  * `FLAG_ISSUE_WARRANTS` (0x04) — повноваження видавати судові ордери та проводити обшук інвентарю Layer 2.
  * `FLAG_WIRETAP` (0x08) — повноваження на прослуховування телефонних дзвінків/SMS та сканування радіочастот (ФБР/ЦРУ).
  * `FLAG_BORDER_CONTROL` (0x10) — повноваження перевіряти статус SSN та багажники транспорту на прикордонних КПП (ICE/поліція).
  * `FLAG_EXTRALEGAL_OPS` (0x20) — санкціоновані таємні операції поза межами внутрішніх законодавчих обмежень (ЦРУ).
* **100-рівнева шкала розшуку та `Warrant Decay`:**
  * Діапазон: `0..100`. При арешті тюремний строк дорівнює $\text{WantedLevel} \times 3600\text{ секунд}$ (`1 рівень розшуку = 1 реальна година онлайн`), із можливістю скорочення через виправні роботи в тюремному кар'єрі/на лісопилці.
  * **`Warrant Decay`:** У `Tick_Second` сервер перевіряє, чи гравець не перебуває в AFK (`GetTickCount() - gLastPlayerPacketTick[playerid] < 15000`). Під час активності лічильник `active_play_seconds` зростає. Коли `active_play_seconds >= 3600` і `wanted_level > 0`, лічильник скидається в `0`, а `wanted_level` зменшується на `1`.
* **Фізичні криміналістичні докази (`mod_forensics`):**
  * Стрільба з незаглушеної зброї створює запис `BULLET_CASING` у позиції стрільця з прив'язкою до `weapon_serial` (TTL = 45 хвилин).
  * Розбиття скла транспорту (`/breakwindow`) створює `BROKEN_GLASS` та `BLOOD_DNA` (якщо гравець без рукавичок) у позиції автомобіля (TTL = 30 хвилин).
  * Невдала спроба `/lockpick` створює `LOCKPICK_SCRATCH` на дверях/замку (TTL = 30 хвилин).
  * Гравці з `FORENSICS >= 300` і набором `Forensics Kit` (або перком ролі *The Burned Detective*) бачать 3D-маркери доказів і можуть запакувати їх для балістичного/ДНК-аналізу в лабораторії.

### 3.7. Модулі `mod_admin` та `mod_admin_panel` (Динамічний RBAC та адмін-панель, Фаза 10)
Адміністративна підсистема розділена на два модулі: **`systems/mod_admin.pwn`** (серверне ядро RBAC, зберігання ролей, оцінка прав, покарання та аудит) і **`ui/mod_admin_panel.pwn`** (багаторівневі діалоги `/apanel`, `/ahelp` та HUD режиму спостереження `/sp`). UI-модуль ніколи не змінює стан світу напряму — він лише збирає параметри та викликає публічний API `Admin_*`.

* **Структури даних в оперативній пам'яті (RAM):**
  * `MAX_ADMIN_ROLES = 64`; `MAX_ADMIN_PERMISSIONS = 64`.
  * `static stock sAdminRoles[MAX_ADMIN_ROLES][E_ADMIN_ROLE];`
  * `static stock sAdminRolePerms[MAX_ADMIN_ROLES][MAX_ADMIN_PERMISSIONS];` (кеш `role_id -> permission_key -> bool`).
  * `static stock sPlayerAdminRole[MAX_PLAYERS];` (індекс ролі гравця в пулі, `-1` = без адмін-привілеїв).
  * `static stock sPlayerAdminPermCache[MAX_PLAYERS][MAX_ADMIN_PERMISSIONS];` (перераховується під час входу, призначення ролі та відкриття `/apanel`).
  * `static stock sPlayerSpectateTarget[MAX_PLAYERS];`, `sPlayerApanelPage[MAX_PLAYERS];`, `sPlayerAdminDialogMap[MAX_PLAYERS][MAX_APANEL_ITEMS];` — стан інтерфейсу та захист від підміни `listitem`.
  * Оскільки `permissions_mask` (`BIGINT UNSIGNED`) перевищує 32-бітну знакову комірку Pawn, вона зчитується через `cache_get_value_name` як рядок або розбивається на дві 32-бітні половини. Авторитативним джерелом істини залишаються рядкові ключі в `admin_role_permissions`; бітова маска слугує виключно швидким кешем.

* **Перелік прав (`E_ADMIN_PERM`):** `ADMIN_PERM_PANEL_ACCESS`, `ADMIN_PERM_HELP_ACCESS`, `ADMIN_PERM_MANAGE_ADMINS`, `ADMIN_PERM_MANAGE_ROLES`, `ADMIN_PERM_VIEW_AUDIT`, `ADMIN_PERM_VIEW_ANTICHEAT`, `ADMIN_PERM_PLAYER_TELEPORT`, `ADMIN_PERM_PLAYER_GET_HERE`, `ADMIN_PERM_PLAYER_SPECTATE`, `ADMIN_PERM_PLAYER_FREEZE`, `ADMIN_PERM_PLAYER_SLAP`, `ADMIN_PERM_PLAYER_SET_STATS`, `ADMIN_PERM_PLAYER_SET_SKIN`, `ADMIN_PERM_PLAYER_KICK`, `ADMIN_PERM_PLAYER_BAN`, `ADMIN_PERM_PLAYER_UNBAN`, `ADMIN_PERM_PLAYER_MUTE`, `ADMIN_PERM_PLAYER_WARN`, `ADMIN_PERM_PLAYER_JAIL`, `ADMIN_PERM_PLAYER_SET_WANTED`, `ADMIN_PERM_ORG_SET_LEADER`, `ADMIN_PERM_ORG_SET_MEMBER`, `ADMIN_PERM_ORG_MANAGE_RANKS`, `ADMIN_PERM_CHAR_SET_LEVEL`, `ADMIN_PERM_CHAR_SET_EXP`, `ADMIN_PERM_CHAR_SET_SKILLS`, `ADMIN_PERM_CHAR_SET_LICENSES`, `ADMIN_PERM_CHAR_SET_STATUS`, `ADMIN_PERM_ECON_GIVE_CASH`, `ADMIN_PERM_ECON_SET_BANK`, `ADMIN_PERM_ECON_CLEAR_DEBT`, `ADMIN_PERM_ECON_ISSUE_DEBT`, `ADMIN_PERM_INV_VIEW`, `ADMIN_PERM_INV_GIVE_ITEM`, `ADMIN_PERM_INV_EDIT_ITEM`, `ADMIN_PERM_INV_CLEAR`, `ADMIN_PERM_PROP_GIVE`, `ADMIN_PERM_PROP_REMOVE`, `ADMIN_PERM_PROP_CREATE`, `ADMIN_PERM_PROP_EDIT`, `ADMIN_PERM_VEH_SPAWN`, `ADMIN_PERM_VEH_DELETE`, `ADMIN_PERM_VEH_KEYS`, `ADMIN_PERM_VEH_REFUEL`, `ADMIN_PERM_VEH_REPAIR`, `ADMIN_PERM_VEH_TELEPORT`, `ADMIN_PERM_WORLD_TELEPORT`, `ADMIN_PERM_WORLD_WEATHER`, `ADMIN_PERM_WORLD_TIME`, `ADMIN_PERM_WORLD_ANNOUNCE`, `ADMIN_PERM_SERVER_SAVE`, `ADMIN_PERM_SERVER_RESTART`.

* **Публічний RBAC API:**
  * `Admin_LoadRoles()` — блокуюче завантаження `admin_roles` і `admin_role_permissions` у RAM **виключно** всередині `OnGameModeInit`.
  * `Admin_IsRoot(playerid)` — повертає `true`, якщо призначена акаунту роль має `admin_roles.is_root = 1`.
  * `Admin_HasPermission(playerid, E_ADMIN_PERM:perm)` — єдина точка авторизації; спочатку перевіряє `Admin_IsRoot`, далі — кеш прав ролі.
  * `Admin_GetRoleName(playerid, dest[], size)`, `Admin_GetRoleLevel(playerid)` — використовуються лише для відображення та сортування, ніколи для перевірки доступу.
  * `Admin_AssignRole(admin_playerid, target_account_id, role_id)`, `Admin_RemoveRole(admin_playerid, target_account_id)` — зміни складу адміністрації, захищені правом `MANAGE_ADMINS`.
  * `Admin_CreateRole(admin_playerid, name[], level)`, `Admin_DeleteRole(admin_playerid, role_id)`, `Admin_SetRolePermission(admin_playerid, role_id, permission_key[], bool:allowed)` — керування ролями, захищене правом `MANAGE_ROLES`; роль Root і будь-яка роль з `is_system = 1` не можуть бути видалені.
  * `Admin_Punish(admin_playerid, target_account_id, E_PUNISHMENT:type, reason[], duration_sec)` — видає мути, попередження, строки в адмін-в'язниці та тимчасові/перманентні бани; записує до `admin_punishments` і `audit_logs`.
  * `Admin_Audit(admin_playerid, target_id, action_type[], details[])` — уніфікована обгортка над `Audit_Log`, що заповнює `admin_account_id`, `target_account_id`, `target_char_id`, тип дії та параметри.

* **Обов'язковий конвеєр виконання адмін-команд:**
  1. Перевірити `IsPlayerConnected` та активну сесію адміністратора; переконатися, що адміністратор не зв'язаний і не ув'язнений, якщо дія вимагає фізичної свободи.
  2. Викликати `Admin_HasPermission(playerid, perm)`; у разі відмови надіслати повідомлення про відмову українською мовою та записати `ADMIN_DENIED` до `audit_logs` (перериваючи виконання).
  3. Валідувати ціль: існування `target_account_id`/`char_id`, межі грошових сум, кількостей, `item_def_id` (`1..91+`), координат і тривалості.
  4. Виконати мутацію через публічний API цільового доменного модуля (`Storage_GiveItem`, `Char_ModifyWantedLevel`, `Org_SetRank`, `Vehicle_SpawnTemporary`, `Survival_SetHunger` тощо) без дублювання внутрішньої логіки модуля.
  5. Викликати `Admin_Audit(...)` із точними параметрами «до/після» та надіслати підтвердження адміністратору.
  6. Для офлайн-цілей виконати асинхронні запити `UPDATE`/`INSERT` через `mysql_tquery` із перевіркою `gPlayerSessionToken` та гарантією, що цільовий акаунт не перехоплено іншою сесією.

* **Роль Root і початкове наповнення:** `sql/003_admin_rbac.sql` створює єдину системну роль: `admin_roles (name = 'Root Administrator', level = 100, is_root = 1, is_system = 1, permissions_mask = 0xFFFFFFFFFFFFFFFF)`. Оскільки `Admin_HasPermission` завжди повертає `true` для Root, окремі рядки в `admin_role_permissions` для Root не потрібні. Кастомні ролі створюються виключно через `Admin_CreateRole` і за замовчуванням мають нуль прав.

* **Покарання та бани:** Мути, попередження та строки адмін-в'язниці зберігаються в `admin_punishments`; тимчасові та перманентні бани додатково оновлюють `accounts.is_banned`, `ban_reason` і `ban_expires_at`. Офлайн-бани за іменем користувача/IP/HWID виконуються асинхронно та завжди логуються. Розбан скидає `is_banned = 0`, очищає `ban_expires_at` і позначає активний запис в `admin_punishments` як `is_active = 0`.

* **Режим спостереження `/sp`:** Сервер зберігає `sPlayerSpectateTarget[playerid]`, перемикає камеру (`TogglePlayerSpectating` / `PlayerSpectatePlayer`) та оновлює HUD спостерігача кожен `Tick_Fast` ім'ям цілі, ID, HP, бронею, пінгом, поточним транспортом, координатами, інтер'єром і віртуальним світом. Кнопки швидких дій у HUD викликають ті самі RBAC-валідовані обробники, що й `/apanel`. Вихід із режиму спостереження відновлює камеру та попередній стан адміністратора.

* **Інваріанти:** Жоден адмін-модуль ніколи не читає й не записує `accounts.admin_level` для авторизації; усі рядки інтерфейсу є 100% українськими у кодуванні `Windows-1251` (`CP1251 <-> UTF-8`); кожна привілейована операція проходить через `Admin_HasPermission` + `Admin_Audit`.

### 3.8. Універсальний конструктор нерухомості, пресети інтер'єрів, класичні пікапи будинків та точки сейфа/зброярні організацій (Фаза 13)

* **Універсальна сутність нерухомості та класичні пікапи будинків GTA SA (`entities/mod_properties.pwn`):**
  * Усі житлові, комерційні, промислові будівлі та штаби фракцій (`TRAILER`, `APARTMENT`, `HOUSE`, `MANSION`, `COMMERCIAL`, `WAREHOUSE`, `GARAGE`, `ORG_HQ`) керуються через єдину сутність `properties`.
  * Кожен об'єкт нерухомості відображає класичний динамічний стрімінговий пікап будинку GTA SA біля зовнішнього входу `(ext_x, ext_y, ext_z)`:
    * **`model 1273` (Зелений пікап будинку):** Відображається, коли нерухомість доступна на ринку (`STATE_FOR_SALE` або `STATE_FOR_RENT`).
    * **`model 1272` (Синій пікап зайнятого будинку):** Відображається, коли нерухомість належить персонажу (`PRIVATE`) або закріплена за організацією (`ORG_OWNED`).
  * Поруч із пікапом динамічний 3D-текст відображає назву об'єкта, `#ID`, тип, статус власності (або ціну/оренду в цілих USD) і команду взаємодії (`/property` або `/act`).
  * **Ізоляція віртуальних світів:** Кожному екземпляру нерухомості призначається ізольований `virtual_world = 10000 + property_db_id`, що гарантує відсутність перетину двох об'єктів, які використовують один і той самий пресет інтер'єру GTA SA.

* **Вбудований реєстр пресетів інтер'єрів GTA SA (`gInteriorPresets`):**
  * `mod_properties.pwn` містить константний реєстр із **22+ попередньо налаштованих пресетів інтер'єрів GTA SA** (`gInteriorPresets[MAX_INTERIOR_PRESETS][E_INTERIOR_PRESET]`), де зберігаються назва пресета, рекомендований тип нерухомості, точні координати спавну всередині `(int_x, int_y, int_z)` та нативний `interior_id`:
    * Житлові трейлери, бюджетні/середні/елітні квартири й будинки, особняк Madd Dogg's Mansion, будинок Colonel Fuhrberger, будинки Ryder / Sweet, комерційні приміщення (24/7, офісні блоки), промислові склади, гаражі на 1–10 авто та виділені інтер'єри штабів правоохоронних органів і уряду (`LSPD Precinct Int 6`, `SFPD Headquarters Int 10`, `LVPD Precinct Int 3`, `FBI / Government Command Int 3`).
  * Вибір пресета в конструкторі автоматично заповнює `(int_x, int_y, int_z, interior_id)` без потреби вручну вводити сирі координати.

* **Внутрішньоігровий адмін-конструктор нерухомості (`/createprop`, `/editprop`, `/delprop`, `/setpropgarage`):**
  * Захищений гранулярними правами RBAC `ADMIN_PERM_PROP_CREATE` та `ADMIN_PERM_PROP_EDIT` у `systems/mod_admin.pwn`.
  * **`/createprop`:** Відкриває інтерактивний діалог-конфігуратор у поточній зовнішній позиції адміністратора для налаштування: власної назви, типу нерухомості (`TRAILER`..`ORG_HQ`), режиму власності (`STATE_FOR_SALE`, `STATE_FOR_RENT`, `PRIVATE` за ID персонажа або `ORG_OWNED` за ID організації, наприклад `LSPD`), пресета інтер'єру (`1..22+` з опцією телепорту **Live Interior Preview**), ціни купівлі/оренди (USD), лімітів ваги (`г`) та об'єму (`мл`) сховища, рівня замка (`0..5`), місткості гаража (`0..10`) та зовнішніх координат спавну гаража (`/setpropgarage`).
  * **`/editprop [property_id?]` та `/delprop [property_id?]`:** Дозволяють на льоту змінювати пресет, власність, ціну, рівень замка, статус комунальних послуг, позицію входу/виходу чи точку спавну гаража будь-якого об'єкта, або повністю видалити нерухомість з автоматичним звільненням транспорту з її гаража, негайним збереженням у MySQL (`sql/005_properties_and_armory.sql`) та обов'язковим логуванням через `Admin_Audit`.

* **Фізичні маркери сейфа та зброярні організацій (`systems/mod_organizations.pwn`):**
  * Міграція `sql/005_properties_and_armory.sql` розширює таблицю `organizations` виділеними координатами та ID світів/інтер'єрів для **пікапа фізичного сейфа** (`vault_x`, `vault_y`, `vault_z`, `vault_interior`, `vault_vw`) і **маркера спорядження зброярні** (`armory_x`, `armory_y`, `armory_z`, `armory_interior`, `armory_vw`) кожної фракції.
  * **`/orgsetpoint [vault|armory]` (та інтеграція в меню `/org`):** Обмежена ранговим правом RBAC `ORG_PERM_MANAGE_POINTS` (або лідером фракції / адмін-правом), дозволяючи керівництву розміщувати або переносити об'єкт/пікап фізичного сейфа (`model 2332` / `1274`) і пікап шафи зброярні (`model 1242` / `355`) усередині свого штабу або будь-якої нерухомості типу `ORG_OWNED`.
  * **Видача спорядження зброярні за принципом Zero-Faucet (`/armory` або `/act` біля маркера зброярні):** Взаємодія з маркером зброярні відкриває структурований діалог видачі (`DIALOG_ORG_ARMORY_MAIN`), де учасники з правом `ORG_PERM_ARMORY` отримують вогнепальну зброю (із зарядженими набоями), важкі бронежилети (`ID 40`), рації (`ID 53`), сталеві кайданки (`ID 44`), перцеві балончики/електрошокери (`ID 34` / `ID 3`), аптечки (`ID 56`), бинти (`ID 58`) і турнікети (`ID 59`) **виключно з фізичного сховища організації `vault_storage_id`** через `Storage_TransferItem` (із дотриманням `gStorageMutex`, перевірками рангового доступу та записом до `Audit_Log` без жодного створення предметів із повітря).

### 3.9. Відокремлені каліброві боєприпаси, тактичні модифікації зброї, багатокласова броня та масштабована за масою вибухівка (Фаза 14)

* **Фізичні каліброві боєприпаси та міграція (`sql/006_ballistics_ammo_armor.sql`, `entities/mod_items.pwn`, `systems/mod_weapons.pwn`):**
  * Розширює `item_definitions` (`item_def_id` `92..114`, `TOTAL_SEED_ITEM_DEFS = 114`) 10 типами фізичних боєприпасів і зарядів (`9x19mm Parabellum` 8 г, `.50 Action Express` 20 г, `12 Gauge Buckshot` 45 г, `5.45x39mm Soviet` 11 г, `7.62x39mm Soviet` 16 г, `5.56x45mm NATO` 12 г, `7.62x51mm NATO` 24 г, `PG-7V Rocket` 2200 г, `FIM-92 Missile` 3000 г, `Napalm Fuel Can` 100 г), штурмовою гвинтівкою `AK-74 Assault Rifle` (`ID 102`, під калібр `5.45x39mm Soviet`), збройовим мастилом `Weapon Oil` (`ID 103`), 6 знімними модифікаціями зброї (`ID 104..109`), 3 класами бронежилетів (`ID 110..112`), балістичним шоломом `Ballistic Helmet` (`ID 113`) та керамічною бронеплитою `Ceramic Armor Plate` (`ID 114`).
  * `Character_SyncLayer1Weapons` і `Weapons_MigrateLegacyAmmoInStorage` автоматично конвертують будь-які застарілі значення `ammo_count` у рядках вогнепальної зброї у фізичні стаки відповідного калібру в `PLAYER_LAYER1`, підсумовують набої потрібного калібру (`Weapons_CountCaliberAmmo`) і викликають `GivePlayerWeapon`.
  * У `OnPlayerWeaponShot` кожен постріл витрачає 1 фізичний набій із `PLAYER_LAYER1` через `Weapons_ConsumeCaliberAmmo` і перераховує перевантаження. При досягненні `0` набоїв клієнтська модель роззброюється (`SetPlayerAmmo(..., 0)`), тоді як порожній екземпляр зброї зберігається в `PLAYER_LAYER1`.

* **Бітова маска модифікацій зброї (`E_WEAPON_MOD_FLAGS` у `meta_int1`) та підменю вогнепальної зброї в `/inv` (`ui/mod_dialogs.pwn`):**
  * `WEAPON_MOD_SUPPRESSOR` (`0x01`): Блокує спавн криміналістичних гільз `BULLET_CASING` у `mod_forensics.pwn` (`Weapons_IsFirearmSuppressed`) і перемикає `9mm Pistol` (`ID 13`) на клієнтську модель із глушником (`weaponid = 23`).
  * `WEAPON_MOD_OPTICAL_SCOPE` (`0x02`): Вмикає оптичне прицілювання зі збільшенням `/scope` (`/optic`, `/zoom`) (`weaponid = 34`) і збільшує ефективну балістичну дальність на $+35\%$.
  * `WEAPON_MOD_TACTICAL_STOCK` (`0x04`) та `WEAPON_MOD_FOREGRIP` (`0x08`): Зменшують віддачу та знижують ймовірність випадання зброї при переломі руки на $25\%$ і $30\%$ відповідно (`Weapons_GetArmDropChancePercent`).
  * `WEAPON_MOD_EXTENDED_MAG` (`0x10`): Знижує ймовірність заклинювання затвора на $15\%$.
  * `WEAPON_MOD_TACTICAL_SLING` (`0x20`): Зменшує ефективну базову вагу зброї на $25\%$ всередині `Item_CalculateInstanceWeight`.
  * Натискання на вогнепальну зброю в `/inv` відкриває `DIALOG_INV_FIREARM_SUBMENU` із 7 діями: *Взяти до рук / Сховати*, *Встановити модифікацію*, *Зняти модифікацію*, *Почистити та змастити зброю*, *Усунути заклинювання* (`/clearjam`), *Спиляти серійний номер* (`GUNSMITHING >= 400` + `Gunsmith Kit`, встановлює `meta_int2 = 0` та `meta_str = "FILED_SERIAL"`) і *Розібрати на запчастини* (`GUNSMITHING >= 500`, отримання сталевих листів і пружин).

* **Балістика калібрів, багатокласова броня та масштабована за масою вибухівка (`systems/mod_medical.pwn`, `systems/mod_weapons.pwn`):**
  * **Базовий урон калібрів по торсу:** `9x19mm` ($24\text{ HP}$), `.50 AE` ($48\text{ HP}$, високий шанс перелому кінцівки), `5.45x39mm` ($42\text{ HP}$, висока швидкість/артеріальна кровотеча), `5.56x45mm` ($48\text{ HP}$, високий шанс артеріальної кровотечі), `7.62x39mm` ($55\text{ HP}$, високе пробиття), `7.62x51mm` ($90\text{ HP}$, пробиває Class IV), `12 Gauge` ($8 \times 14\text{ HP} = 112\text{ HP}$ на ближній дистанції, різке падіння урону $>35\text{ м}$).
  * **Влучання в голову та балістичний шолом:** Незахищені влучання в голову (`bodypart = 9`) завдають миттєвої летальної травми. `Ballistic Helmet` (`ID 113`) поглинає пістолетні кулі, картеч і влучання з великої дистанції з ефектом контузії, тоді як високошвидкісні гвинтівкові набої на ближній дистанції (`5.45`, `5.56`, `7.62`) пробивають його.
  * **Класова броня (`E_ARMOR_CLASS`):** `Class II` (`ID 110`, $2200\text{ г}$, `can_layer2 = 1`, $75\%$ поглинання пістолетного урону), `Class IIIA` (`ID 111`, $5500\text{ г}$, $85\%$ пістолетного / $55\%$ гвинтівкового поглинання) та `Class IV` (`ID 112`, $11500\text{ г}$, $88\%\text{–}95\%$ гвинтівкового поглинання, пробивається `7.62x51mm NATO`).
  * **Масштабована за масою вибухівка (`Weapons_DetonateExplosive` та `Medical_ApplyExplosionTrauma`):** Обчислює радіуси летальної ударної хвилі та уламків/контузії на основі маси вибухового заряду в грамах (осколкова граната $400\text{ г} \rightarrow 9\text{ м}$ летальний / $35\text{ м}$ уламковий; заряди Satchel/C4 $2\text{ кг}..50\text{ кг}+ \rightarrow$ летальний радіус до $100\text{–}150\text{ м}$ і радіус уламків/контузії до $250\text{–}300\text{ м}$).

---

## 4. Критичні конвеєри ігрових даних

### 4.1. Конвеєр підключення та створення персонажа (25 стартових ролей)

```text
[Підключення клієнта]
       │
       ▼
[mod_account]: Перевірка IP/HWID-банів -> Асинхронний SELECT з `accounts`
       │
       ├──► (Акаунт існує) ──► Діалог пароля ──► bcrypt_verify() ──► Вибір персонажа
       │
       └──► (Новий акаунт) ──► Реєстрація ──► Майстер створення персонажа:
                                               1. Введення RP-імені (Regex: ^[A-Z][a-z]+_[A-Z][a-z]+$)
                                               2. Вибір статі, раси, базового повсякденного скіну
                                               3. Вибір однієї з 25 стартових ролей (`mod_roles`)
                                                      │
                                                      ▼
                                         [Атомарна SQL-транзакція]:
                                         - INSERT `storages` (Layer 1 та Layer 2)
                                         - INSERT `characters` (Age=18, Level=1, Citizenship)
                                         - INSERT `character_skills` (шаблон навичок ролі)
                                         - INSERT `character_injuries` (100% HP у всіх зонах)
                                         - INSERT `storage_items` (стартове спорядження та одяг ролі)
                                         - INSERT `bank_accounts` (якщо CITIZEN і не заборонено)
                                                      │
                                                      ▼
                                         [Спавн у лорних координатах обраної ролі]
```

### 4.2. Конвеєр транзакцій відмивання грошей
1. Гравець-кримінальник має пачки нелегальної готівки у `PLAYER_LAYER1` (`item_def_id = 73`, `meta_int2 = 1 [USD]`, `meta_int1 = 1 [DIRTY_FLAG]`).
2. Гравець передає брудні гроші власнику легального бізнесу з великим обігом готівки (автомийка, бар, АЗС, казино) або вносить їх до каси власного підприємства.
3. Власник бізнесу ініціює операцію відмивання через касу підприємства (`ENTERPRISE_WAREHOUSE` $\rightarrow$ `bank_accounts`).
4. Система списує податок на прибуток підприємства ($15\% - 25\%$), зараховує чисту суму в цілих USD на `bank_accounts` і створює запис у `audit_logs` з індексом підозрілості (якщо добовий обіг підприємства перевищує середній по штату у $3\times$, аналітики ФБР/Казначейства отримують автоматичне сповіщення про фінансову аномалію).

---

## 5. Текстовий інтерфейс користувача, архітектура Command-First та стандарти команд (Фаза 12)

Інтерфейс користувача спроєктовано на принципах мінімалізму, швидкодії, **100% української локалізації інтерфейсу** та повної функціональної рівності між ПК- та мобільними клієнтами (`Command-First & Keybind-Wrapper`):

1. **Мовна політика інтерфейсу та кодування символів:**
   * **Мова інтерфейсу сервера та офіційних повідомлень — українська (`CP1251 <-> UTF-8`); гравцям не заборонено спілкуватися в IC/OOC чатах будь-якою іншою мовою, включно з англійською або російською.**
   * Увесь текст, що відображається гравцям (заголовки й рядки `ShowPlayerDialog`, кнопки вибору/закриття, `SendClientMessage`, `GameText`, `3DTextLabel`, значення `display_name` предметів, назви ролей, рангів і фракцій, а також інтерфейси `/mm`, `/help`, `/apanel` та `/ahelp`), написаний **виключно природною, ідіоматичною українською мовою** (наприклад, *«Багажник»*, *«Штурмова гвинтівка M4»*).
   * **Офіційною робочою мовою** державних відомств, уряду, судів, поліцейських департаментів, збройних сил, ЗМІ та всіх офіційних повідомлень сервера є **українська**.
   * **Свобода RP-спілкування:** Гравцям не заборонено спілкуватися в IC/OOC чатах будь-якою іншою мовою, включно з англійською або російською; штучні скриптові обмеження, мут-фільтри або автобани за використання інших мов суворо заборонені.
   * Усі вихідні файли `.pwn` зберігаються у кодуванні **`Windows-1251` (`CP1251`)**, а `mod_database.pwn` при запуску виконує `mysql_set_charset("cp1251", gMySQL)`, забезпечуючи безвтратну передачу українського інтерфейсу та багатомовних повідомлень чату між `omp-server`, MySQL і мостом `CP1251 <-> UTF-8`.

2. **Архітектурний патерн `Command-First & Keybind-Wrapper` (`ui/mod_dialogs.pwn`, `ui/mod_commands.pwn`, `ui/mod_main_menu.pwn`):**
   * Жодна ігрова механіка не прив'язана виключно до апаратної клавіші. Кожна дія має виділену консольну команду `CMD:` (`Pawn.CMD`) та короткі псевдоніми для зручного введення з мобільних клієнтів (Android/iOS).
   * Обробник `OnPlayerKeyStateChange` у `ui/mod_dialogs.pwn` не містить бізнес-логіки; він виступає тонкою обгорткою з антифлуд-кулдауном (`KEYBIND_INTERACT_COOLDOWN_MS = 350 ms`):
     * **`KEY_YES` (`Y`)** $\rightarrow$ викликає `pc_cmd_act` (`/act`, `/interact`) — контекстний сканер об'єктів оточення та гравців у радіусі $3.0\text{ м}$.
     * **`KEY_NO` (`N`)** $\rightarrow$ викликає `pc_cmd_inv` (`/inv`, `/i`) — двошаровий інвентар персонажа (`Layer 1` + `Layer 2`).
     * **`KEY_CTRL_BACK` (`H`) / `KEY_WALK` (`LALT` пішки)** $\rightarrow$ викликає `pc_cmd_mm` (`/mm`, `/menu`) — головне меню персонажа та навігації (з урахуванням апаратного обмеження GTA SA / `open.mp`, де `OnPlayerKeyStateChange` не передає довільні клавіші на кшталт `M`).

3. **Контекстний сканер оточення `/act` (`Dialogs_OpenActMenu` у `ui/mod_dialogs.pwn`):**
   * Сканує радіус $3.0\text{ м}$ навколо гравця й динамічно формує діалог `DIALOG_STYLE_TABLIST_HEADERS` із порядоковим серверним зіставленням у `sPlayerActTypeMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` і `sPlayerActTargetMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS]` (повний захист від підміни `listitem`):
     * **Гравці поруч:** Відкриває картку взаємодії з гравцем (`DIALOG_ACT_PLAYER_CARD`: передати предмет через `/inv`, передати готівку `/pay`, показати паспорт `/showpass` і ліцензії `/showlic`, оглянути поранення `/triage`, надати медичну допомогу `/treat`, поверхневий обшук `/frisk`, повний обшук за ордером `/search`, кишенькова крадіжка `/pickpocket`, одягти/зняти кайданки `/cuff` / `/uncuff`, провести арешт `/arrest`).
     * **Транспорт (у салоні або поруч):** Увімкнути/вимкнути двигун `/engine` (`/vengine`), замки дверей `/lock` (`/vlock`), багажник `/trunk`, бардачок `/glovebox`, заправка `/refuel`, польовий ремонт `/repair`, злам дверного замка `/lockpick`, розбиття скла `/breakwindow`, запуск запалювання напряму `/hotwire`, розбірка на запчастини `/chopshop` (`/chop`), автосалон `/vbuy` (`/cars`).
     * **Об'єкти світу, нерухомість, економіка та криміналістика:** Обшук трупа (`CORPSE_LOOT`) і підбір викинутих предметів (`WORLD_DROP`), керування нерухомістю/орендою `/house` (`/property`, `/rent`), замок нерухомості `/plock`, оплата комунальних послуг `/paybills` (`/payutils`), гараж `/vpark` і `/garage` (`/vunpark`), вибивання дверей `/kickdoor`, видобуток сировини `/mine` і доставка на склад `/deliver`, крафт предметів `/craft`, керування підприємством `/biz` і ринковими ордерами `/market`, портовий термінал `/port`, логістичні контракти `/contracts`, банк/банкомат `/bank` (`/atm`), відмивання брудних грошей `/launder`, фракційний сейф `/orgvault` і злам сейфа `/vaultbreak`, огляд криміналістичних доказів `/evidence` (`/ev`).

4. **Головне меню персонажа `/mm`, кодекс команд `/help`, GPS `/gps` та система скарг `/report` (`ui/mod_main_menu.pwn`):**
   * **`Character Statistics` (`/stats`):** RP-ім'я, Account ID, Character ID, рівень, вік ($\text{Age} = 17 + \text{Level}$), громадянство (`US Citizen` / `Immigrant`), SSN, баланси чистої та брудної готівки (`USD`, `EUR`, `CNY`), банківський рахунок (`IBAN`), баланс, борг, рівень розшуку (`0..100`) і таймер `Warrant Decay`, організація та ранг, маса (`кг`) й об'єм (`л`) Layer 1 і Layer 2, а також поточні рівні HP, броні, витривалості, голоду, спраги, стресу та залежності.
   * **`Skills & Role Perks` (`/skills`, `/roleinfo`):** Відображає всі 41 навичку (`0..1000`) у зведеній таблиці або за 5 спеціалізованими категоріями, а також детальний опис перків і модифікаторів обраної стартової ролі персонажа (1..25).
   * **`Server Help & Command Codex` (`/help`, `/commands`, `/cmds`, `/faq`):** Багатосторінковий довідник за 7 категоріями (*Базове керування та гарячі клавіші*, *Рольова гра та чат*, *Інвентар, виживання та медицина*, *Транспорт і нерухомість*, *Телекомунікації та радіо*, *Роботи, крафт, порти та економіка*, а також динамічний розділ *Ваша фракція та правоохоронні органи*, адаптований до поточної організації гравця).
   * **`Contact Administration` (`/report`, `/ask`) та інтеграція з `/apanel`:** Активна черга тікетів `sAdminReports[MAX_ADMIN_REPORTS]` з антиспам-кулдауном `60 sec`, миттєвим сповіщенням онлайн-адміністраторів, виділеним розділом `Player Reports` у `/apanel` (`/reports`) та прямими відповідями через діалог або `/ans [id] [text]` (зі швидкими діями `/sp`, `/goto` або закриття тікета, усе логується через `Admin_Audit`).
   * **`Interface & Account Settings` (`/settings`):** Перемикачі TextDraw HUD виживання (`/hud`), підказок для новачків, параметрів відображення чату та двоетапна зміна пароля акаунта (`bcrypt_verify` поточного пароля $\rightarrow$ `bcrypt_hash` нового пароля з `cost = 12` і збереженням у `accounts.password_hash`).
   * **`GPS & Key Locations` (`/gps`, `/nav`):** Встановлює радарний чекпоїнт на будь-яку з 20 ключових локацій штату, згрупованих у 5 категорій (мерія, банки, автосалони, лікарня, поліцейські департаменти, штаб ФБР, порти LS/SF/LV, кар'єр, нафтове родовище, лісопилка, ферма, металургійний завод) з автоматичним очищенням чекпоїнта після прибуття (`OnPlayerEnterCheckpoint`).

---

## 6. Безпека, античит та експлуатація (DevOps)

### 6.1. Багаторівневий античит (`mod_anticheat` + `Pawn.RakNet`)
* **Захист зброї та боєприпасів:** Будь-яка зброя, що з'являється у клієнтських слотах гравця і не збігається з авторитативним серверним масивом `gPlayerEquippedWeapon[playerid]`, негайно блокується через `RPC_GivePlayerWeapon` / `OnPlayerUpdate`, а інцидент записується до `audit_logs`.
* **Валідація координат і швидкості:** Перевіряє дельту переміщення гравця за тік (`250 ms`) із урахуванням швидкості транспорту, спуску на парашуті або серверних телепортів (`gPlayerExpectedTeleport[playerid]`).
* **Серверно-авторитативні здоров'я та броня:** Клієнтські значення HP та Armour ігноруються; урон розраховується виключно сервером у `OnPlayerTakeDamage` і примусово синхронізується через `SetPlayerHealth` / `SetPlayerArmour`.

### 6.2. Збереження даних та стратегія резервного копіювання
* **Патерн Dirty-Flag:** Кожна сутність у пам'яті (`Character`, `Vehicle`, `Enterprise`, `Storage`) має булевий прапор `is_dirty`. Хвилинний таймер скидає в MySQL **лише** ті сутності, де `is_dirty == true`, розподіляючи запити по кадрах для запобігання стрибкам часу кадру.
* **Критичні операції:** Передача предметів між сховищами, купівля/продаж нерухомості чи транспорту, банківські перекази та зміни складу організацій фіксуються в базі даних **негайно** всередині атомарної SQL-транзакції.
* **Резервні копії БД у Linux:** Cron-скрипт виконує `mysqldump --single-transaction --quick` кожні 6 годин із ротаційною політикою зберігання архівів протягом 14 днів.

### 6.3. Адміністративний RBAC, аудит і захист від підвищення привілеїв (Фаза 10)
* **Єдина точка авторизації:** Кожна адмін-команда, обробник діалогу або кнопка HUD повинні викликати `Admin_HasPermission(playerid, perm)`. Перевірки на кшталт `admin_level >= X`, `IsPlayerAdmin` або прямі порівняння `admin_role_id` у бізнес-логіці **заборонені**; допускається лише `Admin_IsRoot(playerid)` як вбудований обхід усередині самої функції авторизації.
* **Запобігання ескалації привілеїв:** Призначення ролей вимагає `MANAGE_ADMINS`; редагування прав ролей вимагає `MANAGE_ROLES`. Роль не може надати іншій ролі право, якого не має сама (окрім Root). Видалення ролі Root, зняття останнього Root-адміністратора або зміна прапорів `is_root`/`is_system` через внутрішньоігровий інтерфейс суворо заблоковані.
* **Повний аудит:** Кожна адмін-дія, що змінює стан (видача/вилучення предметів або грошей, бани, мути, попередження, адмін-в'язниця, зміна скіну/статистики/навичок/ліцензій, спавн транспорту/ключів, зміна ролей), записується в `audit_logs` через `Admin_Audit` із полями `admin_account_id`, `target_account_id`, `target_char_id`, `action_type`, `details` і результатом. Відмови в доступі логуються як `ADMIN_DENIED`.
* **Асинхронність і захист від стану гонитви:** Офлайн-операції виконуються через `mysql_tquery` із валідацією `gPlayerSessionToken` та повторною перевіркою цільового акаунта перед `COMMIT`; для онлайн-цілей заборонено довіряти `playerid` без перевірки `account_id`/`char_id`.
* **Кодування та інтерфейс:** Мова інтерфейсу сервера та офіційних повідомлень — українська (`CP1251 <-> UTF-8`); гравцям не заборонено спілкуватися в IC/OOC чатах будь-якою іншою мовою, включно з англійською або російською. Усі рядки адмін-панелі, `/ahelp`, `/sp` HUD, причини покарань і оголошення пишуться природною українською мовою. Вихідні файли `.pwn` використовують `Windows-1251`, а з'єднання з БД — `cp1251`.

### 6.4. Контейнеризована інфраструктура: Multi-Stage Docker, Docker Compose, `.env` та томи (Фаза 11)
* **Багатоетапна збірка (`Dockerfile`):**
  * **Етап 1 (`builder`):** На базі `debian:bookworm-slim` із підтримкою multiarch `i386` (`libc6:i386`, `libstdc++6:i386`, `libgcc-s1:i386`), запускає `./build.sh`: перевіряє відсутність багатобайтових послідовностей UTF-8 або BOM у всіх файлах `.pwn`/`.inc` (примусово забезпечуючи `Windows-1251 / CP1251`) і компілює `gamemodes/main.pwn` у `gamemodes/main.amx` через `qawno/pawncc` із прапорами `-O2 -d1 -;+ -(+ -t4 -Z+ -E` (збірка падає при будь-якому `warning` або `error`).
  * **Етап 2 (`runtime`):** Чистий продакшн-образ без вихідних файлів `.pwn`, без компілятора `qawno` і без артефактів збірки. Містить лише `omp-server`, `log-core.so`, `components/`, `plugins/`, `models/`, `scriptfiles/`, `config.json`, `docker-entrypoint.sh` і скомпільований `gamemodes/main.amx`. Сервер запускається від непривілейованого користувача `ompuser` (`UID 1000`, `GID 1000`).
* **Динамічна ініціалізація (`docker-entrypoint.sh`):**
  * Перед запуском `./omp-server` скрипт точки входу (`set -euo pipefail`) інжектує змінні середовища (`OMP_SERVER_NAME`, `OMP_LANGUAGE`, `OMP_MAX_PLAYERS`, `OMP_PORT`, `OMP_RCON_ENABLE`, `OMP_RCON_PASSWORD` тощо) у `config.json` через `jq` зі збереженням валідної структури JSON.
  * Автоматично генерує `scriptfiles/mysql.ini` та `./mysql.ini` (права доступу `0600`) із `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD` і `MYSQL_POOL_SIZE`. `mod_database.pwn` підключається через `mysql_connect_file("mysql.ini")` із резервним варіантом `mysql_connect` + `mysql_init_options()`, після чого примусово встановлює `mysql_set_charset("cp1251", gMySQL)` і пул асинхронних з'єднань на `12` потоків.
  * Очікує готовності СКБД через `mysqladmin ping` / `mariadb-admin ping` і передає керування через `exec ./omp-server` (PID 1) для коректної обробки `SIGTERM` та синхронного виконання `DB_FlushAllDirtySync()` у `OnGameModeExit`.
* **Оркестрація та мережева ізоляція (`docker-compose.yml`):**
  * Сервіс `db` (`mariadb:10.11`, `utf8mb4_unicode_ci`) і `omp-server` взаємодіють через внутрішню ізольовану bridge-мережу `sar_network` (`sar_net`). Порт бази даних `3306` ніколи не публікується на хост; назовні відкриваються лише ігрові порти `${OMP_PORT:-7777}:7777/udp` і `${OMP_PORT:-7777}:7777/tcp`.
  * `omp-server` стартує суворо після проходження контейнером `db` перевірки `healthcheck` (`mariadb-admin ping`, `depends_on: db: condition: service_healthy`) із лімітом файлових дескрипторів `ulimits.nofile = 65535`.
  * **Постійні томи та міст зовнішнього ядра (`sarp_core_net`):**
  * `samp/Server/docker-compose.yml` підключає `omp-server` (`container_name: sar_omp_server`) напряму до зовнішньої Docker bridge-мережі `sarp_core_net`, створеної у `~/IT/Projects/sarpEngine/docker-compose.yml` (`sarp-postgres`, `sarp-engine`, `sarp-nginx`).
  * `docker-entrypoint.sh` генерує `scriptfiles/sarp_bridge.ini` з `SARP_ENGINE_URL=http://sarp-nginx:80/api/v1` і `SARP_REALM_ID=sa_main`.
  * `./scriptfiles:/opt/omp-server/scriptfiles`, `./logs:/opt/omp-server/logs` і `./backups:/backups` — постійні bind-монтування для серверних файлів, логів і резервних копій.

### 6.5. Винесення розподіленого мультиігрового ядра (`sarpEngine` + `components/sarp_bridge`, Фаза 16)
* **Окремий репозиторій ядра (`~/IT/Projects/sarpEngine`):**
  * Уся ігронезалежна доменна персистентність, 114 визначень предметів, 92 Zero-Faucet рецепти крафту, 25 стартових ролей, 41 навичка, фізика ваги/об'єму поліморфних `Storage` (`MAX_NESTING_DEPTH = 2`), 6-факторний розрахунок динамічного видобутку на робочих вузлах (`CalculateDynamicNodeYield`), `/foundbiz` / `/editbiz` / `/raidbiz`, банкінг та відмивання брудних грошей, 21+ фракцій, 100-рівневий розшук і `Warrant Decay`, нерухомість, транспорт, телекомунікації та динамічні RBAC-ролі адміністраторів розміщені в **`sarpEngine`** (**C++20 + Drogon + PostgreSQL 16 + Nginx + Docker**).
  * **100% ігронезалежна схема (`sql/001_init_postgres.sql`, `sql/002_seed_world.sql`):** Замінює специфічні для GTA числові ID (`gta_weapon_id`, `skin_id`, числові ID інтер'єрів, ID моделей транспорту) канонічними рядковими ідентифікаторами `code_name` (`WEAPON_M4`, `OUTFIT_VETERAN`, `INT_LSPD_HQ`, `VEH_SULTAN`) і полем `meta JSONB` із GIN-індексом.
  * **Мультисвітова ізоляція `realm_id`:** Глобальні `accounts` та `admin_roles` спільні для всіх ігор, тоді як прив'язані до світу таблиці ізольовані за `realm_id VARCHAR(24) NOT NULL` (`sa_main` для `open.mp` GTA SA, `gtav_main` для FiveM/RAGE:MP/alt:V GTA V і `gtavi_main` для майбутньої GTA VI).
  * **Блокування рядків PostgreSQL (`FOR UPDATE`):** Замінює RAM-блокування в пам'яті на вільне від взаємоблокувань (deadlock-free) блокування рядків PostgreSQL (`SELECT ... FROM storages WHERE id IN ($1, $2) ORDER BY id ASC FOR UPDATE`).
* **Тонкий адаптер-міст `open.mp` (`components/sarp_bridge/` та `gamemodes/modules/core/mod_bridge.pwn`):**
  * **Асинхронний багатопотоковий HTTP-клієнт (`http_worker_pool.cpp`):** Побудований на `libcurl` + `nlohmann::json`, автентифікує запити через `X-Bridge-Secret` і додає заголовок `X-Realm-Id: sa_main`.
  * **Двонаправлений транскодер `CP1251 <-> UTF-8` (`cp1251_transcoder.cpp`):** Без втрат конвертує рядки Pawn `Windows-1251` у JSON-запити UTF-8 і транскодує відповіді `sarpEngine` у UTF-8 назад у `Windows-1251` для клієнта GTA SA.
  * **Локальний реєстр зіставлення GTA SA (`scriptfiles/sa_mapping.json` та `sa_mapping_registry.cpp`):** Зіставляє ігронезалежні ідентифікатори `code_name` (`WEAPON_M4 -> 31`, `OUTFIT_VETERAN -> 287`, `INT_LSPD_HQ -> 6`, `VEH_SULTAN -> 560`) із числовими ID моделей GTA SA через `Bridge_ResolveWeaponId`, `Bridge_ResolveSkinId` та `Bridge_ResolveInteriorId`.
