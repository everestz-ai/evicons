## 0.1.0

* Initial release. All 1,261 Material Icon Theme (5.41.0) file and folder
  icons for Flutter, compiled to `.vec` via vector_graphics.
* `EvIcon` widget with an LRU-bounded `EvIconCache` (`preload`/`load`)
  that decodes each icon once and rasterizes it once per pixel size.
* VS Code-style resolution with `fileToIcon` / `directoryToIcon`:
  exact name, then longest extension, then language — case-insensitive.
