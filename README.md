# <img src="./files/fzf-alfred-icon.png" height="48" alt=""/> fzf-alfred-workflow

An [Alfred](https://www.alfredapp.com/) workflow that finds files and folders by the words in their path, using [fzf](https://github.com/junegunn/fzf) and [fd](https://github.com/sharkdp/fd).

<img src="./files/fzf-alfred-screenshot.png" width="500" alt="Alfred showing the FZF Search keyword"/>

## What it does

- **Matches the whole path.** The words you type are looked for in folder names as well as the filename, [in any order](#searching).
- **Files, folders or both.** Add `^f` or `^d` to a search to [keep one kind](#files-only-or-folders-only).
- **Starts from wherever you are.** A keyword, a fallback search, a hotkey, or a [folder you have selected](#starting-a-search).
- **Acts on what it finds.** [Open a result](#acting-on-a-result), open its enclosing folder, reveal it in Finder, or copy its path.
- **Remembers your searches.** [Search history](#search-history) keeps the searches that led somewhere and lets you run them again.
- **Matches names however macOS stored them.** A name typed through a Japanese IME finds files saved in either Unicode form.

<img src="./files/how-it-works.svg" width="730" alt="The query “fzf summary budget 2024” typed in the reverse of the order the words appear in the path, with a connector from each word to where it matches"/>

### Why not just use Alfred's own file search?

Alfred's built-in file search is very good at the question *what was that file called?* It matches names through Spotlight's index, and it can look inside files.

This workflow answers a different question: *whereabouts in my folders was that thing?* It matches the **whole path**, so the folders a file sits in are part of what you search, and the words can arrive in any order.

| | Alfred's file search | This workflow |
| --- | --- | --- |
| Matches against | file and folder names | the whole path, folders included |
| Word order | as written | any order |
| Needs Spotlight's index | yes | no — `fd` walks the folders itself |
| Searches inside files | yes | no |

The difference is most noticeable in folders Spotlight indexes unevenly — cloud storage such as Dropbox or OneDrive is the usual case — and whenever the thing you actually remember is not the filename but the route to it.

## Getting started

### Installing

The workflow needs Alfred 5 with the [Powerpack](https://www.alfredapp.com/powerpack/).

- **From [Alfred Gallery](https://alfred.app/workflows/yohasebe/fzf/).** Alfred offers to install `fzf` and `fd` for you.
- **By hand.** [Download the workflow](https://github.com/yohasebe/fzf-alfred-workflow/raw/main/fzf-alfred-workfow.alfredworkflow), open it, and install the two tools yourself:

  ```shell
  brew install fzf fd
  ```

`fzf` and `fd` are found automatically when installed with [Homebrew](https://brew.sh/) or [MacPorts](https://www.macports.org/). If they live anywhere else, see [fd or fzf not found](#fd-or-fzf-not-found).

### Your first search

<img src="./files/flow-search.svg" width="760" alt="Three steps: type fzf and some words and press Return; files and folders whose path contains every word are listed; adding ^f keeps files only"/>

1. Type `fzf`, a space, and one or more words. Press ⏎.
2. Files and folders under your search path whose path contains all of the words are listed, up to 100 by default. Keep typing to narrow the list.
3. Press ⏎ on a result to open it.

Out of the box the search path is your home folder. To search somewhere else, change [Search Path(s)](#configuration).

## Using the workflow

### Searching

Each word has to appear somewhere in the path, as you typed it. The words are independent: their order does not matter, and they may land in different folder names.

| You type | It matches |
| --- | --- |
| `budget report` | paths containing both `budget` and `report` |
| `Budget` | paths containing `Budget` with that capitalisation. `budget` in lower case matches either |
| `budget !draft` | paths containing `budget` but not `draft` |
| `budget .xlsx$` | paths containing `budget` and ending in `.xlsx` |

A result is shown by the last two parts of its path, with the folder above them underneath.

### Files only, or folders only

Add `^f` to a search for files only, or `^d` for folders only. `-f` and `-d` do the same. They can go anywhere among the words.

```
budget report ^f
```

You can also decide before the search starts: hold ⌘ while pressing ⏎ on `FZF Search` for files only, or ⌥ for folders only.

### Acting on a result

<img src="./files/result-actions.svg" width="760" alt="Keys on a result: Return opens it, Shift-Return opens its enclosing folder, Command-Return reveals it in Finder, Control-Return or Option-Return copies its path"/>

| Key | Action |
| --- | ------ |
| ⏎ | Open the file or folder |
| ⇧⏎ | Open its enclosing folder |
| ⌘⏎ | Reveal it in Finder |
| ⌃⏎ or ⌥⏎ | Copy its path to the clipboard |

Copying is on two modifiers because Alfred's "Show Actions with Control" setting, if you have it on, opens the action panel before ⌃ reaches the workflow. With that setting on, use ⌥⏎.

Alfred's own preview key also works on a result, so you can look inside a file without opening it.

### Starting a search

| From | How | Setup |
| --- | --- | --- |
| Keyword | Type `fzf` and your words | none |
| Fallback search | Type your words into Alfred and choose `FZF Fallback Search` | Alfred Preferences → Features → Default Results → Setup fallback results → add the workflow trigger |
| A folder | Select a folder, show Alfred's actions for it, and choose `FZF Search from Here`. That folder replaces the search path for this one search | Alfred Preferences → Features → Universal Actions → Actions → check Workflow File Actions |
| Hotkey | Press the hotkey and type your words | Open the workflow in Alfred Preferences and set a key on `fzf workflow activation hotkey`, or on `fzf workflow activation hotkey (only folders)` to search folders only |

⌘ and ⌥ choose files only or folders only on the fallback search as well.

### Search history

A search is recorded when you open one of its results with ⏎ or ⇧⏎, not while you are typing it, so the history holds searches that led somewhere. Repeating a search moves it back to the top instead of adding a second copy.

What is recorded is the words. `^f` and `^d` are not kept, nor is the folder a search from a folder started in, so a search run again from the history looks for files and folders under your search path.

- `fzf-history` lists your past searches, most recent first, each with the time you last made it. Type to filter the list; press ⏎ to run a search again.
- `fzf-edit-history` hands the history file to Alfred, so you can open it in an editor and remove lines.

The history is a plain text file, `fzf-search-history.txt`, in the workflow's data folder on your Mac. Each line is a time and a search separated by `|`. The workflow sends nothing anywhere.

Both commands can be given hotkeys: open the workflow in Alfred Preferences and set a key on `fzf history search hotkey` or `fzf history edit hotkey`.

## Configuration

Open the workflow in Alfred Preferences and choose **Configure Workflow**.

<img src="./files/config.svg" width="760" alt="The workflow's configuration: Num of candidates, Search Path(s), Memorize Order, Max Num of Past Searches, Treat Packages as Directories, Exclude Pattern(s), Candidate Cache (seconds)"/>

| Setting | What it does | Default |
| --- | --- | --- |
| Num of candidates | The most results a search shows | `100` |
| Search Path(s) | The folders searched, with everything beneath them. Separate several with semicolons | `~` |
| Memorize Order | Lets Alfred move the results you choose most often to the top | off |
| Max Num of Past Searches | How many searches the history keeps. `0` keeps none | `1000` |
| Treat Packages as Directories | Searches inside packages such as `.app`. See [Packages](#packages) | off |
| Exclude Pattern(s) | Names to leave out, separated by semicolons. See [Leaving things out](#leaving-things-out) | `node_modules;.git;` |
| Candidate Cache (seconds) | Reuses the list of files for this many seconds. See [Searches are slow](#searches-are-slow) | `0` |

### Leaving things out

Four things are left out of a search unless you change them:

- **Names in Exclude Pattern(s).** A pattern is matched against the name of every file and folder beneath the search path, wherever it is, so `node_modules` leaves out every `node_modules` folder and its contents. Wildcards work: `*.log`, `*cache*`.
- **Folders named `Library`.** This is what keeps `~/Library` out of a search of your home folder. To search cloud storage, which lives there, add it as a search path of its own: `~; ~/Library/CloudStorage/`.
- **Hidden files**, whose names start with a dot.
- **Files your ignore files name.** Inside a Git repository, whatever its `.gitignore` leaves out is left out here too, as is anything listed in a `.ignore` or `.fdignore` file.

The last three come from `fd`, and are changed through the workflow's environment variable `fd_options_conf`, which holds extra [options for `fd`](https://github.com/sharkdp/fd#command-line-options). Its default is `--exclude Library`. Setting it to `--exclude Library --no-ignore`, for example, stops ignore files from applying; `--hidden` includes hidden files. Whatever you set replaces the default, so leave `--exclude Library` in unless you want those folders searched.

To edit it, open the workflow in Alfred Preferences and click the `[x]` button. The value is split into arguments the way a shell would split it, and a leading `~` is expanded, but wildcards are passed to `fd` as written.

### Packages

Applications and some documents are folders that Finder shows as single files. The workflow treats them the same way: a package is found as a file, and what is inside it is not searched.

| Search | Treat Packages as Directories off | on |
| --- | --- | --- |
| Files and folders | packages are listed; their contents are not | everything, package contents included |
| `^f` | files and packages | all files, those inside packages included |
| `^d` | folders that are not packages | all folders, packages included |

These extensions count as packages: `.app`, `.bundle`, `.framework`, `.plugin`, `.kext`, `.key`, `.pages`, `.numbers`, `.sketch`, `.xcodeproj`, `.playground`, `.photoslibrary`, `.xcassets`.

To add more, set the environment variable `package_extensions` to a comma-separated list, with or without the dots:

```
graffle, rtfd, band
```

## Troubleshooting

### fd or fzf not found

Alfred shows `fd not found`, `fzf not found`, or both. Install them with `brew install fzf fd`, or let Alfred do it: Alfred Preferences → Workflows → Alfred Gallery → Resolve Dependencies.

If they are installed somewhere the workflow does not look, add the environment variables `fd_path` and `fzf_path`, each set to the executable or to the folder that holds it.

### No results found

- A word has to appear in the path exactly as typed. `bdgt` does not find `budget`.
- A word containing a capital letter matches only that capitalisation.
- The file may be [left out](#leaving-things-out): in a folder named `Library`, hidden, named by a `.gitignore`, or matched by Exclude Pattern(s).
- A search path that does not exist is not searched. If none of them exists, Alfred shows `Search path not found`. Check Search Path(s).

### Searches are slow

Walking the search path is the slow part of a search, and it happens again for every character you type. Set **Candidate Cache (seconds)** to, say, `60`: the list of files from a walk is then reused for a minute, so the characters you type after the first do not wait for another one. Files, folders and both are separate lists, each walked once. The trade-off is that a file created in the last few seconds may not appear yet.

The first search after starting your Mac can take longer than the rest, and says so while it runs.

### A search is missing from the history

Only ⏎ and ⇧⏎ on a result record the search. Revealing a result in Finder or copying its path does not.

## Changelog

See [CHANGELOG.md](./CHANGELOG.md).

## Acknowledgments

The workflow's icon is used under the [Simplified Pixabay License](https://pixabay.com/ja/service/license/).

## Author

Yoichiro Hasebe (<yohasebe@gmail.com>)

## License

The MIT License

## Disclaimer

The author of this software takes no responsibility for any damage that may result from using it.
