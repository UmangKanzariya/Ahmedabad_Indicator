import json

def run_verification():
    data = json.load(open("assets/data/transit_full.json", encoding="utf-8"))
    stops = data["stops"]
    routes = data["routes"]
    all_stop_names = " ".join([s["name"].lower() for s in stops])

    # Check with aliases
    landmark_checks = {
        "Kalupur (Railway Hub)": ["kalupur"],
        "Lal Darwaja (AMTS Hub)": ["lal darwaja"],
        "Shivranjani (BRTS Hub)": ["shivranjani"],
        "ISKCON Cross Road": ["iskcon"],
        "Nehrunagar": ["nehrunagar"],
        "Paldi": ["paldi"],
        "RTO Circle": ["r.t.o", "rto"],
        "Ranip (GSRTC/Metro)": ["ranip"],
        "Wadaj / Vadaj": ["wadaj", "vadaj"],
        "Maninagar (Railway)": ["maninagar"],
        "Geeta Mandir (ST Stand)": ["geeta mandir"],
        "Sarangpur": ["sarangpur"],
        "Kankaria Lake": ["kankaria"],
        "CTM Express Highway": ["ctm"],
        "Soni ni Chali": ["soni ni chali"],
        "Odhav Industrial": ["odhav"],
        "Naroda": ["naroda"],
        "Bopal / Ghuma": ["bopal", "ghuma"],
        "Vastrapur": ["vastrapur"],
        "Thaltej (Metro)": ["thaltej"],
        "Gota": ["gota"],
        "Science City Sola": ["science city", "sola"],
        "Chandkheda": ["chandkheda"],
        "Zundal Circle": ["zundal"],
        "Sabarmati (Railway/Metro)": ["sabarmati"],
        "Motera (Narendra Modi Stadium)": ["motera"],
        "Sarkhej Roza": ["sarkhej"],
        "Vasna / Anjali": ["vasna", "anjali"],
        "Danilimda": ["danilimda"],
        "Law Garden": ["law garden"],
        "C.G. Road / Panchvati": ["cg road", "c.g. road", "panchvati"],
        "Ashram Road / Income Tax": ["ashram", "income tax"],
        "Vatva GIDC": ["vatva"],
        "Narol": ["narol"],
        "Vastral Gam (Metro)": ["vastral"],
        "Amraiwadi": ["amraiwadi"],
        "Memnagar": ["memnagar"],
        "Akhbarnagar": ["akhbarnagar"],
        "Old High Court (Interchange)": ["old high court"],
        "Gujarat University": ["university"]
    }

    all_matched = True
    print("\n📍 LANDMARK & HUBS PHONETIC ALIAS CHECK:")
    for name, aliases in landmark_checks.items():
        found = any(any(a in s["name"].lower() for a in aliases) for s in stops)
        matching_count = sum(1 for s in stops if any(a in s["name"].lower() for a in aliases))
        status = f"✅ Covered ({matching_count} stops)" if found else "❌ MISSING"
        if not found:
            all_matched = False
        print(f" • {name:<35}: {status}")

    print(f"\nFinal Landmark Coverage Score: {'100% PERFECT' if all_matched else 'Needs Review'}")

if __name__ == "__main__":
    run_verification()
