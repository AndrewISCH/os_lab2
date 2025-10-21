#!/bin/bash

script_path="replace_license.sh"

if [ ! -f "${script_path}" ]; then
    echo -e "ERR: Script ${script_path} not found"
    exit 1
fi

chmod +x "${script_path}"

if [ ! -d "testcases" ]; then
    echo -e "ERR: directory testcases/ not found"
    exit 1
fi

total_cases=0
passed_cases=0
failed_cases=0

run_test_case() {
    local case_dir=$1
    
    total_cases=$((total_cases + 1))
    
    local temp_dir="$case_dir/temp_test"
    rm -rf "$temp_dir"
    cp -r "$case_dir/input" "$temp_dir"
    
    /bin/bash "./${script_path}" "$temp_dir" 2>&1 1>/dev/null
    
    if [ $? -ne 0 ]; then
        echo -e "ERR ${case_dir}: EXECUTION FAILURE"
        failed_cases=$((failed_cases + 1))
        rm -rf "$temp_dir"
        return
    fi
    
    successful=true
    for output_file in "$temp_dir"/*.c; do
        [ ! -f "$output_file" ] && continue
        
        filename=$(basename "$output_file")
        expected_file="$case_dir/expected/$filename"
        
        if [ ! -f "$expected_file" ]; then
            echo -e "ERR ${case_dir}: EXECUTION FAILURE"
            successful=false
            continue
        fi
        
        if ! diff --strip-trailing-cr -q "$output_file" "$expected_file" > /dev/null 2>&1; then
            echo -e "ERR ${case_dir}: File $filename differs"
            diff --strip-trailing-cr --color=always "$expected_file" "$output_file"
            successful=false
        fi
    done
    
    if $successful; then
        passed_cases=$((passed_cases + 1))
    else
        failed_cases=$((failed_cases + 1))
    fi

    rm -rf "$temp_dir"
}

for case_dir in testcases/case*; do
    echo "running ${case_dir}"
    if [ -d "$case_dir" ]; then
        run_test_case "$case_dir"
    fi
done

echo "total: $total_cases"
echo "passed: $passed_cases"
echo "failed: $failed_cases"

if [ $failed_cases -eq 0 ]; then
    exit 0
else
    exit 1
fi