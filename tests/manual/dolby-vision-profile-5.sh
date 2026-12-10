# Copyright (C) 2017-2026 Smart Code OOD 203358507

set -euo pipefail

if [[ $# -ne 3 ]]; then
    echo "Usage: bash $0 <service-url> <profile-5-media-url> <output-directory>" >&2
    exit 2
fi

service_url=${1%/}
media_url=$2
output=$3
session="profile5-check-$(date +%s)-$$"
playlist="$service_url/hlsv2/$session/master.m3u8"

mkdir -p "$output"
ffprobe -v error -select_streams v:0 -show_streams -of json "$media_url" > "$output/source.json"
if ! jq -e '
    any(.streams[].side_data_list[]?;
        .dv_profile == 5 and .dv_bl_signal_compatibility_id == 0)
' "$output/source.json" > /dev/null; then
    echo 'The source is not Dolby Vision profile 5 with compatibility ID 0.' >&2
    exit 1
fi

query=$(curl -fsS -G -o "$output/master.m3u8" -w '%{url_effective}' \
    --data-urlencode "mediaURL=$media_url" \
    --data-urlencode 'videoCodecs=hevc' \
    "$playlist")
ffprobe -v error -select_streams v:0 -show_streams -of json "$query" > "$output/hls.json"
ffmpeg -v error -y -i "$query" -map 0:v:0 -frames:v 1 "$output/hls-frame.png"

jq '.streams[0] | {
    codec_name,
    width,
    height,
    color_space,
    color_primaries,
    color_transfer,
    dolby_vision: [.side_data_list[]? | select(.dv_profile != null)]
}' "$output/hls.json"
