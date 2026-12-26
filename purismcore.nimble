# Package

version       = "0.1.0"
author        = "bung87"
description   = "Nim bindings to Purism Core, an open-source Live2D Cubism Core implementation"
license       = "MIT"
srcDir        = "src"

requires "nim >= 2.0.0"

# Tasks

task test, "Run tests (default MM, ARC, v6 and v5 ABIs)":
  let binSuffix = when hostOS == "windows": ".exe" else: ""
  let binPath = "tests/test_purismcore" & binSuffix
  for flags in ["", "--mm:arc", "-d:purismAbi5", "--mm:arc -d:purismAbi5"]:
    exec "nim c -r --hints:off --path:src " & flags & " tests/test_purismcore.nim"
  if fileExists(binPath):
    rmFile(binPath)
