# SPDX-License-Identifier: MIT
# © 2025 HES-SO / HEG Geneva / Deep Mining Lab / FairOnChain / Open Price ETH

#!/usr/bin/env bash

# Description: Met à jour les données de Chainlink et d'Uniswap et concatène aux données existantes
# Usage: bash update.sh
# Pour les droits d'exécution: chmod +x update.sh

# Options de sécurité bash
set -euo pipefail

# Détecter le répertoire du script et définir le répertoire projet
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "$PROJECT_DIR"

# Créer le répertoire pour les logs
LOG_DIR="$PROJECT_DIR/logs"
mkdir -p "$LOG_DIR"
# Nom du fichier de log avec timestamp
LOG_FILE="$LOG_DIR/update_$(date +"%Y%m%d_%H%M%S").log"

# Nettoyage des logs de plus de 30 jours
find "$LOG_DIR" -name "*.log" -mtime +30 -delete && echo "[INFO] Anciens logs (>30j) supprimés." || true

echo "=== Démarrage du script update.sh ($(date)) ===" | tee -a "$LOG_FILE"
# Rediriger stdout et stderr vers le fichier de log (tout en conservant l'affichage)
exec > >(awk '{ print strftime("%Y-%m-%d %H:%M:%S"), "-", $0; fflush(); }' | tee -a "$LOG_FILE") 2>&1

concat_with_header_sync() {
  local last="$1" data="$2" ts_col="${3:-1}"
  if [[ ! -f "$last" ]]; then
    echo "[WARNING] $last non trouvé, aucune concaténation effectuée."
    return
  fi
  local last_hdr data_hdr
  last_hdr=$(head -1 "$last")
  data_hdr=$(head -1 "$data")
  if [[ "$last_hdr" != "$data_hdr" ]]; then
    echo "[WARNING] Schema mismatch détecté pour $(basename "$data") — mise à jour du header"
    sed -i "1s|.*|${last_hdr}|" "$data"
  fi
  local last_ts
  last_ts=$(tail -n 1 "$data" | cut -d',' -f"$ts_col")
  echo "[INFO] Concaténation de $last dans $data (depuis $last_ts)"
  if [[ -z "$last_ts" ]] || [[ "$last_ts" == "timestamp" ]] || [[ "$last_ts" == "round_updated_at_utc" ]]; then
    tail -n +2 "$last" >> "$data"
  else
    awk -F',' -v ts="$last_ts" -v col="$ts_col" 'NR>1 && $(col) > ts' "$last" >> "$data"
  fi
  rm "$last"
}

# Lance 'cryo logs' pour un fichier. Si l'extraction échoue, le signale dans le log sans arrêter le script.
ECHECS_CRYO=()
lancer_cryo() {
  local fichier code=0 repere rapport blocs message
  fichier=$(basename "$1")
  shift
  repere=$(mktemp)
  cryo logs "$@" || code=$?
  if [[ $code -ne 0 ]]; then
    # Le rapport que cryo vient d'écrire liste les lots de blocs perdus (pas de rapport s'il s'est arrêté avant la fin)
    rapport=$(find "$OUTPUT_DIR/.cryo/reports" -name '2*.json' -newer "$repere" 2>/dev/null | head -n 1) || true
    blocs=$(grep -o '"errored_paths":\[[^]]*\]' "$rapport" 2>/dev/null | grep -oE '[0-9]+_to_[0-9]+' | sort -n | sed 's/_to_/-/' | paste -sd' ') || true
    if [[ -n "$blocs" ]]; then
      message="$fichier : blocs non récupérés : $blocs"
    else
      message="$fichier : cryo s'est arrêté avant la fin (code $code)"
    fi
    ECHECS_CRYO+=("$message")
    echo "[ERROR] Échec d'extraction $message. Le script continue, des données risquent de manquer dans le CSV." >&2
  fi
  rm -f "$repere"
}

