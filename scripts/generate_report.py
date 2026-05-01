import json
from pathlib import Path
import pandas as pd
from datetime import datetime

RESULTS_DIR = Path("results/nmap")
REPORTS_DIR = Path("results/reports")
REPORTS_DIR.mkdir(parents=True, exist_ok=True)

def main():
    json_file = RESULTS_DIR / "parsed.json"

    if not json_file.exists():
        print("Run parse first!")
        return

    with open(json_file) as f:
        data = json.load(f)

    rows = []
    for host in data:
        for p in host["ports"]:
            rows.append({
                "IP": host["ip"],
                "Port": p["port"],
                "Service": p["service"]
            })

    df = pd.DataFrame(rows)

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_file = REPORTS_DIR / f"report_{timestamp}.xlsx"

    df.to_excel(out_file, index=False)

    print(f"[+] Report saved: {out_file}")


if __name__ == "__main__":
    main()