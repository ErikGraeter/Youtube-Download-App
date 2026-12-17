#!/bin/bash
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
[[ "$1" =~ ^(360|480|720|1080|1440|2160|audio|mp128|mp192|mp256|mp320):[A-Za-z0-9_-]{11}$ ]] || exit 2
mode=${1%%:*}
video=${1#*:}
bin="$HOME/Library/Application Support/Drop/bin-1"
out="$HOME/Downloads"
mkdir -p "$bin" "$out"
cd "$bin"
tmp=$(mktemp -d "$bin/setup.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
fetch(){
  if [[ -x "$1" ]]; then return; fi
  echo "STEP|$2"
  curl -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 20 --max-time 600 --retry 2 -o "$tmp/file" "https://github.com/$3"
  hash=$(shasum -a 256 "$tmp/file")
  if [[ ${hash%% *} != "$4" ]]; then echo "ERROR: Prüfsumme falsch. Einrichtung abgebrochen."; exit 3; fi
  case "$3" in
    *.zip) unzip -p "$tmp/file" deno > "$tmp/$1";;
    *.gz) gzip -dc "$tmp/file" > "$tmp/$1";;
    *) mv "$tmp/file" "$tmp/$1";;
  esac
  chmod 700 "$tmp/$1"
  mv -f "$tmp/$1" "$bin/$1"
}
fetch yt-dlp 'Einrichtung 1/4 · yt-dlp' yt-dlp/yt-dlp/releases/download/2026.12.12/yt-dlp_macos 1f5896e8d8f6a29c97ce1b9831923284cbe852d086a52b9d7286065e5bbed619
fetch deno 'Einrichtung 2/4 · Deno' denoland/deno/releases/download/v2.9.9/deno-aarch64-apple-darwin.zip 09a92f9c78ae8f6215631156dd5585f038aa81f9e20d185d6f8a7dcfe925e17f
fetch ffmpeg 'Einrichtung 3/4 · FFmpeg' eugeneware/ffmpeg-static/releases/download/b6.1.1/ffmpeg-darwin-arm64.gz 8923876afa8db5585022d7860ec7e589af192f441c56793971276d450ed3bbfa
fetch ffprobe 'Einrichtung 4/4 · FFprobe' eugeneware/ffmpeg-static/releases/download/b6.1.1/ffprobe-darwin-arm64.gz d986a8ec7b030899fe66a8a288ed809a3543338705a3ce178cfb85869c5d80be
rmdir "$tmp" 2>/dev/null || rm -rf "$tmp"
trap - EXIT
export PATH="$bin:$PATH"
echo 'STEP|Video wird geprüft …'
if [[ $mode == audio ]]; then
  options=(-f 'ba[ext=m4a]/ba/b' -x --audio-format m4a)
elif [[ $mode == mp* ]]; then
  options=(-f 'ba/b' -x --audio-format mp3 --audio-quality "${mode#mp}K")
else
  options=(-f "bv[ext=mp4][height<=?$mode]+ba[ext=m4a]/b[ext=mp4][height<=?$mode]" -S 'res,vcodec:h264' --merge-output-format mp4)
fi
exec "$bin/yt-dlp" --ignore-config --no-playlist --no-simulate --no-overwrites --no-colors --newline --progress --progress-delta 0.25 --no-warnings \
 --js-runtimes "deno:$bin/deno" --ffmpeg-location "$bin" --windows-filenames \
 --print 'before_dl:TIME|%(duration_string)s' --print 'before_dl:BY|%(uploader)j' --print 'before_dl:RES|%(height)s' --print 'before_dl:TITLE|%(title)j' --print 'after_move:FILE|%(filepath)j' \
 --progress-template 'download:PROG|%(progress._percent_str)s|%(progress._speed_str)s|%(progress._eta_str)s|%(progress._total_bytes_str)s|%(info.vcodec)s|%(info.acodec)s' \
 --progress-template 'postprocess:STEP|Datei wird fertiggestellt …' \
 -P "$out" -o "%(title).120B [%(id)s] ($mode).%(ext)s" "${options[@]}" -- "https://www.youtube.com/watch?v=$video"
