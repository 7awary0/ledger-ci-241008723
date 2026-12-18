#!/usr/bin/env bash

target_dir="${1:-batches}"
maintainer_id="241008723"
high_value_limit=650
shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if [[ ! -d "$target_dir" ]] || (( ${#csv_files[@]} == 0 )); then
    printf 'No CSV files found in %s\n' "$target_dir" >&2
    exit 1
fi

declare -A cat_tx cat_approved cat_issues
total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

for filepath in "${csv_files[@]}"; do
    while IFS=, read -r tx_id category status amount || [[ -n "$tx_id" ]]; do
        if [[ -z "$category" || ! "$amount" =~ ^[0-9]+$ || ! "$amount" =~ [1-9] ]]; then
            echo "Invalid transaction: $tx_id in $filepath" >&2
            exit 1
        fi
        amount=$((10#$amount))
        ((total_tx += 1))
        ((cat_tx["$category"] += 1))
        case "$status" in
            APPROVED)
                ((approved_volume += amount))
                ((cat_approved["$category"] += amount))
                ;;
            FLAGGED|DECLINED)
                ((total_issues += 1))
                ((cat_issues["$category"] += 1))
                ;;
            *)
                echo "Unknown status: $status" >&2
                exit 1
                ;;
        esac

        if (( amount > high_value_limit )); then
            ((high_value_tx += 1))
        fi
    done < "$filepath"
done

echo '# Payment Ledger Audit Report'
printf -- '-Maintainer ID: %s\n' "$maintainer_id"
printf -- '-Total Transactions: %d\n' "$total_tx"
printf -- '-Approved Volume: $%d\n' "$approved_volume"
printf -- '-Flagged or Declined: %d\n' "$total_issues"
printf -- '-High-Value Transactions (>%d): %d\n' "$high_value_limit" "$high_value_tx"
printf '\n## Breakdown by Category\n'

for category in "${!cat_tx[@]}"; do
    issues=${cat_issues[$category]:-0}
    label=CLEAR
    if (( issues > 0 )); then
        label=REVIEW
    fi
    printf -- '-%s: %d transactions ($%d approved, %d issues) [%s]\n' \
        "$category" "${cat_tx[$category]}" "${cat_approved[$category]:-0}" "$issues" "$label"
done | LC_ALL=C sort

# CARD_NUMBER=FAKE_TEST_ONLY
