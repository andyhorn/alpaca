#!/usr/bin/env bash
# Analyze the workspace and test every package in it.
set -euo pipefail

cd "$(dirname "$0")/.."

/Users/andy/fvm/versions/3.50.1/bin/flutter pub get
/Users/andy/fvm/versions/3.50.1/bin/flutter analyze
very_good test --recursive
