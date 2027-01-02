#!/usr/bin/env bash
# Re-firma y reinstala automáticamente apps iOS compiladas con cuenta Apple gratuita
# (límite de 7 días) por Wi-Fi o USB, usando Xcode (-allowProvisioningUpdates) y devicectl.
#
# Apps soportadas:
#   - Trivo (por defecto: ~/Trivo/mobile)
#   - HHub  (por defecto: ~/HHub, configurable con HHUB_DIR)
#
# Uso manual:
#   bash ~/Trivo/scripts/resign-ios.sh
#
# Variables opcionales:
#   DEVICE_ID   ID/UDID del iPhone (si está vacío, intenta detectarlo automáticamente)
#   TRIVO_DIR   Ruta al proyecto Flutter de Trivo (default: $HOME/Trivo/mobile)
#   HHUB_DIR    Ruta al proyecto HHub (Flutter o Xcode; default: $HOME/HHub)

set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:${HOME}/flutter/bin:${PATH}"

TRIVO_DIR="${TRIVO_DIR:-$HOME/Trivo/mobile}"
HHUB_DIR="${HHUB_DIR:-$HOME/HHub}"
DEVICE_ID="${DEVICE_ID:-}"
LOG_FILE="${HOME}/Library/Logs/resign-ios.log"
mkdir -p "$(dirname "$LOG_FILE")"

log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG_FILE"
}

notify() {
  local title="$1"
  local msg="$2"
  osascript -e "display notification \"${msg}\" with title \"${title}\"" >/dev/null 2>&1 || true
}

find_iphone_id() {
  if [[ -n "$DEVICE_ID" ]]; then
    echo "$DEVICE_ID"
    return 0
  fi

  # Busca el primer iPhone físico disponible/emparejado en xcrun devicectl
  xcrun devicectl list devices 2>/dev/null \
    | awk '/iPhone/ && /(available|connected|paired)/ {for (i=1;i<=NF;i++) if ($i ~ /^[0-9A-Fa-f-]{8,}$/) {print $i; exit}}'
}

resign_flutter_app() {
  local name="$1"
  local dir="$2"
  local device_id="$3"

  if [[ ! -d "$dir" || ! -f "$dir/pubspec.yaml" ]]; then
    log "SALTADO: $name no encontrado en $dir"
    return 0
  fi

  log "=== Re-firmando $name (Flutter) en $dir ==="
  (
    cd "$dir"
    flutter pub get >>"$LOG_FILE" 2>&1
    flutter build ios --release --no-codesign >>"$LOG_FILE" 2>&1
    xcodebuild \
      -workspace ios/Runner.xcworkspace \
      -scheme Runner \
      -configuration Release \
      -destination "id=${device_id}" \
      -allowProvisioningUpdates \
      build >>"$LOG_FILE" 2>&1

    local app_path
    app_path="$(xcodebuild \
      -workspace ios/Runner.xcworkspace \
      -scheme Runner \
      -configuration Release \
      -destination "id=${device_id}" \
      -showBuildSettings 2>/dev/null \
      | awk -F' = ' '/TARGET_BUILD_DIR/{dir=$2} /FULL_PRODUCT_NAME/{name=$2} END{if (dir && name) print dir "/" name}')"

    if [[ -n "$app_path" && -d "$app_path" ]]; then
      xcrun devicectl device install app --device "$device_id" "$app_path" >>"$LOG_FILE" 2>&1
      log "OK: $name reinstalada en $device_id"
    else
      log "ERROR: no se encontró .app compilado para $name"
      return 1
    fi
  )
}

resign_xcode_app() {
  local name="$1"
  local dir="$2"
  local device_id="$3"

  if [[ ! -d "$dir" ]]; then
    log "SALTADO: $name no encontrado en $dir"
    return 0
  fi

  # Si es un proyecto Flutter (por ejemplo HHub), usa el flujo Flutter
  if [[ -f "$dir/pubspec.yaml" ]]; then
    resign_flutter_app "$name" "$dir" "$device_id"
    return $?
  fi
  if [[ -f "$dir/mobile/pubspec.yaml" ]]; then
    resign_flutter_app "$name" "$dir/mobile" "$device_id"
    return $?
  fi

  local ws proj flag path scheme
  ws="$(find "$dir" -maxdepth 2 -name '*.xcworkspace' ! -path '*/.*' | head -n 1 || true)"
  proj="$(find "$dir" -maxdepth 2 -name '*.xcodeproj' ! -path '*/.*' | head -n 1 || true)"

  if [[ -n "$ws" ]]; then
    flag="-workspace"; path="$ws"
  elif [[ -n "$proj" ]]; then
    flag="-project"; path="$proj"
  else
    log "SALTADO: no se encontró .xcworkspace ni .xcodeproj en $dir"
    return 0
  fi

  scheme="$(xcodebuild "$flag" "$path" -list 2>/dev/null | awk '/Schemes:/{f=1;next} f && NF{print $1; exit}')"
  if [[ -z "$scheme" ]]; then
    log "ERROR: no se pudo detectar el scheme de $name"
    return 1
  fi

  log "=== Re-firmando $name (Xcode: $scheme) en $path ==="
  xcodebuild \
    "$flag" "$path" \
    -scheme "$scheme" \
    -configuration Release \
    -destination "id=${device_id}" \
    -allowProvisioningUpdates \
    build >>"$LOG_FILE" 2>&1

  local app_path
  app_path="$(xcodebuild \
    "$flag" "$path" \
    -scheme "$scheme" \
    -configuration Release \
    -destination "id=${device_id}" \
    -showBuildSettings 2>/dev/null \
    | awk -F' = ' '/TARGET_BUILD_DIR/{dir=$2} /FULL_PRODUCT_NAME/{name=$2} END{if (dir && name) print dir "/" name}')"

  if [[ -n "$app_path" && -d "$app_path" ]]; then
    xcrun devicectl device install app --device "$device_id" "$app_path" >>"$LOG_FILE" 2>&1
    log "OK: $name reinstalada en $device_id"
  else
    log "ERROR: no se encontró .app compilado para $name"
    return 1
  fi
}

log "Iniciando re-firma automática de apps iOS..."
target_id="$(find_iphone_id || true)"

if [[ -z "$target_id" ]]; then
  log "ERROR: no se detectó ningún iPhone emparejado/conectado. Conectalo por USB o asegurá que esté en la misma red Wi-Fi."
  notify "Re-firma iOS pendiente" "No se detectó tu iPhone. Conectalo por Wi-Fi o USB y reintentá."
  exit 1
fi

log "iPhone detectado: $target_id"
failures=0

resign_flutter_app "Trivo" "$TRIVO_DIR" "$target_id" || failures=$((failures + 1))
if [[ -d "$HHUB_DIR" ]]; then
  resign_xcode_app "HHub" "$HHUB_DIR" "$target_id" || failures=$((failures + 1))
fi

if [[ "$failures" -eq 0 ]]; then
  notify "Apps iOS renovadas" "Trivo (y HHub si existe) quedaron re-firmadas por 7 días."
  log "Proceso completado sin errores."
else
  notify "Re-firma iOS con errores" "Revisá ~/Library/Logs/resign-ios.log para ver el detalle."
  log "Proceso terminado con $failures error(es)."
  exit 1
fi
