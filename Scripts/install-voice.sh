#!/bin/sh
# Only this setup step fetches model files. The app loads a local folder.
set -eu
model=${1:-small}
root=${2:-"$HOME/Library/Application Support/DiveZap"}
case "$model" in
    small) folder=openai_whisper-small_216MB
           tokenizer=openai/whisper-small/resolve/973afd24965f72e36ca33b3055d56a652f456b4d ;;
    turbo) folder=openai_whisper-large-v3-v20240930_turbo_632MB
           tokenizer=openai/whisper-large-v3/resolve/06f233fe06e710322aca913c1bc4249a0d71fce1 ;;
    *) echo "Usage: $0 [small|turbo] [directory]" >&2; exit 2 ;;
esac
source=argmaxinc/whisperkit-coreml/resolve/0f63a7800b00dd0226abd051b906c246e1907482/$folder
dest="$root/$model"
mkdir -p "$dest"

# Git blob IDs for standard files, SHA-256 for Git LFS objects.
matches() {
    [ -f "$1" ] || return 1
    case ${#hash} in
        40) [ "$(git hash-object --no-filters "$1")" = "$hash" ] ;;
        64) [ "$(shasum -a 256 "$1" | cut -d' ' -f1)" = "$hash" ] ;;
        *) return 1 ;;
    esac
}

while read -r hash name; do
    path="$dest/$name"
    if matches "$path"; then continue; fi
    case "$name" in
        tokenizer*.json) base=$tokenizer ;;
        *) base=$source ;;
    esac
    mkdir -p "$(dirname "$path")"
    echo "Fetching $model/$name"
    curl --proto '=https' --retry 3 -fsSL "https://huggingface.co/$base/$name" -o "$path.part"
    matches "$path.part" || { echo "Checksum failed for $name" >&2; exit 1; }
    mv "$path.part" "$path"
done < "$(dirname "$0")/$model.manifest"
echo "Verified $dest"
