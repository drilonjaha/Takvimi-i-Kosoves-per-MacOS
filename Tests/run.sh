#!/bin/bash
# Compiles the app sources (minus the app entry point) with the regression tests and runs it.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
xcrun swiftc -parse-as-library -o "$out/RegressionTests" \
  KosovoTakvim/{Models,Utilities,Services,Views}/*.swift Tests/RegressionTests.swift
"$out/RegressionTests"
