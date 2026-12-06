#!/usr/bin/env bash
#
# One-command terminal demo of the full Seawall lifecycle with real transactions on a local anvil
# chain: Bob supplies collateral, Alice buys a put, ETH crashes, the option is exercised and the
# payout is pulled from Bob's Aqua balance to Alice.
#
# Usage:
#   ./script/demo-terminal.sh
#
# Leaves anvil running on http://127.0.0.1:8546 so you can open the UI afterwards:
#   cd frontend && pnpm dev

set -euo pipefail

FORK_RPC="http://127.0.0.1:8546"

echo "==> starting anvil on ${FORK_RPC}"
pkill -f "anvil --port 8546" 2>/dev/null || true
sleep 1
anvil --port 8546 --silent > /tmp/seawall-anvil.log 2>&1 &
sleep 3

echo "==> deploying Seawall (official Aqua code + SwapVM router + options stack)"
if ! forge script script/DeployLocal.s.sol --rpc-url "${FORK_RPC}" --broadcast < /dev/null > /tmp/seawall-deploy.log 2>&1; then
  echo "deploy failed:"
  tail -30 /tmp/seawall-deploy.log
  exit 1
fi
TXS=$(grep -c '"transactionType"' broadcast/DeployLocal.s.sol/31337/run-latest.json 2>/dev/null || echo "?")
echo "    deployed ${TXS} transactions: contracts + mints + approvals + 4 Aqua strategies + pool registration"
echo "    full log: /tmp/seawall-deploy.log"

echo "==> running the lifecycle demo (real USDC transfers)"
cd frontend
node --experimental-strip-types scripts/smoke.ts

echo
