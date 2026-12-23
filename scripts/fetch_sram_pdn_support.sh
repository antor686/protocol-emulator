#!/usr/bin/env bash
set -euo pipefail
# Tiny Tapeout's official SG13CMOS5L SRAM power-stripe implementation.
# Fetch at build time because it is maintained alongside LibreLane/OpenROAD APIs.
BASE="https://raw.githubusercontent.com/TinyTapeout/ttihp-cmos5l-sram-example/main"
curl --fail --location --silent --show-error "$BASE/odb_stripes.py" -o odb_stripes.py
python3 - <<'PY'
from pathlib import Path
p=Path('odb_stripes.py')
s=p.read_text()
assert 'def extend(' in s and 'allocate_sram' in s and 'dbSBox_create' in s
print(f"Fetched official SRAM PDN helper: {p.stat().st_size} bytes")
PY
