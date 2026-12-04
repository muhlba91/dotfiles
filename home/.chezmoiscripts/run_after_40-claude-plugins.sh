#!/usr/bin/env bash
# Claude Code registers a declared marketplace only in a running session and never installs its plugins: install the
# MCP servers plugin from settings.json here. Runs on every apply and does nothing once the plugin is installed.
set -euo pipefail

export PATH="${HOME}/.local/bin:/opt/homebrew/bin:${PATH}"
MARKETPLACE=muhlba91
PLUGIN=mcp-servers

if ! command -v claude > /dev/null; then
  echo "warning: claude not found, skipping the plugin install" >&2
  exit 0
fi

if grep -q "${PLUGIN}@${MARKETPLACE}" <<< "$(claude plugin list)"; then
  exit 0
fi

# add rewrites the marketplace entry of settings.json without autoUpdate: the next apply restores it
if ! grep -q "${MARKETPLACE}" <<< "$(claude plugin marketplace list)"; then
  claude plugin marketplace add muhlba91/mcp-servers
fi
claude plugin install "${PLUGIN}@${MARKETPLACE}"
