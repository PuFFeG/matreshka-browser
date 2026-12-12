#!/usr/bin/env bash
# Apply Matreshka's ordered Fenix patches after fenix/apply.sh has installed the new Matreshka files.
# Usage: FIREFOX_SRC=/path/to/firefox ./scripts/apply-fenix-patches.sh [--check] [source-dir]
#
# --check exit codes:
#   0  the whole series is already applied
#   1  the tree is clean or only has the new Matreshka files; safe to apply
#   2  mixed tree: part of the overlay/series is applied; restore a pristine source
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK=0
if [ "${1:-}" = "--check" ]; then
    CHECK=1
    shift
fi
SRC="${1:-${FIREFOX_SRC:-}}"
[ -n "$SRC" ] || { echo "error: pass the Firefox source directory or set FIREFOX_SRC" >&2; exit 2; }
[ -d "$SRC/mobile/android/fenix/app" ] || { echo "error: not a Firefox/Fenix tree: $SRC" >&2; exit 1; }
SERIES="$ROOT/patches/fenix/series"
[ -f "$SERIES" ] || { echo "error: missing $SERIES" >&2; exit 1; }
# New file installed only by fenix/apply.sh. Its presence means an overlay was
# copied over this tree at some point.
MARKER="$SRC/mobile/android/fenix/app/src/main/java/ru/matreshka/browser/TrustConfig.kt"

series=()
while IFS= read -r name; do
    case "$name" in ''|'#'*) continue ;; esac
    series+=("$name")
done < "$SERIES"
[ "${#series[@]}" -gt 0 ] || { echo "error: empty Fenix patch series" >&2; exit 2; }
first="${series[0]}"
last="${series[${#series[@]}-1]}"

check_patch_reverse() {
    local patch_file="$1"
    if command -v git >/dev/null 2>&1; then
        (cd "$SRC" && git apply --reverse --check "$patch_file" 2>/dev/null)
    else
        (cd "$SRC" && patch -p1 --dry-run --reverse --fuzz=0 < "$patch_file" >/dev/null 2>&1)
    fi
}

check_patch_forward() {
    local patch_file="$1"
    if command -v git >/dev/null 2>&1; then
        (cd "$SRC" && git apply --check "$patch_file" 2>/dev/null)
    else
        (cd "$SRC" && patch -p1 --dry-run --forward --fuzz=0 < "$patch_file" >/dev/null 2>&1)
    fi
}

earlier_patch_applied() {
    local name
    for name in "${series[@]:0:${#series[@]}-1}"; do
        check_patch_reverse "$ROOT/patches/fenix/$name" && return 0
    done
    return 1
}

# A mixed tree is one where an overlay or only some patches were applied.
# Re-copying fenix/files over such a tree would silently revert upstream files,
# so refuse to continue and ask for a pristine source tree.
is_mixed_tree() {
    check_patch_reverse "$ROOT/patches/fenix/$last" && return 1
    # Right after fenix/apply.sh the new files exist but the series has not run
    # yet. That state is safe only while the first patch still applies forward.
    check_patch_forward "$ROOT/patches/fenix/$first" && return 1
    earlier_patch_applied || [ -f "$MARKER" ]
}

mixed_tree_error() {
    cat >&2 <<EOF
error: the Fenix tree at $SRC is in a mixed state:
       the Matreshka overlay and/or the Fenix patch series was only partially applied.
       Re-copying fenix/files/ would revert upstream files, so refusing to continue.
       Restore a pristine Firefox source tree, then run scripts/apply.sh again.
EOF
}

if [ "$CHECK" -eq 1 ]; then
    # Sequential patches overlap, so the last patch is the reliable applied marker.
    if check_patch_reverse "$ROOT/patches/fenix/$last"; then
        exit 0
    fi
    # A pristine tree, or a tree where fenix/apply.sh has only installed the new
    # Matreshka files, is safe: the series has not run and starts from the first patch.
    if check_patch_forward "$ROOT/patches/fenix/$first"; then
        exit 1
    fi
    if earlier_patch_applied || [ -f "$MARKER" ]; then
        mixed_tree_error
        exit 2
    fi
    # A fully clean tree is ready for the overlay and the ordered series.
    exit 1
fi

if is_mixed_tree; then
    mixed_tree_error
    exit 1
fi

while IFS= read -r name; do
    case "$name" in ''|'#'*) continue ;; esac
    patch_file="$ROOT/patches/fenix/$name"
    [ -f "$patch_file" ] || { echo "error: missing patch $patch_file" >&2; exit 1; }

    if command -v git >/dev/null 2>&1; then
        if (cd "$SRC" && git apply --check "$patch_file"); then
            (cd "$SRC" && git apply "$patch_file")
            echo "applied $name"
        elif (cd "$SRC" && git apply --reverse --check "$patch_file" 2>/dev/null); then
            echo "already applied $name"
        else
            echo "error: $name does not apply cleanly; rebase it first" >&2
            exit 1
        fi
    elif (cd "$SRC" && patch -p1 --dry-run --forward --fuzz=0 < "$patch_file" >/dev/null 2>&1); then
        (cd "$SRC" && patch -p1 --forward --fuzz=0 < "$patch_file")
        echo "applied $name"
    elif (cd "$SRC" && patch -p1 --dry-run --reverse --fuzz=0 < "$patch_file" >/dev/null 2>&1); then
        echo "already applied $name"
    else
        echo "error: $name does not apply cleanly; rebase it first" >&2
        exit 1
    fi
done < "$SERIES"
