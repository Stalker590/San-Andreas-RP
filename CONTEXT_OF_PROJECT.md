# SAN ANDREAS RP — Core Specifications & Architecture

## 1. General Overview and Game World

* **Core Concept:** A high-octane, English-language text-first RP sandbox centered on the "American Dream" and survival in a ruthless free-market economy, running on native **open.mp (v1.6.7+)**. It strikes an uncompromising balance between hardcore physical realism (zero-sum / Zero-Faucet economy, mass in grams, volume in milliliters) and total player freedom with maximum emergent action and drive.

* **Philosophy of Maximum Freedom and Emergent Chaos:** No artificial "green zones," no invisible walls, and no scripted restrictions like *"You cannot do that because you are not in a specific faction."* Players have access to the full spectrum of possibilities: from climbing legally from a bus terminal to billionaire industrialist, to ambushing freight convoys, blowing open a cartel treasury vault, or staging an armed coup d'état. Behavior is governed not by suffocating script blocks, but by physical consequences, the firearm in your holster, and in-game laws.

* **World Lore, the "American Dream," and Legal Framework:** The State of San Andreas, USA, under the federal presidency of **Donald Trump**. An era of raw capitalism where anyone — from a gutter survivor to an undocumented immigrant — can hit the jackpot and rule the state or perish in the desert. The legal framework is built on the U.S. Constitution and Texas-style libertarianism (Second Amendment gun rights, absolute Castle Doctrine / self-defense, deregulated business, and crushing federal penalties if you get caught).

* **Text-First User Interface, Command-First Control Scheme, and Language Policy:** The server features a **100% English UI**: all dialog windows, HUD elements, system notifications, 3D text labels, item names, role titles, rank titles, faction names, and the `/mm`, `/help`, `/apanel`, and `/ahelp` interfaces are displayed strictly in natural, idiomatic RP English. The **official working language** of state agencies, government, courts, police departments, military branches, news media, and all legal proceedings is **English**. At the same time, the server upholds **full freedom of language in RP communication**: players are completely free to communicate in IC/OOC chats in any language of their choice, with zero artificial script filters or language bans. Character RP names use Latin characters in `First_Last` format. Source `.pwn` files and the MySQL connection use `Windows-1251 (CP1251)` encoding so that both the English UI and player chat messages in other languages (including Cyrillic) render cleanly in the client. All player interaction follows the **Command-First & Keybind-Wrapper** principle (100% feature parity across PC and Android/iOS mobile clients):
  * **Key `Y` (`KEY_YES`) $\rightarrow$ `/act` (`/interact`):** Contextual environment scanner within a $3.0\text{ m}$ radius (nearby players, vehicles, `CORPSE_LOOT` corpses, `WORLD_DROP` ground items, property doors, workbenches, mines, ports, banks, organization vaults, and physical forensic evidence).
  * **Key `N` (`KEY_NO`) $\rightarrow$ `/inv` (`/i`):** Two-layer character inventory (`Layer 1` — outer carried gear, `Layer 2` — concealed pocket, documents, and equipped clothing).
  * **Key `H` (`KEY_CTRL_BACK`) / `LALT` (`KEY_WALK` on foot) $\rightarrow$ `/mm` (`/menu`):** Character main menu (`Character Statistics` `/stats`, `Skills & Role Perks` `/skills`, `Server Help & Command Codex` `/help`, `Contact Administration` `/report`, `Interface & Account Settings` `/settings`, `GPS & Key Locations` `/gps`).

## 2. Player Character and Survival Mechanics

* **Citizenship Status:**

  * *U.S. Citizen (`CITIZEN`):* Full constitutional and legal rights, access to the banking system, real estate ownership, legal business registration, and civil/military state service.

  * *Non-Citizen / Immigrant (`IMMIGRANT`):* No Social Security Number (SSN), subject to border checkpoint inspections and deportation, excluded from legal banking privileges; ideally suited for off-the-grid and underground operations.

* **Vital Stats and Progression:** Strictly bounded Health Points (HP), high combat lethality, hunger and thirst meters, starting background perks/debuffs, a 41-skill matrix, and **Level** (years of residence in the state / reputation).

* **Unrestricted Item Usage:** Any physical item (handcuffs, tasers, walkie-talkies, body armor, surgical kits) can be used by anyone regardless of faction affiliation; the only difference lies in how it is acquired (state armories vs. black-market crafting, smuggling, or theft).

* **Vehicle Access and Ignition:**

  * *Access:* Physical keys (`item_def_id = 72`), `/lockpick`, or smashing a window (`/breakwindow`) and pulling the interior handle (which leaves physical forensic evidence).

  * *Ignition:* Requires a matching physical key in the ignition or a manual `/hotwire` procedure (skill + tools). Physical keys can be duplicated, stolen, or looted.

## 3. Universal Storage and Inventory Architecture

* **Universal Itemization (91+ Items):** Every asset in the game world is a physical object tracked by mass (grams / kg) and volume (milliliters / L): identity documents, firearms and loaded ammunition (with durability wear and jamming), clothing outfits/skins (`item_def_id = 91`, which can be equipped, traded, or looted), cash bundles, bank debit cards, physical keys, walkie-talkies, phones, and destructible body armor.

  * *Reference Weights:* 1 L of crude oil = 1 kg ($1000\text{ g}$); 1 round of 5.56×45mm ammunition = $0.012\text{ kg}$ ($12\text{ g}$, or $\sim 0.36\text{ kg}$ for 30 loaded rounds); 1 clothing outfit (skin, `ID 91`) = $3.0\text{ kg}$ ($3000\text{ g}$).

* **Universal `Storage` Entity:** Pockets, gloveboxes, trunks, fuel tankers, faction safes, factory warehouses, corpses, and buried forest stashes all run on a single polymorphic `Storage` entity governed strictly by two physical limits — **maximum weight (grams / kg)** and **maximum volume (milliliters / L)** (scaling from a few kilograms in pockets up to tens or hundreds of tons in industrial freight tankers).

* **Storage Classification:**

  1. *Personal (Two-Layer Inventory System):*

     * **Layer 1 (Outer / `PLAYER_LAYER1`):** Hands, pockets, tactical rigs, backpacks (firearms, drugs, cash bundles, keys, tools). **Drops 100% upon death** into a lootable `CORPSE_LOOT` container.

     * **Layer 2 (Concealed Inner / `PLAYER_LAYER2`):** Hidden pockets and worn attire (passports/IDs, phones, bank cards, vehicle titles, equipped clothing outfit `ID 91`). **Retained upon regular death/respawn (PK)**; can only be seized by law enforcement or a court warrant (`/frisk` reveals Layer 1 only, whereas `/search` exposes both Layer 1 and Layer 2).

  2. *Vehicle Storages:* Gloveboxes ($5\text{–}10\text{ L}$, accessible from inside the cabin) and trunks/cargo beds/tankers (from $300\text{ L}$ up to $100+\text{ tons}$, accessible from outside when unlocked).

  3. *Stationary Storages:* Residential closets (`PROPERTY_STASH`), retail shop shelves, factory warehouses (`ENTERPRISE_WAREHOUSE`), and armored organization vaults (`ORG_VAULT`).

  4. *Field / World Objects:* Buried forest crates, dropped bags (`WORLD_DROP`), airdropped supply containers, and corpses (`CORPSE_LOOT`) spawned at exact $(X, Y, Z)$ coordinates.

* **Nested Containers:** Portable storages (hiking backpacks, duffle bags, mechanic wrench kits) are items themselves — they can be packed with gear, zipped shut, placed inside a vehicle trunk, or buried in the woods; their total weight is calculated recursively in real time together with their contents (`MAX_NESTING_DEPTH = 2`).

* **Encumbrance:** Carrying weight above a character's physical limit blocks sprinting, accelerates hunger and thirst drain, and increases firearm recoil.

## 4. Economy, Manufacturing, and Logistics

* **Zero-Faucet Supply Chains:** No items, commodities, or currency are generated out of thin air. Every physical product originates from player labor at **Primary Extraction Enterprises** (iron ore quarries, oil rigs, sawmills, and agricultural farms).

* **Bottom-Up Market Pricing:**

  1. *Extraction:* Workers are paid a wage in whole USD for every kilogram of raw material extracted and delivered to the enterprise warehouse, funded strictly out of the company's working capital reserve (`reserve_usd`).

  2. *Manufacturing (Refineries & Factories):* Factory owners post buy orders (`BUY_RAW`) for raw materials from extractors (setting purchase prices based on port quotes and production costs) to refine and assemble finished goods (steel sheets, springs, bearings, fuel, firearms).

  3. *Logistics (Truckers):* Haul raw materials to factories and finished goods to retail shops or global trade ports; freight payouts scale with cargo weight and contract terms.

* **Global Trade Hubs (Ports of LS, SF, LV):** Export surplus domestic goods and import scarce commodities. Ports enforce a **buy/sell spread** ($12\%$ covering tariffs, margin, and handling) and **dynamic supply-and-demand pricing** (flooding a port with a commodity crashes its price, while scarcity drives prices up to $3\times$ the reference quote).

* **Export Revenue Split (`90 / 5 / 5`):** Export proceeds at any port terminal are automatically split into **90%** enterprise revenue (paid to the private owner or state enterprise reserve), **5%** logistics payout to the trucker, and **5%** state export tariff deposited directly into the State Government treasury.

* **Real Estate and Commerce:** Vacant state commercial properties (shacks, basements, retail storefronts, warehouses) can be purchased or rented for any business venture. Retail prices on shelves are set by the owner or scale dynamically with warehouse inventory; if supply deliveries stop, store shelves run empty.

* **Ownership Models and Seed Money:** Enterprises operate as **State-Owned** (`STATE`, funded from the government treasury at launch), **Private** (`PRIVATE`, owned by players or organizations), or **Unowned** (`UNOWNED`, operating in baseline automated mode and periodically put up for public auction). Administrative **Seed Money** in the State Government treasury bootstraps initial liquidity and public wages.

## 5. Currency and Financial System

* **Multi-Currency Cash and Barter:** Universal item-for-item barter (e.g., ammunition for food, US Dollars for Euros or Chinese Yuan). **USD** (stored in whole integer units) is the mandatory legal tender for paying taxes, government contracts, official salaries, and bank accounts.

* **Money Laundering:** Illicit dirty cash (`DIRTY_FLAG`) cannot be deposited directly into ATMs; it must be funneled through cash-intensive legal businesses (car washes, bars, gas stations, casinos) with corporate tax withholding ($15\%\text{–}25\%$), carrying the risk of automated financial anomaly alerts to the Treasury Department and the FBI.

