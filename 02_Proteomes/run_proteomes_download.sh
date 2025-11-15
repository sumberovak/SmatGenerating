#!/bin/bash

run_proteomes_download() {

    WORKDIR="$1"
    INPUT_FILE="$2"
    PERL_SCRIPT="$3"

    mkdir -p "$WORKDIR"
    cd "$WORKDIR" || exit 1

    CURRENT_LIST="current_ids.txt"
    cp "$INPUT_FILE" "$CURRENT_LIST"

    ROUND=1
    while true; do

        # Running a Perl script over CURRENT_LIST
        perl "$PERL_SCRIPT" "$CURRENT_LIST"

        # Checking downloaded files
        REMOVED="removed_ids.txt"
        MISSING="missing_ids.txt"

        > "$REMOVED"
        > "$MISSING"

        # Deleting empty FASTA files
        for file in "$WORKDIR"/*.fasta; do
            if [ ! -s "$file" ]; then
                id=$(basename "$file" .fasta | sed 's/output\.//')
                if [[ $id =~ ^[0-9]+$ ]]; then
                    echo "$id" >> "$REMOVED"
                fi
                rm "$file"
            fi
        done

        # Identify successfully downloaded IDs
        ls "$WORKDIR"/*.fasta 2>/dev/null | \
            sed 's:.*/output\.::; s:\.fasta$::' | \
            sort -u > existing_ids.txt

        # Compare with current list to find missing IDs
        sort -u "$CURRENT_LIST" > sorted_ids.txt
        comm -23 sorted_ids.txt existing_ids.txt > "$MISSING"
        rm existing_ids.txt sorted_ids.txt

        # Stop if all IDs were retrieved
        if [ ! -s "$MISSING" ]; then
            break
        fi

        # Retry only the missing IDs
        cp "$MISSING" "$CURRENT_LIST"

        ROUND=$((ROUND + 1))
        sleep 1
    done
}
