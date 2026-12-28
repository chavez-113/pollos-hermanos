#!/usr/bin/env bash
# Compila el APK con la URL del Apps Script de config/<nombre>.json
# Uso: ./compilar.sh lider   (dashboard del líder)
#      ./compilar.sh mio     (tu propia hoja, cuando tengas la URL)
set -euo pipefail
cd "$(dirname "$0")"
nombre="${1:-lider}"
flutter build apk --release --dart-define-from-file="config/$nombre.json"
mkdir -p ../apk
cp build/app/outputs/flutter-apk/app-release.apk "../apk/pollos-hermanos-$nombre.apk"
echo "Listo: $(cd ../apk && pwd)/pollos-hermanos-$nombre.apk"