## 6. Organizations, Law Enforcement, and Justice

* **Official Working Language of State Agencies:** The State Government, courts, police departments, National Guard branches, EMS, FBI, CIA, SAN News, and all legal procedures (warrants, arrests, court trials, public contracts, official broadcasts) operate **strictly in English**. This is the mandatory standard for official documentation and state agency roleplay; everyday player conversations in IC/OOC chats remain open to any language without restriction.

* **Unified `Organization` Engine:** Street gangs (Grove Street Families, Ballas), cartels, PMCs, labor unions, police departments (LSPD/SFPD/LVPD/SASD), the FBI, and the CIA all run on a single unified engine. Players and state leadership can dynamically register new organizations or specialized tactical sub-units (SWAT, DEA) directly in-game.

* **Custom Hierarchy and RBAC:** Organization leaders define custom rank titles (`1..20`) and configure a granular RBAC permission matrix (access to specific vaults/armories, hiring/firing, fleet vehicle keys, encrypted radio frequencies, corporate bank accounts).

* **Legal Status and Statutory Charters (`legal_status` & `charter_flags`):** Organizations differ solely by their legal classification and state-issued charter flags:

  * `UNREGISTERED`: Street gangs and cartels; no access to corporate bank accounts, and possession of heavy weaponry or use of force constitutes a felony.

  * `PRIVATE_CORP`: Factories, logistics firms, PMCs, and legal front companies; authorized to hold corporate bank accounts, bid on government contracts, and obtain firearms/security charters.

  * `STATE_AGENCY`: Government, courts, Police/Sheriffs, National Guard, EMS, FBI, CIA, and ICE; funded from the state treasury and granted statutory authority flags (judicial warrants, Layer 2 seizures, wiretapping, border control).

* **Physical Organization Treasuries (`ORG_VAULT`):** Organizations do not rely on abstract virtual cash pools. Every organization's treasury is a **physical armored vault storage** holding physical bundles of cash (`USD` / `EUR` / `CNY`) or high-liquidity commodities (5.56/7.62 firearms, cigarettes, refined fuel, steel sheets). Registered corporations and state agencies may additionally hold Central Bank non-cash accounts (`bank_balance_usd`, which can be frozen by court or FBI order).

* **Heists, Raids, and Audits:** Robbing a faction treasury requires physically breaching the vault safe (`/vaultbreak` via explosives or `SAFE_CRACKING`) and hauling the heavy loot away in vehicles. Non-cash bank accounts can be frozen remotely, whereas physical vaults require reconnaissance and an armed raid. All storage transactions are recorded in `audit_logs` to track internal embezzlement.

* **100-Level Wanted Scale:** Replaces the vanilla 6-star system (`1 wanted level = 1 real-time online hour in prison`, reducible through penal labor):

  * *1–5:* Petty theft, traffic offenses (fines / local holding cells `KPZ`).

  * *6–25:* Felonies, armed robbery, homicide (`STATE_PRISON`, pursuit by state rangers and detectives).

  * *26–50:* Armed insurrection, seizure of critical infrastructure (`FEDERAL_SUPERMAX`, statewide lockdowns).

  * *51–100:* High treason, attempted coup d'état (full federal military mobilization, near-life sentence in `FEDERAL_SUPERMAX`).

* **Natural Wanted Level Reduction (`Warrant Decay`):** Every full hour of active online gameplay (`3600 seconds` of non-AFK playtime) automatically reduces a character's current wanted level by `1`. This incentivizes wanted criminals to remain active in the open world and engage with the economy rather than hiding indefinitely offline or AFK in safehouses.

* **FBI vs. CIA Jurisdiction:**

  * **FBI:** Domestic federal law enforcement operating strictly within constitutional and statutory boundaries (judicial warrants, court-authorized wiretaps, cartel raids, federal prosecutions).

  * **CIA:** Operates outside domestic statutory constraints (`FLAG_EXTRALEGAL_OPS`) to counter transnational threats, foreign currency laundering (`EUR`, `CNY`), political blackmail, and covert high-value eliminations.

## 7. Extended Skill Matrix and Weapon Physics

### 7.1. Decoupled Caliber Ammunition & Tactical Weapon Modification Physics (Phase 14)

* **Physical Caliber Ammunition (`item_def_id` 92–101):** Firearms consume physical caliber rounds stored as stackable items in `PLAYER_LAYER1`: `9x19mm Parabellum` ($8\text{ g}$), `.50 Action Express` ($20\text{ g}$), `12 Gauge Buckshot` ($45\text{ g}$), `5.45x39mm Soviet` ($11\text{ g}$, for `AK-74`), `7.62x39mm Soviet` ($16\text{ g}$, for `AK-47`), `5.56x45mm NATO` ($12\text{ g}$, for `M4` / `Minigun`), `7.62x51mm NATO` ($24\text{ g}$, for `Hunting Rifle` / `Sniper Rifle`), `PG-7V Rocket` ($2200\text{ g}$), `FIM-92 Missile` ($3000\text{ g}$), and `Napalm Fuel Can` ($100\text{ g}$).
* **Dynamic Mass & Disarm on Depletion:** Equipping a firearm sums all matching caliber rounds in `PLAYER_LAYER1` and synchronizes the client weapon slot (`GivePlayerWeapon` / `SetPlayerAmmo`). Every shot in `OnPlayerWeaponShot` decrements 1 round from the player's physical caliber stack in `PLAYER_LAYER1` and recalculates carried mass (e.g., firing 200 rounds of `5.56x45mm NATO` lightens the player by $2400\text{ g}$ / $2.4\text{ kg}$). When caliber rounds reach `0`, the client weapon model is disarmed while the empty firearm item remains intact in `PLAYER_LAYER1`.
* **Detachable Weapon Modifications (`meta_int1` Bitmask & `/inv` Firearm Sub-Menu):** Firearms store installed attachment bitflags in `meta_int1`:
  * `Suppressor` (`0x01`, `ID 104`): Blocks `BULLET_CASING` forensic evidence spawns and reduces gunfire sound radius.
  * `4x ACOG / PSO-1 Optical Scope` (`0x02`, `ID 105`): Toggles zoomed optical reticle mode via `/scope` (`/optic`, `/zoom`) and extends effective ballistic range by $+35\%$.
  * `Tactical Stock` (`0x04`, `ID 106`) & `Vertical Foregrip` (`0x08`, `ID 107`): Reduce recoil and lower arm-hit weapon drop probability by $25\%\text{–}30\%$.
  * `Extended 45-Rnd Magazine` (`0x10`, `ID 108`): Increases feeding reliability ($-15\%$ bolt jam probability).
  * `Tactical Sling` (`0x20`, `ID 109`): Reduces the effective carried mass of the firearm by $25\%$.
* **Firearm Sub-Menu in `/inv`:** Clicking a firearm in `PLAYER_LAYER1` opens the interactive sub-menu: *Equip / Holster*, *Attach Modification*, *Detach Modification*, *Clean & Oil Weapon* (consumes `Weapon Oil` `ID 103` or `Gunsmith Kit` durability to restore condition and clear jam risk), *Clear Jam* (`/clearjam`), *File Off Serial Number* (requires `GUNSMITHING >= 400` + `Gunsmith Kit`, zeroing `meta_int2` into untraceable contraband), and *Disassemble for Parts* (requires `GUNSMITHING >= 500`, salvaging steel sheets and springs).

### 7.2. Complete Weapon Skill Matrix (0–1000 Scale)

Every weapon class in the game is governed by a dedicated skill (combining native GTA SA `WEAPONSKILL_*` levels with authoritative server-side skills for granular firearm differentiation):

1. **Melee and Blunt Weapons:** `MELEE_BLUNT`, `MELEE_BLADED`, `HEAVY_TOOLS`.

2. **Pistols:** `PISTOL`, `PISTOL_SILENCED`, `DESERT_EAGLE`.

3. **Shotguns:** `SHOTGUN`, `SAWNOFF_SHOTGUN`, `SPAS12_SHOTGUN`.

4. **Submachine Guns (SMGs):** `MICRO_UZI`, `TEC9_SKILL` (server-side), `MP5`.

5. **Assault and Sniper Rifles:** `AK47`, `M4`, `COUNTRY_RIFLE` (server-side unscoped rifle), `SNIPER_RIFLE`.

6. **Heavy Ordnance and Throwables:** `HEAVY_ORDNANCE` (RPG-7, HS Rocket Launcher, Minigun, Flamethrower), `THROWABLES` (Frag Grenades, Tear Gas, Molotov Cocktails, Satchel Charges).

### 7.3. Physical, Vehicle, and Combat Skills (0–1000 Scale)

* `STAMINA`, `MUSCLE`, `DRIVING_SKILL`, `BIKE_SKILL`, `CYCLING_SKILL`, `FLYING_SKILL`, `LUNG_CAPACITY`, and `FIGHTING_STYLE` (Normal, Boxing, Kung-Fu, Kneehead, Grabkick, Elbow).

### 7.4. Server-Side Applied and Roleplay Skills (0–1000 Scale)

* **Criminal:** `LOCKPICKING`, `HOTWIRING`, `SAFE_CRACKING`, `PICKPOCKETING`, `DEMOLITIONS`, `STEALTH`.

* **Crafting and Industrial:** `MECHANICS`, `GUNSMITHING`, `CHEMISTRY`, `MINING_LOGGING`, `METALLURGY`.

* **Medical and Survival:** `FIRST_AID`, `SURGERY`, `SURVIVALISM`, `FORENSICS`, `CHARISMA_BARTER`.

---

## 8. Complete Item Registry (91+ Items, `item_def_id` 1..91+)

The database seeds **91+ item definitions** (`item_definitions` IDs `1..91+`), structured across raw materials (`ID 76..81`), factory intermediates (`ID 82..90`), the core master registry (`ID 1..75`), and the physical character wardrobe outfit item (`ID 91`).

### 8.0. Tier 0 — Primary Raw Materials (`item_def_id` 76–81)

*Extracted directly by players at quarries, oil rigs, sawmills, and agricultural farms:*

