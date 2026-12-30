#!/usr/bin/env bash
# Exercise release installation without contacting GitHub or building the CLI.
set -euo pipefail
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
export TMPDIR="$root/tmp" FIXTURES="$root/releases"
mkdir -p "$TMPDIR" "$FIXTURES" "$root/bin"
printf 'test binary\n' > "$root/gtr"
archive=gtr_v1.2.3_linux_amd64.tar.gz
tar -czf "$FIXTURES/$archive" -C "$root" gtr
(cd "$FIXTURES" && shasum -a 256 "$archive" > checksums.txt)
cat > "$root/bin/uname" <<'EOF'
#!/bin/sh
case "$1" in
  -s) echo Linux ;;
  -m) echo x86_64 ;;
esac
EOF
cat > "$root/bin/curl" <<'EOF'
#!/bin/sh
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift ;;
    */latest) echo '{"tag_name": "v1.2.3"}'; exit 0 ;;
    https://*) cp "$FIXTURES/${1##*/}" "$out"; exit $? ;;
  esac
  shift
done
exit 1
EOF
chmod +x "$root/bin/uname" "$root/bin/curl"
export PATH="$root/bin:$PATH"
unset GITHUB_TOKEN
installer="$(dirname "$0")/install-release.sh"
installed="$("$BASH" "$installer" latest "$root/out" 2>"$root/log")" || { cat "$root/log"; exit 1; }
test "$installed" = "$root/out/gtr"
test -x "$installed"
cmp "$root/gtr" "$installed"
test -z "$(ls -A "$TMPDIR")" || { cat "$root/log"; exit 1; }
printf 'invalid\n' >> "$FIXTURES/$archive"
if "$BASH" "$installer" v1.2.3 "$root/bad" 2>"$root/log"; then
  echo 'expected checksum failure' >&2
  exit 1
fi
grep -q 'checksum mismatch' "$root/log"
test ! -e "$root/bad/gtr"
test -z "$(ls -A "$TMPDIR")"
