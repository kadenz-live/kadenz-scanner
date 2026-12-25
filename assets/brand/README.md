# Brand assets

The Kadenz logo is the word "Kadenz", or a K, followed by the end-repeat sign
of music (two dots, thin line, thick line), in off-white `#F4F2EC` and bronze
`#C8A56F` on near-black `#1C1C1C`. The files are generated in the Kadenz
monorepo; regenerate them there with:

```sh
python3 docs/brand/generate_brand_assets.py --scanner <this folder>
```

This needs `rsvg-convert` and `magick`.

## Files

- `icon_1024.png` (from `icon_source.svg`) – the K tile, a full opaque square;
  source of the iOS icon and the legacy Android icon.
- `icon_foreground_1024.png` – the K alone on transparency, inside the safe
  zone; foreground of the Android adaptive icon.
- `splash_logo.svg` / `splash_logo.png` – the mark on a transparent square that
  survives the Android 12 circular mask; used by `flutter_native_splash`.
- `wordmark.svg` / `wordmark.png` – the word mark for dark ground, shown by the
  Flutter splash screen.
- `mark.svg` – the mark for light ground.

After a change run `./setup.sh`, which rebuilds the platform icons and splash
screens.
