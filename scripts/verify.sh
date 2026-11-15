#!/usr/bin/env bash
# Analyze and test every package in the workspace.
set -euo pipefail

cd "$(dirname "$0")/.."

packages=(
  "shared/ollama_client"
  "shared/utils"
  "shared/lm_studio_client"
  "shared/hugging_face_client"
  "shared/ui_kit"
  "features/chat/chat_domain"
  "features/chat/chat_data"
  "features/chat/chat_presentation"
  "features/models/models_domain"
  "features/models/models_data"
  "features/models/models_presentation"
  "features/servers/servers_domain"
  "features/servers/servers_data"
  "features/servers/servers_presentation"
  "apps/alpaca_app"
)

echo "==> workspace root"
flutter analyze
flutter test

for package in "${packages[@]}"; do
  echo "==> $package"
  (
    cd "$package"
    flutter analyze
    flutter test
  )
done