# Rappelle les échecs d'extraction à la fin du log, même si le script s'arrête avant la fin
bilan_echecs_cryo() {
  if [[ ${#ECHECS_CRYO[@]} -gt 0 ]]; then
    echo "[ERROR] Bilan : ${#ECHECS_CRYO[@]} échec(s) d'extraction pendant ce passage" >&2
    printf "[ERROR]   - %s\n" "${ECHECS_CRYO[@]}" >&2
  fi
}
trap bilan_echecs_cryo EXIT

# Chemins absolus
DATA_FILE_UNISWAP="$PROJECT_DIR/data/eth_usdc_uniswap_v3_005.csv"
DATA_FILE_CHAINLINK="$PROJECT_DIR/data/chainlink_eth_usd.csv"
OUTPUT_DIR="$PROJECT_DIR/data/output"
LAST_FILE_UNISWAP="$PROJECT_DIR/data/eth_usdc_uniswap_v3_005_last.csv"
LAST_FILE_CHAINLINK="$PROJECT_DIR/data/chainlink_eth_usd_last.csv"

# Nettoyage préventif en cas de crash lors d'un run précédent
echo "[INFO] Nettoyage préventif de $OUTPUT_DIR..."
rm -rf "$OUTPUT_DIR"/* || true

# Afficher info RPC
if [[ -z "$RPC" ]]; then
  echo "WARNING: La variable RPC n'est pas définie." >&2
else
  echo "INFO: Utilisation de RPC=$RPC"
fi

# 1. Vérifier l'existence du CSV Uniswap & du CSV Chainlink 
if [[ ! -f "$DATA_FILE_UNISWAP" ]]; then
  echo "[ERROR] Fichier $DATA_FILE_UNISWAP introuvable." >&2
  exit 1
fi
echo "[INFO] Fichier de données: $DATA_FILE_UNISWAP"

if [[ ! -f "$DATA_FILE_CHAINLINK" ]]; then
  echo "[ERROR] Fichier $DATA_FILE_CHAINLINK introuvable." >&2
  exit 1
fi
echo "[INFO] Fichier de données: $DATA_FILE_CHAINLINK"

# 2. Récupérer et ajouter +1 seconde à la date de dernière modif des CSVs

# Extraire le champ "timestamp" de la dernière ligne des CSVs
last_iso_uniswap=$(tail -n 1 "$DATA_FILE_UNISWAP" | cut -d',' -f1)
if [[ "$last_iso_uniswap" == "timestamp" ]] || [[ -z "$last_iso_uniswap" ]]; then
  start_ts_uniswap=1546300800
  echo "[INFO] CSV Uniswap vide, démarrage depuis la date par défaut."
else
  start_ts_uniswap=$(( $(date -d "$last_iso_uniswap" +"%s") + 1 ))
fi

last_iso_chainlink=$(tail -n 1 "$DATA_FILE_CHAINLINK" | cut -d',' -f4)
if [[ "$last_iso_chainlink" == "round_updated_at_utc" ]] || [[ -z "$last_iso_chainlink" ]]; then
  start_ts_chainlink=1546300800
  echo "[INFO] CSV Chainlink vide, démarrage depuis la date par défaut."
else
  start_ts_chainlink=$(( $(date -d "$last_iso_chainlink" +"%s") + 1 ))
fi

echo "[INFO] Timestamp de démarrage pour Uniswap (dernière date +1s) : $start_ts_uniswap"
echo "[INFO] Timestamp de démarrage pour Chainlink (dernière date +1s) : $start_ts_chainlink"

# 3. Lancer cryo logs avec timestamp
echo "[INFO] Lancement de 'cryo logs'..."

echo "$PROJECT_DIR"

lancer_cryo "$DATA_FILE_UNISWAP" \
  --address 0x88e6A0c2dDD26FEEb64F039a2c41296FcB3f5640 \
  --rpc $RPC \
  --output-dir $PROJECT_DIR/data/output \
  --csv \
  --timestamps ${start_ts_uniswap}:

echo "[INFO] 'cryo logs' terminé"

# 4. Exécuter le traitement pour traiter les logs d'Uniswap

echo "[INFO] Vérification de la présence d'au moins un CSV dans $OUTPUT_DIR..."
if ! ls "$OUTPUT_DIR"/*.csv >/dev/null 2>&1; then
  echo "[ERROR] Aucun fichier CSV trouvé dans $OUTPUT_DIR. Impossible de lancer eth_usdc_uniswap_v3_005.py." >&2
  exit 1
fi

echo "[INFO] Lancement de eth_usdc_uniswap_v3_005.py..."
if ! python3 "$PROJECT_DIR/scripts/eth_usdc_uniswap_v3_005.py"; then
  echo "[ERROR] Échec de l’exécution de eth_usdc_uniswap_v3_005.py." >&2
  if ! rm -rf "$OUTPUT_DIR"/*; then
      echo "[WARNING] Impossible de supprimer le contenu de $OUTPUT_DIR." >&2
  fi
  exit 1
fi
echo "[INFO] Traitement Uniswap terminé"


# 5. Exécuter le traitement pour récupérer les prix de Chainlink
echo "[INFO] Lancement de chainlink_eth_usd.py..."
if ! python3 "$PROJECT_DIR/scripts/chainlink_eth_usd.py" --debut "$start_ts_chainlink"; then
  echo "[ERROR] Échec de l’exécution de chainlink_eth_usd.py." >&2
  if [[ -f "$LAST_FILE_CHAINLINK" ]]; then
    echo "[INFO] Suppression du fichier potentiellement corrompu : $LAST_FILE_CHAINLINK"
    if ! rm "$LAST_FILE_CHAINLINK"; then
      echo "[WARNING] Impossible de supprimer $LAST_FILE_CHAINLINK." >&2
    fi
  fi
  exit 1
fi
echo "[INFO] Traitement Chainlink terminé"

# 6. Nettoyer le contenu de data/output
echo "[INFO] Suppression du contenu de $OUTPUT_DIR"
# rm -rf "$OUTPUT_DIR"/*

if ! rm -rf "$OUTPUT_DIR"/*; then
      echo "[WARNING] Impossible de supprimer le contenu de $OUTPUT_DIR." >&2
fi


# 7. Concaténation
python3 "$PROJECT_DIR/scripts/dedup_concat.py" "$LAST_FILE_UNISWAP" "$DATA_FILE_UNISWAP" \
  || echo "[WARNING] Échec dedup_concat pour $(basename $DATA_FILE_UNISWAP)" >&2
concat_with_header_sync "$LAST_FILE_CHAINLINK" "$DATA_FILE_CHAINLINK" 4

# 9. Pools supplémentaires

# weth_usdc_uniswap_v2_03
echo "[INFO] --- Traitement weth_usdc_uniswap_v2_03 ---"
DATA_FILE_POOL="$PROJECT_DIR/data/weth_usdc_uniswap_v2_03.csv"
LAST_FILE_POOL="$PROJECT_DIR/data/weth_usdc_uniswap_v2_03_last.csv"
last_iso_pool=$(tail -n 1 "$DATA_FILE_POOL" | cut -d',' -f1)
if [[ "$last_iso_pool" == "timestamp" ]] || [[ -z "$last_iso_pool" ]]; then
  start_ts_pool=1546300800
  echo "[INFO] CSV weth_usdc_v2 vide, démarrage depuis la date par défaut."
else
  start_ts_pool=$(( $(date -d "$last_iso_pool" +"%s") + 1 ))
fi
echo "[INFO] Timestamp weth_usdc_v2 : $start_ts_pool"
lancer_cryo "$DATA_FILE_POOL" --address 0xb4e16d0168e52d35CaCD2c6185b44281Ec28C9Dc --rpc $RPC --output-dir "$OUTPUT_DIR" --csv --timestamps ${start_ts_pool}:
if ls "$OUTPUT_DIR"/*.csv >/dev/null 2>&1; then
  python3 "$PROJECT_DIR/scripts/weth_usdc_uniswap_v2_03.py" || echo "[WARNING] Échec weth_usdc_uniswap_v2_03.py"
else
  echo "[WARNING] Aucun CSV cryo pour weth_usdc_v2, aucun traitement."
fi
rm -rf "$OUTPUT_DIR"/* || true
python3 "$PROJECT_DIR/scripts/dedup_concat.py" "$LAST_FILE_POOL" "$DATA_FILE_POOL" \
  || echo "[WARNING] Échec dedup_concat pour $(basename $DATA_FILE_POOL)" >&2

# weth_usdt_uniswap_v2_03
echo "[INFO] --- Traitement weth_usdt_uniswap_v2_03 ---"
DATA_FILE_POOL="$PROJECT_DIR/data/weth_usdt_uniswap_v2_03.csv"
LAST_FILE_POOL="$PROJECT_DIR/data/weth_usdt_uniswap_v2_03_last.csv"
last_iso_pool=$(tail -n 1 "$DATA_FILE_POOL" | cut -d',' -f1)
if [[ "$last_iso_pool" == "timestamp" ]] || [[ -z "$last_iso_pool" ]]; then
  start_ts_pool=1546300800
  echo "[INFO] CSV weth_usdt_v2 vide, démarrage depuis la date par défaut."
else
  start_ts_pool=$(( $(date -d "$last_iso_pool" +"%s") + 1 ))
fi
echo "[INFO] Timestamp weth_usdt_v2 : $start_ts_pool"
lancer_cryo "$DATA_FILE_POOL" --address 0x0d4a11d5EEaaC28EC3F61d100dAF4d40471f1852 --rpc $RPC --output-dir "$OUTPUT_DIR" --csv --timestamps ${start_ts_pool}:
if ls "$OUTPUT_DIR"/*.csv >/dev/null 2>&1; then
  python3 "$PROJECT_DIR/scripts/weth_usdt_uniswap_v2_03.py" || echo "[WARNING] Échec weth_usdt_uniswap_v2_03.py"
else
  echo "[WARNING] Aucun CSV cryo pour weth_usdt_v2, aucun traitement."
fi
rm -rf "$OUTPUT_DIR"/* || true
python3 "$PROJECT_DIR/scripts/dedup_concat.py" "$LAST_FILE_POOL" "$DATA_FILE_POOL" \
  || echo "[WARNING] Échec dedup_concat pour $(basename $DATA_FILE_POOL)" >&2

# crvusd_weth_curve
echo "[INFO] --- Traitement crvusd_weth_curve ---"
DATA_FILE_POOL="$PROJECT_DIR/data/crvusd_weth_curve.csv"
LAST_FILE_POOL="$PROJECT_DIR/data/crvusd_weth_curve_last.csv"
last_iso_pool=$(tail -n 1 "$DATA_FILE_POOL" | cut -d',' -f1)
if [[ "$last_iso_pool" == "timestamp" ]] || [[ -z "$last_iso_pool" ]]; then
  # Le pool n'existe que depuis le bloc 24183683 (2026-01-07 15:25:11 UTC) : inutile de scanner depuis 2019
  start_ts_pool=1767799511
  echo "[INFO] CSV crvusd_weth_curve vide, démarrage au déploiement du pool (2026-01-07)."
else
  start_ts_pool=$(( $(date -d "$last_iso_pool" +"%s") + 1 ))
fi
echo "[INFO] Timestamp crvusd_weth_curve : $start_ts_pool"
lancer_cryo "$DATA_FILE_POOL" --address 0x6e5492f8Ea2370844eE098a56dD88e1717E4A9C2 --rpc $RPC --output-dir "$OUTPUT_DIR" --csv --timestamps ${start_ts_pool}:
if ls "$OUTPUT_DIR"/*.csv >/dev/null 2>&1; then
  python3 "$PROJECT_DIR/scripts/crvusd_weth_curve.py" || echo "[WARNING] Échec crvusd_weth_curve.py"
else
  echo "[WARNING] Aucun CSV cryo pour crvusd_weth_curve, aucun traitement."
fi
rm -rf "$OUTPUT_DIR"/* || true
python3 "$PROJECT_DIR/scripts/dedup_concat.py" "$LAST_FILE_POOL" "$DATA_FILE_POOL" \
  || echo "[WARNING] Échec dedup_concat pour $(basename $DATA_FILE_POOL)" >&2

# 10. MAJ du README
echo "[INFO] Lancement de generate_readme.py..."
if ! python3 "$PROJECT_DIR/scripts/generate_readme.py"; then 
  echo "[WARNING] Impossible de mettre à jour le README !" >&2
fi

echo "[INFO] Generate_readme terminé"

# 11. SCP dans Filebrowser des data

MAX=5
SCP_OK=false
for i in $(seq 1 $MAX); do
  echo "[INFO] Tentative #$i..."
  if scp data/{chainlink_eth_usd.csv,eth_usdc_uniswap_v3_005.csv,weth_usdc_uniswap_v2_03.csv,weth_usdt_uniswap_v2_03.csv,crvusd_weth_curve.csv} debian@extract.lan.text-analytics.ch:/data/ethereum/prices; then
    SCP_OK=true
    break
  fi
  echo "[WARNING] Échec SCP (code : $?). Nouvelle tentative dans 3s." >&2
  sleep 3
done

if $SCP_OK; then
  echo "[INFO] Transfert réussi à la tentative #$i."
else
  echo "[ERROR] Impossible de transférer après $MAX tentatives." >&2
  exit 1
fi


# 12. Commit & Push du README mis-à-jour sur Github

git add README.md
git commit -m "Update data" || echo "[WARNING] Rien à committer ou échec du commit."
git pull --rebase origin main || echo "[WARNING] git pull --rebase avant push a échoué."
git push origin main || echo "[WARNING] git push échoué (clé SSH ?). Données mises à jour localement."

# Fin du script
sleep 3
echo "=== Fin du script ==="