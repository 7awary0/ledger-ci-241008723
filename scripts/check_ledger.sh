#!/usr/bin/env bash

failures=0
shopt -s nullglob

fail() {
    printf '[FAIL] %s\n' "$*" >&2
    ((failures += 1))
}

check_structure() {
    local directory
    for directory in batches scripts tests/sample_batches; do
        if [[ ! -d "$directory" ]]; then
            fail "Missing directory: $directory"
        fi
    done
    local required
    for required in scripts/generate_ledger.sh scripts/check_ledger.sh tests/expected_output.txt tests/sample_batches/sample.csv; do
        [[ -f "$required" ]] || fail "Missing file: $required"
    done
}

check_scripts() {
    local script first_line
    local scripts=(scripts/*.sh)
    if (( ${#scripts[@]} == 0 )); then
        fail "No Bash scripts found"
    fi
    for script in "${scripts[@]}"; do
        IFS= read -r first_line < "$script"
        case "$first_line" in
            '#!/usr/bin/env bash'|'#!/bin/bash') ;;
            *) fail "Incorrect shebang: $script" ;;
        esac
        [[ -x "$script" ]] || fail "Script is not executable: $script"
        bash -n "$script" || fail "Syntax error: $script"
    done
}

check_secrets() {
    local status
    grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/
    status=$?
    case "$status" in
        0) fail "Potential credential found" ;;
        1) ;;
        *) fail "Secret scanner could not complete" ;;
    esac
}

check_batches() {
    local path row tx_id category status amount extra line_no
    local files=(batches/*.csv)
    if (( ${#files[@]} == 0 )); then
        fail "No production batch files found"
    fi
    for path in "${files[@]}"; do
        if [[ ! -s "$path" ]]; then
            fail "Empty CSV: $path"
            continue
        fi
        line_no=0
        while IFS= read -r row || [[ -n "$row" ]]; do
            ((line_no += 1))
            IFS=, read -r tx_id category status amount extra <<< "$row"
            if [[ ! "$row" =~ ^[^,]+,[^,]+,[^,]+,[^,]+$ || -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                fail "Invalid CSV columns: $path:$line_no"
            fi
            [[ "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]] || fail "Invalid status: $path:$line_no"
            [[ "$amount" =~ ^[0-9]+$ && "$amount" =~ [1-9] ]] || fail "Amount must be a positive integer: $path:$line_no"
        done < "$path"
    done
}

check_functional_test() {
    if ! diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
        fail "Functional test: generated report differs from expected output"
    fi
}

echo 'Phase 1 - Structure'
check_structure
echo 'Phase 2 - Script hygiene and syntax'
check_scripts
echo 'Phase 3 - Secret scan'
check_secrets
echo 'Phase 4 - CSV validation'
check_batches
echo 'Phase 5 - Functional test'
check_functional_test

if (( failures == 0 )); then
    echo 'RESULT: ALL CHECKS PASSED!'
    exit 0
fi
printf 'RESULT: %d CHECK(S) FAILED!\n' "$failures" >&2
exit 1
