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
