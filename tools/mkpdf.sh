#!/bin/bash
# mkpdf.sh OUTDIR  - make Handbuch_DE.pdf and Handbook_EN.pdf from docs/*.html (the HTML files
# are the common source). Needs a Chromium-based browser: Microsoft Edge on Windows (called
# from WSL), or chromium/google-chrome on Linux; set BROWSER to use another one.
T=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:?usage: mkpdf.sh OUTDIR}
mkdir -p "$OUT" || exit 1
OUT=$(cd "$OUT" && pwd)
B=${BROWSER:-}
if [ -z "$B" ]; then
  for c in "/mnt/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" \
           "/mnt/c/Program Files/Microsoft/Edge/Application/msedge.exe" \
           "$(command -v chromium)" "$(command -v chromium-browser)" "$(command -v google-chrome)"; do
    [ -n "$c" ] && [ -x "$c" ] && { B=$c; break; }
  done
fi
[ -n "$B" ] || { echo "mkpdf.sh: no Chromium-based browser found (set BROWSER)" >&2; exit 1; }
W=$(mktemp -d) || exit 1
case "$B" in /mnt/c/*) WIN=1; TMPW=$(wslpath -u "$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')") ; W=$(mktemp -d -p "$TMPW") ;; *) WIN=0 ;; esac
cp -r "$T/docs/img" "$T/docs/handbuch_de.html" "$T/docs/handbook_en.html" "$W/" || exit 1
for p in "handbuch_de Handbuch_DE" "handbook_en Handbook_EN"; do
  set -- $p
  if [ $WIN = 1 ]; then SRC="file:///$(wslpath -m "$W/$1.html")"; DST=$(wslpath -w "$W/$2.pdf")
  else SRC="file://$W/$1.html"; DST="$W/$2.pdf"; fi
  "$B" --headless --disable-gpu --no-pdf-header-footer --generate-pdf-document-outline \
       --print-to-pdf="$DST" "$SRC" >/dev/null 2>&1
  [ -s "$W/$2.pdf" ] || { echo "mkpdf.sh: $2.pdf was not made" >&2; exit 1; }
  cp "$W/$2.pdf" "$OUT/$2.pdf" && chmod 644 "$OUT/$2.pdf" || exit 1
done
rm -rf -- "${W:?}"
echo "mkpdf.sh: $OUT/Handbuch_DE.pdf, $OUT/Handbook_EN.pdf"
