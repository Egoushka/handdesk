#!/usr/bin/env bash
# Clean-install check: installs the latest published release as a stranger would (fresh HOME, empty cwd, bare PATH,
# nothing from a checkout), does the first run and runs `handdesk doctor`. Exit 0 only if all of that worked.
# A repo without a published macOS build fails here with a message: there is no "skipped" success.
# Env: GH_TOKEN (optional, only to get past the API rate limit), OUTSIDER_REPO (default Egoushka/handdesk).
set -euo pipefail

if [ -z "${OUTSIDER_CLEAN:-}" ] && [ -f "$0" ]; then
  script="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
  exec env -i HOME=/var/empty PATH=/usr/bin:/bin:/usr/sbin:/sbin OUTSIDER_CLEAN=1 GH_TOKEN="${GH_TOKEN:-}" \
    OUTSIDER_REPO="${OUTSIDER_REPO:-}" /bin/bash "$script"
fi

repo="${OUTSIDER_REPO:-Egoushka/handdesk}"
die() { echo "OUTSIDER-FAIL: $*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "arm64" ] || die "handdesk ships a macOS arm64 build; this machine is $(uname -s) $(uname -m)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export HOME="$work/home"
mkdir -p "$HOME" "$work/empty" "$work/dl"
cd "$work/empty"

auth=()
[ -n "${GH_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GH_TOKEN")

echo "== latest release of $repo"
api="$work/latest.json"
curl -fsSL ${auth[@]+"${auth[@]}"} -H "Accept: application/vnd.github+json" -o "$api" "https://api.github.com/repos/$repo/releases/latest" \
  || die "cannot read the latest release of $repo (none published, or the API rate limit: set GH_TOKEN)"
tag="$(grep -o '"tag_name": *"[^"]*"' "$api" | head -n 1 | sed 's/.*: *"\(.*\)"/\1/' || true)"
[ -n "$tag" ] || die "the latest release of $repo has no tag name"
echo "tag: $tag"

echo "== install"
name="handdesk-$tag-macos-arm64"
base="https://github.com/$repo/releases/download/$tag"
curl -fsSL -o "$work/dl/$name.tar.gz" "$base/$name.tar.gz" || die "release $tag has no asset $name.tar.gz (the release workflow did not attach the build)"
curl -fsSL -o "$work/dl/$name.tar.gz.sha256" "$base/$name.tar.gz.sha256" || die "release $tag has no asset $name.tar.gz.sha256"
(cd "$work/dl" && shasum -a 256 -c "$name.tar.gz.sha256") || die "sha256 of $name.tar.gz does not match"
mkdir -p "$HOME/handdesk"
tar -xzf "$work/dl/$name.tar.gz" -C "$HOME/handdesk"
bin="$HOME/handdesk/$name/handdesk"
[ -x "$bin" ] || die "the archive has no handdesk binary at $name/handdesk"
[ -f "$HOME/handdesk/$name/web/index.html" ] || die "the archive has no web page at $name/web/index.html"

echo "== version"
out="$("$bin" --version)" || die "handdesk --version failed"
echo "$out"
case "$out" in
  "handdesk ${tag#v} "*) ;;
  *) die "release $tag reports a different version: $out" ;;
esac

echo "== first run: create the pairing token"
token="$("$bin" token)" || die "handdesk token failed"
# macOS resolves the home directory from the account, not from $HOME, so the file is not under the fake HOME above:
# prove it was stored by asking again and getting the same token.
[ "$("$bin" token)" = "$token" ] || die "handdesk token did not store a token: a second run printed a different one"
[ "${#token}" -ge 32 ] || die "the pairing token looks wrong"

echo "== doctor"
set +e
report="$("$bin" doctor)"
code=$?
set -e
echo "$report"
for section in "### Tool" "### Platform" "### Configuration" "### Checks"; do
  case "$report" in *"$section"*) ;; *) die "doctor output has no section $section" ;; esac
done
case "$code" in
  0) ;;
  1)
    # A machine nobody sat at has not granted Screen Recording or Accessibility: that is the one step only a person can do.
    # Any other failing check is a real failure.
    other="$(printf '%s\n' "$report" | grep -E '^- .*: fail,' | grep -vE '^- (Screen Recording|Accessibility) permission: fail,' || true)"
    [ -z "$other" ] || die "doctor reports failing checks: $other"
    echo "note: doctor fails only on the macOS permission prompts, which need a person"
    ;;
  *) die "doctor exited $code" ;;
esac
echo "OUTSIDER-OK $tag"
