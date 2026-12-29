#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import json
import os
from urllib.request import Request, urlopen

url = ("https://sonarcloud.io/api/settings/values?component=stephenlclarke_geo-tracker"
       "&keys=sonar.leak.period,sonar.leak.period.type,sonar.autoscan.enabled")
request = Request(url, headers={"Authorization": "Bearer " + os.environ["SONAR_TOKEN"]})
with urlopen(request, timeout=30) as response:
    settings = {row["key"]: row.get("value") for row in json.load(response)["settings"]}
if settings != {"sonar.leak.period": "previous_version", "sonar.leak.period.type": "previous_version",
                "sonar.autoscan.enabled": "false"}:
    raise SystemExit("Check the GeoTracker new code definition and automatic analysis settings")
PY
python3 script/coverage.py
xcrun clang -mmacosx-version-min=14.0 -I.build/maxmind/include -ISources/CityDB/include \
    -MJ .build/city-command.json -c Sources/CityDB/CityDB.c -o .build/city.o
sed -e '1s/^/[/' -e '$s/,[[:space:]]*$/]/' .build/city-command.json >.build/compile_commands.json
sonar-scanner -Dsonar.projectVersion="$(git rev-parse HEAD)"
