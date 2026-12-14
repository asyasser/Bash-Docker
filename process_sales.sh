#!/bin/bash
TODAY=$(date +%F)
LOG="Log/run_$TODAY.log"
ID=0

# make these dirs input result archive errors trash logs
# create report.csv inside results (check)
mkdir -p input result archive errors trash logs
[ -s result/report.csv ] || echo "id,date,city,sum" > result/report.csv

log (){
    echo "$1" || tee -a "$LOG"
}

log "[$(date +%H:%M)] INFO: job started"

#junk first
for f in input/*.tmp; do
    [ -e "$f" ] || continue
    mv "$f" trash/
    log "[$(date +%H:%M)] INFO: moved $(basename "$f") to trash/"
done

process_file() {
    # takes the file as arg, check if "price_unit" exists
    # extract city name, calculate sum, increase the ID, write to the report.csv
    # move to the archive, log the sales sum, log the file is archived
    # else mv it to the error and log it
    local file="$1"
    local name
    name=$(basename "$file")
    log "[$(date +%H:%M)] INFO: reading input/$name"

    if head -1 "$file" | grep -q "unit_price"; then
        local city sum error
        city=$(awk -F',' 'NR==2 {print $5}' "$file")
        sum=$(awk -F',' 'NR>1 {total += $3*$4} END {printf "%.2f", total}' "$file")
        ID=$((ID + 1))
        echo "$ID,$TODAY,$city,$sum" >> result/report.csv
        mv "$file" "archive/$(basename "$file" .csv)_$TODAY.csv"
        log "[$(date +%H:%M)] INFO: sales sum $sum"
        log "[$(date +%H:%M)] INFO: archived as $(basename "$file" .csv)_$TODAY.csv"
    else
        error=$(awk -F',' 'NR==1 {print $4}' "$file")
        mv "$file" errors/
        log "[$(date +%H:%M)] ERROR: mismatch column name 'unit_price' != $error in $name" 
    fi
}

for f in input/*.csv; do
    [ -e "$f" ] || continue
    process_file "$f"
done

log "[$(date +%H:%M)] INFO: Job finished"