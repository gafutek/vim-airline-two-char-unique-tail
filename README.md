# vim-airline-two-char-unique-tail

A lightweight tabline formatter for [vim-airline](https://github.com/vim-airline/vim-airline).

It shortens parent directory names to two characters while preserving enough path information to distinguish buffers with duplicate filenames.

## Features

### Two-Character Directory Names

For normal buffer paths, intermediate directory components are shortened to two characters using Vim's `pathshorten(..., 2)` behavior.

This provides more path information than the standard one-character shortening while keeping the tabline compact.

### Unique Tail for Duplicate Filenames

When multiple buffers have the same filename, the formatter keeps enough parent-directory information to distinguish them.

Intermediate directories that are not required for identification can be represented by an ellipsis (`…`).

To detect duplicates reliably, the formatter merges the buffer list passed by vim-airline with all listed buffers.

### Drive / UNC Display (Windows)

When buffers with the same filename are on different drives or UNC shares, the drive letter (`C:`) or the UNC `//host/share` is added to the displayed name, e.g. `C:/…/t13/foo.v` and `X:/t13/foo.v`.

Duplicates on the same drive or share are shown as usual (`…/src/foo.v`).
Buffers with unique filenames are not affected.

This is enabled by default on Windows only. See [Configuration](#configuration).

### Optional Nerd Font Icons

If [vim-nerdfont](https://github.com/lambdalisue/vim-nerdfont) is installed, file-type icons can be enabled with:

    let g:airline_two_char_unique_tail_nerdfont = 1

The default is `0` (disabled).

## Examples

| Open buffers | Tabline |
|---|---|
| `proj/alpha/one.v` | `pr/al/one.v` |
| `src/foo.v`, `test/foo.v` | `…/src/foo.v`, `…/test/foo.v` |
| `x/lib/bar.v`, `y/lib/bar.v` | `…/x/…/bar.v`, `…/y/…/bar.v` |
| `C:\proj\foo.v`, `X:\proj\foo.v` (Windows) | `C:/…/foo.v`, `X:/proj/foo.v` ¹ |

¹ Exact output depends on the directory layout; the drive letter or UNC host/share is kept at the head of the name.

## Tested Environments (Author's Environment Only)

- **Vim:** 9.20+
- **OS / Terminals:**
  - Windows 10 / 11 (Terminal / gVim)
  - WSL2 (Ubuntu 24.04)

**Disclaimer:** This plugin is provided "as is" for the author's personal environment. No support or compatibility guarantees are provided for other configurations.

## Installation

Using [vim-plug](https://github.com/junegunn/vim-plug):

    Plug 'gafutek/vim-airline-two-char-unique-tail'

Using [dein.vim](https://github.com/Shougo/dein.vim):

    call dein#add('gafutek/vim-airline-two-char-unique-tail')

## Configuration

Enable the vim-airline tabline and select this formatter in your `.vimrc` or `init.vim`:

    let g:airline#extensions#tabline#enabled = 1
    let g:airline#extensions#tabline#formatter = 'two_char_unique_tail'

The formatter is intentionally not selected automatically by the plugin. Keeping this setting in `.vimrc` or `init.vim` avoids plugin load-order dependencies and keeps formatter selection explicit.

### Options

| Variable | Default | Description |
|---|---|---|
| `g:airline#extensions#tabline#formatter` | (none) | Set to `'two_char_unique_tail'` to use this formatter. |
| `g:airline_two_char_unique_tail_nerdfont` | `0` | `1` shows [vim-nerdfont](https://github.com/lambdalisue/vim-nerdfont) icons. |
| `g:airline_two_char_unique_tail_show_root` | `1` on Windows, `0` elsewhere | Show the drive letter / UNC host when duplicates are on different roots. |

The formatter also respects these standard vim-airline settings:
`g:airline#extensions#tabline#fnamemod`, `g:airline#extensions#tabline#fnamecollapse`, and `g:airline#extensions#tabline#fnametruncate`.

### Nerd Font Icons

If `vim-nerdfont` is installed, enable file-type icons with:

    let g:airline_two_char_unique_tail_nerdfont = 1

To disable the icons:

    let g:airline_two_char_unique_tail_nerdfont = 0

### Drive / UNC Display

To turn off the drive letter / UNC host display on Windows:

    let g:airline_two_char_unique_tail_show_root = 0



## License

MIT License. Copyright (c) 2026

Based on the tabline formatters of [vim-airline](https://github.com/vim-airline/vim-airline) (MIT License), Copyright (c) 2013-2026 Bailey Ling, Christian Brabandt et al.
