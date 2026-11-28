mkdir -p tools

cat << 'EOF' > builds.json
{
  "schema_version": "1.0.0",
  "project": "SAN_ANDREAS_RP",
  "defaults": {
    "virtual_world_offset": 10000,
    "storage_limits": {
      "TRAILER": { "max_weight_g": 80000, "max_volume_ml": 100000, "lock_level": 1 },
      "APARTMENT": { "max_weight_g": 120000, "max_volume_ml": 150000, "lock_level": 2 },
      "HOUSE": { "max_weight_g": 250000, "max_volume_ml": 300000, "lock_level": 2 },
      "MANSION": { "max_weight_g": 600000, "max_volume_ml": 750000, "lock_level": 4 },
      "COMMERCIAL": { "max_weight_g": 500000, "max_volume_ml": 600000, "lock_level": 3 },
      "WAREHOUSE": { "max_weight_g": 2000000, "max_volume_ml": 2500000, "lock_level": 4 },
      "GARAGE": { "max_weight_g": 400000, "max_volume_ml": 500000, "lock_level": 3 },
      "ORG_HQ": { "max_weight_g": 1500000, "max_volume_ml": 2000000, "lock_level": 5 }
    }
  },
  "factions_hq": [
    { "org_id": 1, "tag": "GOV", "name": "Los Santos City Hall & State Capitol", "prop_type": "ORG_HQ", "preset_id": 22, "ext": [1481.03, -1771.25, 18.79], "vault": { "pos": [359.71, 173.62, 1008.38], "interior": 3, "vw": 10001 }, "armory": { "pos": [364.12, 173.62, 1008.38], "interior": 3, "vw": 10001 }, "garage": [1465.20, -1785.40, 13.54, 180.0] },
    { "org_id": 2, "tag": "LSPD", "name": "LSPD Central Precinct", "prop_type": "ORG_HQ", "preset_id": 19, "ext": [1555.49, -1675.61, 16.19], "vault": { "pos": [254.21, 77.45, 1003.64], "interior": 6, "vw": 10002 }, "armory": { "pos": [258.10, 73.12, 1003.64], "interior": 6, "vw": 10002 }, "garage": [1588.12, -1638.01, 13.41, 90.0] },
    { "org_id": 3, "tag": "SFPD", "name": "SFPD Headquarters", "prop_type": "ORG_HQ", "preset_id": 20, "ext": [-1605.55, 710.31, 13.86], "vault": { "pos": [215.40, 118.20, 1003.21], "interior": 10, "vw": 10003 }, "armory": { "pos": [219.85, 118.20, 1003.21], "interior": 10, "vw": 10003 }, "garage": [-1632.40, 688.15, 7.18, 90.0] },
    { "org_id": 4, "tag": "LVPD", "name": "LVPD Headquarters", "prop_type": "ORG_HQ", "preset_id": 21, "ext": [2287.07, 2432.35, 10.82], "vault": { "pos": [288.74, 167.65, 1007.17], "interior": 3, "vw": 10004 }, "armory": { "pos": [293.10, 167.65, 1007.17], "interior": 3, "vw": 10004 }, "garage": [2290.15, 2468.50, 10.82, 180.0] },
    { "org_id": 5, "tag": "SASD", "name": "Dillimore Sheriff Station", "prop_type": "ORG_HQ", "preset_id": 19, "ext": [624.51, -571.32, 16.33], "vault": { "pos": [254.21, 77.45, 1003.64], "interior": 6, "vw": 10005 }, "armory": { "pos": [258.10, 73.12, 1003.64], "interior": 6, "vw": 10005 }, "garage": [612.80, -588.90, 17.22, 270.0] },
    { "org_id": 6, "tag": "LSa", "name": "Ocean Docks Military Depot", "prop_type": "ORG_HQ", "preset_id": 16, "ext": [2756.30, -2454.12, 13.64], "vault": { "pos": [2752.10, -2462.40, 13.64], "interior": 0, "vw": 0 }, "armory": { "pos": [2748.50, -2462.40, 13.64], "interior": 0, "vw": 0 }, "garage": [2770.10, -2440.20, 13.64, 90.0] },
    { "org_id": 7, "tag": "SFA", "name": "Easter Basin Naval Station", "prop_type": "ORG_HQ", "preset_id": 16, "ext": [-1526.40, 482.15, 7.18], "vault": { "pos": [-1532.10, 475.20, 7.18], "interior": 0, "vw": 0 }, "armory": { "pos": [-1536.40, 475.20, 7.18], "interior": 0, "vw": 0 }, "garage": [-1510.20, 495.30, 7.18, 0.0] },
    { "org_id": 8, "tag": "LVA", "name": "Area 69 Restricted Garrison", "prop_type": "ORG_HQ", "preset_id": 16, "ext": [213.45, 1875.12, 13.14], "vault": { "pos": [205.20, 1868.40, 13.14], "interior": 0, "vw": 0 }, "armory": { "pos": [201.10, 1868.40, 13.14], "interior": 0, "vw": 0 }, "garage": [225.60, 1890.30, 17.64, 180.0] },
    { "org_id": 9, "tag": "FBI", "name": "FBI San Fierro Field Office", "prop_type": "ORG_HQ", "preset_id": 22, "ext": [-2455.38, 503.85, 30.07], "vault": { "pos": [359.71, 173.62, 1008.38], "interior": 3, "vw": 10009 }, "armory": { "pos": [364.12, 173.62, 1008.38], "interior": 3, "vw": 10009 }, "garage": [-2438.10, 520.40, 29.91, 270.0] },
    { "org_id": 10, "tag": "CIA", "name": "CIA Mulholland Covert Facility", "prop_type": "ORG_HQ", "preset_id": 15, "ext": [1124.30, -834.15, 108.05], "vault": { "pos": [1494.32, 1304.94, 1093.28], "interior": 3, "vw": 10010 }, "armory": { "pos": [1498.10, 1304.94, 1093.28], "interior": 3, "vw": 10010 }, "garage": [1110.50, -825.40, 107.80, 90.0] },
    { "org_id": 11, "tag": "ICE", "name": "ICE Border & Customs HQ", "prop_type": "ORG_HQ", "preset_id": 14, "ext": [55.12, -1531.40, 5.18], "vault": { "pos": [50.40, -1538.20, 5.18], "interior": 0, "vw": 0 }, "armory": { "pos": [47.10, -1538.20, 5.18], "interior": 0, "vw": 0 }, "garage": [62.30, -1520.10, 4.95, 80.0] },
    { "org_id": 12, "tag": "EMS", "name": "All Saints General Hospital", "prop_type": "ORG_HQ", "preset_id": 14, "ext": [1172.85, -1323.31, 15.40], "vault": { "pos": [1178.40, -1328.10, 14.12], "interior": 0, "vw": 0 }, "armory": { "pos": [1182.10, -1328.10, 14.12], "interior": 0, "vw": 0 }, "garage": [1155.20, -1338.50, 13.98, 270.0] },
    { "org_id": 13, "tag": "PMC", "name": "SecureCorp Tactical Compound", "prop_type": "ORG_HQ", "preset_id": 16, "ext": [1632.45, 745.18, 10.82], "vault": { "pos": [1626.10, 738.50, 10.82], "interior": 0, "vw": 0 }, "armory": { "pos": [1622.30, 738.50, 10.82], "interior": 0, "vw": 0 }, "garage": [1648.20, 760.40, 10.82, 180.0] },
    { "org_id": 14, "tag": "PORT", "name": "San Andreas Port Authority", "prop_type": "ORG_HQ", "preset_id": 14, "ext": [2482.15, -2648.30, 13.65], "vault": { "pos": [2476.40, -2655.10, 13.65], "interior": 0, "vw": 0 }, "armory": { "pos": [2472.80, -2655.10, 13.65], "interior": 0, "vw": 0 }, "garage": [2495.10, -2635.20, 13.65, 90.0] },
    { "org_id": 15, "tag": "NEWS", "name": "SAN News Broadcasting Center", "prop_type": "ORG_HQ", "preset_id": 15, "ext": [736.12, -1348.55, 13.52], "vault": { "pos": [1494.32, 1304.94, 1093.28], "interior": 3, "vw": 10015 }, "armory": { "pos": [1498.10, 1304.94, 1093.28], "interior": 3, "vw": 10015 }, "garage": [752.40, -1336.20, 13.52, 180.0] },
    { "org_id": 16, "tag": "GROVE", "name": "Grove Street Families Cul-de-Sac", "prop_type": "ORG_HQ", "preset_id": 12, "ext": [2495.32, -1690.75, 14.76], "vault": { "pos": [2495.98, -1692.08, 1014.74], "interior": 3, "vw": 10016 }, "armory": { "pos": [2492.40, -1695.10, 1014.74], "interior": 3, "vw": 10016 }, "garage": [2505.80, -1678.40, 13.38, 90.0] },
    { "org_id": 17, "tag": "BALLAS", "name": "Ballas Idlewood Crack Den", "prop_type": "ORG_HQ", "preset_id": 11, "ext": [2145.62, -1808.44, 16.14], "vault": { "pos": [2468.84, -1698.24, 1013.51], "interior": 2, "vw": 10017 }, "armory": { "pos": [2464.10, -1701.50, 1013.51], "interior": 2, "vw": 10017 }, "garage": [2132.40, -1815.20, 13.55, 270.0] },
    { "org_id": 18, "tag": "VAGOS", "name": "Los Santos Vagos Las Colinas HQ", "prop_type": "ORG_HQ", "preset_id": 5, "ext": [2785.40, -1185.22, 69.40], "vault": { "pos": [2365.25, -1135.58, 1050.87], "interior": 8, "vw": 10018 }, "armory": { "pos": [2361.40, -1132.10, 1050.87], "interior": 8, "vw": 10018 }, "garage": [2774.10, -1198.50, 69.40, 180.0] },
    { "org_id": 19, "tag": "AZTECAS", "name": "Varrios Los Aztecas El Corona HQ", "prop_type": "ORG_HQ", "preset_id": 4, "ext": [1672.18, -2112.45, 13.54], "vault": { "pos": [2233.69, -1115.26, 1050.88], "interior": 5, "vw": 10019 }, "armory": { "pos": [2230.10, -1112.40, 1050.88], "interior": 5, "vw": 10019 }, "garage": [1685.30, -2102.10, 13.54, 90.0] },
    { "org_id": 20, "tag": "TRIADS", "name": "San Fierro Triads Chinatown HQ", "prop_type": "ORG_HQ", "preset_id": 9, "ext": [-2185.42, 698.15, 53.89], "vault": { "pos": [2324.41, -1149.54, 1050.71], "interior": 12, "vw": 10020 }, "armory": { "pos": [2320.20, -1146.10, 1050.71], "interior": 12, "vw": 10020 }, "garage": [-2198.10, 685.40, 53.89, 270.0] },
    { "org_id": 21, "tag": "MAFIA", "name": "Las Venturas Crime Syndicate HQ", "prop_type": "ORG_HQ", "preset_id": 10, "ext": [2195.88, 1677.12, 12.36], "vault": { "pos": [1261.11, -785.40, 1091.90], "interior": 5, "vw": 10021 }, "armory": { "pos": [1257.40, -782.10, 1091.90], "interior": 5, "vw": 10021 }, "garage": [2180.40, 1662.30, 11.04, 180.0] }
  ],
  "residential_seed": [
    { "name": "Ganton Bungalow #1", "prop_type": "HOUSE", "preset_id": 2, "price_usd": 18000, "rent_usd": 120, "garage_cap": 1, "ext": [2486.41, -1645.12, 14.07] },
    { "name": "Ganton Bungalow #2", "prop_type": "HOUSE", "preset_id": 3, "price_usd": 21000, "rent_usd": 140, "garage_cap": 1, "ext": [2512.88, -1673.44, 13.85] },
    { "name": "Idlewood House #1", "prop_type": "HOUSE", "preset_id": 2, "price_usd": 19500, "rent_usd": 130, "garage_cap": 0, "ext": [2068.14, -1703.52, 14.14] },
    { "name": "Willowfield Shack #1", "prop_type": "TRAILER", "preset_id": 1, "price_usd": 12000, "rent_usd": 80, "garage_cap": 0, "ext": [2438.92, -1976.18, 13.54] },
    { "name": "Angel Pine Forest Cabin #1", "prop_type": "TRAILER", "preset_id": 1, "price_usd": 14500, "rent_usd": 95, "garage_cap": 1, "ext": [-2162.45, -2385.12, 30.62] },
    { "name": "Shady Creeks Woods Cabin #2", "prop_type": "HOUSE", "preset_id": 2, "price_usd": 24000, "rent_usd": 160, "garage_cap": 1, "ext": [-1635.20, -2238.44, 31.47] },
    { "name": "Palomino Creek House #1", "prop_type": "HOUSE", "preset_id": 4, "price_usd": 42000, "rent_usd": 280, "garage_cap": 1, "ext": [2268.55, -75.12, 26.77] },
    { "name": "Blueberry Farm House #1", "prop_type": "HOUSE", "preset_id": 3, "price_usd": 35000, "rent_usd": 230, "garage_cap": 1, "ext": [245.18, -54.88, 1.57] },
    { "name": "Fort Carson Desert Trailer #1", "prop_type": "TRAILER", "preset_id": 1, "price_usd": 13500, "rent_usd": 90, "garage_cap": 1, "ext": [-342.15, 1185.40, 19.74] },
    { "name": "Prickle Pine LV Residence #1", "prop_type": "HOUSE", "preset_id": 7, "price_usd": 145000, "rent_usd": 950, "garage_cap": 2, "ext": [1398.45, 2758.12, 10.82] },
    { "name": "Redsands West LV House #2", "prop_type": "HOUSE", "preset_id": 6, "price_usd": 95000, "rent_usd": 620, "garage_cap": 2, "ext": [1325.18, 2124.66, 11.01] },
    { "name": "Vinewood Hills Mansion #1", "prop_type": "MANSION", "preset_id": 10, "price_usd": 480000, "rent_usd": 3200, "garage_cap": 4, "ext": [1298.75, -798.42, 84.14] },
    { "name": "Richman Estate Mansion #2", "prop_type": "MANSION", "preset_id": 9, "price_usd": 420000, "rent_usd": 2800, "garage_cap": 3, "ext": [324.18, -1188.55, 76.44] },
    { "name": "Queens San Fierro House #1", "prop_type": "HOUSE", "preset_id": 6, "price_usd": 110000, "rent_usd": 720, "garage_cap": 2, "ext": [-2522.40, 1216.85, 37.42] }
  ]
}
EOF

