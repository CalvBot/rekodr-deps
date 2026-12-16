# rekodr-deps

The libraries [Rekodr](https://github.com/CalvBot/rekodr) is built with, built here and published as releases, so
Rekodr's own releases page shows only Rekodr.

## FFmpeg

`ffmpeg\build.ps1` builds FFmpeg and the libraries it uses with vcpkg at a pinned commit, with MSVC on the static
CRT (`ffmpeg\triplets\x64-windows-rekodr.cmake`). Every library is linked into the seven FFmpeg DLLs. The bundle
`ffmpeg-<version>-r<n>.zip` holds:

- `bin\`: avcodec, avdevice, avfilter, avformat, avutil, swresample and swscale
- `include\` and `lib\`: their headers and import libraries
- `licenses\`: the licence of every library built in
- `source\`: the build script and triplet it was made with
- `BUILD.txt`: the FFmpeg version, the vcpkg commit, the features and the libraries built in

The FFmpeg bundle workflow (`.github\workflows\ffmpeg.yml`) runs the build by hand for a new tag and publishes the
bundle as a release. Rekodr's build fetches the bundle by its tag and checks its sha256 (`app\ffmpeg-fetch.ps1`
in Rekodr).

To build it locally, with Visual Studio 2022 (C++ tools) and git:

```
pwsh ffmpeg\build.ps1 -Tag ffmpeg-n9.1-r1
```

## Source code (GPL)

FFmpeg is built with GPL parts (x264, x265), so the bundle is under the GPL. Each release also holds
`<tag>-sources.zip`: the source archives of FFmpeg and of every library built into it, exactly as they were built.
FFmpeg's own source is also at https://ffmpeg.org/download.html. The scripts here are under the GPL-3.0 (`LICENSE`).
