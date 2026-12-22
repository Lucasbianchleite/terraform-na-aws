"""Consulta os metadados oficiais de uma versão do Minecraft Java."""

import argparse
import json
from urllib.request import urlopen


MANIFEST_URL = "https://piston-meta.mojang.com/mc/game/version_manifest_v2.json"


def read_json(url):
    with urlopen(url, timeout=20) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version", nargs="?", help="Por padrão, usa a versão estável mais recente.")
    args = parser.parse_args()

    manifest = read_json(MANIFEST_URL)
    version = args.version or manifest["latest"]["release"]
    record = next((entry for entry in manifest["versions"] if entry["id"] == version), None)
    if record is None:
        parser.error(f"versão não encontrada: {version}")

    release = read_json(record["url"])
    server = release.get("downloads", {}).get("server")
    if server is None:
        parser.error(f"{version} não possui download oficial do servidor")

    print(json.dumps({
        "version": version,
        "java_major": release["javaVersion"]["majorVersion"],
        "server_url": server["url"],
        "server_sha1": server["sha1"],
    }, indent=2))


if __name__ == "__main__":
    main()
