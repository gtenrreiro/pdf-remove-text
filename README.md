# pdf-remove-text

Remove text from a PDF and keep everything else exactly as it was.

The text is **deleted** from the page, not covered with a box: it can't be selected,
copied, searched or recovered. Fonts, images, drawings and the position of all other
text are unchanged. Built on [PyMuPDF](https://pymupdf.readthedocs.io/)'s redaction.

## Install

Needs Python 3.9 or newer. Each installer creates a private Python environment, installs
PyMuPDF into it, and adds a `pdf-remove-text` command for the current user. No
administrator rights are needed.

**macOS and Linux** (in a terminal, in this folder):
```bash
./install.sh
```
Installs to `~/.local/share/pdf-remove-text`, with the command in `~/.local/bin`. If that
folder isn't on your `PATH`, the script prints the line to add.

**Windows** (in PowerShell, in this folder):
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```
Installs to `%LOCALAPPDATA%\pdf-remove-text` and adds it to your user `PATH`. Terminals that
were already open don't see the change: close the terminal app completely and reopen it (in
Windows Terminal or VS Code a new tab is not enough), or refresh the current window with:
```powershell
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
```
If `pdf-remove-text` is still "not recognized", run it by its full path:
`& "$env:LOCALAPPDATA\pdf-remove-text\pdf-remove-text.cmd" --help`.

To upgrade, pull the new version and run the installer again. To remove:
`./install.sh --uninstall`, or `install.ps1 -Uninstall`.

## Use

```bash
pdf-remove-text input.pdf "text to remove"
pdf-remove-text input.pdf "first phrase" "second phrase" -o output.pdf
pdf-remove-text input.pdf "secret" --dry-run    # only report where it's found
pdf-remove-text input.pdf "secret" -i           # ignore upper/lower case
```

- Without `-o`, the result is written to `input-cleaned.pdf`; the original is never changed.
- If none of the text is found, nothing is written and the exit code is 1.

**Phrases that wrap onto the next line** are found too: pass the phrase as it reads.
They are matched as a run of whole words, so line breaks and extra spaces don't matter;
the first and last words must be whole words, with any punctuation attached to them.

## Limits

- **The space stays.** Text doesn't reflow: removed words leave a gap. Include
  neighbouring separators (for example `"• 555-0100"`) to remove those too.
- **Text only.** Text that is part of an image, such as a scanned page, can't be found.
- Text drawn in unusual ways (each letter placed separately, some generated PDFs) may
  not match; try `--dry-run` with a shorter piece first.