* **76. Crude Oil (`RAW_CRUDE_OIL`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — extracted at oil rigs.
* **77. Iron Ore (`RAW_IRON_ORE`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — mined at open-pit quarries and mines.
* **78. Raw Log (`RAW_WOOD_LOG`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — harvested at logging camps and sawmills.
* **79. Raw Water (`RAW_TECH_WATER`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — pumped from reservoirs and wells.
* **80. Grain and Flour (`RAW_GRAIN_FLOUR`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — harvested at agricultural farms.
* **81. Chemical Precursors (`RAW_CHEM_PRECURSORS`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) — sourced from industrial chemical plants and port imports.

---

### 8.1. Tier 1 — Factory Intermediate Components (`item_def_id` 82–90)

*Refined and manufactured at refineries, steel mills, and assembly plants from Tier 0 Raw Materials:*

* **82. Steel Sheet (`INT_STEEL_SHEET`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $0.8\text{ L}$ ($800\text{ mL}$) *(Recipe: 2 kg Iron Ore + 1 L Crude Oil)*.
* **83. Springs and Pins (`INT_SPRINGS_PINS`):** $0.5\text{ kg}$ ($500\text{ g}$) / $0.3\text{ L}$ ($300\text{ mL}$) *(Recipe: 1 kg Iron Ore → 2 units)*.
* **84. Bearings (`INT_BEARINGS`):** $0.2\text{ kg}$ ($200\text{ g}$) / $0.1\text{ L}$ ($100\text{ mL}$) *(Recipe: 1 kg Iron Ore → 2 units)*.
* **85. Nails and Fasteners (`INT_NAILS_FASTENERS`):** $0.1\text{ kg}$ ($100\text{ g}$) / $0.05\text{ L}$ ($50\text{ mL}$) *(Recipe: 1 kg Iron Ore → 5 units)*.
* **86. Synthetic Plastic (`INT_SYNTH_PLASTIC`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.2\text{ L}$ ($1200\text{ mL}$) *(Recipe: 2 L Crude Oil)*.
* **87. Smokeless Gunpowder (`INT_GUNPOWDER`):** $0.5\text{ kg}$ ($500\text{ g}$) / $0.5\text{ L}$ ($500\text{ mL}$) *(Recipe: 1 kg Chemical Precursors + 1 L Crude Oil → 2 units)*.
* **88. Planks (`INT_WOOD_PLANKS`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) *(Recipe: 1 kg Raw Log)*.
* **89. Fabric (`INT_TEXTILE_FABRIC`):** $0.5\text{ kg}$ ($500\text{ g}$) / $0.8\text{ L}$ ($800\text{ mL}$) *(Recipe: 1 kg Grain/Fiber + 1 L Raw Water → 2 units)*.
* **90. Refined Fuel (`INT_REFINED_FUEL`):** $1.0\text{ kg}$ ($1000\text{ g}$) / $1.0\text{ L}$ ($1000\text{ mL}$) *(Recipe: 6 L Crude Oil → 5 L Refined Fuel)*.

---

### 8.2. Tier 2 — Master Item Registry (`item_def_id` 1–75 & 91)

#### A. Melee Weapons and Tools (`item_def_id` 1–12, GTA SA Weapon IDs 1–15)

1. **Brass Knuckles (`MELEE_BRASS_KNUCKLES`)** — $0.3\text{ kg}$ / $0.2\text{ L}$, Layer 2 eligible *(Recipe: 1 Steel Sheet)*
2. **Golf Club (`MELEE_GOLF_CLUB`)** — $0.9\text{ kg}$ / $1.5\text{ L}$ *(Recipe: 1 Steel Sheet + 1 Synthetic Plastic)*
3. **Police Nightstick (`MELEE_NIGHTSTICK`)** — $0.7\text{ kg}$ / $0.8\text{ L}$ *(Recipe: 1 Synthetic Plastic + 1 Steel Sheet)*
4. **Combat Knife (`MELEE_KNIFE`)** — $0.4\text{ kg}$ / $0.3\text{ L}$, Layer 2 eligible *(Recipe: 1 Steel Sheet + 1 Synthetic Plastic)*
5. **Baseball Bat (`MELEE_BASEBALL_BAT`)** — $1.2\text{ kg}$ / $2.0\text{ L}$ *(Recipe: 2 Planks)*
6. **Shovel (`MELEE_SHOVEL`)** — $2.5\text{ kg}$ / $4.0\text{ L}$ *(Recipe: 2 Steel Sheets + 1 Plank)*
7. **Pool Cue (`MELEE_POOL_CUE`)** — $0.6\text{ kg}$ / $1.5\text{ L}$ *(Recipe: 1 Plank)*
8. **Katana (`MELEE_KATANA`)** — $1.8\text{ kg}$ / $2.5\text{ L}$ *(Recipe: 2 High-Carbon Steel Sheets + 1 Fabric)*
9. **Chainsaw (`MELEE_CHAINSAW`)** — $6.5\text{ kg}$ / $7.0\text{ L}$ *(Recipe: 3 Steel Sheets + 2 Synthetic Plastic + 2 Bearings)*
10. **Cane (`MELEE_CANE`)** — $0.8\text{ kg}$ / $1.2\text{ L}$ *(Recipe: 1 Plank + 1 Nails and Fasteners)*
11. **Bouquet of Flowers (`MELEE_FLOWERS`)** — $0.3\text{ kg}$ / $1.0\text{ L}$ *(Harvested from flowerbeds / farms)*
12. **Adult Toy (`MELEE_DILDO`)** — $0.5\text{ kg}$ / $0.5\text{ L}$ *(Molded synthetic plastic / rubber)*

#### B. Firearms (`item_def_id` 13–25, GTA SA Weapon IDs 22–34)

*(Crafted at a `WORKBENCH_WEAPON` from steel sheets, springs, bearings, and smokeless gunpowder; each cartridge adds `ammo_unit_weight_g`)*
13. **9mm Pistol (`WEAPON_PISTOL_9MM`, Colt 45)** — $1.1\text{ kg}$ / $1.0\text{ L}$, round weight $8\text{ g}$ *(Recipe: 1 Steel Sheet + 1 Springs & Pins + 1 Bearings + 1 Gunpowder)*
14. **Silenced 9mm Pistol (`WEAPON_SILENCED_9MM`)** — $1.3\text{ kg}$ / $1.5\text{ L}$, round weight $8\text{ g}$ *(Recipe: 1 9mm Pistol + 1 Steel Sheet + 1 Synthetic Plastic)*
15. **Desert Eagle (`WEAPON_DESERT_EAGLE`)** — $2.0\text{ kg}$ / $1.5\text{ L}$, round weight $20\text{ g}$ *(Recipe: 2 Steel Sheets + 2 Springs & Pins + 2 Gunpowder)*
16. **Pump Shotgun (`WEAPON_PUMP_SHOTGUN`)** — $3.6\text{ kg}$ / $4.0\text{ L}$, shell weight $45\text{ g}$ *(Recipe: 3 Steel Sheets + 1 Plank + 1 Springs & Pins + 2 Gunpowder)*
17. **Sawed-off Shotgun (`WEAPON_SAWNOFF`)** — $2.2\text{ kg}$ / $2.5\text{ L}$, shell weight $45\text{ g}$ *(Recipe: 1 Pump Shotgun + 1 Nails and Fasteners)*
18. **Combat Shotgun SPAS-12 (`WEAPON_SPAS12`)** — $4.4\text{ kg}$ / $4.5\text{ L}$, shell weight $45\text{ g}$ *(Recipe: 4 Steel Sheets + 1 Synthetic Plastic + 2 Springs & Pins + 3 Gunpowder)*
19. **Micro Uzi (`WEAPON_MICRO_UZI`)** — $1.5\text{ kg}$ / $1.5\text{ L}$, round weight $8\text{ g}$ *(Recipe: 2 Steel Sheets + 2 Springs & Pins + 1 Bearings + 2 Gunpowder)*
20. **Tec-9 (`WEAPON_TEC9`)** — $1.4\text{ kg}$ / $1.5\text{ L}$, round weight $8\text{ g}$ *(Recipe: 2 Steel Sheets + 1 Springs & Pins + 1 Synthetic Plastic + 2 Gunpowder)*
21. **MP5 (`WEAPON_MP5`)** — $2.9\text{ kg}$ / $3.0\text{ L}$, round weight $8\text{ g}$ *(Recipe: 3 Steel Sheets + 1 Synthetic Plastic + 2 Bearings + 2 Gunpowder)*
22. **AK-47 Assault Rifle (`WEAPON_AK47`)** — $4.3\text{ kg}$ / $4.5\text{ L}$, round weight $16\text{ g}$ *(Recipe: 4 Steel Sheets + 1 Plank + 2 Springs & Pins + 3 Gunpowder)*
23. **M4 Assault Rifle (`WEAPON_M4`)** — $3.4\text{ kg}$ / $4.0\text{ L}$, round weight $12\text{ g}$ *(Recipe: 3 Steel Sheets + 2 Synthetic Plastic + 2 Springs & Pins + 2 Bearings + 3 Gunpowder)*
24. **Hunting Rifle (`WEAPON_COUNTRY_RIFLE`)** — $3.8\text{ kg}$ / $4.5\text{ L}$, round weight $24\text{ g}$ *(Recipe: 3 Steel Sheets + 2 Planks + 1 Springs & Pins + 2 Gunpowder)*
25. **Sniper Rifle (`WEAPON_SNIPER_RIFLE`)** — $6.5\text{ kg}$ / $6.0\text{ L}$, round weight $26\text{ g}$ *(Recipe: 6 Steel Sheets + 2 Springs & Pins + 2 Bearings + 3 Gunpowder)*

#### C. Heavy Ordnance, Throwables, and Special Equipment (`item_def_id` 26–39, GTA SA Weapon IDs 16–18, 35–46)

26. **Frag Grenade (`HEAVY_GRENADE`)** — $0.6\text{ kg}$ / $0.5\text{ L}$ *(Recipe: 1 Steel Sheet + 2 Gunpowder + 1 Springs & Pins)*
27. **Tear Gas (`HEAVY_TEARGAS`)** — $0.5\text{ kg}$ / $0.5\text{ L}$ *(Recipe: 1 Steel Sheet + 1 Chemical Precursors)*
28. **Molotov Cocktail (`HEAVY_MOLOTOV`)** — $0.8\text{ kg}$ / $0.8\text{ L}$ *(Recipe: 1 Whiskey Bottle + 1 Refined Fuel + 1 Fabric)*
29. **Satchel Charge (`HEAVY_SATCHEL_CHARGE`)** — $3.0\text{ kg}$ / $2.5\text{ L}$ *(Recipe: 2 Synthetic Plastic + 4 Gunpowder + 2 Chemical Precursors)*
30. **RPG-7 (`HEAVY_RPG7`)** — $7.0\text{ kg}$ / $12.0\text{ L}$, rocket weight $2200\text{ g}$ *(Recipe: 6 Steel Sheets + 5 Gunpowder + 2 Springs & Pins)*
31. **Heat-seeking SAM Launcher (`HEAVY_HS_ROCKET`)** — $10.5\text{ kg}$ / $15.0\text{ L}$, missile weight $3000\text{ g}$ *(Recipe: 8 Steel Sheets + 6 Gunpowder + 3 Synthetic Plastic)*
32. **Flamethrower (`HEAVY_FLAMETHROWER`)** — $12.0\text{ kg}$ / $14.0\text{ L}$, unit fuel weight $100\text{ g}$ *(Recipe: 6 Steel Sheets + 5 Refined Fuel + 2 Bearings)*
33. **Minigun (`HEAVY_MINIGUN`)** — $38.0\text{ kg}$ / $25.0\text{ L}$, round weight $12\text{ g}$ *(Recipe: 15 Steel Sheets + 8 Bearings + 6 Springs & Pins + 8 Gunpowder)*
34. **Pepper Spray (`SPEC_SPRAYCAN`)** — $0.5\text{ kg}$ / $0.5\text{ L}$ *(Recipe: 1 Steel Sheet + 1 Chemical Precursors)*
35. **Fire Extinguisher (`SPEC_FIRE_EXT`)** — $6.0\text{ kg}$ / $5.0\text{ L}$ *(Recipe: 3 Steel Sheets + 2 Chemical Precursors + 2 Raw Water)*
36. **Camera (`SPEC_CAMERA`)** — $0.9\text{ kg}$ / $1.0\text{ L}$ *(Optical/electronic assembly)*
37. **Night Vision Goggles (`SPEC_NV_GOGGLES`)** — $0.8\text{ kg}$ / $1.0\text{ L}$ *(Recipe: 2 Synthetic Plastic + 1 Bearings)*
38. **Thermal Goggles (`SPEC_THERMAL_GOGGLES`)** — $1.0\text{ kg}$ / $1.2\text{ L}$ *(Thermal sensor and optical assembly)*
39. **Parachute (`SPEC_PARACHUTE`)** — $11.0\text{ kg}$ / $15.0\text{ L}$ *(Recipe: 6 Fabric + 2 Synthetic Plastic + 2 Nails & Fasteners)*

#### D. Gear, Tools, and Electronics (`item_def_id` 40–55)

40. **Heavy Body Armor (`GEAR_BODY_ARMOR`)** — $6.5\text{ kg}$ / $8.0\text{ L}$ *(Recipe: 4 Fabric + 4 Steel Sheets)*
41. **Hiking Backpack (`GEAR_BACKPACK`)** — $1.5\text{ kg}$ / $2.0\text{ L}$ (Nested Container capacity: $25\text{ kg}$ / $35\text{ L}$) *(Recipe: 3 Fabric + 1 Synthetic Plastic)*
42. **Duffle Bag (`GEAR_DUFFLE_BAG`)** — $1.2\text{ kg}$ / $2.5\text{ L}$ (Nested Container capacity: $35\text{ kg}$ / $45\text{ L}$) *(Recipe: 3 Fabric + 1 Nails & Fasteners)*
43. **Tactical Balaclava (`GEAR_BALACLAVA`)** — $0.2\text{ kg}$ / $0.3\text{ L}$, Layer 2 eligible *(Recipe: 1 Fabric)*
44. **Steel Handcuffs (`GEAR_HANDCUFFS`)** — $0.5\text{ kg}$ / $0.4\text{ L}$ *(Recipe: 1 Steel Sheet + 1 Springs & Pins + 1 Nails & Fasteners)*
45. **Lockpick Set (`TOOL_LOCKPICK_SET`)** — $0.3\text{ kg}$ / $0.3\text{ L}$, Layer 2 eligible *(Recipe: 1 Springs & Pins + 2 Nails & Fasteners → 2 sets)*
46. **Mechanic's Wrench Kit (`TOOL_WRENCH_KIT`)** — $4.5\text{ kg}$ / $3.5\text{ L}$ (Nested Container capacity: $10\text{ kg}$ / $8\text{ L}$) *(Recipe: 3 Steel Sheets + 1 Synthetic Plastic)*
47. **Gunsmith Kit (`TOOL_GUNSMITH_KIT`)** — $2.5\text{ kg}$ / $2.0\text{ L}$ *(Recipe: 2 Steel Sheets + 2 Springs & Pins + 2 Bearings)*
48. **20L Fuel Canister (`TOOL_FUEL_CANISTER`)** — $16.0\text{ kg}$ / $20.0\text{ L}$ *(Recipe: 3 Steel Sheets + 20 L Refined Fuel)*
49. **Bolt Cutters (`TOOL_BOLT_CUTTERS`)** — $3.2\text{ kg}$ / $2.5\text{ L}$ *(Recipe: 3 Steel Sheets + 1 Synthetic Plastic)*
50. **Smartphone (`ELEC_MOBILE_PHONE`)** — $0.2\text{ kg}$ / $0.2\text{ L}$, Layer 2 eligible *(Electronic consumer device)*
51. **Burner Phone (`ELEC_BURNER_PHONE`)** — $0.15\text{ kg}$ / $0.1\text{ L}$, Layer 2 eligible *(Untraceable disposable phone)*
52. **SIM Card (`ELEC_SIM_CARD`)** — $0.01\text{ kg}$ / $0.01\text{ L}$, Layer 2 eligible *(Telecom subscriber module)*
53. **Walkie-Talkie (`ELEC_WALKIE_TALKIE`)** — $0.6\text{ kg}$ / $0.7\text{ L}$ *(Recipe: 1 Synthetic Plastic + 2 Nails & Fasteners)*
54. **Mining Pickaxe (`TOOL_MINING_PICKAXE`)** — $3.8\text{ kg}$ / $3.0\text{ L}$ *(Recipe: 2 Steel Sheets + 1 Plank)*
55. **Forensics Kit (`TOOL_FORENSICS_KIT`)** — $2.0\text{ kg}$ / $2.5\text{ L}$ *(Recipe: 2 Synthetic Plastic + 2 Chemical Precursors)*

#### E. Medical Supplies, Food, Drinks, and Contraband (`item_def_id` 56–67)

56. **First Aid Kit (`MED_FIRST_AID_KIT`)** — $1.5\text{ kg}$ / $2.0\text{ L}$ *(Recipe: 2 Fabric + 1 Chemical Precursors + 1 Raw Water)*
57. **Surgical Kit (`MED_SURGICAL_KIT`)** — $2.2\text{ kg}$ / $2.5\text{ L}$ *(Recipe: 2 Steel Sheets + 2 Fabric + 1 Chemical Precursors)*
58. **Sterile Bandage (`MED_BANDAGE`)** — $0.1\text{ kg}$ / $0.1\text{ L}$, Layer 2 eligible *(Recipe: 1 Fabric → 2 bandages)*
59. **Tourniquet (`MED_TOURNIQUET`)** — $0.2\text{ kg}$ / $0.2\text{ L}$, Layer 2 eligible *(Recipe: 1 Fabric + 1 Synthetic Plastic)*
60. **Morphine Syringe (`MED_MORPHINE_SYRINGE`)** — $0.1\text{ kg}$ / $0.1\text{ L}$, Layer 2 eligible *(Recipe: 1 Synthetic Plastic + 2 Chemical Precursors → 2 syringes)*
61. **1L Water Bottle (`FOOD_WATER_BOTTLE`)** — $1.0\text{ kg}$ / $1.0\text{ L}$ *(Recipe: 2 Raw Water + 1 Synthetic Plastic → 2 bottles)*
62. **Military MRE Ration (`FOOD_MRE_RATION`)** — $0.8\text{ kg}$ / $1.0\text{ L}$ *(Recipe: 2 Grain & Flour + 1 Raw Water + 1 Synthetic Plastic → 2 rations)*
63. **Hot Burger (`FOOD_FASTFOOD_BURGER`)** — $0.4\text{ kg}$ / $0.5\text{ L}$ *(Recipe: 1 Grain & Flour + 1 Raw Water → 2 burgers)*
64. **Whiskey Bottle (`FOOD_LIQUOR_BOTTLE`)** — $1.2\text{ kg}$ / $1.0\text{ L}$ *(Recipe: 2 Grain & Flour + 2 Raw Water)*
65. **Cigarette Pack (`FOOD_CIGARETTE_PACK`)** — $0.05\text{ kg}$ / $0.05\text{ L}$, Layer 2 eligible *(Consumer tobacco pack)*
66. **Methamphetamine Dose (`ILLEGAL_HARD_DRUG`)** — $0.05\text{ kg}$ / $0.05\text{ L}$ *(Recipe: 3 Chemical Precursors + 1 Raw Water → 3 doses)*
67. **Marijuana Brick (`ILLEGAL_WEED_PACK`)** — $1.0\text{ kg}$ / $1.0\text{ L}$ *(Recipe: 1 Grain & Flour + 1 Chemical Precursors)*

#### F. Documents, Currency, and Bulk Industrial Lots (`item_def_id` 68–75)

*(Issued by the State Government, Central Bank, DMV, or industrial enterprises)*
68. **Passport / ID (`DOC_PASSPORT_ID`)** — $0.05\text{ kg}$ / $0.05\text{ L}$, Layer 2 eligible *(Issued by the State Government / DMV)*
69. **Weapon License (`DOC_WEAPON_LICENSE`)** — $0.02\text{ kg}$ / $0.02\text{ L}$, Layer 2 eligible *(Issued by Police Departments / Government)*
70. **Vehicle Title (`DOC_VEHICLE_TITLE`, Pink Slip)** — $0.02\text{ kg}$ / $0.02\text{ L}$, Layer 2 eligible *(Issued at purchase / DMV)*
71. **Bank Debit Card (`DOC_BANK_CARD`)** — $0.01\text{ kg}$ / $0.01\text{ L}$, Layer 2 eligible *(Issued by the Central Bank)*
72. **Set of Keys (`ITEM_PHYSICAL_KEYS`)** — $0.1\text{ kg}$ / $0.05\text{ L}$, Layer 2 eligible *(Bound to vehicle or property ID in `meta_int1`; can be duplicated or stolen)*
73. **Cash Bundle (`CURR_CASH_BUNDLE`, USD / EUR / CNY)** — $0.5\text{ kg}$ / $0.4\text{ L}$ *(Issued by the Central Bank; currency code stored in `meta_int2`: `1=USD`, `2=EUR`, `3=CNY`; dirty flag in `meta_int1`)*
74. **Raw Commodity Unit (`RAW_COMMODITY_UNIT`)** — $1.0\text{ kg}$ / $1.0\text{ L}$ *(Bulk extraction lot from mines, rigs, and sawmills)*
75. **Processed Metal Unit (`INT_PROCESSED_METAL`)** — $1.0\text{ kg}$ / $0.8\text{ L}$ *(Smelted at metallurgical plants)*

#### G. Character Wardrobe and Clothing Outfits (`item_def_id` 91)

91. **Clothing Outfit (`GEAR_CLOTHING_OUTFIT`)** — $3.0\text{ kg}$ ($3000\text{ g}$) / $3.0\text{ L}$ ($3000\text{ mL}$), Layer 2 eligible *(Physical clothing outfit storing the GTA SA skin model ID `1..311` in `meta_int1` and equip state `0=In Bag` / `1=Equipped` in `meta_int2`; losing the equipped outfit reverts the character to the gender underwear skin `252` / `140`)*.

#### H. Physical Caliber Ammunition & Heavy Ordnance Rounds (`item_def_id` 92–101, Phase 14)

92. **9x19mm Parabellum (`AMMO_9X19_PARABELLUM`)** — $8\text{ g}$ / $5\text{ mL}$, stackable up to 500, Layer 2 eligible *(Recipe: 1 Steel Sheet + 1 Smokeless Gunpowder → 60 rounds)*
93. **.50 Action Express (`AMMO_50_AE`)** — $20\text{ g}$ / $12\text{ mL}$, stackable up to 300, Layer 2 eligible *(Recipe: 1 Steel Sheet + 2 Smokeless Gunpowder → 35 rounds)*
94. **12 Gauge Buckshot (`AMMO_12_GAUGE_BUCKSHOT`)** — $45\text{ g}$ / $30\text{ mL}$, stackable up to 200 *(Recipe: 1 Steel Sheet + 1 Synthetic Plastic + 1 Smokeless Gunpowder → 24 shells)*
95. **5.45x39mm Soviet (`AMMO_545X39_SOVIET`)** — $11\text{ g}$ / $8\text{ mL}$, stackable up to 600 *(Recipe: 1 Steel Sheet + 2 Smokeless Gunpowder → 60 rounds)*
96. **7.62x39mm Soviet (`AMMO_762X39_SOVIET`)** — $16\text{ g}$ / $11\text{ mL}$, stackable up to 600 *(Recipe: 2 Steel Sheets + 2 Smokeless Gunpowder → 60 rounds)*
97. **5.56x45mm NATO (`AMMO_556X45_NATO`)** — $12\text{ g}$ / $9\text{ mL}$, stackable up to 600 *(Recipe: 1 Steel Sheet + 2 Smokeless Gunpowder → 60 rounds)*
98. **7.62x51mm NATO (`AMMO_762X51_NATO`)** — $24\text{ g}$ / $16\text{ mL}$, stackable up to 400 *(Recipe: 2 Steel Sheets + 2 Smokeless Gunpowder → 30 rounds)*
99. **PG-7V Rocket (`AMMO_PG7V_ROCKET`)** — $2.2\text{ kg}$ ($2200\text{ g}$) / $3.5\text{ L}$, stackable up to 10 *(Recipe: 2 Steel Sheets + 3 Smokeless Gunpowder + 1 Chemical Precursors → 1 rocket)*
100. **FIM-92 Missile (`AMMO_FIM92_MISSILE`)** — $3.0\text{ kg}$ ($3000\text{ g}$) / $4.5\text{ L}$, stackable up to 10 *(Recipe: 3 Steel Sheets + 4 Smokeless Gunpowder + 1 Synthetic Plastic → 1 missile)*
101. **Napalm Fuel Can (`AMMO_NAPALM_FUEL_CAN`)** — $100\text{ g}$ / $100\text{ mL}$, stackable up to 500 *(Recipe: 2 Refined Fuel + 1 Chemical Precursors → 50 units)*

#### I. AK-74 Assault Rifle, Weapon Maintenance & Tactical Modifications (`item_def_id` 102–109, Phase 14)

102. **AK-74 Assault Rifle (`WEAPON_AK74`)** — $3.6\text{ kg}$ ($3600\text{ g}$) / $4.2\text{ L}$, chambered in `5.45x39mm Soviet` ($11\text{ g}$) *(Recipe: 3 Steel Sheets + 1 Synthetic Plastic + 2 Springs & Pins + 2 Smokeless Gunpowder)*
103. **Weapon Oil (`TOOL_WEAPON_OIL`)** — $0.25\text{ kg}$ ($250\text{ g}$) / $0.25\text{ L}$, Layer 2 eligible *(Recipe: 1 Crude Oil + 1 Chemical Precursors → 2 bottles)*
104. **Suppressor (9mm / 5.45 / 5.56 / 7.62) (`MOD_SUPPRESSOR`)** — $0.45\text{ kg}$ ($450\text{ g}$) / $0.35\text{ L}$, Layer 2 eligible *(Recipe: 1 Steel Sheet + 1 Springs & Pins)*
105. **4x ACOG / PSO-1 Optical Scope (`MOD_OPTICAL_SCOPE_4X`)** — $0.60\text{ kg}$ ($600\text{ g}$) / $0.50\text{ L}$, Layer 2 eligible *(Recipe: 1 Steel Sheet + 1 Synthetic Plastic + 1 Bearings)*
106. **Tactical Stock (`MOD_TACTICAL_STOCK`)** — $0.55\text{ kg}$ ($550\text{ g}$) / $0.60\text{ L}$ *(Recipe: 1 Synthetic Plastic + 1 Springs & Pins)*
107. **Vertical Foregrip (`MOD_VERTICAL_FOREGRIP`)** — $0.25\text{ kg}$ ($250\text{ g}$) / $0.20\text{ L}$, Layer 2 eligible *(Recipe: 1 Synthetic Plastic + 1 Nails & Fasteners)*
108. **Extended 45-Rnd Magazine (`MOD_EXTENDED_MAG_45`)** — $0.40\text{ kg}$ ($400\text{ g}$) / $0.35\text{ L}$, Layer 2 eligible *(Recipe: 1 Steel Sheet + 1 Springs & Pins)*
109. **Tactical Sling (`MOD_TACTICAL_SLING`)** — $0.30\text{ kg}$ ($300\text{ g}$) / $0.25\text{ L}$, Layer 2 eligible *(Recipe: 2 Fabric + 1 Nails & Fasteners)*

#### J. Multi-Class Body Armor, Ballistic Helmet & Ceramic Plate (`item_def_id` 110–114, Phase 14)

110. **Concealed Kevlar Vest (Class II) (`GEAR_ARMOR_CLASS_II`)** — $2.2\text{ kg}$ ($2200\text{ g}$) / $2.5\text{ L}$, `can_layer2 = 1` *(Stops `9x19mm` and `12 Gauge` buckshot; worn under clothing; Recipe: 3 Fabric + 1 Synthetic Plastic)*
111. **Tactical Plate Carrier (Class IIIA) (`GEAR_ARMOR_CLASS_IIIA`)** — $5.5\text{ kg}$ ($5500\text{ g}$) / $6.5\text{ L}$ *(Stops pistol/SMG/`.50 AE` rounds and mitigates intermediate rifle rounds; Recipe: 4 Fabric + 2 Steel Sheets + 1 Ceramic Armor Plate)*
112. **Heavy Ceramic Armor (Class IV) (`GEAR_ARMOR_CLASS_IV`)** — $11.5\text{ kg}$ ($11500\text{ g}$) / $12.0\text{ L}$ *(Stops `5.45x39mm`, `5.56x45mm`, and `7.62x39mm` rifle rounds; penetrated by `7.62x51mm NATO`; Recipe: 4 Fabric + 3 Steel Sheets + 3 Ceramic Armor Plates)*
113. **Ballistic Helmet (`GEAR_BALLISTIC_HELMET`)** — $2.0\text{ kg}$ ($2000\text{ g}$) / $3.0\text{ L}$ *(Absorbs pistol rounds and glancing shrapnel to the head with a concussion effect; penetrated by close-range high-velocity rifle rounds; Recipe: 2 Fabric + 1 Steel Sheet + 1 Synthetic Plastic)*
114. **Ceramic Armor Plate (`INT_CERAMIC_PLATE`)** — $1.5\text{ kg}$ ($1500\text{ g}$) / $1.0\text{ L}$ *(Sintered ballistic plate intermediate; Recipe: 2 Iron Ore + 1 Chemical Precursors)*

---

## 9. 25 Starting Setups and Roles

*(Firearms are listed in the format `loaded rounds + firearm`, and all bonuses map directly to the 41-skill matrix and role perk bitmask)*

1. **The Gutter Rat (Gutter Survivor):** \$10, water bottle, whiskey bottle, cigarette pack, homeless outfit. *Bonuses:* `STAMINA` 700, `SURVIVALISM` 850, `STEALTH` 600. **-60% hunger/thirst drain**, immunity to food poisoning (`PERK_NO_POISON`), -50% police suspicion attention. *Drawback:* all weapon skills start at `0`.

2. **The Tweaker (Street Addict):** \$45, 3 methamphetamine doses, 2 marijuana bricks, combat knife, tattered outfit. *Bonuses:* `STAMINA` 800, `STEALTH` 500. Narcotics last **2.5x longer and heal +35 HP**, clearing pain shock. *Drawback:* severe withdrawal symptoms every 40 minutes.

3. **The Streetwalker:** \$350, smartphone, cigarette pack, **`15 Pistol 9mm`**, revealing outfit. *Bonuses:* `CHARISMA_BARTER` 750, `PICKPOCKETING` 500. Concealed **Layer 2 capacity is doubled** (`PERK_DOUBLE_LAYER2`; `/frisk` cannot detect hidden items). *Drawback:* `MUSCLE` permanently capped at 300.

4. **The Unhinged Psycho:** \$150, shovel, brass knuckles, tactical balaclava, maniac outfit. *Bonuses:* `MUSCLE` 1000, `STEALTH` 700, `KNEEHEAD` fighting style. Complete immunity to pain shock and concussion. *Drawback:* lifetime ban on obtaining a legal Weapon License (`PERK_NO_WEAPON_LIC`).

5. **The Average Joe (Law-Abiding Civilian):** \$1,500, smartphone, bank debit card, hiking backpack, 2 hot burgers, water bottle, casual outfit. *Bonuses:* `CHARISMA_BARTER` 500, `DRIVING_SKILL` 500. **-20% on taxes and banking fees**, +20% wage bonus on state jobs. *Drawback:* `0` in all criminal skills.

6. **The Shell-Shocked Veteran (Combat Veteran):** \$400, **`200 M4`**, weapon license, combat knife, military MRE ration, military fatigues outfit. *Bonuses:* `M4` 900, `PISTOL` 700, `STAMINA` 850, `SURVIVALISM` 600. -30% rifle durability wear. *Drawback:* explosion concussions last twice as long.

7. **The Desert Radical (Insurgent Demolitions Expert):** \$100, **`150 AK-47` (NO weapon license)**, tactical balaclava, satchel charge (IED), bolt cutters, tactical insurgent outfit. *Bonuses:* `AK47` 950, `DEMOLITIONS` 1000, `GUNSMITHING` 650. Rapid electronic lock breaching and explosive rigging. *Drawback:* spawns with an active **Wanted Level 5**.

8. **The Grease Monkey (Underground Mechanic):** \$650, mechanic's wrench kit, 20L fuel canister, lockpick set, mechanic coveralls outfit. *Bonuses:* `MECHANICS` 1000, `DRIVING_SKILL` 1000, `HOTWIRING` 800. **+10 km/h top speed bonus on any vehicle driven** (`PERK_SPEED_BONUS_10`), vehicle repairs are 2x faster and require half the materials. *Drawback:* `STAMINA` capped at 400.

9. **The Hoodlum (Street Thug):** \$120, baseball bat, combat knife, lockpick set, marijuana brick, street gangster outfit. *Bonuses:* `LOCKPICKING` 750, `HOTWIRING` 650, `PISTOL` 450, `BOXING` fighting style. +35% `/lockpick` success chance. *Drawback:* mild starting drug addiction.

10. **The Oligarch Exile (Foreign Oligarch):** \$20,000, tailored business suit, smartphone, foreign passport, duffle bag. *Bonuses:* `CHARISMA_BARTER` 950. **25% discount on registering private corporations** and purchasing commercial real estate. *Drawback:* non-citizen status (`IMMIGRANT`), subject to ICE deportation.

11. **The Burned Detective (Retired Cop):** \$1,200, **`60 Pistol 9mm`** (with weapon license), steel handcuffs, walkie-talkie, trenchcoat detective outfit. *Bonuses:* `PISTOL` 850, `SHOTGUN` 700, `FORENSICS` 850. Police leniency, **passively spots physical forensic evidence without a Forensics Kit** (`PERK_COP_SENSE`). *Drawback:* +30% markup at black-market dealers.

12. **The Disbarred Surgeon (Back-Alley Butcher):** \$3,000, surgical kit, 2 first aid kits, sterile bandages, tourniquets, morphine syringes, combat knife. *Bonuses:* `SURGERY` 1000, `FIRST_AID` 1000. Stabilizes critically wounded patients 2x faster and restores them to 50 HP (`PERK_FAST_REVIVE`). *Drawback:* `MUSCLE` 150 ($-10\text{ kg}$ carry weight penalty).

13. **The Dock Rat (Port Smuggler):** \$250, bolt cutters, water bottle, dockworker outfit. *Bonuses:* `MUSCLE` 750, `STEALTH` 600, `LOCKPICKING` 500. **+20% chance to uncover rare contraband/firearms in port containers**. *Drawback:* flagged for frequent border and customs searches.

14. **The Long-Haul Trucker (King of the Road):** \$2,000, walkie-talkie, 20L fuel canister, cigarette pack, military MRE ration, trucker outfit. *Bonuses:* `DRIVING_SKILL` 950, `MECHANICS` 500. **+20% payout on all freight logistics contracts**, -15% vehicle fuel consumption. *Drawback:* `0` in all weapon skills.

15. **The Trailer Park Chemist (Meth Cook):** \$1,800, chemical precursors, 2 methamphetamine doses, **`14 Sawed-off Shotgun`**, lab apron outfit. *Bonuses:* `CHEMISTRY` 1000, `SAWNOFF_SHOTGUN` 500. **+40% yield when synthesizing narcotics and pharmaceuticals**. *Drawback:* takes double damage from chemical lab explosions.

16. **The Gunrunner (Underground Arms Dealer):** \$3,500, **`45 Silenced 9mm Pistol`**, gunsmith kit, tactical balaclava, arms dealer outfit. *Bonuses:* `GUNSMITHING` 1000, `PISTOL_SILENCED` 800, `METALLURGY` 600. Can repair firearms in the field without a workbench and uses **25% less steel when crafting weapons**. *Drawback:* double prison sentence for illegal firearms possession.

17. **The 1% Outlaw Biker:** \$350, **`20 Sawed-off Shotgun`**, whiskey bottle, brass knuckles, leather biker vest outfit. *Bonuses:* `BIKE_SKILL` 1000, `SAWNOFF_SHOTGUN` 750, `MECHANICS` 550, `GRABKICK` fighting style. **Cannot be knocked off motorcycles** (`PERK_NO_BIKE_FALL`). *Drawback:* four-wheel `DRIVING_SKILL` capped at 400.

18. **The Smuggler Pilot (Disgraced Cartel Pilot):** \$1,500, parachute, walkie-talkie, 2 marijuana bricks, aviator jacket outfit. *Bonuses:* `FLYING_SKILL` 1000, `SURVIVALISM` 650. Police and military air radar detection range is reduced by 50%. *Drawback:* starts with a **\$10,000 bank debt** (15% of legal income is automatically garnished until repaid).

19. **The Swamp Redneck (Backwoods Poacher):** \$600, **`30 Pump Shotgun`**, combat knife, 20L fuel canister, overalls outfit. *Bonuses:* `SHOTGUN` 850, `SNIPER_RIFLE` 650, `SURVIVALISM` 900, `STEALTH` 750. Silent movement in forests and -30% stamina drain outside cities. *Drawback:* accumulates stress rapidly while inside metropolitan areas.

20. **The Coal Miner (Stakhanovite Miner):** \$400, mining pickaxe, shovel, military MRE ration, hard-hat miner outfit. *Bonuses:* `MINING_LOGGING` 1000, `MUSCLE` 900, `METALLURGY` 500. **+35% yield when extracting ore and timber**, $+15\text{ kg}$ carry weight limit bonus. *Drawback:* reduced firearm rate of fire.

21. **The Steroid Gym-Bro (Bouncer):** \$500, brass knuckles, baseball bat, 3 water bottles, bodybuilder outfit. *Bonuses:* `MUSCLE` 1000, `BOXING` + `KUNG_FU` fighting styles. **+$25\text{ kg}$ carry weight limit bonus**, heavy melee strikes knock opponents down in 1 hit. *Drawback:* high metabolism (`PERK_HIGH_METABOLISM`) requiring **1.5x more food and water**.

22. **The Street Urchin (Runaway Pickpocket):** \$80, lockpick set, pepper spray, street youth outfit. *Bonuses:* `PICKPOCKETING` 950, `LOCKPICKING` 800, `CYCLING_SKILL` 1000, `STAMINA` 950. High chance to silently steal an item from a target's Layer 1 via `/pickpocket`. *Drawback:* fragile constitution (dies from 1–2 bullets).

23. **The Doomsday Cultist (Pyromaniac Zealot):** \$200, **`2 Molotov Cocktails`**, shovel, tactical balaclava, cultist robes outfit. *Bonuses:* `SURVIVALISM` 850, `DEMOLITIONS` 600. Immune to fire panic, **-50% burn damage taken, +30% Molotov fire spread radius**. *Drawback:* strictly prohibited from opening or using bank accounts.

24. **The Ex-SWAT Breacher:** \$900, **`120 MP5`**, heavy body armor, tactical balaclava, tactical breacher outfit. *Bonuses:* `MP5` 950, `SPAS12_SHOTGUN` 800, `FIRST_AID` 600. **+20% body armor durability, breaches locked property doors in 1 kick** (`/kickdoor`). *Drawback:* reduced movement speed while wearing heavy body armor.

25. **The Spoiled Trust-Fund Kid (Politician's Scion):** \$12,000 on bank debit card, bank card, smartphone, cigarette pack, designer luxury outfit. *Bonuses:* `CHARISMA_BARTER` 900, `DRIVING_SKILL` 700. **Fines and wanted levels up to Level 10 are cut in half**, and licenses can be purchased without examinations. *Drawback:* `MUSCLE` 100, cannot perform manual extraction labor at mines or sawmills.

## 10. Character Creation Process and Parameter Structure

### 10.1. Step-by-Step Character Creation Pipeline

The player sets their RP name (`First_Last`) in the client launcher before connecting. Upon first connection, the player completes an interactive English dialog wizard:

1. **Base Profile:** Select gender, race, and initial casual clothing outfit. **Age is never entered manually** — the server locks new characters to Level 1 and Age 18.

2. **Role Selection:** Choose one of the 25 starting roles. The server automatically assigns citizenship status (`CITIZEN` or `IMMIGRANT`), starting capital/debt, inventory items, and permanent role perks.

3. **Final Spawn:** The server commits the character in an atomic SQL transaction (`characters`), populates the `PLAYER_LAYER1` and `PLAYER_LAYER2` storages, and spawns the character at their role's lore coordinates.

### 10.2. Manual Configuration vs. Automated Application

* **Manual Selection:** First_Last Name (launcher), Gender, Race, Initial Casual Outfit, Choice of 1 of the 25 Starting Roles.

* **Automated by Server:**

  * **Age and Level:** Initialized at **Level 1** and **18 years old** ($\text{Age} = 17 + \text{Level}$). Advances automatically by 1 year for every 10 hours of active online residence in the state.

  * **Citizenship:** Assigned automatically by the role template (undocumented immigrant roles spawn without an SSN; citizen roles receive a generated `XXX-XX-XXXX` SSN).

  * **Starting Skills and Inventory:** Populated strictly from the selected role template in `gRoleConfigs`.

  * **Spawn Coordinates:** Hard-bound to the role's lore starting location.

### 10.3. Complete Character Parameter Structure in the Database

* **Category A (Legal Status):** `Character ID`, `RP Name`, `Account Level`, `Character Age` (`17 + Level`), `Citizenship Status`, `SSN`, `Criminal Record / Wanted Level (0..100)`, `Active Penal Sentence`.

* **Category B (Physiology and Survival):** `Current HP`, `Hunger Level`, `Thirst Level`, `Stamina Pool`, `Stress Level`, `Addiction Level`, `Body Part Condition`, `Carried Weight (g)`, `Carried Volume (mL)`.

* **Category C (Finances and Assets):** `Cash Balance USD`, `Foreign Cash Balances (EUR / CNY)`, `Bank Account Balance USD`, `Bank Debt USD`, `Property Deeds`, `Physical Vehicle Keys`, `Organization Affiliation`, `Organization Custom Rank`.

* **Category D (Skill Matrix 0–1000):** All 41 native and server-side skills (weapons, physical, vehicles, criminal, crafting/industrial, medical/survival).

## 11. Medical, Trauma, and Permanent Death System (PK & CK)

### 11.1. Body Damage Zones and Physiological Trauma

* **Head (`bodypart = 9`):** $\times 3.5$ critical damage multiplier; causes instant knockout or lethal trauma without ballistic head protection.

* **Torso (`bodypart = 3, 4`):** Primary center-mass damage, risk of fractured ribs and internal bleeding.

* **Limbs (`bodypart = 5..8`):** Arm fractures (`HP < 30%`) cause severe aim shake and force the player to drop their equipped weapon onto the ground (`WORLD_DROP`); leg fractures cause bleeding, limping animations, and block sprinting and jumping.

### 11.2. Bleeding and Pain Shock

* **Bleeding:** Venous bleeding ($-1\text{ HP}$ every 5 seconds, treated with a `Sterile Bandage`) and arterial bleeding ($-3\text{ HP}$ every 2 seconds, requiring a `Tourniquet` within 90 seconds followed by stabilization with a `Surgical Kit`).

* **Pain Shock:** Temporarily suppressed using a `Morphine Syringe`.

### 11.3. Instant Death (PK) and Permanent Death (CK)

* **Instant Death (Player Kill / PK):** When HP drops to `0.0`, the character dies immediately. Their body spawns a lootable `CORPSE_LOOT` container holding 100% of their `PLAYER_LAYER1` inventory, while `PLAYER_LAYER2` is preserved and the character respawns at the hospital.

* **Permanent Death (Character Kill / CK):** Complete and irreversible termination of a character (`is_ck_dead = 1`) executed by court judgment, federal FBI/CIA warrant, administrative ruling, or voluntary `/ck`.

## 12. Vehicles, Garages, Grand Theft Auto, and Maintenance

* **Physical Keys and Vehicle Title:** Physical keys (`item_def_id = 72`) occupy inventory space and are required to unlock doors and start the engine; the Vehicle Title (`item_def_id = 70`) proves legal ownership.

* **Fuel Grades and Gas Stations:** Differentiation between `REGULAR`, `DIESEL`, and `JET_FUEL`. Refueling takes place at player-operated gas stations or via 20L Fuel Canisters. Pumping the wrong fuel grade damages the engine.

* **Wear and Field Repair:** Persistent engine, bodywork, panel, and tire wear tracked alongside odometer mileage. Repaired in the field using a `Mechanic's Wrench Kit` (`MECHANICS` skill) or at repair shops.

* **Vehicle Theft and Chop Shops:** Picking door locks (`/lockpick`) or smashing a window (`/breakwindow`, leaving glass and DNA evidence) followed by hotwiring the ignition (`/hotwire`). Stolen vehicles can be driven to underground `CHOP_SHOP` yards and dismantled into steel sheets, springs, and bearings.

* **Garages:** Secure stationary property interiors that despawn/protect stored vehicles from street theft.

## 13. Real Estate, Rent, Municipal Utilities, and In-Game Property Constructor (Phase 13)

* **Property Types & Classic Green House Pickups:** Trailers (`TRAILER`), apartments (`APARTMENT`), houses (`HOUSE`), mansions (`MANSION`), commercial storefronts (`COMMERCIAL`), industrial warehouses (`WAREHOUSE`), garages (`GARAGE`), and organization headquarters (`ORG_HQ`), each linked to a persistent `PROPERTY_STASH` storage and an isolated virtual world (`10000 + property_db_id`). Every property entrance displays a classic GTA SA dynamic house pickup (`model 1273` green house when available for sale/rent; `model 1272` blue house when privately or organization-owned) and a 3D text label.

* **Built-In GTA SA Interior Presets (`gInteriorPresets`):** A registry of 22+ pre-configured GTA SA interiors (trailers, houses, mansions, offices, warehouses, garages, and LSPD/SFPD/LVPD/FBI command interiors) with live preview functionality so administrators can construct properties in seconds without typing raw interior coordinates.

* **In-Game Admin Property Constructor (`/createprop`, `/editprop`, `/delprop`, `/setpropgarage`):** Authorized administrators (`ADMIN_PERM_PROP_CREATE` / `ADMIN_PERM_PROP_EDIT`) can stand at any exterior door and create or edit properties on the fly — configuring property type, ownership (`STATE_FOR_SALE`, `STATE_FOR_RENT`, `PRIVATE` character, or `ORG_OWNED` faction), interior preset, price/rent, storage weight/volume limits, lock level (`0..5`), and garage capacity/spawn point with immediate MySQL persistence and `Admin_Audit` logging.

* **Organization Vault & Armory Markers (`/orgsetpoint`, `/armory`):** Faction leaders and authorized officers (`ORG_PERM_MANAGE_POINTS`) can dynamically place or relocate their physical **Vault Safe Marker** and **Armory Equipment Marker** inside their headquarters or owned property (`/orgsetpoint [vault|armory]`). Interacting with the Armory Marker (`/armory` or `/act`) opens a **Zero-Faucet** equipment requisition menu that draws firearms (with loaded ammo), body armor, walkie-talkies, handcuffs, tasers/nightsticks, and medical kits directly from the organization's `vault_storage_id`.

* **Locks and Breaching:** Mechanical and electronic door locks (`lock_level` 1..5) can be picked via `/lockpick` or kicked in by an *Ex-SWAT Breacher* (`/kickdoor`).

* **Utilities:** Daily electricity and water bills payable via bank account (`/paybills`); unpaid debt shuts off utilities and eventually triggers state foreclosure.

## 14. Telecommunications, Telephony, and Radio Electronics

* **Smartphones and SIM Cards:** Standard SIM cards are registered to the buyer's `SSN` at purchase. Disposable `Burner Phones` operate with `registered_ssn = NULL` for untraceable criminal communications.

* **Radio Communications:** Portable `Walkie-Talkie` transceivers with tunable frequencies (`100.0–999.9 MHz`), vulnerable to frequency scanning and court-ordered wiretaps (`FLAG_WIRETAP`) by the FBI and CIA.

## 15. Industrial Refining and Manufacturing Ratios

* **Oil Refining:** Bulk crude oil refining yields refined fuel (`INT_REFINED_FUEL`) and synthetic plastic (`INT_SYNTH_PLASTIC`) (e.g., $1\,000\text{ L}$ crude oil $\rightarrow 700\text{ L}$ fuel $+ 150\text{ kg}$ plastic at industrial scale).

* **Metallurgy:** Industrial ore smelting converts iron ore (`RAW_IRON_ORE`) and crude oil into structural steel sheets (`INT_STEEL_SHEET`, e.g., $1\,000\text{ kg}$ ore $\rightarrow 600\text{ kg}$ steel sheets).

* **Assembly:** Crafting firearms, heavy body armor, tools, and pharmaceuticals at specialized workbenches and factories gated by `GUNSMITHING`, `MECHANICS`, `METALLURGY`, and `CHEMISTRY` skills.

## 16. Anti-Cheat, Security, and Server Auditing

* **Transaction Audit Trail (`audit_logs`):** Every storage item transfer, cash handover, bank wire, money laundering operation, port export, and administrative action is logged with actor/target IDs and timestamps to prevent item or currency duplication.

* **open.mp Network Anti-Cheat (`Pawn.RakNet`):** Server-authoritative validation of coordinates, movement vectors, equipped weapons, ammunition counts, health, armour, and carrying weight.

---

## 17. Registry of Core Permanent Factions (21 System Factions)

Below is the complete registry of the **21 Core Permanent Factions** (`is_permanent = 1`). These foundational state agencies, emergency services, corporations, and criminal syndicates are built into the backbone of the server, possess permanent headquarters and armored `ORG_VAULT` safes, and **cannot be disbanded or deleted via in-game methods** (unlike dynamic player-created organizations).

### Group 1: Government and Federal / Regional Law Enforcement & Military (`STATE_AGENCY`)

1. **State Government of San Andreas (`Government`):**
   * *Headquarters:* Los Santos City Hall / State Capitol (Pershing Square).
   * *Functions:* Executive and legislative authority, allocation of the state budget (`Seed Money`), judicial appointments, taxation policy, and oversight of the state treasury.

2. **Los Santos Police Department (`LSPD`):**
   * *Headquarters:* LSPD Central Precinct (Pershing Square, Los Santos).
   * *Functions:* Metropolitan law enforcement, urban patrols, traffic citations, tactical response, and holding cell (`KPZ`) operations in Los Santos.

3. **San Fierro Police Department (`SFPD`):**
   * *Headquarters:* SFPD Headquarters (Downtown San Fierro).
   * *Functions:* Law enforcement across San Fierro and its port district, counter-smuggling patrols, and municipal public safety.

4. **Las Venturas Police Department (`LVPD`):**
   * *Headquarters:* LVPD Headquarters (Roca Escalante, Las Venturas).
   * *Functions:* Law enforcement across Las Venturas, the casino strip, gaming establishments, and surrounding desert highways.

5. **San Andreas Sheriff's Department (`SASD` / County Sheriff):**
   * *Headquarters:* County Sheriff Stations across Red County, Flint County, and Bone County (Dillimore HQ).
   * *Functions:* Rural law enforcement across counties, farmlands, forests, quarries, and interstate highways; oversight of backwoods settlements.

6. **Los Santos National Guard / Army (`LSa`):**
   * *Headquarters:* Ocean Docks Military Depot / Fort Carson Garrison.
   * *Functions:* Protection of strategic munitions depots, military convoy logistics, and suppression of armed insurrections in southern San Andreas.

7. **San Fierro Naval & Air National Guard (`SFA`):**
   * *Headquarters:* Easter Basin Naval Station & Aircraft Carrier (San Fierro).
   * *Functions:* Maritime border defense, port terminal security, and sovereign airspace interception.

8. **Las Venturas Army / Area 69 Garrison (`LV Army`):**
   * *Headquarters:* Area 69 Restricted Military Range (Bone County).
   * *Functions:* Custody of heavy ordnance, missile silos, classified military research facilities, and federal supermax security support.

9. **Federal Bureau of Investigation (`FBI`):**
   * *Headquarters:* FBI Field Office (Downtown San Fierro).
   * *Functions:* Domestic federal investigations, anti-corruption probes, financial anomaly audits, cartel raids, issuance of judicial search warrants, Layer 2 inventory seizures, and court-ordered telecom wiretaps.

10. **Central Intelligence Agency (`CIA`):**
    * *Headquarters:* Classified Covert Facility (Mulholland / Restricted Site).
    * *Functions:* Transnational and external threat neutralization, counter-laundering of foreign currencies (`EUR`, `CNY`), political intelligence, and covert extralegal operations (`FLAG_EXTRALEGAL_OPS`).

11. **U.S. Immigration and Customs Enforcement (`ICE` / Border Control):**
    * *Headquarters:* Interstate Border Checkpoints and Port Customs Terminals.
    * *Functions:* Passport and citizenship (`SSN`) verification, vehicle trunk customs inspections at city/port entry checkpoints, and detention/deportation of undocumented immigrants (`FLAG_BORDER_CONTROL`).

---

### Group 2: Emergency and Medical Services (`STATE_AGENCY`)

12. **Emergency Medical Services (`EMS` / All Saints General Hospital):**
    * *Headquarters:* All Saints General Hospital (Los Santos) & Regional Medical Centers in SF and LV.
    * *Functions:* Field trauma triage, surgical operations, resuscitation, issuance of medical certificates and pharmaceutical clearances, and public health inspections.

---

### Group 3: Licensed Corporations, PMCs, and Infrastructure (`PRIVATE_CORP` / `STATE_AGENCY`)

13. **Private Military Company (`PMC` / SecureCorp / Blackwater):**
    * *Headquarters:* PMC Tactical Compound (Las Venturas Industrial Zone).
    * *Functions:* Armed private security contracts for banks, cash-in-transit convoys, industrial complexes, and VIP protection. The only private corporation legally chartered to field heavy assault weaponry under government contract (`FLAG_LEGAL_HEAVY_WEAPONS`).

14. **San Andreas Port Authority (`Port Authority`):**
    * *Headquarters:* Port of Los Santos (Ocean Docks), Port of San Fierro, and Las Venturas Freight Hub.
    * *Functions:* Administration of global import/export terminals, commodity stock regulation, and collection of the `90 / 5 / 5` export tariff split.

15. **San Andreas News Network (`SAN News`):**
    * *Headquarters:* SAN News Broadcasting Center (Los Santos).
    * *Functions:* Statewide commercial classifieds, investigative journalism, live radio broadcasts, and emergency public announcements.

---

### Group 4: Canonical Street Gangs and Crime Syndicates (Permanent `UNREGISTERED` Factions)

*These 6 criminal organizations hold permanent territories (hoods) and armored `ORG_VAULT` safes stocked with firearms, cash, and contraband, and are protected from system deletion.*

16. **Grove Street Families (`Grove` — Ganton, Los Santos):**
    * *Base:* Ganton Grove Street Cul-de-Sac (Green Hood).
    * *Profile:* Classic Los Santos street gang controlling neighborhood turf, melee and small-arms distribution, and street-level hustles.

17. **Ballas Gang (`Ballas` — Idlewood / East Los Santos):**
    * *Base:* Idlewood & Jefferson (Purple Hood).
    * *Profile:* Dominant street narcotics distribution network, vice racketeering, and close supply ties with major syndicates.

18. **Los Santos Vagos (`Vagos` — East Beach / Las Colinas, Los Santos):**
    * *Base:* East Beach & Las Colinas (Yellow Hood).
    * *Profile:* Cross-border human smuggling networks, Mexican arms trafficking, and ruthless territorial discipline.

19. **Varrios Los Aztecas (`Aztecas` — El Corona / Little Mexico, Los Santos):**
    * *Base:* El Corona & Little Mexico (Turquoise Hood).
    * *Profile:* Grand theft auto rings, chop-shop logistics, illegal street racing, and gunrunning (strictly rejecting hard narcotics).

20. **San Fierro Triads (`Triads` — Chinatown, San Fierro):**
    * *Base:* San Fierro Chinatown.
    * *Profile:* Underground electronics factories, high-stakes gambling dens, restaurant money-laundering fronts, and Asian maritime smuggling across San Fierro Bay.

21. **Las Venturas Crime Syndicate (`LV Mafia` — The Sindacco / Forelli / Leone Families, Las Venturas):**
    * *Base:* Las Venturas Strip Casinos & Luxury Hotels.
    * *Profile:* High-roller casino operations, hotel protection rackets, currency counterfeiting, corporate extortion, and high-volume financial laundering.

---

## 18. Administrative System, Custom RBAC Roles, and Root Access (Phase 10)

* **Single System Root Role and Dynamic Custom Roles:**
  * By default, the database seeds **only 1 system role in `admin_roles`** — **`Root Administrator` (`level = 100`, `is_root = 1`, `is_system = 1`)**, which enjoys unrestricted access to every administrative tool, including creating and editing custom admin roles, configuring their permission matrices, and appointing or removing administrators. Administrative privileges bind to an account via `accounts.admin_role_id` (while `accounts.admin_level` remains a legacy field never used for authorization).
  * All other administrative positions (e.g., *Junior Moderator*, *Faction Curator*, *Economy Auditor*, *Lead Administrator*) are **never hardcoded in Pawn**; they are created and configured dynamically in-game by a Root Administrator through the `/apanel` role builder.

* **Granular Permission Matrix (64-Bit `permissions_mask` + String Keys in `admin_role_permissions`):**
  * Each custom admin role is assigned a fast bitmask cache (`permissions_mask`) backed by explicit string permission keys in `admin_role_permissions`, governing access to specific sections of `/apanel` and `/ahelp`:
    * *Player Management:* Teleportation (`/goto`, `/gethere`, `/tp`), spectator mode (`/sp` with real-time HUD), freeze/unfreeze, slap, kick, quiet kick, temporary/permanent ban (by account, IP, HWID) and `/unban`, warnings (`/warn`), mutes (`/mute`), and admin jail (`/jail`).
    * *Character & Status Modification:* Modifying HP, armour, hunger, thirst, stamina, stress, addiction, level, citizenship (`CITIZEN` / `IMMIGRANT`), SSN, wanted level (`0..100`), releasing from jail/prison, executing or reversing permanent death (`CK`), editing any of the 41 skills (`/skills`), and changing starting roles/perks.
    * *Inventory & Itemization:* Inspecting and editing Layer 1 and Layer 2 of any player, spawning any of the **91+ items** (`item_def_id` `1..91+`) with custom quantity, loaded ammunition, durability, and metadata (`meta_int1`, `meta_int2`, `meta_str`), clearing inventories, and inspecting any world `Storage` (vehicle trunk, faction vault, factory warehouse).
    * *Factions & Ranks:* Instantly assigning oneself or any player to any of the 21+ organizations at any rank (`/setleader`, `/setfrac`, including temporary faction inspection overrides), and managing organization ranks and treasuries.
    * *Vehicles & Real Estate:* Spawning temporary or permanent vehicles, issuing physical vehicle/property keys (`item_def_id = 72`), teleporting to/into vehicles, repairing, refueling, and transferring or confiscating properties and enterprises.
    * *Root Privileges (`is_root = 1` / `MANAGE_ROLES` / `MANAGE_ADMINS`):* In-game role builder (creating, renaming, deleting custom roles, toggling permission checkboxes), appointing and demoting administrators, emergency database flush (`/asave`), and browsing the complete administrative and anti-cheat audit logs (`audit_logs`).

---

## 19. Distributed Multi-Game Core Architecture (`sarpEngine` + Thin Game Server Adapters, Phase 16)

* **Decoupled Game-Agnostic Core (`~/IT/Projects/sarpEngine`):**
  * All game-agnostic domain persistence, 114 items, 92 crafting recipes, 25 starting roles, 41 skills, polymorphic `Storage` weight/volume physics (`MAX_NESTING_DEPTH = 2`), 6-factor dynamic work-node yield calculations, `/foundbiz` / `/editbiz` / `/raidbiz`, banking & dirty-cash laundering, 21+ factions, 100-level wanted & `Warrant Decay`, properties, vehicles, telecom, and dynamic RBAC admin roles run inside the standalone **`sarpEngine`** service (**C++20 + Drogon + PostgreSQL 16 + Nginx + Docker** on external bridge network `sarp_core_net`).
  * **String `code_name` Identifiers & `JSONB` Metadata:** `sarpEngine` replaces all GTA-specific numeric IDs (`gta_weapon_id`, `skin_id`, SA interior IDs, vehicle model IDs) with canonical string `code_name` identifiers (`WEAPON_M4`, `OUTFIT_VETERAN`, `INT_LSPD_HQ`, `VEH_SULTAN`) and GIN-indexed `meta JSONB`.
  * **Multi-World `realm_id` Isolation:** Player `accounts` and RBAC `admin_roles` are global across all games, while world-bound entities (`characters`, `storages`, `organizations`, `enterprises`, `properties`, `vehicles`, `port_market_quotes`) are isolated per `realm_id` (`sa_main` for `open.mp` GTA SA, `gtav_main` for FiveM/RAGE:MP/alt:V GTA V, and `gtavi_main` for future GTA VI).
* **Thin `open.mp` GTA SA Node (`~/IT/Projects/samp/Server`):**
  * Connects to `sarpEngine` over `sarp_core_net` (`SARP_ENGINE_URL=http://sarp-nginx:80/api/v1`, `SARP_REALM_ID=sa_main`) via the asynchronous thread-pooled C++ bridge (`components/sarp_bridge/`, `libcurl` + `nlohmann::json`) and `gamemodes/modules/core/mod_bridge.pwn` (`Engine_RequestAsync`).
  * Automatically transcodes `Windows-1251 (CP1251) <-> UTF-8` and maps game-agnostic `code_name` identifiers to GTA SA numeric model IDs via `scriptfiles/sa_mapping.json`.
