#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build --target WaystoneCoreTests
swift build --target WaystoneContractTests
swift test --skip-build --filter WaystoneCoreTests
swift test --skip-build --filter WaystoneContractTests
