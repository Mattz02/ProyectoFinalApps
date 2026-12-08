#!/usr/bin/env bash
# Run only after two valid experimental sessions have finished.
set -euo pipefail
umask 077
store=$(realpath "${1:?usage: bash scripts/m08_seal.sh EXPERIMENT_DIRECTORY}")
root="$store/sealed"
for arm in A B; do
  test -s "$store/instance-$arm/trial.jsonl"
  test -s "$store/instance-$arm/finished.utc"
  test -s "$store/instance-$arm/exit-status"
  test -f "$store/instance-$arm/preflight-passed"
  test -f "$store/instance-$arm/reviewed-valid-run"
  test -f "$store/arm-$arm/lib/domain/usecases/build_expedition_report.dart"
  test ! -L "$store/arm-$arm/lib/domain/usecases/build_expedition_report.dart"
  observed=$(cat "$store/instance-$arm/elapsed.s")
  [[ $observed =~ ^[0-9]+$ && $observed -le 1800 ]]
  (cd "$store/arm-$arm"; sha256sum -c SHA256SUMS)
done
(cd "$store"; sha256sum -c M08-public-2d626df.tar.sha256)
mkdir "$root" "$root/submissions" "$root/supervisor-after-evaluation"
map="$root/supervisor-after-evaluation/mapping.tsv"
touch "$map"
for arm in A B; do
  stage=$(mktemp -d "$root/staging.XXXXXXXX")
  tar -xf "$store/M08-public-2d626df.tar" -C "$stage"
  solution=lib/domain/usecases/build_expedition_report.dart
  src="$store/arm-$arm/$solution"
  cp "$src" "$stage/$solution"
  base="submission-$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
  printf '%s\t%s\n' "$base" "$arm" >> "$map"
  (
    cd "$stage"
    find lib -type f -print0 | LC_ALL=C sort -z \
      | xargs -0 sha256sum > SUBMISSION.SHA256SUMS
    tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
      -cf "$root/submissions/$base.tar" TASK.md SHA256SUMS SUBMISSION.SHA256SUMS lib
  )
  (
    cd "$root/submissions"
    sha256sum "$base.tar" > "$base.tar.sha256"
  )
done
printf 'Transfer the four files in %s only. Do not transfer the mapping or logs before scoring.\n' "$root/submissions"
