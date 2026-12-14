#!/usr/bin/env bash
if [[ -n "${DEVENV_ROOT:-}" ]]; then
    cd "$DEVENV_ROOT" || exit 1
elif [[ -n "${GITHUB_WORKSPACE:-}" ]]; then
    cd "$GITHUB_WORKSPACE" || exit 1
else
    echo "Run didactic through devenv or from GitHub Actions" >&2
    exit 1
fi

DIST_DIR=dist
STATIC_DIR=static
CONTENT_DIR=content
MODE="${1:-compile}"
PORT="${2:-8000}"

TREE_FILE=tree
CLEANUP_FILES=("$TREE_FILE")

fetch_and_patch() {
    local fetch_url="$1"
    local target_file="$2"
    local patch_file="$3"

    mkdir -p "$(dirname "$target_file")"
    curl -sSL "$fetch_url" -o "$target_file"
    git apply -v --ignore-whitespace "$patch_file"

    # CLEANUP_FILES+=("$target_file")
}

cleanup() {
    rm -f "${CLEANUP_FILES[@]}"
    tree -a -C -I '.git|.DS_Store|packages' "$DIST_DIR"
}

trap cleanup EXIT

while read -r scss_file; do
    if [[ $(basename "$scss_file") == _* ]]; then
        continue
    fi

    rel_path="${scss_file#"$STATIC_DIR"/}"
    css_file="$CONTENT_DIR/${rel_path%.scss}.css"
    target_dir=$(dirname "$css_file")

    mkdir -p "$target_dir"
    grass "$scss_file" "$css_file"
    CLEANUP_FILES+=("$css_file")
done < <(find "$STATIC_DIR" -type f -wholename "*.scss")

mkdir -p $DIST_DIR
rm -rf -- "${DIST_DIR:?}"/*
rm -f $TREE_FILE

fetch_and_patch "https://raw.githubusercontent.com/Akari202/vec-utils/refs/heads/main/docs/quaternions.typ" "$CONTENT_DIR/notes/quaternions.typ" "$STATIC_DIR/patches/quaternions.patch"

# find "${CONTENT_DIR:?}" -type f ! -wholename "$CONTENT_DIR/index.typ" >$TREE_FILE
find "${CONTENT_DIR:?}" -type f ! -name "$CONTENT_DIR/index.typ" >$TREE_FILE

if [ "$MODE" = "watch" ]; then
    open "http://localhost:$PORT"
    typst watch --port "$PORT" --features bundle,html --format bundle --root ./ --package-path packages --input "compile-host=didactic" --input "now=$(date '+%Y %m %d %H %M %S')" didactic/didactic.typ $DIST_DIR
else
    typst compile --features bundle,html --format bundle --root ./ --package-path packages --input "compile-host=didactic" --input "now=$(date '+%Y %m %d %H %M %S')" didactic/didactic.typ $DIST_DIR
fi
