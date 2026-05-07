#!/bin/bash

run_proteomes_download() {
    # Required arguments
    local WORKDIR="$1"
    local INPUT_FILE="$2"
    local PERL_SCRIPT="$3"
    
    # Optional arguments
    local API_KEY="$4"
    local SOURCE="$5"
    local LEVEL="$6"

    # Prepare working environment
    mkdir -p "$WORKDIR"
    cp "$INPUT_FILE" "$WORKDIR/current_ids.txt"
    cd "$WORKDIR" || exit 1

    # Initialize round counter
    local ROUND=1
    
    #  Track unresolved count from previous round
    local PREV_MISSING=-1

    # Main retry loop
    while true; do
        echo "--- Round $ROUND ---"
        
        # Run Perl downloader on current ID list
        perl "$PERL_SCRIPT" "current_ids.txt" "$API_KEY" "$SOURCE" "$LEVEL"

        # Remove empty proteome files
        for file in proteome_*.faa; do
            [ -e "$file" ] || continue
            if [ ! -s "$file" ]; then
                rm "$file"
            fi
        done

        # Build list of successfully downloaded IDs
        ls proteome_*.faa 2>/dev/null | sed 's/proteome_//; s/\.faa//' | sort -u > existing_ids.txt

        # Compare requested IDs vs downloaded IDs
        sort -u current_ids.txt > sorted_ids.txt
        comm -23 sorted_ids.txt existing_ids.txt > missing_ids.txt

        # If no missing IDs remain, stop
        if [ ! -s missing_ids.txt ]; then
            echo "All requested proteomes are downloaded."
            rm -f sorted_ids.txt existing_ids.txt current_ids.txt missing_ids.txt
            break
        fi

        # Count unresolved IDs this round
        CURRENT_MISSING=$(wc -l < missing_ids.txt)

        # Stop if no progress was made
        if [ "$CURRENT_MISSING" -eq "$PREV_MISSING" ]; then
            echo "No progress detected. The following proteome IDs may be unavailable or invalid:"
            cat missing_ids.txt > unresolved_ids.txt
            cat unresolved_ids.txt
            echo "Unresolved IDs were saved to: $WORKDIR/unresolved_ids.txt"
            rm -f sorted_ids.txt existing_ids.txt current_ids.txt missing_ids.txt
            break
        fi

        # Update missing count for next round
        PREV_MISSING=$CURRENT_MISSING

        # Retry only unresolved IDs
        mv missing_ids.txt current_ids.txt
        ROUND=$((ROUND + 1))

        echo "Remaining IDs: $(wc -l < current_ids.txt). Retrying..."
        
        # Pause before next round
        sleep 2
    done
}