cat << 'EOF' > tools/build_world_sql.py
#!/usr/bin/env python3
import json
import re
import sys
from pathlib import Path

INTERIOR_PRESETS = {
    1:  (244.41, 305.03, 999.14, 1),
    2:  (2468.84, -1698.24, 1013.51, 2),
    3:  (223.04, 1287.07, 1082.14, 1),
    4:  (2233.69, -1115.26, 1050.88, 5),
    5:  (2365.25, -1135.58, 1050.87, 8),
    6:  (2317.82, -1026.76, 1050.21, 9),
    7:  (225.75, 1022.47, 1084.01, 7),
    8:  (234.19, 1063.73, 1084.21, 6),
    9:  (2324.41, -1149.54, 1050.71, 12),
    10: (1261.11, -785.40, 1091.90, 5),
    11: (2468.84, -1698.24, 1013.51, 2),
    12: (2495.98, -1692.08, 1014.74, 3),
    14: (384.80, 173.80, 1008.38, 3),
    15: (1494.32, 1304.94, 1093.28, 3),
    16: (1412.63, -1.78, 1000.92, 1),
    19: (246.78, 63.90, 1003.64, 6),
    20: (246.37, 109.24, 1003.21, 10),
    21: (288.74, 167.65, 1007.17, 3),
    22: (359.71, 173.62, 1008.38, 3),
}

