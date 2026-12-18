#!/bin/sh
# Synthetic command fixtures for the local voice benchmark. No microphone required.
set -eu
out=${1:?Usage: generate-speech.sh OUTPUT_DIRECTORY}
mkdir -p "$out"

sample() {
    path="$out/$1.wav"
    say -v "$2" -r 165 -o "$path" --data-format=LEI16@16000 "$3"
    # say can exit successfully with an empty WAV if speech synthesis is unavailable.
    if ! afinfo "$path" | awk '/audio bytes:/ { ok = ($3 > 0) } END { exit !ok }'; then
        echo "Could not render $path. Check that macOS voice $2 is available." >&2
        exit 1
    fi
}

sample 01 Kanya 'เปิด Safari'
sample 02 Kanya 'กลับไป Text Edit'
sample 03 Kanya 'เลื่อนลงทีละหน้าสามครั้ง'
sample 04 Kanya 'เลื่อนขึ้นหนึ่งหน้า'
sample 05 Kanya 'Scroll ลงสองหน้า'
sample 06 Kanya 'เอาที่เลือกไปใส่ Text Edit'
sample 07 Kanya 'หยุด'
sample 08 Samantha 'Open Safari'
sample 09 Samantha 'Scroll up two pages'
sample 10 Kanya 'เปิดเพลง'

# Additional English alternatives and unsupported commands.
sample 11 Samantha 'Open Text Edit'
sample 12 Samantha 'Copy to Text Edit'
sample 13 Samantha 'Do not open Safari'
sample 14 Samantha 'Scroll down four pages'
