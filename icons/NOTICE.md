# icons

The drawings in `svg/` are from Olo Desktop (https://github.com/benmyles/olo,
MIT, "the authors of Olo"), commit 81c1587: 61 of `data/icons/svg/`.
`map.tsv` follows `crates/app_server/src/icon_theme.rs`, plus rows for a few
terminals and file managers. `build.py` restates the size rules of
`crates/xdg/src/svg.rs` and writes the freedesktop icon theme `CleanBe`.

Not taken: Olo's name, mark and wordmark, and its other icon sets.
Brand icons (browsers, chat apps) are deliberately not remapped.
