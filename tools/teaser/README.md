# Formula × Trame — 12 applications

The film runs for 40 seconds at 30 fps. Each application has four beats at 120 BPM.
The source uses the application icons and the Froment Software mark from the publisher's website.
Keep the square green mark between "By" and "Froment Software".

## Render

Use Rust 1.99.1, Cargo, pkg-config, libclang, NASM, FFmpeg and the FFmpeg development libraries.
The final encode needs FFmpeg with libx264. Cargo.lock pins FFrames 1.4.4.
Install TeX Gyre Heros, DejaVu Sans Mono and Fira Sans. Run these commands from `tools/teaser`.

```sh
cp "$(fc-match -f '%{file}' 'TeX Gyre Heros:style=Bold')" assets/texgyreheros-bold.otf
cp "$(fc-match -f '%{file}' 'DejaVu Sans Mono')" assets/DejaVuSansMono.ttf
cp "$(fc-match -f '%{file}' 'Fira Sans:style=Bold')" assets/FiraSans-Bold.ttf
cp "$(fc-match -f '%{file}' 'Fira Sans:style=Regular')" assets/FiraSans-Regular.ttf
(cd assets && rustc --edition 2024 score.rs -o score && ./score)
mkdir -p frames
cargo build --release --locked
target/release/teaser strip 3.8s,4.7s,6.7s,8.7s,10.7s,12.7s,14.7s,16.7s,18.7s,20.7s,22.7s,24.7s,26.7s,30s,34s,39s --columns 4 --width 346 -o overview.png
seq 0 1199 | xargs -P 4 -n 100 target/release/teaser frame -o frames
ffmpeg -hide_banner -loglevel error -framerate 30 -i frames/%d.png -i assets/score.wav -vf scale=out_color_matrix=bt709:out_range=tv,format=yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -threads 8 -preset medium -crf 15 -c:a aac -b:a 256k -movflags +faststart -metadata title="Formula × Trame — 12 applications" -metadata artist="Froment Software" Formula-Trame-v3.mp4
```

## Editing

Edit the scenes and captions in `teaser.rs`. Replace the screenshots in `assets/`.
Edit `assets/score.rs` to change the music. Check `overview.png` before rendering all 1,200 frames.
