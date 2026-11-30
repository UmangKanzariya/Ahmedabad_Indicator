import csv
import collections
import sqlite3
import os
import json

def build_database():
    print("=" * 60)
    print("BUILDING UNIFIED AHMEDABAD TRANSIT DATABASE (AMTS + BRTS + METRO PHASE 1 & 2)")
    print("=" * 60)

    # 1. LOAD GTFS ROUTES & TRIPS
    routes_file = "data_pipeline/gtfs/routes.txt"
    raw_routes = {r["route_id"]: r for r in csv.DictReader(open(routes_file, encoding="utf-8"))}

    route_trips = collections.defaultdict(list)
    for t in csv.DictReader(open("data_pipeline/gtfs/trips.txt", encoding="utf-8")):
        route_trips[t["route_id"]].append(t["trip_id"])

    # Identify AJL (BRTS) vs AMTS
    ajl_routes = set([rid for rid, r in raw_routes.items() if r.get("agency_id") == "AJL"])
    ajl_trips = set([tid for rid, tids in route_trips.items() if rid in ajl_routes for tid in tids])
    amts_trips = set([tid for rid, tids in route_trips.items() if rid not in ajl_routes for tid in tids])

    trip_to_route = {}
    for rid, tids in route_trips.items():
        if tids:
            trip_to_route[tids[0]] = rid

    brts_stop_ids = set()
    amts_stop_ids = set()
    route_stop_seq = collections.defaultdict(list)

    for st in csv.DictReader(open("data_pipeline/gtfs/stop_times.txt", encoding="utf-8")):
        tid = st["trip_id"]
        sid = st["stop_id"]
        if tid in ajl_trips:
            brts_stop_ids.add(sid)
        if tid in amts_trips:
            amts_stop_ids.add(sid)

        if tid in trip_to_route:
            rid = trip_to_route[tid]
            route_stop_seq[rid].append((int(st["stop_sequence"]), sid))

    shared_stops = brts_stop_ids.intersection(amts_stop_ids)

    # 2. METRO PHASE 1 & PHASE 2 (GANDHINAGAR & GIFT CITY) STATIONS
    metro_blue_stops = [
        {"id": "m_thaltej_gam", "name": "Thaltej Gam (Metro)", "guj": "થલતેજ ગામ", "lat": 23.0531, "lon": 72.5085, "line": "Blue Line"},
        {"id": "m_thaltej", "name": "Thaltej (Metro)", "guj": "થલતેજ", "lat": 23.0505, "lon": 72.5181, "line": "Blue Line"},
        {"id": "m_doordarshan", "name": "Doordarshan Kendra (Metro)", "guj": "દૂરદર્શન કેન્દ્ર", "lat": 23.0475, "lon": 72.5290, "line": "Blue Line"},
        {"id": "m_gurukul", "name": "Gurukul Road (Metro)", "guj": "ગુરુકુળ રોડ", "lat": 23.0450, "lon": 72.5380, "line": "Blue Line"},
        {"id": "m_gu_univ", "name": "Gujarat University (Metro)", "guj": "ગુજરાત યુનિવર્સિટી", "lat": 23.0370, "lon": 72.5480, "line": "Blue Line"},
        {"id": "m_commerce_six", "name": "Commerce Six Road (Metro)", "guj": "કોમર્સ છ રસ્તા", "lat": 23.0345, "lon": 72.5560, "line": "Blue Line"},
        {"id": "m_stadium", "name": "SP Stadium (Metro)", "guj": "એસપી સ્ટેડિયમ", "lat": 23.0375, "lon": 72.5645, "line": "Blue Line"},
        {"id": "m_old_high_court", "name": "Old High Court (Metro Interchange)", "guj": "ઓલ્ડ હાઈકોર્ટ", "lat": 23.0392, "lon": 72.5714, "line": "Interchange", "interchange": 1},
        {"id": "m_sabarmati_river", "name": "Sabarmati Riverfront (Metro)", "guj": "સાબરમતી રિવરફ્રન્ટ", "lat": 23.0360, "lon": 72.5780, "line": "Blue Line"},
        {"id": "m_shahpur", "name": "Shahpur (Metro)", "guj": "શાહપુર", "lat": 23.0340, "lon": 72.5850, "line": "Blue Line"},
        {"id": "m_gheekanta", "name": "Gheekanta (Metro)", "guj": "ઘીકાંટા", "lat": 23.0290, "lon": 72.5900, "line": "Blue Line"},
        {"id": "m_kalupur", "name": "Kalupur Railway Station (Metro)", "guj": "કાલુપુર રેલ્વે સ્ટેશન (મેટ્રો)", "lat": 23.0270, "lon": 72.6010, "line": "Blue Line", "interchange": 1},
        {"id": "m_kankaria_east", "name": "Kankaria East (Metro)", "guj": "કાંકરિયા પૂર્વ", "lat": 23.0180, "lon": 72.6070, "line": "Blue Line"},
        {"id": "m_apparel_park", "name": "Apparel Park (Metro)", "guj": "એપરલ પાર્ક", "lat": 23.0130, "lon": 72.6150, "line": "Blue Line"},
        {"id": "m_amraiwadi", "name": "Amraiwadi (Metro)", "guj": "અમરાઈવાડી", "lat": 23.0110, "lon": 72.6240, "line": "Blue Line"},
        {"id": "m_rabari_colony", "name": "Rabari Colony (Metro)", "guj": "રબારી કોલોની", "lat": 23.0070, "lon": 72.6320, "line": "Blue Line"},
        {"id": "m_vastral", "name": "Vastral (Metro)", "guj": "વસ્ત્રાલ", "lat": 23.0030, "lon": 72.6410, "line": "Blue Line"},
        {"id": "m_nirant_cross", "name": "Nirant Cross Road (Metro)", "guj": "નિરાંત ક્રોસ રોડ", "lat": 22.9990, "lon": 72.6500, "line": "Blue Line"},
        {"id": "m_vastral_gam", "name": "Vastral Gam (Metro)", "guj": "વસ્ત્રાલ ગામ", "lat": 22.9950, "lon": 72.6590, "line": "Blue Line"}
    ]

    metro_red_phase1 = [
        {"id": "m_apmc", "name": "APMC Vasna (Metro)", "guj": "એપીએમસી વાસણા", "lat": 22.9930, "lon": 72.5450, "line": "Red Line"},
        {"id": "m_jivraj_park", "name": "Jivraj Park (Metro)", "guj": "જીવરાજ પાર્ક", "lat": 23.0020, "lon": 72.5480, "line": "Red Line"},
        {"id": "m_rajiv_nagar", "name": "Rajiv Nagar (Metro)", "guj": "રાજીવ નગર", "lat": 23.0100, "lon": 72.5520, "line": "Red Line"},
        {"id": "m_shreyas", "name": "Shreyas (Metro)", "guj": "શ્રેયસ", "lat": 23.0180, "lon": 72.5570, "line": "Red Line"},
        {"id": "m_paldi", "name": "Paldi (Metro)", "guj": "પાલડી (મેટ્રો)", "lat": 23.0230, "lon": 72.5640, "line": "Red Line", "interchange": 1},
        {"id": "m_gandhigram", "name": "Gandhigram (Metro)", "guj": "ગાંધીગ્રામ", "lat": 23.0310, "lon": 72.5680, "line": "Red Line"},
        # Old High Court is shared
        {"id": "m_usmanpura", "name": "Usmanpura (Metro)", "guj": "ઉસ્માનપુરા", "lat": 23.0480, "lon": 72.5720, "line": "Red Line"},
        {"id": "m_vijay_nagar", "name": "Vijay Nagar (Metro)", "guj": "વિજય નગર", "lat": 23.0550, "lon": 72.5750, "line": "Red Line"},
        {"id": "m_vadaj_metro", "name": "Vadaj (Metro)", "guj": "વાડજ (મેટ્રો)", "lat": 23.0620, "lon": 72.5780, "line": "Red Line", "interchange": 1},
        {"id": "m_ranip_metro", "name": "Ranip (Metro)", "guj": "રાણીપ (મેટ્રો)", "lat": 23.0750, "lon": 72.5830, "line": "Red Line", "interchange": 1},
        {"id": "m_sabarmati_rly", "name": "Sabarmati Railway Station (Metro)", "guj": "સાબરમતી રેલ્વે સ્ટેશન", "lat": 23.0850, "lon": 72.5870, "line": "Red Line", "interchange": 1},
        {"id": "m_aec", "name": "AEC Ground (Metro)", "guj": "એઈસી ગ્રાઉન્ડ", "lat": 23.0920, "lon": 72.5920, "line": "Red Line"},
        {"id": "m_sabarmati", "name": "Sabarmati (Metro)", "guj": "સાબરમતી", "lat": 23.0990, "lon": 72.5970, "line": "Red Line"},
        {"id": "m_motera", "name": "Motera Stadium (Metro Interchange)", "guj": "મોટેરા સ્ટેડિયમ", "lat": 23.1090, "lon": 72.6020, "line": "Red Line", "interchange": 1}
    ]

    # Metro Phase 2: Motera to Gandhinagar / Mahatma Mandir
    metro_phase2_main = [
        {"id": "m_koteshwar", "name": "Koteshwar Road (Metro)", "guj": "કોટેશ્વર રોડ", "lat": 23.1200, "lon": 72.6050, "line": "Phase 2"},
        {"id": "m_vishwakarma", "name": "Vishwakarma College (Metro)", "guj": "વિશ્વકર્મા કોલેજ", "lat": 23.1310, "lon": 72.6080, "line": "Phase 2"},
        {"id": "m_tapovan", "name": "Tapovan Circle (Metro)", "guj": "તપોવન સર્કલ", "lat": 23.1420, "lon": 72.6110, "line": "Phase 2", "interchange": 1},
        {"id": "m_narmada_canal", "name": "Narmada Canal (Metro)", "guj": "નર્મદા કેનાલ", "lat": 23.1530, "lon": 72.6150, "line": "Phase 2"},
        {"id": "m_koba_circle", "name": "Koba Circle (Metro)", "guj": "કોબા સર્કલ", "lat": 23.1650, "lon": 72.6200, "line": "Phase 2"},
        {"id": "m_juna_koba", "name": "Juna Koba (Metro)", "guj": "જુના કોબા", "lat": 23.1740, "lon": 72.6240, "line": "Phase 2"},
        {"id": "m_koba_gam", "name": "Koba Gam (Metro)", "guj": "કોબા ગામ", "lat": 23.1830, "lon": 72.6270, "line": "Phase 2"},
        {"id": "m_gnlu", "name": "GNLU Gujarat National Law University (Metro Interchange)", "guj": "જીએનએલયુ", "lat": 23.1920, "lon": 72.6310, "line": "Phase 2", "interchange": 1},
        {"id": "m_raysan", "name": "Raysan (Metro)", "guj": "રાયસણ", "lat": 23.2010, "lon": 72.6360, "line": "Phase 2"},
        {"id": "m_randesan", "name": "Randesan (Metro)", "guj": "રાંદેસણ", "lat": 23.2100, "lon": 72.6400, "line": "Phase 2"},
        {"id": "m_dholakuva", "name": "Dholakuva Circle (Metro)", "guj": "ધોળાકુવા સર્કલ", "lat": 23.2190, "lon": 72.6440, "line": "Phase 2"},
        {"id": "m_infocity", "name": "Infocity Gandhinagar (Metro)", "guj": "ઇન્ફોસિટી ગાંધીનગર", "lat": 23.2280, "lon": 72.6480, "line": "Phase 2"},
        {"id": "m_sector_1", "name": "Sector-1 Gandhinagar (Metro)", "guj": "સેક્ટર-૧ ગાંધીનગર", "lat": 23.2370, "lon": 72.6520, "line": "Phase 2"},
        {"id": "m_sector_10a", "name": "Sector-10A (Metro)", "guj": "સેક્ટર-૧૦એ", "lat": 23.2450, "lon": 72.6560, "line": "Phase 2"},
        {"id": "m_sachivalaya", "name": "Sachivalaya Secretariat (Metro)", "guj": "સચિવાલય", "lat": 23.2530, "lon": 72.6600, "line": "Phase 2"},
        {"id": "m_akshardham", "name": "Akshardham Gandhinagar (Metro)", "guj": "અક્ષરધામ ગાંધીનગર", "lat": 23.2610, "lon": 72.6640, "line": "Phase 2"},
        {"id": "m_juna_sachivalaya", "name": "Juna Sachivalaya (Metro)", "guj": "જુના સચિવાલય", "lat": 23.2680, "lon": 72.6680, "line": "Phase 2"},
        {"id": "m_sector_16", "name": "Sector-16 (Metro)", "guj": "સેક્ટર-૧૬", "lat": 23.2750, "lon": 72.6710, "line": "Phase 2"},
        {"id": "m_sector_24", "name": "Sector-24 (Metro)", "guj": "સેક્ટર-૨૪", "lat": 23.2830, "lon": 72.6750, "line": "Phase 2"},
        {"id": "m_mahatma_mandir", "name": "Mahatma Mandir (Metro)", "guj": "મહાત્મા મંદિર", "lat": 23.2920, "lon": 72.6800, "line": "Phase 2"}
    ]

    # Metro Phase 2: GIFT City Branch
    metro_gift_branch = [
        {"id": "m_pdpu", "name": "PDEU / PDPU Energy University (Metro)", "guj": "પીડીઈયુ ઊર્જા યુનિવર્સિટી", "lat": 23.1950, "lon": 72.6500, "line": "GIFT Branch"},
        {"id": "m_gift_city", "name": "GIFT City Gujarat International Finance Tec-City (Metro)", "guj": "ગિફ્ટ સિટી", "lat": 23.2000, "lon": 72.6700, "line": "GIFT Branch", "interchange": 1}
    ]

    # 3. BUILD ALL STOPS WITH ACCURATE TRANSIT TYPE
    stops_file = "data_pipeline/gtfs/stops.txt"
    raw_stops = list(csv.DictReader(open(stops_file, encoding="utf-8")))
    final_stops = {}

    for s in raw_stops:
        sid = s["stop_id"]
        sname = s.get("stop_name", "").strip()
        slat = float(s["stop_lat"]) if s.get("stop_lat") else None
        slon = float(s["stop_lon"]) if s.get("stop_lon") else None

        is_brts = sid in brts_stop_ids or "brts" in sname.lower() or "janmarg" in sname.lower()
        is_shared = sid in shared_stops
        ttype = "brts" if is_brts and not is_shared else ("amts" if not is_brts else "brts")
        is_hub = 1 if (is_shared or any(h in sname.lower() for h in [
            "railway", "kalupur", "rto", "shivranjani", "iskcon", "geeta mandir",
            "maninagar", "ranip", "vadaj", "wadaj", "lal darwaja", "paldi", "nehrunagar", "ctm"
        ])) else 0

        final_stops[sid] = {
            "id": sid,
            "name": sname,
            "gujarati_name": None,
            "transit_type": ttype,
            "latitude": slat,
            "longitude": slon,
            "is_interchange": is_hub,
            "line_name": "BRTS Corridor" if ttype == "brts" else "City Feeder"
        }

    # Add All Metro stops (Phase 1 + Phase 2 + GIFT City)
    all_metro_stop_lists = metro_blue_stops + metro_red_phase1 + metro_phase2_main + metro_gift_branch
    for ms in all_metro_stop_lists:
        final_stops[ms["id"]] = {
            "id": ms["id"],
            "name": ms["name"],
            "gujarati_name": ms.get("guj"),
            "transit_type": "metro",
            "latitude": ms.get("lat"),
            "longitude": ms.get("lon"),
            "is_interchange": ms.get("interchange", 0),
            "line_name": ms.get("line")
        }

    print(f"Total processed stops (City-wide): {len(final_stops)}")

    # 4. BUILD ALL ROUTES
    final_routes = []
    for rid, r in raw_routes.items():
        if rid not in route_stop_seq or not route_stop_seq[rid]:
            continue

        sorted_stops = [s[1] for s in sorted(route_stop_seq[rid])]
        if len(sorted_stops) < 2:
            continue

        rnum = r.get("route_short_name") or r.get("route_id") or rid
        rlong = r.get("route_long_name") or ""
        agency = r.get("agency_id", "AMTS")
        ttype = "brts" if agency == "AJL" else "amts"

        # Comprehensive Clean Route Number (Real public passenger numbers)
        if ttype == "brts":
            parts = rnum.split("-")
            if len(parts) >= 2:
                if parts[1].upper() in ["C", "AC"]:
                    clean_num = f"{parts[0]}-{parts[1].upper()}"
                else:
                    clean_num = parts[0]
            else:
                clean_num = rnum
            display_num = f"BRTS {clean_num}"
        else:
            if agency == "GTSL":
                display_num = "GTSL Feeder"
            elif rnum.startswith("69-"):
                parts = rnum.split("-")
                display_num = f"AMTS 69-{parts[1]}"
            elif rnum.startswith("RF"):
                display_num = "AMTS Riverfront Express"
            elif rnum.startswith("Feeder-"):
                parts = rnum.split("-")
                display_num = f"AMTS Metro Feeder {parts[1]}"
            else:
                display_num = f"AMTS {rnum}"

        first_stop = final_stops.get(sorted_stops[0], {}).get("name", "Start")
        last_stop = final_stops.get(sorted_stops[-1], {}).get("name", "End")

        if not rlong:
            rlong = f"{first_stop} ⇄ {last_stop}"

        final_routes.append({
            "id": rid,
            "route_number": display_num,
            "route_name": rlong,
            "transit_type": ttype,
            "origin": first_stop,
            "destination": last_stop,
            "stop_ids_csv": ",".join(sorted_stops),
            "average_frequency_mins": 6 if ttype == "brts" else 10,
            "operating_hours": "06:00 AM - 11:00 PM"
        })

    # Add Metro Phase 1: Blue Line
    final_routes.append({
        "id": "metro_blue",
        "route_number": "Metro Blue Line",
        "route_name": "Thaltej Gam ⇄ Vastral Gam",
        "transit_type": "metro",
        "origin": "Thaltej Gam",
        "destination": "Vastral Gam",
        "stop_ids_csv": ",".join([s["id"] for s in metro_blue_stops]),
        "average_frequency_mins": 8,
        "operating_hours": "06:20 AM - 10:00 PM"
    })

    # Add Metro Phase 1: Red Line
    metro_red_full_stops = [
        "m_apmc", "m_jivraj_park", "m_rajiv_nagar", "m_shreyas", "m_paldi",
        "m_gandhigram", "m_old_high_court", "m_usmanpura", "m_vijay_nagar",
        "m_vadaj_metro", "m_ranip_metro", "m_sabarmati_rly", "m_aec",
        "m_sabarmati", "m_motera"
    ]
    final_routes.append({
        "id": "metro_red",
        "route_number": "Metro Red Line (Phase 1)",
        "route_name": "APMC Vasna ⇄ Motera Stadium",
        "transit_type": "metro",
        "origin": "APMC Vasna",
        "destination": "Motera Stadium",
        "stop_ids_csv": ",".join(metro_red_full_stops),
        "average_frequency_mins": 8,
        "operating_hours": "06:20 AM - 10:00 PM"
    })

    # Add Metro Phase 2: Motera to Mahatma Mandir (Yellow Line)
    metro_phase2_route_stops = ["m_motera"] + [s["id"] for s in metro_phase2_main]
    final_routes.append({
        "id": "metro_phase2_main",
        "route_number": "Metro Yellow Line (Phase 2)",
        "route_name": "Motera Stadium ⇄ Mahatma Mandir (Gandhinagar)",
        "transit_type": "metro",
        "origin": "Motera Stadium",
        "destination": "Mahatma Mandir",
        "stop_ids_csv": ",".join(metro_phase2_route_stops),
        "average_frequency_mins": 10,
        "operating_hours": "06:30 AM - 09:30 PM"
    })

    # Add Metro Phase 2: GIFT City Branch Line
    metro_gift_route_stops = ["m_gnlu", "m_pdpu", "m_gift_city"]
    final_routes.append({
        "id": "metro_gift_branch",
        "route_number": "Metro GIFT City Branch Line",
        "route_name": "GNLU ⇄ GIFT City",
        "transit_type": "metro",
        "origin": "GNLU",
        "destination": "GIFT City",
        "stop_ids_csv": ",".join(metro_gift_route_stops),
        "average_frequency_mins": 12,
        "operating_hours": "06:30 AM - 09:00 PM"
    })

    print(f"Total processed routes (City-wide): {len(final_routes)}")

    # 5. WRITE SQLITE DB
    os.makedirs("assets/data", exist_ok=True)
    db_path = "assets/data/ahmedabad_transit_v2.db"
    if os.path.exists(db_path):
        os.remove(db_path)

    conn = sqlite3.connect(db_path)
    cur = conn.cursor()

    cur.execute("""
    CREATE TABLE stops (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        gujarati_name TEXT,
        transit_type TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        is_interchange INTEGER DEFAULT 0,
        line_name TEXT
    )
    """)
    cur.execute("CREATE INDEX idx_stops_name ON stops(name)")
    cur.execute("CREATE INDEX idx_stops_type ON stops(transit_type)")

    cur.execute("""
    CREATE TABLE routes (
        id TEXT PRIMARY KEY,
        route_number TEXT NOT NULL,
        route_name TEXT NOT NULL,
        transit_type TEXT NOT NULL,
        origin TEXT NOT NULL,
        destination TEXT NOT NULL,
        stop_ids_csv TEXT NOT NULL,
        average_frequency_mins INTEGER DEFAULT 10,
        operating_hours TEXT
    )
    """)
    cur.execute("CREATE INDEX idx_routes_type ON routes(transit_type)")
    cur.execute("CREATE INDEX idx_routes_num ON routes(route_number)")

    cur.execute("""
    CREATE TABLE recent_searches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        from_stop_id TEXT NOT NULL,
        to_stop_id TEXT NOT NULL,
        timestamp INTEGER NOT NULL
    )
    """)

    for s in final_stops.values():
        cur.execute("""
        INSERT INTO stops (id, name, gujarati_name, transit_type, latitude, longitude, is_interchange, line_name)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, (s["id"], s["name"], s["gujarati_name"], s["transit_type"], s["latitude"], s["longitude"], s["is_interchange"], s["line_name"]))

    for r in final_routes:
        cur.execute("""
        INSERT INTO routes (id, route_number, route_name, transit_type, origin, destination, stop_ids_csv, average_frequency_mins, operating_hours)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (r["id"], r["route_number"], r["route_name"], r["transit_type"], r["origin"], r["destination"], r["stop_ids_csv"], r["average_frequency_mins"], r["operating_hours"]))

    conn.commit()
    conn.close()

    # 6. WRITE COMPACT JSON
    json_path = "assets/data/transit_full.json"
    data = {
        "stops": list(final_stops.values()),
        "routes": final_routes
    }
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(data, f)

    print(f"✅ Generated SQLite DB: {db_path} ({round(os.path.getsize(db_path)/1024/1024, 2)} MB)")
    print(f"✅ Generated JSON File: {json_path} ({round(os.path.getsize(json_path)/1024/1024, 2)} MB)")

if __name__ == "__main__":
    build_database()
