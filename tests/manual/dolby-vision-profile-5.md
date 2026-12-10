<!-- Copyright (C) 2017-2026 Smart Code OOD 203358507 -->

# Dolby Vision profile 5 over HLS

Run this check against a running Stremio Service to reproduce the green and magenta tint on an HEVC client that does not apply Dolby Vision metadata. It uses Chromium's public glass-blowing media fixture and needs no addon or torrent.

## Prepare the fixture

From the root of this repository, use a recent FFmpeg build with HEVC and Matroska support. The remux repeats the two-second clip so the Service can produce a full HLS segment.

```sh
repro_dir=$(mktemp -d)
sample_base=https://chromium.googlesource.com/chromium/src/+/c3e6c5b36e5c7c408944f8897404fedea14b850b/media/test/data
curl -fLsS "$sample_base/glass-blowing2-dolby-vision-profile-5-frag.mp4?format=TEXT" \
    -o "$repro_dir/source.b64"
base64 -d "$repro_dir/source.b64" > "$repro_dir/source.mp4"
ffmpeg -v error -stream_loop 3 -i "$repro_dir/source.mp4" \
    -map 0:v:0 -c:v copy -tag:v hvc1 -strict unofficial "$repro_dir/profile5.mkv"
printf '%s\n' "$repro_dir"
```

Serve that directory over HTTP with byte-range support. For example, run this in a separate terminal, replacing the path with the one printed above.

```sh
npx --yes http-server@14.1.1 /path/to/repro_dir -a 127.0.0.1 -p 39001
```

## Exercise HLS

The check uses Bash, curl, FFmpeg, FFprobe, and jq. Adjust the Service URL if needed. The media URL must be reachable by Service.

```sh
bash tests/manual/dolby-vision-profile-5.sh \
    http://127.0.0.1:11470 http://127.0.0.1:39001/profile5.mkv "$repro_dir/result"
```

The script confirms profile 5 with compatibility ID 0, requests HLS with HEVC permitted, and saves both probe reports and the first decoded HLS frame.

With server.js 4.22.6, the delivered 1920 × 1080 HEVC stream lacks Dolby Vision configuration and its first frame has a green and magenta tint. On an SDR playback path, the furnace should be orange. A local comparison using a profile 5-aware conversion produced H.264 with BT.709 color and the expected orange furnace. The visual check also catches a conversion that labels the output BT.709 without converting the source colors.

Related to [Stremio Web #1643](https://github.com/Stremio/stremio-web/issues/1643).
