#!/usr/bin/env bash
# Télécharge 3 sonneries libres de droit dans assets/sounds/
# Licence : Mixkit Free License (usage commercial autorisé)
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOUNDS_DIR="$(cd "$SCRIPT_DIR/../assets/sounds" && pwd)"
mkdir -p "$SOUNDS_DIR"
cd "$SOUNDS_DIR"

echo "Téléchargement des sonneries dans $SOUNDS_DIR ..."

# Mixkit Free Sound Effects - URLs directes CDN (licence gratuite)
MORNING_URL="https://assets.mixkit.co/active_storage/sfx/2560-alarm-clock-beeps.mp3"
PIANO_URL="https://assets.mixkit.co/active_storage/sfx/2570-simple-piano-melody.mp3"
NATURE_URL="https://assets.mixkit.co/active_storage/sfx/2580-birds-chirping-in-the-morning.mp3"

# User-Agent type navigateur pour éviter 403 sur certains CDN
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
download() {
  local url="$1"
  local out="$2"
  if command -v curl &>/dev/null; then
    curl -fLsS -A "$UA" -o "$out" "$url" && echo "  OK $out" || return 1
  elif command -v wget &>/dev/null; then
    wget -q -U "$UA" -O "$out" "$url" && echo "  OK $out" || return 1
  else
    echo "  Erreur: installez curl ou wget"
    return 1
  fi
}

ok=0
download "$MORNING_URL" "morning.mp3" && ok=$((ok+1))
download "$PIANO_URL" "piano.mp3" && ok=$((ok+1))
download "$NATURE_URL" "nature.mp3" && ok=$((ok+1))

if [ "$ok" -eq 3 ]; then
  echo "Les 3 sonneries ont été installées."
else
  echo "Certains téléchargements ont échoué. Vous pouvez ajouter manuellement morning.mp3, piano.mp3 et nature.mp3 dans assets/sounds/ (voir assets/sounds/README.md)."
  exit 1
fi
