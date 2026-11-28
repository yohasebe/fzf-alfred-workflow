# Changelog

## 1.12.1

- `fd` and `fzf` installed with MacPorts are found automatically
- `fd_path` and `fzf_path` may name the folder that holds the executable (issue #1)
- A word excluded with `!` is now excluded in either Unicode form, so `!` works with Japanese words
- A fallback search started with ⌥ is titled as a folder search
- A message is shown when none of the search paths exists, instead of results from an unrelated folder

## 1.12.0

- Modifier keys on a result: ⌘ reveals it in Finder, ⌃ or ⌥ copies its path, ⇧ opens its enclosing folder as before

## 1.11.0

- Search history now records a search when one of its results is chosen, instead of recording every keystroke along the way
- Repeating a search moves it back to the top rather than adding a duplicate
- `fzf-history` collapses repeats, so history files written by earlier versions read as a list of searches too

## 1.10.0

- Filenames stored in either Unicode normalization form are now matched, so a query typed through a Japanese IME finds names macOS saved in decomposed form
- Optional candidate cache makes repeat searches on large search paths instant
- Results can be previewed with Quick Look
- Packages/bundles are handled correctly
- Queries are no longer passed through a shell

## 1.9.2

- A clear error message is shown in Alfred and the debugger when `fd` or `fzf` cannot be located, instead of silently returning no results

## 1.9.1

- `fd` and `fzf` are detected in common Homebrew paths as a safety net for unusual setups (issue #10)

## 1.9.0

- Exclude Pattern(s) setting added to easily exclude common folders (e.g., `node_modules`, `.git`) from search results

## 1.8.0

- Package/bundle handling option added (treat as files by default, optionally as directories)
- Custom package extensions via `package_extensions` environment variable

## 1.7.1

- Environment variable `fd_options_conf` added

## 1.6.2

- Notification on first run after macOS startup

## 1.5.3

- `fzf` and `fd` detection improved

## 1.5.2

- `fzf-history` and `fzf-edit-history` commands added

## 1.4.0

- Better performance
- [Alfred Gallery](https://alfred.app/workflows/yohasebe/fzf/) inclusion

## 1.3.2

- `fzf` and `fd` installation is detected automatically

## 1.3.1

- `fzf-cd-module` hotkey feature added (thanks to pSpitzner)

## 1.3.0

- check-for-update command removed

## 1.2.2

- check-for-update command added

## 1.1.1

- File and directory searches can be set with `-f` and `-d`, respectively (in addition to `^f` and `^d`)

## 1.1.0

- Memorize order option (`memorize`) added, on by default

## 1.0.2

- Search path option (`search_path`) defaults to `~` (home directory)

## 1.0.1

- User configuration made available for Alfred 5
