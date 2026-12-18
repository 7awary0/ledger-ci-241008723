# Automated Payment Ledger CI

A Bash-based ledger reporting and quality gate exercise.

- Maintainer: Youssef Reda
- Student ID: 241008723
- High-value threshold: $650 (500 + 3 × 50)

## Local checks

Run from the repository root on Linux or Git Bash.

```bash
chmod +x scripts/*.sh
./scripts/check_ledger.sh
./scripts/generate_ledger.sh batches
```

The generator summarizes transactions by category and the gate checks structure, script hygiene, secret patterns, CSV rows and a fixed test report.

The workflow runs on main pushes and pull requests targeting main, generates REPORT.md after a successful gate, and uploads the report as an artifact.
