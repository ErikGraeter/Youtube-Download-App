# Youtube Download

A small Mac app I put together to save YouTube videos as MP4, M4A or MP3. It's a thin
window around yt-dlp, so I don't have to open a terminal every time I want to keep a video.

Version 2.0, Apple Silicon, macOS 13 or later.

## A word of warning first

The app is only ad-hoc signed and not notarized by Apple, so macOS will complain the
first time you open it. Apple explains what the different warnings mean here:
https://support.apple.com/en-us/102445. If macOS says the app is damaged, don't try
to force it open.

I compiled it on Linux for Apple Silicon. I haven't tested starting it on macOS or
the actual YouTube download yet, so treat it as untested.

## Installing

Drag `Youtube Download.app` into your Applications folder.

## Using it

1. Pick the format and quality at the top.
2. Click "Link einfügen" to paste whatever is in your clipboard, or press ⌘V in the
   link field, which starts right away. If you type a link by hand, press Enter.
3. You can paste several links at once, separated by spaces or line breaks. Each
   link is one video (playlists are ignored).

The small arrow next to "Link einfügen" shows the last twelve links, in case you want
to grab one again.

Up to three downloads run at the same time once the helper tools are installed. The
rest wait their turn in the order you added them, and new entries show up at the top
of the list. Video and audio are sometimes downloaded as separate tracks, and the
progress bar then shows each track on its own.

A few things worth knowing:

- Quitting the app cancels running downloads. Partial files can be left behind.
- The cross on an entry only removes it from the list, not the file.
- Files that already exist in Downloads are skipped.

The interface is in German for now.

## Formats

- **MP4:** 360p up to 4K. The setting is an upper limit; what you get depends on
  what YouTube offers for that video.
- **M4A:** the best M4A audio track available.
- **MP3:** you choose a bitrate. A higher bitrate won't make the source sound better
  than it is.

## What it stores and downloads

Finished files go to your Downloads folder.

The last 200 finished entries and your quality settings are kept locally in the
macOS preferences. Thumbnails are loaded from YouTube, including for history entries
that are visible in the list.

The app doesn't ship yt-dlp, Deno or FFmpeg itself. On the first download it fetches
them from their GitHub releases (about 116 MB in total), checks each file against a
fixed SHA-256 hash and keeps them in `~/Library/Application Support/Drop/bin-1`
(the same folder the Drop app uses):

- yt-dlp: https://github.com/yt-dlp/yt-dlp/releases/tag/2026.12.12
- Deno: https://github.com/denoland/deno/releases/tag/v2.9.9
- FFmpeg / FFprobe: https://github.com/eugeneware/ffmpeg-static/releases/tag/b6.1.1

There's no login, and the app doesn't read cookies from your browser. That also means
YouTube can block requests now and then, and when YouTube changes something the app
may need an update.

Please only download videos you're allowed to download.

## Source

- `main.m`: the native window, menus and process handling (Objective-C)
- `Youtube Download.app/Contents/Resources/index.html`: the interface
- `Youtube Download.app/Contents/Resources/worker.sh`: sets up the helper tools and
  runs yt-dlp
