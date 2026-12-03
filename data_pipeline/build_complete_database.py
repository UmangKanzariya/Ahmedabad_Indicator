import csv
import collections
import math
import sqlite3
import os
import json
import sys


def _haversine_km(lat1, lon1, lat2, lon2):
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = math.radians(lat2 - lat1), math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * 6371.0 * math.asin(math.sqrt(a))


def _strip_spatial_outliers(stop_seq, stops_map, max_km=5.0):
    """Remove single-stop or terminal GPS coordinate outliers (> max_km jumps)."""
    seq = list(stop_seq)
    changed = True
    while changed and len(seq) > 2:
        changed = False
        for i in range(1, len(seq) - 1):
            a, b, c = stops_map.get(seq[i - 1]), stops_map.get(seq[i]), stops_map.get(seq[i + 1])
            if not a or not b or not c:
                continue
            if None in (a.get("latitude"), b.get("latitude"), c.get("latitude")):
                continue
            d1 = _haversine_km(a["latitude"], a["longitude"], b["latitude"], b["longitude"])
            d2 = _haversine_km(b["latitude"], b["longitude"], c["latitude"], c["longitude"])
            if d1 > max_km or d2 > max_km:
                d_bridge = _haversine_km(a["latitude"], a["longitude"], c["latitude"], c["longitude"])
                if d_bridge <= max_km:
                    seq.pop(i)
                    changed = True
                    break
        if changed:
            continue
        if len(seq) > 2:
            a, b = stops_map.get(seq[0]), stops_map.get(seq[1])
            if a and b and a.get("latitude") is not None and b.get("latitude") is not None:
                if _haversine_km(a["latitude"], a["longitude"], b["latitude"], b["longitude"]) > max_km:
                    seq.pop(0)
                    changed = True
                    continue
        if len(seq) > 2:
            a, b = stops_map.get(seq[-2]), stops_map.get(seq[-1])
            if a and b and a.get("latitude") is not None and b.get("latitude") is not None:
                if _haversine_km(a["latitude"], a["longitude"], b["latitude"], b["longitude"]) > max_km:
                    seq.pop()
                    changed = True
                    continue
    return seq