def classify_zone(x: float, y: float, z: float):
    if 150 <= x <= 1650 and -1350 <= y <= -550 and z > 35.0:
        return "Vinewood Hills Mansion", "MANSION", 9, 420000, 2800, 3
    if x > 850 and y > 550:
        if x > 1200 and y > 2400:
            return "Prickle Pine LV House", "HOUSE", 7, 140000, 900, 2
        return "Las Venturas Residence", "HOUSE", 5, 85000, 550, 1
    if x < -1200 and y > -300:
        return "San Fierro Residence", "HOUSE", 6, 110000, 700, 2
    if y > -550 or x < -200:
        if z > 25.0:
            return "Forest & Mountain Cabin", "HOUSE", 2, 26000, 170, 1
        return "County Rural House", "TRAILER", 1, 16000, 110, 1
    return "Los Santos Neighborhood House", "HOUSE", 3, 24000, 160, 1

def parse_external_dump(dump_path: Path, existing_coords: list, limit: int = 550):
    text = dump_path.read_text(encoding="utf-8", errors="ignore")
    triples = re.findall(r'(-?\d{1,4}\.\d{1,4})\s*[,|]\s*(-?\d{1,4}\.\d{1,4})\s*[,|]\s*(-?\d{1,3}\.\d{1,4})', text)
    imported = []
    for xs, ys, zs in triples:
        x, y, z = float(xs), float(ys), float(zs)
        if not (-2950 <= x <= 2950 and -2950 <= y <= 2950 and -5.0 <= z <= 450.0):
            continue
        if any((x - ex)**2 + (y - ey)**2 + (z - ez)**2 < 20.0 for ex, ey, ez in existing_coords):
            continue
        existing_coords.append((x, y, z))
        zone_title, ptype, preset, price, rent, gcap = classify_zone(x, y, z)
        idx = len(imported) + 1
        imported.append({
            "name": f"{zone_title} #{idx}",
            "prop_type": ptype,
            "preset_id": preset,
            "price_usd": price,
            "rent_usd": rent,
            "garage_cap": gcap,
            "ext": [round(x, 3), round(y, 3), round(z, 3)]
        })
        if len(imported) >= limit:
            break
    return imported

