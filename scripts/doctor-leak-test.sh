#!/usr/bin/env bash
# Runs the built agent's `doctor` with fake secrets planted in the environment and a fake home, and fails if one shows up
# or if the exit code is not 1 when a check (the page is missing next to the copied binary) fails.
#   scripts/doctor-leak-test.sh agent/.build/release/handdesk
set -euo pipefail
bin="$(cd "$(dirname "${1:?path to the handdesk binary}")" && pwd)/$(basename "$1")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/home/planted-person/Library/Application Support/handdesk" "$work/empty"
cp "$bin" "$work/bin/handdesk"
cd "$work/empty"

planted=(planted-p12-password-1f9a ghp_PlantedGithubToken1234567890 sk-plantedOpenAiKey0987654321 0123456789abcdef0123456789abcdef planted-person nickel.lab)
set +e
out="$(HOME="$work/home/planted-person" HANDDESK_P12_PASSWORD=planted-p12-password-1f9a GH_TOKEN=ghp_PlantedGithubToken1234567890 \
  OPENAI_API_KEY=sk-plantedOpenAiKey0987654321 ADB_SERVER_SOCKET=tcp:nickel.lab:5037 \
  "$work/bin/handdesk" doctor)"
code=$?
set -e
printf '%s\n' "$out"
printf '0123456789abcdef0123456789abcdef' > "$work/home/planted-person/Library/Application Support/handdesk/token"
out2="$(HOME="$work/home/planted-person" "$work/bin/handdesk" doctor || true)"
for p in "${planted[@]}"; do
  case "$out$out2" in *"$p"*) echo "doctor leaked: $p"; exit 1 ;; esac
done
for section in "### Tool" "### Platform" "### Configuration" "### Checks"; do
  case "$out" in *"$section"*) ;; *) echo "doctor output has no section $section"; exit 1 ;; esac
done
[ "$code" -eq 1 ] || { echo "expected exit 1 (no web page beside the copied binary), got $code"; exit 1; }
echo "doctor leak test passed"
