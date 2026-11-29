#!/bin/bash
# Claude Code registers a declared marketplace only in a running session and never installs its plugins: install the
# MCP servers plugin from settings.json here. Runs on every apply and does nothing once the plugin is installed.
set -euo pipefail

export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
MARKETPLACE=muhlba91
PLUGIN=mcp-servers

if ! command -v claude > /dev/null; then
  echo "warning: claude not found, skipping the plugin install" >&2
  exit 0
fi

if claude plugin list | grep -q "${PLUGIN}@${MARKETPLACE}"; then
  exit 0
fi

# add rewrites the marketplace entry of settings.json without autoUpdate: the next apply restores it
if ! claude plugin marketplace list | grep -q "${MARKETPLACE}"; then
  claude plugin marketplace add muhlba91/mcp-servers
fi
claude plugin install "${PLUGIN}@${MARKETPLACE}"