def main():
    builds_path = Path("builds.json")
    data = json.loads(builds_path.read_text(encoding="utf-8"))
    limits = data["defaults"]["storage_limits"]
    vw_offset = data["defaults"]["virtual_world_offset"]

    existing_coords = [tuple(h["ext"]) for h in data["residential_seed"]]
    existing_coords += [tuple(f["ext"]) for f in data["factions_hq"]]

    if len(sys.argv) > 1:
        dump_file = Path(sys.argv[1])
        if dump_file.exists():
            added = parse_external_dump(dump_file, existing_coords, limit=550)
            data["residential_seed"].extend(added)
            builds_path.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
            print(f"[OK] Imported {len(added)} houses into builds.json (Total: {len(data['residential_seed'])})")

    sql_lines = [
        "-- Auto-generated from builds.json for SAN ANDREAS RP",
        "SET NAMES utf8mb4;",
        "START TRANSACTION;",
        ""
    ]

    prop_id = 1
    for f in data["factions_hq"]:
        lim = limits["ORG_HQ"]
        ix, iy, iz, iid = INTERIOR_PRESETS[f["preset_id"]]
        ex, ey, ez = f["ext"]
        gx, gy, gz, ga = f["garage"]
        vw = vw_offset + prop_id
        safe_name = f["name"].replace("'", "''")

        sql_lines.append(
            f"INSERT INTO `storages` (`storage_type`, `owner_id`, `max_weight_g`, `max_volume_ml`, `is_locked`, `lock_level`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`) "
            f"VALUES ('PROPERTY_STASH', {prop_id}, {lim['max_weight_g']}, {lim['max_volume_ml']}, 1, {lim['lock_level']}, {ix}, {iy}, {iz}, {iid}, {vw});"
        )
        sql_lines.append("SET @last_sid = LAST_INSERT_ID();")
        sql_lines.append(
            f"INSERT INTO `properties` (`name`, `prop_type`, `ownership`, `owner_org_id`, `preset_id`, `purchase_price_usd`, `rent_per_day_usd`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world`, `garage_x`, `garage_y`, `garage_z`, `garage_a`) "
            f"VALUES ('{safe_name}', 'ORG_HQ', 'ORG_OWNED', {f['org_id']}, {f['preset_id']}, 0, 0, {lim['lock_level']}, 1, @last_sid, 6, {ex}, {ey}, {ez}, {ix}, {iy}, {iz}, {iid}, {vw}, {gx}, {gy}, {gz}, {ga});"
        )
        vx, vy, vz = f["vault"]["pos"]
        ax, ay, az = f["armory"]["pos"]
        sql_lines.append(
            f"UPDATE `organizations` SET `hq_x`={ex}, `hq_y`={ey}, `hq_z`={ez}, "
            f"`vault_x`={vx}, `vault_y`={vy}, `vault_z`={vz}, `vault_interior`={f['vault']['interior']}, `vault_vw`={f['vault']['vw']}, "
            f"`armory_x`={ax}, `armory_y`={ay}, `armory_z`={az}, `armory_interior`={f['armory']['interior']}, `armory_vw`={f['armory']['vw']} "
            f"WHERE `id`={f['org_id']};"
        )
        prop_id += 1

    sql_lines.append("")
    for h in data["residential_seed"]:
        ptype = h["prop_type"]
        lim = limits[ptype]
        ix, iy, iz, iid = INTERIOR_PRESETS[h["preset_id"]]
        ex, ey, ez = h["ext"]
        vw = vw_offset + prop_id
        safe_name = h["name"].replace("'", "''")

        sql_lines.append(
            f"INSERT INTO `storages` (`storage_type`, `owner_id`, `max_weight_g`, `max_volume_ml`, `is_locked`, `lock_level`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`) "
            f"VALUES ('PROPERTY_STASH', {prop_id}, {lim['max_weight_g']}, {lim['max_volume_ml']}, 1, {lim['lock_level']}, {ix}, {iy}, {iz}, {iid}, {vw});"
        )
        sql_lines.append("SET @last_sid = LAST_INSERT_ID();")
        sql_lines.append(
            f"INSERT INTO `properties` (`name`, `prop_type`, `ownership`, `preset_id`, `purchase_price_usd`, `rent_per_day_usd`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world`) "
            f"VALUES ('{safe_name}', '{ptype}', 'STATE_FOR_SALE', {h['preset_id']}, {h['price_usd']}, {h['rent_usd']}, {lim['lock_level']}, 1, @last_sid, {h['garage_cap']}, {ex}, {ey}, {ez}, {ix}, {iy}, {iz}, {iid}, {vw});"
        )
        prop_id += 1

    sql_lines.append("\nCOMMIT;\n")
    out_sql = Path("sql/007_world_properties.sql")
    out_sql.write_text("\n".join(sql_lines), encoding="utf-8")
    print(f"[OK] Generated {out_sql} with {prop_id - 1} total properties.")

if __name__ == "__main__":
    main()
EOF
chmod +x tools/build_world_sql.py