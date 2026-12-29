# Other editors

Wyve has the syntax of Objective-C, so [clangd](https://clangd.llvm.org) can read it, and with it any editor that speaks to
clangd. For Xcode, see [Xcode](xcode.md).

```console
$ wyvec clangd        # in the top folder of your sources, or `wyvec clangd folder`
```

This writes `.clangd` and the folder `.wyve`. No path in them depends on your machine, so they can be committed. Run it again
after an update of `wyvec`. It never writes over a `.clangd` of your own. Other files, as of C, are read as before.

Then tell the editor that `.wyv` is Objective-C.

VS Code, with the extension clangd, in `settings.json`:

```json
"files.associations": { "*.wyv": "objective-c" }
```

Neovim 0.11 or later:

```lua
vim.filetype.add({ extension = { wyv = "objc" } })
vim.lsp.config("clangd", { cmd = { "clangd", "--enable-config" }, filetypes = { "c", "cpp", "objc", "objcpp" } })
vim.lsp.enable("clangd")
```

The clangd of Xcode reads `.clangd` only with `--enable-config`; for VS Code that goes into `clangd.arguments`.

## What works

Completion, what a name is with its `///` comment, jumping to definitions, finding uses, and renaming. Look over a renaming
before you keep it: a use that clang could not read is not renamed. It reads less well what is not Objective-C, as
[Xcode's editor](xcode.md#the-editor) does.

No mistakes are shown while you type, as clangd would call right Wyve wrong. `wyvec check` shows them.
