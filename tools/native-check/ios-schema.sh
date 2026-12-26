#!/usr/bin/env bash
set -euo pipefail

# Isolate the schema builder from Expo and the session code. These tests only
# construct schema and content values, so they work without Apple Intelligence.
readonly script_dir="$(cd "$(dirname "$0")" && pwd)"
test_dir="$(mktemp -d "${TMPDIR:-/tmp}/expo-local-llm-schema.XXXXXX")"
trap 'rm -rf "$test_dir"' EXIT

mkdir "$test_dir/Tests"
cp "$script_dir/../../ios/GenerationSchemaBuilder.swift" "$script_dir/GenerationSchemaTests.swift" "$test_dir/Tests/"
cat > "$test_dir/Package.swift" <<'SWIFT'
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "SchemaChecks",
  platforms: [.macOS(.v26)],
  targets: [.testTarget(name: "SchemaTests", path: "Tests")]
)
SWIFT

xcrun swift test --package-path "$test_dir" --disable-xctest --jobs 2
