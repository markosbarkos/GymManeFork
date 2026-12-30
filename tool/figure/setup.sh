#!/bin/sh
# Gets the drawing tool ready: the small C helpers and the viewer.
# Needs Python 3.11 or newer, a C compiler and the Dart SDK (it comes with Flutter).
set -e
cd "$(dirname "$0")"
python3 -m pip install -r requirements.txt
for f in c/*.c; do
  ${CC:-cc} -O3 -shared -fPIC "$f" -o "${f%.c}.so" -lm
done
D=$(mktemp -d)
cp ../../lib/figure/figure_data.dart ../../lib/figure/figure_engine.dart "$D/"
sed "s#package:gymmane/figure/##" view/render.dart > "$D/render.dart"
HERE=$(pwd)
(cd "$D" && ${DART:-dart} compile exe render.dart -o "$HERE/view/render")
rm -r "$D"
echo "Ready. Try: python3 make.py push-up"
