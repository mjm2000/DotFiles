#!/usr/bin/env bash
# Organize loose files and folders in ~/Downloads into category subfolders.
set -euo pipefail

DOWNLOADS="${DOWNLOADS_DIR:-$HOME/Downloads}"
DRY_RUN=false
VERBOSE=false

usage() {
    cat <<'EOF'
Usage: organize-downloads.sh [OPTIONS]

Sort loose top-level items in ~/Downloads into category folders.

Options:
  -n, --dry-run   Show what would be moved without moving anything
  -v, --verbose   Print every decision
  -h, --help      Show this help
EOF
}

log() {
    printf '[organize-downloads] %s\n' "$*"
}

vlog() {
    if $VERBOSE; then
        log "$@"
    fi
}

move_item() {
    local src=$1 dest_dir=$2
    local base dest

    base=$(basename -- "$src")
    dest_dir="$DOWNLOADS/$dest_dir"
    dest="$dest_dir/$base"

    mkdir -p "$dest_dir"

    if [[ -e $dest ]]; then
        if [[ -e $src && $(realpath -- "$src") == "$(realpath -- "$dest")" ]]; then
            return 0
        fi
        local stem ext n candidate
        stem=$base
        ext=
        if [[ $base == *.* && $base != *.tar.gz && $base != *.tar.bz2 ]]; then
            stem=${base%.*}
            ext=.${base##*.}
        fi
        n=1
        while [[ -e $dest ]]; do
            candidate="${stem} (${n})${ext}"
            dest="$dest_dir/$candidate"
            n=$((n + 1))
        done
    fi

    if $DRY_RUN; then
        log "would move: $base -> $(basename -- "$dest_dir")/$(basename -- "$dest")"
    else
        mv -- "$src" "$dest"
        vlog "moved: $base -> $(basename -- "$dest_dir")/$(basename -- "$dest")"
    fi
}

is_category_dir() {
    local name=$1
    local cat
    for cat in "${CATEGORY_DIRS[@]}"; do
        [[ $name == "$cat" ]] && return 0
    done
    return 1
}

ext_lower() {
    local name=$1
    local lower=${name,,}
    case $lower in
        *.tar.gz | *.tar.bz2 | *.tar.xz)
            printf '%s\n' "${lower##*.tar.}"
            ;;
        *)
            if [[ $lower == *.* ]]; then
                printf '%s\n' "${lower##*.}"
            else
                printf '\n'
            fi
            ;;
    esac
}

matches_any() {
    local name=$1
    shift
    local pattern
    for pattern in "$@"; do
        [[ $name == $pattern ]] && return 0
    done
    return 1
}

classify_file() {
    local name=$1
    local ext
    ext=$(ext_lower "$name")

    if matches_any "$name" \
        '1099*' '*1099*' '*1099.*' \
        '*Transaction*' '*transaction*' \
        '*trips*' '*Trips*' \
        '*statement*' '*Statement*' \
        'relay-statements*' \
        'Report*.csv' 'Report.csv' \
        'orders_from_*' \
        '*Forecast*' \
        'Bank Letter*' \
        'Invoice-*' \
        'monetary*' \
        'brockrage_*' \
        'Main_*_Transactions_*' \
        'reventure-data-*'; then
        printf 'Finance\n'
        return
    fi

    if matches_any "$name" \
        '*driver*' '*Driver*' \
        'cp*.exe' 'hp_*' 'Generic_*' 'TMUSB*' \
        '*UFRII*' '*full_Solution*'; then
        printf 'Drivers\n'
        return
    fi

    if matches_any "$name" \
        '*mod*' '*Mod*' \
        'Vic2*' 'AoE*' 'CK2-*' 'GE-Proton*' \
        'Vox.Populi*' 'MPPatch*' 'Mod_VP*' \
        'Greater-Flavor*' 'Napoleon*' 'Unpack-*' \
        '*Skyrim*' 'Drake*_Federal.exe' 'portuguese_audio_clips*'; then
        printf 'Games\n'
        return
    fi

    case $ext in
        zip | 7z | rar | gz | bz2 | xz | tgz | tbz2 | txz)
            printf 'Archives\n'
            ;;
        epub | mobi | azw3)
            printf 'Books\n'
            ;;
        png | jpg | jpeg | gif | webp | svg | bmp | ico | heic | avif)
            printf 'Images\n'
            ;;
        mp4 | mkv | avi | webm | mov | m4v | mp3 | wav | flac | m4a | ogg | opus)
            printf 'Media\n'
            ;;
        exe | appimage | jar | deb | rpm | msi | run | dmg | pkg)
            printf 'Software\n'
            ;;
        sh | bash)
            printf 'Scripts\n'
            ;;
        json | yaml | yml | toml | conf | cfg | ini | env | credentials)
            printf 'Configuration\n'
            ;;
        dll | inf | sys | cat | so | ko)
            printf 'System_Files\n'
            ;;
        iso | img | torrent)
            printf 'Operating_Systems\n'
            ;;
        csv | tsv | xlsx | xls | ods | pdf | doc | docx | rtf | txt | odt | pages | numbers)
            printf 'Documents\n'
            ;;
        *)
            printf 'Miscellaneous\n'
            ;;
    esac
}

classify_dir() {
    local name=$1

    if matches_any "$name" 'takeout*' 'Takeout'; then
        printf 'Takeout\n'
        return
    fi

    if matches_any "$name" \
        '*mod*' '*Mod*' \
        'Vic2*' 'AoE*' 'CK2-*' \
        'Greater-Flavor*' 'Napoleon*' 'Unpack-*' \
        'Mod_VP*' '1.3.0'; then
        printf 'Games\n'
        return
    fi

    if matches_any "$name" 'relay-statements*'; then
        printf 'Finance\n'
        return
    fi

    if matches_any "$name" 'driver*' 'Drivers'; then
        printf 'Drivers\n'
        return
    fi

    printf 'Software\n'
}

while [[ $# -gt 0 ]]; do
    case $1 in
        -n | --dry-run) DRY_RUN=true ;;
        -v | --verbose) VERBOSE=true ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

if [[ ! -d $DOWNLOADS ]]; then
    echo "Downloads directory not found: $DOWNLOADS" >&2
    exit 1
fi

CATEGORY_DIRS=(
    Archives
    Books
    Configuration
    Documents
    Drivers
    Finance
    Games
    Images
    Media
    Miscellaneous
    Operating_Systems
    Scripts
    Software
    System_Files
    Takeout
)

moved=0
skipped=0

shopt -s nullglob dotglob
for item in "$DOWNLOADS"/*; do
    name=$(basename -- "$item")

    if [[ $name == '.' || $name == '..' ]]; then
        continue
    fi

    if is_category_dir "$name"; then
        skipped=$((skipped + 1))
        continue
    fi

    if [[ -d $item ]]; then
        category=$(classify_dir "$name")
    else
        category=$(classify_file "$name")
    fi

    move_item "$item" "$category"
    moved=$((moved + 1))
done

if $DRY_RUN; then
    log "dry run complete: $moved item(s) would be moved, $skipped category folder(s) skipped"
else
    log "done: moved $moved item(s), skipped $skipped category folder(s)"
fi
