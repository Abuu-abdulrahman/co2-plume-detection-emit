import earthaccess

earthaccess.login(persist=True)

checks = {
    "CH4 plume (PLM)":        "EMITL2BCH4PLM",
    "CH4 enhancement (ENH)":  "EMITL2BCH4ENH",
}

for label, short in checks.items():
    res = list(earthaccess.search_data(
        short_name=short, version="002",
        temporal=("2025-05-31 02:45:00", "2025-05-31 03:00:00"),
        bounding_box=(120.19451-0.3, 23.79907-0.3, 120.19451+0.3, 23.79907+0.3),
    ))
    print(f"{label}: {len(res)} granule(s)")
    for r in res:
        print("   ", r["meta"]["native-id"])