#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
VENDOR_SOURCES="${VENDOR_SOURCES:-$ROOT_DIR/vendors/sources.conf}"

if [[ ! -f "$VENDOR_SOURCES" ]]; then
    echo "error: vendor sources file not found: $VENDOR_SOURCES" >&2
    exit 1
fi

tmpdir=$(mktemp -d)
cleanup() {
    rm -rf "$tmpdir"
}
trap cleanup EXIT

sync_vendor() {
    local name="$1" repo="$2" source_path="$3" only="$4"
    local clone_dir="$tmpdir/$name"
    local source_dir target_dir skill_dir skill_name allowed

    if [[ -z "$name" || -z "$repo" || -z "$source_path" ]]; then
        echo "error: invalid vendor config for $name" >&2
        exit 1
    fi

    echo "Syncing vendor $name..."
    git clone --quiet --depth 1 "$repo" "$clone_dir"

    source_dir="$clone_dir/$source_path"
    target_dir="$ROOT_DIR/skills"

    if [[ ! -d "$source_dir" ]]; then
        echo "error: source path not found for vendor $name: $source_path" >&2
        exit 1
    fi

    mkdir -p "$target_dir"

    if [[ -f "$source_dir/SKILL.md" ]]; then
        rm -rf "$target_dir/$name"
        mkdir -p "$target_dir/$name"
        cp -R "$source_dir"/. "$target_dir/$name/"
        rm -rf "$target_dir/$name/.git"
        echo "Synced vendor $name."
        return 0
    fi

    # Normalize "a, b" to " a b " so names can be matched as whole words.
    allowed=" $(printf '%s' "$only" | tr -s ', \t' ' ') "

    for skill_name in $allowed; do
        if [[ ! -f "$source_dir/$skill_name/SKILL.md" ]]; then
            echo "error: skill '$skill_name' listed in only not found for vendor $name" >&2
            exit 1
        fi
    done

    for skill_dir in "$source_dir"/*/; do
        [[ -d "$skill_dir" ]] || continue
        skill_name="$(basename "$skill_dir")"
        [[ -z "$only" || "$allowed" == *" $skill_name "* ]] || continue

        if [[ ! -f "$skill_dir/SKILL.md" ]]; then
            echo "warning: skipping $skill_name from $name, no SKILL.md" >&2
            continue
        fi

        rm -rf "$target_dir/$skill_name"
        cp -R "${skill_dir%/}" "$target_dir/"
    done

    echo "Synced vendor $name."
}

strip_comment() {
    local line="$1"
    line="${line%%#*}"
    printf '%s' "$line"
}

trim() {
    local value="$1"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "$value"
}

sync_current_vendor() {
    if [[ -z "${current_name:-}" ]]; then
        return 0
    fi

    if [[ -z "${current_repo:-}" ]]; then
        echo "error: vendor $current_name is missing repo" >&2
        exit 1
    fi

    sync_vendor "$current_name" "$current_repo" "${current_path:-skills}" "${current_only:-}"
}

current_name=""
current_repo=""
current_path=""
current_only=""

while IFS= read -r raw_line || [[ -n "$raw_line" ]]; do
    line="$(trim "$(strip_comment "$raw_line")")"
    [[ -n "$line" ]] || continue

    if [[ "$line" =~ ^\[(.+)\]$ ]]; then
        sync_current_vendor
        current_name="${BASH_REMATCH[1]}"
        current_repo=""
        current_path=""
        current_only=""
        continue
    fi

    if [[ -z "$current_name" ]]; then
        echo "error: vendor setting found before section: $line" >&2
        exit 1
    fi

    if [[ "$line" != *=* ]]; then
        echo "error: invalid vendor setting for $current_name: $line" >&2
        exit 1
    fi

    key="$(trim "${line%%=*}")"
    value="$(trim "${line#*=}")"

    case "$key" in
        repo) current_repo="$value" ;;
        path) current_path="$value" ;;
        only) current_only="$value" ;;
        *) echo "error: unknown vendor setting for $current_name: $key" >&2; exit 1 ;;
    esac
done < "$VENDOR_SOURCES"

sync_current_vendor

echo "Done."
