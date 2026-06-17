#!/bin/bash
# sanitize_filenames.sh
# Renames files in ~/Downloads by removing/replacing special characters

# TARGET_DIR="$HOME/Downloads"
TARGET_DIR="/home/alex/Downloads/example"
DRY_RUN=false

# Pass --dry-run to preview changes without renaming
[[ "$1" == "--dry-run" ]] && DRY_RUN=true

sanitize() {
    local name="$1"
    local ext="${name##*.}"
    local base="${name%.*}"

    # If no extension (no dot), treat whole name as base
    [[ "$name" == "$ext" ]] && ext="" || ext=".$ext"

    # 1. Convert to lowercase
    base="${base,,}"
    ext="${ext,,}"

    # 2. Replace accented/special Latin characters
    base=$(echo "$base" | sed '
        s/[áàäâã]/a/g; s/[ÁÀÄÂÃ]/a/g
        s/[éèëê]/e/g;  s/[ÉÈËÊ]/e/g
        s/[íìïî]/i/g;  s/[ÍÌÏÎ]/i/g
        s/[óòöôõ]/o/g; s/[ÓÒÖÔÕ]/o/g
        s/[úùüû]/u/g;  s/[ÚÙÜÛ]/u/g
        s/[ñ]/n/g;     s/[Ñ]/n/g
        s/[ç]/c/g;     s/[Ç]/c/g
        s/[ý]/y/g;     s/[Ý]/y/g
    ')

    # 3. Replace spaces and common separators with hyphen
    base=$(echo "$base" | tr ' \t' '-')

    # 4. Remove any remaining special characters (keep letters, digits, _, -, .)
    base=$(echo "$base" | tr -cd 'a-z0-9_\-')

    # 5. Collapse multiple underscores/hyphens
    base=$(echo "$base" | sed 's/__*/_/g; s/--*/-/g')

    # 5. replace underscores for hypens
    base=$(echo "$base" | sed 's/_/-/g')

    # 6. Strip leading/trailing underscores or hyphens
    base=$(echo "$base" | sed 's/^[_\-]*//; s/[_\-]*$//')

    echo "${base}${ext}"
}

echo "📁 Target: $TARGET_DIR"
$DRY_RUN && echo "👀 DRY RUN — no files will be renamed"
echo "-------------------------------------------"

renamed=0
skipped=0

while IFS= read -r -d '' filepath; do
    dir=$(dirname "$filepath")
    filename=$(basename "$filepath")
    newname=$(sanitize "$filename")

    if [[ "$filename" == "$newname" ]]; then
        ((skipped++))
        continue
    fi

    newpath="$dir/$newname"

    # Avoid overwriting an existing file
    if [[ -e "$newpath" ]]; then
        echo "⚠️  SKIP (conflict): '$filename' → '$newname' already exists"
        ((skipped++))
        continue
    fi

    if $DRY_RUN; then
        echo "🔄 WOULD RENAME: '$filename' → '$newname'"
    else
        mv -- "$filepath" "$newpath"
        echo "✅ RENAMED: '$filename' → '$newname'"
    fi
    ((renamed++))

done < <(find "$TARGET_DIR" -maxdepth 1 -type f -print0)

echo "-------------------------------------------"
if $DRY_RUN; then
    echo "🔍 Preview done — $renamed file(s) would be renamed, $skipped skipped."
else
    echo "🎉 Done — $renamed file(s) renamed, $skipped skipped."
fi
