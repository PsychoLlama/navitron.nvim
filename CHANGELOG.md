# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.5.0] - 2026-12-22

### Added

- `package.nix` and a flake overlay (`overlays.default`) build the plugin with the caller's nixpkgs, sparing them a second package set to evaluate.
- Listings on screen refresh when Neovim regains focus. The cursor stays on its entry if lines move.
- Listings set the buffer's working directory (`:help :bcd`), so `:!` and `gf` work relative to what you see.

### Changed

- Entries are highlighted with extmarks instead of syntax rules. Highlight group names are unchanged.
- Neovim 0.13 is now required.
- Large directories open several times faster. They are read with `vim.fs.dir()` and scanned once per visit instead of three or four times.
- Symlink targets are virtual text. Yanks and searches only see the link's name.
- Failed deletes are reported.
- `b:navitron` only holds the `path`. The `directory` list is gone.
- `setup()` disables Neovim's builtin directory browser (`:help dir.lua`).
- `wildignore` no longer hides entries.

### Fixed

- Yanks, searches, and motions no longer trip over a concealed `{type}:` prefix. Buffer lines contain only what you see.
- Directories with special characters in their name (`[`, `*`, `$`) list their contents instead of appearing empty.
- Creating, renaming, and moving refuse to overwrite existing files. Failed moves are reported.
- Redrawing a shorter listing no longer overwrites the unnamed register.

## [0.4.0] - 2026-09-09

### Added

- `<S-CR>` opens the entry under the cursor, same as `<CR>`.

### Changed

- The file and directory pickers fall back to `fdfind`.
- Symlinks display their target exactly as stored on disk, so relative links no longer expand to a full path.

### Fixed

- The file picker includes `.`-prefixed files now, matching the directory picker.

## [0.3.0] - 2026-07-14

### Added

- A Nix package for installing the plugin.

### Changed

- Creating files and directories now prompts through `vim.ui.input`.
- The directory picker now shows hidden directories (except gitignored ones).

### Fixed

- The cursor stays in place after deleting an entry instead of jumping to the top.

## [0.2.0] - 2024-12-28

### Changed

- Renaming now prompts through `vim.ui.input` instead of a command-line prompt.

## [0.1.0] - 2024-12-28

First tagged release (unstable).

### Added

- Buffer-oriented directory browser that replaces netrw.
- Navigation with `hjkl`-style movement: descend into directories, move up a directory, and jump to your home directory.
- Remembers the directory you came from and restores the cursor position when moving between directories.
- File management: create files, create directories, delete files and directories, move, and rename.
- Fuzzy file finding through Telescope (`f`/`t`), plus a custom picker that searches downward through directories.
- Syntax highlighting, dimming of hidden files and directories, and symlink support.
- Statusline updates to reflect the current directory.
- Configurable actions and keymaps, overridable through `setup`.

[Unreleased]: https://github.com/PsychoLlama/navitron.nvim/compare/v0.5.0...HEAD
[0.5.0]: https://github.com/PsychoLlama/navitron.nvim/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/PsychoLlama/navitron.nvim/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/PsychoLlama/navitron.nvim/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/PsychoLlama/navitron.nvim/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/PsychoLlama/navitron.nvim/commits/v0.1.0
