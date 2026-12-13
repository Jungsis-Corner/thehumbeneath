#!/bin/bash
# dist.sh [version]  - build the game and pack the release into dist/:
#   dist/thehumbeneath-vX.Y.zip  START_HERE.txt, LICENSE, WIN-Image/ (thehum.win),
#                                Q-emuLator/ (loose game files with a BOOT for Q-emuLator),
#                                Docs/ (handbooks HTML+PDF DE/EN, manual, help list, feedback sheet)
#   dist/thehum.win              QXL.WIN image with BOOT and game (also inside the zip)
# Test levels (hum_l0, hum_l9) are left out.
V=${1:-1.12-beta1}  # (a version with a "-" leaves dist/thehum.win, the released image, alone)
T=$(cd "$(dirname "$0")/.." && pwd)
for f in text.txt text_de.txt; do      # the version on the help page
  grep -q "^VERSION *v$V\$" "$T/data/$f" ||
    { echo "dist.sh: data/$f: VERSION is not v$V" >&2; exit 1; }
done
rm -f "$T/build/thehum.win"           # (an old image must not slip into the release)
"$T/src/make.sh" >/dev/null || exit 1
python3 -I "$T/tools/solver.py" >/dev/null ||   # every level must be solvable
  { echo "dist.sh: tools/solver.py: a level cannot be solved" >&2; exit 1; }
python3 -I "$T/tools/markcheck.py" >/dev/null ||   # every Scratch-Mark event needs its wall (BUG-04)
  { echo "dist.sh: tools/markcheck.py: a mark event has no wall" >&2; exit 1; }
[ -f "$T/build/thehum.win" ] || { echo "dist.sh: no thehum.win (qxltool missing?)" >&2; exit 1; }
N=thehumbeneath-v$V
D="$T/dist/$N"
rm -rf "$D" "$T/dist/$N.zip"
mkdir -p "$D/WIN-Image" "$D/Q-emuLator" "$D/Docs" || exit 1
cd "$T/build" || exit 1
# Q-emuLator/: only the files needed to play, loose; no image, no saves, no settings
cp thehum hum_bin hum_txt hum_tde hum_scr hum_p? hum_l[1-8] hum_w? hum_s? \
   INSTALL_bas LOADER_bas "$D/Q-emuLator/" || { echo "dist.sh: a game file is missing in build/" >&2; exit 1; }
# Q-emuLator did not start the old BOOT (EXEC_W win1_thehum); this one starts the BASIC loader
printf '10 LRUN win1_LOADER_bas\n' > "$D/Q-emuLator/boot" || exit 1
# WINIMG=path: use an image that was released before (byte for byte) instead of the fresh one; a fresh
# image has the same files but other file dates, so it never has the same checksum
IMGSRC=thehum.win; [ -n "$WINIMG" ] && IMGSRC=$WINIMG
[ -f "$IMGSRC" ] || { echo "dist.sh: image $IMGSRC not found" >&2; exit 1; }
cp "$IMGSRC" "$D/WIN-Image/thehum.win" || exit 1
# Docs/: player texts (no build section, no spoiler sections: tools/playerdocs.py), the handbooks
# (HTML with its pictures, PDF made from the HTML by tools/mkpdf.sh) and the feedback sheet
python3 -I "$T/tools/playerdocs.py" "$D/Docs" || { echo "dist.sh: playerdocs.py failed" >&2; exit 1; }
cp "$T/docs/handbuch_de.html" "$T/docs/handbook_en.html" "$D/Docs/" && cp -r "$T/docs/img" "$D/Docs/img" || exit 1
"$T/tools/mkpdf.sh" "$D/Docs" >/dev/null || { echo "dist.sh: mkpdf.sh failed (PDF handbooks)" >&2; exit 1; }
cp "$T/START_HERE.txt" "$T/LICENSE" "$D/" || exit 1
case "$V" in
  *-*) IMG="thehum_v$V.win" ;;
  *)     IMG="thehum.win" ;;
esac
cp "$IMGSRC" "$T/dist/$IMG" || exit 1
(cd "$T/dist" && python3 -m zipfile -c "$N.zip" "$N") || { echo "dist.sh: the zip failed" >&2; exit 1; }
python3 -m zipfile -t "$T/dist/$N.zip" >/dev/null || { echo "dist.sh: the zip is damaged" >&2; exit 1; }
echo "dist.sh: dist/$N.zip ($(du -k "$T/dist/$N.zip" | cut -f1) KB), dist/$IMG"
