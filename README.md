# dictionary.nvim

Look up the definition of any word using [dictionaryapi.dev](https://dictionaryapi.dev/).

## Requirements

- Neovim 0.10+
- `curl` in PATH

## Usage

Place cursor on a word and run:

```
:Dictionary
```

Or look up a specific word:

```
:Dictionary hello
```

From Lua (for keymaps):

```lua
require("dictionary").lookup()
```

The popup displays each meaning in its own section with part of speech, numbered definitions, and examples. Close with `q` or `<Esc>`.

## Installation

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ "andrewwillette/dictionary.nvim" }
```