def build_database():
    print("=" * 60)
    print("BUILDING UNIFIED AHMEDABAD TRANSIT DATABASE (AMTS + BRTS + METRO PHASE 1 & 2)")
    print("=" * 60)

    json_path = "assets/data/transit_full.json"
    existing_gujarati = {}
    data_version = "Nov 2026"
    last_updated = "2026-11-20"
    if os.path.exists(json_path):
        try:
            with open(json_path, encoding="utf-8") as ef:
                existing_data = json.load(ef)
            for s in existing_data.get("stops", []):
                if s.get("gujarati_name"):
                    existing_gujarati[s["id"]] = s["gujarati_name"]
            data_version = existing_data.get("data_version", data_version)
            last_updated = existing_data.get("last_updated", last_updated)
        except Exception as e:
            print(f"Warning: could not read existing Gujarati names: {e}")

    # 1. LOAD GTFS ROUTES & TRIPS
    routes_file = "data_pipeline/gtfs/routes.txt"
    with open(routes_file, encoding="utf-8") as rf:
        raw_routes = {r["route_id"]: r for r in csv.DictReader(rf)}

    route_trips = collections.defaultdict(list)
    route_trips_by_dir = collections.defaultdict(lambda: collections.defaultdict(list))
    route_primary_dir = {}
    with open("data_pipeline/gtfs/trips.txt", encoding="utf-8") as tf:
        for t in csv.DictReader(tf):
            rid = t["route_id"]
            tid = t["trip_id"]
            d = str(t.get("direction_id", "0"))
            route_trips[rid].append(tid)
            route_trips_by_dir[rid][d].append(tid)
            if rid not in route_primary_dir:
                route_primary_dir[rid] = d

    # Identify AJL (BRTS) vs AMTS
    ajl_routes = set([rid for rid, r in raw_routes.items() if r.get("agency_id") == "AJL"])
    ajl_trips = set([tid for rid, tids in route_trips.items() if rid in ajl_routes for tid in tids])
    amts_trips = set([tid for rid, tids in route_trips.items() if rid not in ajl_routes for tid in tids])

    brts_stop_ids = set()
    amts_stop_ids = set()
    trip_stop_seq = collections.defaultdict(list)

    with open("data_pipeline/gtfs/stop_times.txt", encoding="utf-8") as stf:
        for st in csv.DictReader(stf):
            tid = st["trip_id"]
            sid = st["stop_id"]
            if tid in ajl_trips:
                brts_stop_ids.add(sid)
            if tid in amts_trips:
                amts_stop_ids.add(sid)
            trip_stop_seq[tid].append((int(st["stop_sequence"]), sid))

    route_stop_seq = {}
    route_return_stop_seq = {}
    for rid, dmap in route_trips_by_dir.items():
        pdir = route_primary_dir[rid]
        fwd_candidates = [t for t in dmap.get(pdir, []) if trip_stop_seq.get(t)]
        if not fwd_candidates:
            continue
        best_fwd_tid = max(fwd_candidates, key=lambda t: len(trip_stop_seq[t]))
        fwd_sorted = [s[1] for s in sorted(trip_stop_seq[best_fwd_tid])]
        route_stop_seq[rid] = fwd_sorted

        other_dirs = [d for d in dmap if d != pdir]
        if other_dirs:
            ret_candidates = [t for t in dmap[other_dirs[0]] if trip_stop_seq.get(t)]
            if ret_candidates:
                best_ret_tid = max(ret_candidates, key=lambda t: len(trip_stop_seq[t]))
                ret_sorted = [s[1] for s in sorted(trip_stop_seq[best_ret_tid])]
                if len(ret_sorted) >= 2 and ret_sorted != list(reversed(fwd_sorted)):
                    route_return_stop_seq[rid] = ret_sorted

    shared_stops = brts_stop_ids.intersection(amts_stop_ids)

    # 2. METRO PHASE 1 & PHASE 2 (GANDHINAGAR & GIFT CITY) STATIONS
    metro_blue_stops = [
        {"id": "m_thaltej_gam", "name": "Thaltej Gam (Metro)", "guj": "થલતેજ ગામ", "lat": 23.05040, "lon": 72.50780, "line": "Blue Line"},
        {"id": "m_thaltej", "name": "Thaltej (Metro)", "guj": "થલતેજ", "lat": 23.04980, "lon": 72.51673, "line": "Blue Line"},
        {"id": "m_doordarshan", "name": "Doordarshan Kendra (Metro)", "guj": "દૂરદર્શન કેન્દ્ર", "lat": 23.04818, "lon": 72.52449, "line": "Blue Line"},
        {"id": "m_gurukul", "name": "Gurukul Road (Metro)", "guj": "ગુરુકુળ રોડ", "lat": 23.04588, "lon": 72.53493, "line": "Blue Line"},
        {"id": "m_gu_univ", "name": "Gujarat University (Metro)", "guj": "ગુજરાત યુનિવર્સિટી", "lat": 23.04486, "lon": 72.54361, "line": "Blue Line"},
        {"id": "m_commerce_six", "name": "Commerce Six Road (Metro)", "guj": "કોમર્સ છ રસ્તા", "lat": 23.04070, "lon": 72.55302, "line": "Blue Line"},
        {"id": "m_stadium", "name": "SP Stadium (Metro)", "guj": "એસપી સ્ટેડિયમ", "lat": 23.03987, "lon": 72.56164, "line": "Blue Line"},
        {"id": "m_old_high_court", "name": "Old High Court (Metro Interchange)", "guj": "ઓલ્ડ હાઈકોર્ટ", "lat": 23.03733, "lon": 72.56704, "line": "Interchange", "interchange": 1},
        {"id": "m_sabarmati_river", "name": "Sabarmati Riverfront (Metro)", "guj": "સાબરમતી રિવરફ્રન્ટ", "lat": 23.03830, "lon": 72.57420, "line": "Blue Line"},
        {"id": "m_shahpur", "name": "Shahpur (Metro)", "guj": "શાહપુર", "lat": 23.03920, "lon": 72.58124, "line": "Blue Line"},
        {"id": "m_gheekanta", "name": "Gheekanta (Metro)", "guj": "ઘીકાંટા", "lat": 23.02860, "lon": 72.58683, "line": "Blue Line"},
        {"id": "m_kalupur", "name": "Kalupur Railway Station (Metro)", "guj": "કાલુપુર રેલ્વે સ્ટેશન (મેટ્રો)", "lat": 23.02512, "lon": 72.60305, "line": "Blue Line", "interchange": 1},
        {"id": "m_kankaria_east", "name": "Kankaria East (Metro)", "guj": "કાંકરિયા પૂર્વ", "lat": 23.01520, "lon": 72.60442, "line": "Blue Line"},
        {"id": "m_apparel_park", "name": "Apparel Park (Metro)", "guj": "એપરલ પાર્ક", "lat": 23.01069, "lon": 72.61807, "line": "Blue Line"},
        {"id": "m_amraiwadi", "name": "Amraiwadi (Metro)", "guj": "અમરાઈવાડી", "lat": 23.00778, "lon": 72.62880, "line": "Blue Line"},
        {"id": "m_rabari_colony", "name": "Rabari Colony (Metro)", "guj": "રબારી કોલોની", "lat": 23.00554, "lon": 72.63547, "line": "Blue Line"},
        {"id": "m_vastral", "name": "Vastral (Metro)", "guj": "વસ્ત્રાલ", "lat": 23.00360, "lon": 72.64761, "line": "Blue Line"},
        {"id": "m_nirant_cross", "name": "Nirant Cross Road (Metro)", "guj": "નિરાંત ક્રોસ રોડ", "lat": 22.99982, "lon": 72.65892, "line": "Blue Line"},
        {"id": "m_vastral_gam", "name": "Vastral Gam (Metro)", "guj": "વસ્ત્રાલ ગામ", "lat": 22.99724, "lon": 72.66766, "line": "Blue Line"}
    ]

    metro_red_phase1 = [
        {"id": "m_apmc", "name": "APMC Vasna (Metro)", "guj": "એપીએમસી વાસણા", "lat": 22.99773, "lon": 72.53725, "line": "Red Line"},
        {"id": "m_jivraj_park", "name": "Jivraj Park (Metro)", "guj": "જીવરાજ પાર્ક", "lat": 23.00551, "lon": 72.53357, "line": "Red Line"},
        {"id": "m_rajiv_nagar", "name": "Rajiv Nagar (Metro)", "guj": "રાજીવ નગર", "lat": 23.00973, "lon": 72.53686, "line": "Red Line"},
        {"id": "m_shreyas", "name": "Shreyas (Metro)", "guj": "શ્રેયસ", "lat": 23.01364, "lon": 72.54944, "line": "Red Line"},
        {"id": "m_paldi", "name": "Paldi (Metro)", "guj": "પાલડી (મેટ્રો)", "lat": 23.01846, "lon": 72.56216, "line": "Red Line", "interchange": 1},
        {"id": "m_gandhigram", "name": "Gandhigram (Metro)", "guj": "ગાંધીગ્રામ", "lat": 23.02667, "lon": 72.56890, "line": "Red Line"},
        # Old High Court is shared
        {"id": "m_usmanpura", "name": "Usmanpura (Metro)", "guj": "ઉસ્માનપુરા", "lat": 23.04600, "lon": 72.56498, "line": "Red Line"},
        {"id": "m_vijay_nagar", "name": "Vijay Nagar (Metro)", "guj": "વિજય નગર", "lat": 23.05618, "lon": 72.56239, "line": "Red Line"},
        {"id": "m_vadaj_metro", "name": "Vadaj (Metro)", "guj": "વાડજ (મેટ્રો)", "lat": 23.06766, "lon": 72.56580, "line": "Red Line", "interchange": 1},
        {"id": "m_ranip_metro", "name": "Ranip (Metro)", "guj": "રાણીપ (મેટ્રો)", "lat": 23.06772, "lon": 72.57412, "line": "Red Line", "interchange": 1},
        {"id": "m_sabarmati_rly", "name": "Sabarmati Railway Station (Metro)", "guj": "સાબરમતી રેલ્વે સ્ટેશન", "lat": 23.07145, "lon": 72.58723, "line": "Red Line", "interchange": 1},
        {"id": "m_aec", "name": "AEC Ground (Metro)", "guj": "એઈસી ગ્રાઉન્ડ", "lat": 23.07511, "lon": 72.59321, "line": "Red Line"},
        {"id": "m_sabarmati", "name": "Sabarmati (Metro)", "guj": "સાબરમતી", "lat": 23.08566, "lon": 72.59227, "line": "Red Line"},
        {"id": "m_motera", "name": "Motera Stadium (Metro Interchange)", "guj": "મોટેરા સ્ટેડિયમ", "lat": 23.09658, "lon": 72.59661, "line": "Red Line", "interchange": 1}
    ]

    # Metro Phase 2: Motera to Gandhinagar / Mahatma Mandir
    metro_phase2_main = [
        {"id": "m_koteshwar", "name": "Koteshwar Road (Metro)", "guj": "કોટેશ્વર રોડ", "lat": 23.10595, "lon": 72.60091, "line": "Phase 2"},
        {"id": "m_vishwakarma", "name": "Vishwakarma College (Metro)", "guj": "વિશ્વકર્મા કોલેજ", "lat": 23.11447, "lon": 72.60613, "line": "Phase 2"},
        {"id": "m_tapovan", "name": "Tapovan Circle (Metro)", "guj": "તપોવન સર્કલ", "lat": 23.12013, "lon": 72.61324, "line": "Phase 2", "interchange": 1},
        {"id": "m_narmada_canal", "name": "Narmada Canal (Metro)", "guj": "નર્મદા કેનાલ", "lat": 23.12516, "lon": 72.61957, "line": "Phase 2"},
        {"id": "m_koba_circle", "name": "Koba Circle (Metro)", "guj": "કોબા સર્કલ", "lat": 23.13226, "lon": 72.62849, "line": "Phase 2"},
        {"id": "m_juna_koba", "name": "Juna Koba (Metro)", "guj": "જુના કોબા", "lat": 23.14182, "lon": 72.63361, "line": "Phase 2"},
        {"id": "m_koba_gam", "name": "Koba Gam (Metro)", "guj": "કોબા ગામ", "lat": 23.14655, "lon": 72.64120, "line": "Phase 2"},
        {"id": "m_gnlu", "name": "GNLU Gujarat National Law University (Metro Interchange)", "guj": "જીએનએલયુ", "lat": 23.15432, "lon": 72.64746, "line": "Phase 2", "interchange": 1},
        {"id": "m_raysan", "name": "Raysan (Metro)", "guj": "રાયસણ", "lat": 23.16380, "lon": 72.63909, "line": "Phase 2"},
        {"id": "m_randesan", "name": "Randesan (Metro)", "guj": "રાંદેસણ", "lat": 23.17913, "lon": 72.64737, "line": "Phase 2"},
        {"id": "m_dholakuva", "name": "Dholakuva Circle (Metro)", "guj": "ધોળાકુવા સર્કલ", "lat": 23.18595, "lon": 72.64340, "line": "Phase 2"},
        {"id": "m_infocity", "name": "Infocity Gandhinagar (Metro)", "guj": "ઇન્ફોસિટી ગાંધીનગર", "lat": 23.19677, "lon": 72.63265, "line": "Phase 2"},
        {"id": "m_sector_1", "name": "Sector-1 Gandhinagar (Metro)", "guj": "સેક્ટર-૧ ગાંધીનગર", "lat": 23.19990, "lon": 72.64460, "line": "Phase 2"},
        {"id": "m_sector_10a", "name": "Sector-10A (Metro)", "guj": "સેક્ટર-૧૦એ", "lat": 23.21366, "lon": 72.65344, "line": "Phase 2"},
        {"id": "m_sachivalaya", "name": "Sachivalaya Secretariat (Metro)", "guj": "સચિવાલય", "lat": 23.21507, "lon": 72.65875, "line": "Phase 2"},
        {"id": "m_akshardham", "name": "Akshardham Gandhinagar (Metro)", "guj": "અક્ષરધામ ગાંધીનગર", "lat": 23.22368, "lon": 72.66418, "line": "Phase 2"},
        {"id": "m_juna_sachivalaya", "name": "Juna Sachivalaya (Metro)", "guj": "જુના સચિવાલય", "lat": 23.22893, "lon": 72.65942, "line": "Phase 2"},
        {"id": "m_sector_16", "name": "Sector-16 (Metro)", "guj": "સેક્ટર-૧૬", "lat": 23.23388, "lon": 72.65017, "line": "Phase 2"},
        {"id": "m_sector_24", "name": "Sector-24 (Metro)", "guj": "સેક્ટર-૨૪", "lat": 23.23851, "lon": 72.64148, "line": "Phase 2"},
        {"id": "m_mahatma_mandir", "name": "Mahatma Mandir (Metro)", "guj": "મહાત્મા મંદિર", "lat": 23.23394, "lon": 72.63387, "line": "Phase 2"}
    ]

    # Metro Phase 2: GIFT City Branch
    metro_gift_branch = [
        {"id": "m_pdpu", "name": "PDEU / PDPU Energy University (Metro)", "guj": "પીડીઈયુ ઊર્જા યુનિવર્સિટી", "lat": 23.15580, "lon": 72.66650, "line": "GIFT Branch"},
        {"id": "m_gift_city", "name": "GIFT City Gujarat International Finance Tec-City (Metro)", "guj": "ગિફ્ટ સિટી", "lat": 23.15336, "lon": 72.68555, "line": "GIFT Branch", "interchange": 1}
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
            "gujarati_name": existing_gujarati.get(sid),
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

        sorted_stops_raw = route_stop_seq[rid]
        if len(sorted_stops_raw) < 2:
            continue
        sorted_stops = _strip_spatial_outliers(sorted_stops_raw, final_stops)
        sorted_return_raw = route_return_stop_seq.get(rid, [])
        sorted_return_stops = (
            _strip_spatial_outliers(sorted_return_raw, final_stops)
            if sorted_return_raw
            else []
        )
        if sorted_return_stops == list(reversed(sorted_stops)):
            sorted_return_stops = []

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
                clean_gtsl = rnum.replace(" To ", " - ").replace(" Via ", " via ")
                display_num = f"GTSL {clean_gtsl}"
            elif rnum.startswith("69-"):
                parts = rnum.split("-")
                display_num = f"AMTS 69-{parts[1]}"
            elif rnum.startswith("RF"):
                display_num = f"AMTS {rnum}"
            elif rnum.startswith("Feeder-"):
                parts = rnum.split("-")
                display_num = f"AMTS Metro Feeder {parts[1]}"
            else:
                display_num = f"AMTS {rnum}"

        first_stop = final_stops.get(sorted_stops_raw[0], {}).get("name", "Start")
        last_stop = final_stops.get(sorted_stops_raw[-1], {}).get("name", "End")

        if " \u21c4 " in rlong or " \u21c6 " in rlong:
            sep = " \u21c4 " if " \u21c4 " in rlong else " \u21c6 "
            parts_long = rlong.split(sep, 1)
            if parts_long[0].strip() == parts_long[1].strip():
                rlong = f"{first_stop} \u2794 {last_stop}"
        if not rlong:
            rlong = f"{first_stop} \u21c4 {last_stop}"

        route_obj = {
            "id": rid,
            "route_number": display_num,
            "route_name": rlong,
            "transit_type": ttype,
            "origin": first_stop,
            "destination": last_stop,
            "stop_ids_csv": ",".join(sorted_stops),
            "average_frequency_mins": 6 if ttype == "brts" else 10,
            "operating_hours": "06:00 AM - 11:00 PM"
        }
        if sorted_return_stops:
            route_obj["return_stop_ids_csv"] = ",".join(sorted_return_stops)
        final_routes.append(route_obj)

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

    # 5. OPTIONAL SQLITE DB (--sqlite flag only to avoid bloating assets/data/)
    os.makedirs("assets/data", exist_ok=True)
    if "--sqlite" in sys.argv:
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
            return_stop_ids_csv TEXT,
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
            INSERT INTO routes (id, route_number, route_name, transit_type, origin, destination, stop_ids_csv, return_stop_ids_csv, average_frequency_mins, operating_hours)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (r["id"], r["route_number"], r["route_name"], r["transit_type"], r["origin"], r["destination"], r["stop_ids_csv"], r.get("return_stop_ids_csv", ""), r["average_frequency_mins"], r["operating_hours"]))

        conn.commit()
        conn.close()
        print(f"✅ Generated SQLite DB: {db_path} ({round(os.path.getsize(db_path)/1024/1024, 2)} MB)")

    # 6. WRITE COMPACT JSON
    data = {
        "last_updated": last_updated,
        "data_version": data_version,
        "stops": list(final_stops.values()),
        "routes": final_routes
    }
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))

    print(f"✅ Generated JSON File: {json_path} ({round(os.path.getsize(json_path)/1024/1024, 2)} MB)")

if __name__ == "__main__":
    build_database()
