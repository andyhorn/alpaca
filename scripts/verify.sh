#!/usr/bin/env bash
# Analyze the workspace and test every package in it.
set -euo pipefail

cd "$(dirname "$0")/.."

./flutter pub get
flutter analyze
very_good test --recursive
