#!/bin/bash

if [ $# -eq 0 ]; then
    echo "Usage: $0 <directory>"
    exit 1
fi

dir="$1"

[ ! -d "$dir" ] && echo "ERR: $dir is not a directory" && exit 1

for file in "$dir"/*.c; do
    [ ! -f "$file" ] && continue

    awk '
    BEGIN { 
        in_ml_comment = 0
    }
    
    {        
        line = $0
        
        if (in_ml_comment) {
            if (match(line, /\*\//)) {
                end_pos = RSTART + 1
                comment_part = substr(line, 1, end_pos)
                after_comment = substr(line, end_pos + 1)
                
                gsub(/GPLv1/, "GPLv2", comment_part)
                line = comment_part after_comment
                in_ml_comment = 0
            } else {
                gsub(/GPLv1/, "GPLv2", line)
            }
            
            print line
            next
        }
        
        temp_line = line
        offset = 0
        result = ""
        processed = 0
        
        while (match(temp_line, /\/\*/)) {
            ml_pos = RSTART
            
            check_before = substr(line, 1, offset + ml_pos - 1)
            quote_count = 0
            i = 1
            while (i <= length(check_before)) {
                c = substr(check_before, i, 1)
                if (c == "\"" && (i == 1 || substr(check_before, i-1, 1) != "\\")) {
                    quote_count++
                }
                i++
            }
            
            if (quote_count % 2 == 0) {
                result = result substr(temp_line, 1, ml_pos - 1)
                
                rest_after_start = substr(temp_line, ml_pos + 2)
                if (match(rest_after_start, /\*\//)) {
                    end_in_rest = RSTART - 1
                    comment_content = substr(rest_after_start, 1, end_in_rest)
                    gsub(/GPLv1/, "GPLv2", comment_content)
                    
                    result = result "/*" comment_content "*/"
                    
                    offset = offset + ml_pos + 1 + end_in_rest + 2
                    temp_line = substr(line, offset + 1)
                    processed = 1
                } else {
                    in_ml_comment = 1
                    comment_content = substr(temp_line, ml_pos + 2)
                    gsub(/GPLv1/, "GPLv2", comment_content)
                    result = result "/*" comment_content
                    processed = 1
                    break
                }
            } else {
                result = result substr(temp_line, 1, ml_pos + 1)
                offset = offset + ml_pos + 1
                temp_line = substr(line, offset + 1)
            }
        }
        
        if (processed) {
            line = result temp_line
        }
        
        if (in_ml_comment && processed) {
            line = result
        }
        
        temp_line = line
        offset = 0
        found_comment = 0
        
        while (match(temp_line, /\/\//)) {
            pos = offset + RSTART
            
            before = substr(line, 1, pos - 1)
            quote_count = 0
            i = 1
            while (i <= length(before)) {
                c = substr(before, i, 1)
                if (c == "\"" && (i == 1 || substr(before, i-1, 1) != "\\")) {
                    quote_count++
                }
                i++
            }
            
            if (quote_count % 2 == 0) {
                before = substr(line, 1, pos - 1)
                comment_part = substr(line, pos)
                gsub(/GPLv1/, "GPLv2", comment_part)
                line = before comment_part
                found_comment = 1
                break
            }
            
            offset = pos + 1
            temp_line = substr(line, offset + 1)
        }
        
        print line
    }
    ' "$file" > "$file.tmp"
    
    printf "%s" "$(cat "$file.tmp")" > "$file"
    rm "$file.tmp"
done