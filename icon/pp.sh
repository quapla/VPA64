#!/bin/sh
# stands in for the C preprocessor that windres wants: the .rc file needs none
for a in "$@"; do f=$a; done
cat "$f"
