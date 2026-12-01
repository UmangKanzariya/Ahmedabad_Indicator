import csv
import json
import statistics
import collections
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GTFS_DIR = ROOT / "data_pipeline" / "gtfs"
JSON_PATH = ROOT / "assets" / "data" / "transit_full.json"


def to_minutes(hhmm: str) -> int:
    h, m = map(int, hhmm.split(":"))
    return h * 60 + m


def fmt_ampm(hhmm: str) -> str:
    h, m = map(int, hhmm.split(":"))
    period = "PM" if h >= 12 else "AM"
    h12 = 12 if (h % 12 == 0) else (h % 12)
    return f"{h12:02d}:{m:02d} {period}"


def main() -> None:
    print("Loading GTFS trips & stop_times...")
    trips = {}
    with open(GTFS_DIR / "trips.txt", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            trips[row["trip_id"]] = (row["route_id"], row.get("direction_id", "0"))

    # Find minimum stop_sequence entry for every trip_id
    first_stop_per_trip = {}
    with open(GTFS_DIR / "stop_times.txt", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            tid = row["trip_id"]
            if tid not in trips:
                continue
            seq = int(row["stop_sequence"])
            prev = first_stop_per_trip.get(tid)
            if prev is None or seq < prev[0]:
                dep = row["departure_time"][:5]
                first_stop_per_trip[tid] = (seq, row["stop_id"], dep)

    by_route = collections.defaultdict(list)
    for tid, (_, first_sid, dep) in first_stop_per_trip.items():
        rid, dir_id = trips[tid]
        by_route[rid].append((first_sid, dir_id, dep))

    with open(JSON_PATH, encoding="utf-8") as f:
        data = json.load(f)

    stop_names = {s["id"]: s["name"].strip().lower() for s in data["stops"]}

    # Official GMRC Metro timings (w.e.f. May 18, 2026)
    metro_updates = {
        "metro_blue": (10, "06:20 AM - 10:05 PM"),
        "metro_red": (10, "06:20 AM - 10:09 PM"),
        "metro_phase2_main": (45, "07:26 AM - 07:22 PM"),
        "metro_gift_branch": (45, "07:43 AM - 07:30 PM"),
    }

    enriched = 0
    sparse_count = 0
    freq_samples = collections.Counter()

    for route in data["routes"]:
        rid = route["id"]
        if rid in metro_updates:
            freq, hrs = metro_updates[rid]
            route["average_frequency_mins"] = freq
            route["operating_hours"] = hrs
            route.pop("departures_forward_csv", None)
            route.pop("departures_return_csv", None)
            continue

        entries = by_route.get(rid)
        if not entries:
            continue

        sids = [s.strip() for s in route.get("stop_ids_csv", "").split(",") if s.strip()]
        s_idx = {sid: idx for idx, sid in enumerate(sids)}
        mid = len(sids) / 2.0
        origin_lower = route.get("origin", "").strip().lower()
        dest_lower = route.get("destination", "").strip().lower()

        fwd = set()
        ret = set()
        for first_sid, dir_id, dep in entries:
            if len(dep) != 5 or ":" not in dep:
                continue
            first_name = stop_names.get(first_sid, "")
            if sids and first_sid == sids[0]:
                fwd.add(dep)
            elif sids and first_sid == sids[-1]:
                ret.add(dep)
            elif origin_lower and first_name == origin_lower:
                fwd.add(dep)
            elif dest_lower and first_name == dest_lower:
                ret.add(dep)
            elif first_sid in s_idx:
                if s_idx[first_sid] < mid:
                    fwd.add(dep)
                else:
                    ret.add(dep)
            elif str(dir_id) == "1":
                ret.add(dep)
            else:
                fwd.add(dep)

        fwd_sorted = sorted(fwd, key=to_minutes)
        ret_sorted = sorted(ret, key=to_minutes)
        all_sorted = sorted(fwd | ret, key=to_minutes)
        if not all_sorted:
            continue

        route["departures_forward_csv"] = ",".join(fwd_sorted)
        route["departures_return_csv"] = ",".join(ret_sorted)
        route["operating_hours"] = f"{fmt_ampm(all_sorted[0])} - {fmt_ampm(all_sorted[-1])}"

        primary = fwd_sorted if len(fwd_sorted) >= len(ret_sorted) else ret_sorted
        if len(primary) <= 6:
            route["average_frequency_mins"] = 0
            sparse_count += 1
        else:
            gaps = [
                to_minutes(primary[i]) - to_minutes(primary[i - 1])
                for i in range(1, len(primary))
            ]
            sane_gaps = [g for g in gaps if 1 <= g <= 180]
            if sane_gaps:
                med = int(round(statistics.median(sane_gaps)))
                route["average_frequency_mins"] = max(2, med)
            else:
                route["average_frequency_mins"] = 0
                sparse_count += 1

        freq_samples[route["average_frequency_mins"]] += 1
        enriched += 1

    with open(JSON_PATH, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))

    print(f"Enriched {enriched} GTFS routes + {len(metro_updates)} Metro lines.")
    print(f"Sparse fixed-schedule routes (<=6 trips/dir): {sparse_count}")
    print(f"Top 10 frequencies: {freq_samples.most_common(10)}")
    for rid in ["1D", "16E", "40/2-1", "124", "151/2-1", "metro_blue", "metro_phase2_main"]:
        r = next((x for x in data["routes"] if x["id"] == rid), None)
        if r:
            fwd = r.get("departures_forward_csv", "").split(",") if r.get("departures_forward_csv") else []
            ret = r.get("departures_return_csv", "").split(",") if r.get("departures_return_csv") else []
            print(
                f"  {rid}: freq={r['average_frequency_mins']}m | hrs={r['operating_hours']} | "
                f"fwd={len(fwd)} {fwd[:4]} | ret={len(ret)} {ret[:4]}"
            )


if __name__ == "__main__":
    main()
