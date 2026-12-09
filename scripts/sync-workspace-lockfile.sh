#!/usr/bin/env bash
set -euo pipefail

version="$(awk '
  $0 == "[workspace.package]" { in_pkg = 1; next }
  in_pkg && /^\[/ { in_pkg = 0 }
  in_pkg && $1 == "version" && $2 == "=" {
    gsub(/"/, "", $3)
    print $3
    exit
  }
' Cargo.toml)"
test -n "$version"

awk -v version="$version" '
  function flush(    i, line) {
    for (i = 1; i <= n; i++) {
      line = lines[i]
      if (i == ver && !has_source)
        line = "version = \"" version "\""
      print line
    }
    n = 0
    ver = 0
    has_source = 0
  }
  /^\[\[package\]\]/ {
    if (n) flush()
    in_pkg = 1
    n = 1
    lines[1] = $0
    next
  }
  in_pkg && ($1 == "name" || $1 == "version" || $1 == "source" || $1 == "checksum") && $2 == "=" {
    n++
    lines[n] = $0
    if ($1 == "version") ver = n
    if ($1 == "source") has_source = 1
    next
  }
  {
    if (n) flush()
    in_pkg = 0
    print
  }
  END { if (n) flush() }
' Cargo.lock > Cargo.lock.tmp
mv Cargo.lock.tmp Cargo.lock
