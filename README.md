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

## DeepFilterNet

`deepfilter\build.ps1` builds `rekodr_df.dll`: DeepFilterNet 3 (Rikorose/DeepFilterNet at a pinned release) with
its default model built in, behind a small C interface (`deepfilter\src\lib.rs`), for the mic's Clean. It uses
the static CRT. The bundle `deepfilter-<version>-r<n>.zip` holds:

- `bin\rekodr_df.dll`
- `licences\`: the licences of DeepFilterNet and of every crate built in; `crates.txt` lists them
- `source\`: the build script, `Cargo.toml` and `src\lib.rs` it was made with
- `BUILD.txt`: the DeepFilterNet version and commit

The DeepFilterNet bundle workflow (`.github\workflows\deepfilter.yml`) runs the build by hand for a new tag and
publishes the bundle as a pre-release. Rekodr's build fetches it by its tag and checks its sha256
(`app\deepfilter-fetch.ps1` in Rekodr). To build it locally, with Rust (cargo) and git:

```
pwsh deepfilter\build.ps1 -Tag deepfilter-v0.5.6-r1
```

## Source code (GPL)

FFmpeg is built with GPL parts (x264, x265), so the bundle is under the GPL. Each release also holds
`<tag>-sources.zip`: the source archives of FFmpeg and of every library built into it, exactly as they were built.
FFmpeg's own source is also at https://ffmpeg.org/download.html. The scripts here are under the GPL-3.0 (`LICENSE`).
