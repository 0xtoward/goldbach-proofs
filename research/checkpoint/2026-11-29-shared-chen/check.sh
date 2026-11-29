#!/bin/sh
set -eu

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(CDPATH= cd -- "$source_dir/../../../lean" && pwd)
output_dir=$(mktemp -d)
trap 'rm -rf "$output_dir"' EXIT
cd "$project_dir"

lake env sh -eu -c '
  source_dir=$1
  output_dir=$2
  export LEAN_PATH="$output_dir:$LEAN_PATH"
  for name in GapSix AdmissibleGaps FiniteWitnesses Certificate; do
    lean -j 2 --root="$source_dir" -o "$output_dir/$name.olean" "$source_dir/$name.lean"
  done
' sh "$source_dir" "$output_dir"
