#!/usr/bin/env bash
# Download the two raw datasets that are new for this project.
#   1. NOAA Storm Events "details" files, 1996-2023 (latest version of each year)
#   2. NOAA nClimGrid-Daily county averages (EpiNOAA), 1981-2023, monthly parquet files
# Re-running skips files that are already complete.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SE="$ROOT/data/raw/stormevents"
EP="$ROOT/data/raw/epinoaa_cty"
LOG="$ROOT/data/raw/_download_log.txt"
mkdir -p "$SE" "$EP"
: > "$LOG"

fetch() {  # fetch URL DEST ; writes to DEST.part first so a broken download is never mistaken for a file
  local url="$1" dest="$2"
  [ -s "$dest" ] && return 0
  if curl -sf --retry 4 --retry-delay 5 -m 900 -o "$dest.part" "$url"; then
    mv "$dest.part" "$dest"
  else
    rm -f "$dest.part"; echo "FAILED $url" >> "$LOG"; return 1
  fi
}
export -f fetch; export LOG

# ---- 1. Storm Events ---------------------------------------------------------
SE_URL="https://www.ncei.noaa.gov/pub/data/swdi/stormevents/csvfiles/"
curl -sf -m 120 "$SE_URL" \
  | grep -o 'StormEvents_details-ftp_v1\.0_d[0-9]\{4\}_c[0-9]\{8\}\.csv\.gz' | sort -u \
  | sed 's/.*_d\([0-9]\{4\}\)_c.*/\1 &/' \
  | awk '$1>=1996 && $1<=2023 {last[$1]=$2} END {for (y in last) print last[y]}' | sort > "$SE/_filelist.txt"
echo "Storm Events files to get: $(wc -l < "$SE/_filelist.txt")" >> "$LOG"
while read -r f; do fetch "$SE_URL$f" "$SE/$f"; done < "$SE/_filelist.txt"

# ---- 2. EpiNOAA county daily -------------------------------------------------
S3="https://noaa-nclimgrid-daily-pds.s3.amazonaws.com"
: > "$EP/_keys.txt"
for y in $(seq 1981 2023); do
  curl -sf -m 120 "$S3/?list-type=2&prefix=EpiNOAA/v1-0-0/parquet/cty/YEAR=$y/" \
    | grep -o '<Key>[^<]*\.parquet</Key>' | sed 's/<Key>//; s/<\/Key>//' >> "$EP/_keys.txt"
done
echo "EpiNOAA keys listed: $(wc -l < "$EP/_keys.txt")" >> "$LOG"
# local name: 201901-scaled.parquet (month + processing status)
# Only the S3 key goes through xargs: the project path contains spaces, which xargs would split.
fetch_epi() {
  local key="$1" ym st
  ym="$(basename "$key" .parquet)"
  st="$(echo "$key" | sed 's/.*STATUS=\([^/]*\)\/.*/\1/')"
  fetch "$S3/$key" "$EP/$ym-$st.parquet"
}
export -f fetch_epi; export S3 EP
xargs -P 8 -I{} bash -c 'fetch_epi "$1"' _ {} < "$EP/_keys.txt"

# ---- summary -----------------------------------------------------------------
{
  echo "Storm Events files on disk: $(ls "$SE"/*.csv.gz 2>/dev/null | wc -l)  ($(du -sh "$SE" | cut -f1))"
  echo "EpiNOAA files on disk:      $(ls "$EP"/*.parquet 2>/dev/null | wc -l)  ($(du -sh "$EP" | cut -f1))"
  echo "Failures: $(grep -c '^FAILED' "$LOG")"
  echo "DONE $(date '+%Y-%m-%d %H:%M')"
} >> "$LOG"
cat "$LOG"
