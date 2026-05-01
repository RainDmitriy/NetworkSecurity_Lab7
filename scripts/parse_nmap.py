import xml.etree.ElementTree as ET
from pathlib import Path
import json

RESULTS_DIR = Path("results/nmap")

def parse_file(xml_path):
    tree = ET.parse(xml_path)
    root = tree.getroot()

    hosts = []

    for host in root.findall("host"):
        status = host.find("status")
        if status is None or status.get("state") != "up":
            continue

        ip = ""
        for addr in host.findall("address"):
            if addr.get("addrtype") == "ipv4":
                ip = addr.get("addr")

        ports = []
        ports_elem = host.find("ports")
        if ports_elem is not None:
            for port in ports_elem.findall("port"):
                state = port.find("state")
                if state is None or state.get("state") != "open":
                    continue

                service = port.find("service")
                ports.append({
                    "port": int(port.get("portid")),
                    "service": service.get("name", "") if service is not None else ""
                })

        hosts.append({
            "ip": ip,
            "ports": ports
        })

    return hosts


def main():
    all_hosts = {}

    for xml_file in RESULTS_DIR.glob("*.xml"):
        print(f"[*] Parsing {xml_file}")
        hosts = parse_file(xml_file)

        for h in hosts:
            if h["ip"] not in all_hosts:
                all_hosts[h["ip"]] = h
            else:
                existing_ports = {p["port"] for p in all_hosts[h["ip"]]["ports"]}
                for p in h["ports"]:
                    if p["port"] not in existing_ports:
                        all_hosts[h["ip"]]["ports"].append(p)

    output = list(all_hosts.values())

    print("\n=== RESULT ===")
    for h in output:
        ports = ", ".join(str(p["port"]) for p in h["ports"])
        print(f"{h['ip']}: {ports}")

    out_file = RESULTS_DIR / "parsed.json"
    with open(out_file, "w") as f:
        json.dump(output, f, indent=2)

    print(f"\n[+] Saved: {out_file}")


if __name__ == "__main__":
    main()