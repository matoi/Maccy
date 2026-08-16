> [!WARNING]
> **Beware of fake websites impersonating Maccy.** Malicious sites (such as `maccyapp.net` and `maccyapp.com`) distribute malware disguised as Maccy. [**maccy.app**](https://maccy.app) is the **only** official website.

<img width="128px" src="https://maccy.app/img/maccy/Logo.png" alt="Logo" />

# [Maccy](https://maccy.app)

[![Downloads](https://img.shields.io/github/downloads/p0deje/Maccy/total.svg)](https://github.com/p0deje/Maccy/releases/latest)
[![Build Status](https://img.shields.io/bitrise/716921b669780314/master?token=3pMiCb5dpFzlO-7jTYtO3Q)](https://app.bitrise.io/app/716921b669780314)

Maccy is a lightweight clipboard manager for macOS. It keeps the history of what you copy
and lets you quickly navigate, search, and use previous clipboard contents.

Maccy works on macOS Sonoma 14 or higher.

<!-- vim-markdown-toc GFM -->

* [Features](#features)
* [Install](#install)
* [Usage](#usage)
* [Advanced](#advanced)
  * [Migemo Search](#migemo-search)
    * [Search behavior](#search-behavior)
    * [Dictionary setup](#dictionary-setup)
    * [Input source behavior](#input-source-behavior)
    * [Building this fork](#building-this-fork)
    * [Licensing and packaged files](#licensing-and-packaged-files)
  * [Ignore Copied Items](#ignore-copied-items)
  * [Ignore Custom Copy Types](#ignore-custom-copy-types)
  * [Speed up Clipboard Check Interval](#speed-up-clipboard-check-interval)
* [FAQ](#faq)
  * [Why doesn't it paste when I select an item in history?](#why-doesnt-it-paste-when-i-select-an-item-in-history)
  * [When assigning a hotkey to open Maccy, it says that this hotkey is already used in some system setting.](#when-assigning-a-hotkey-to-open-maccy-it-says-that-this-hotkey-is-already-used-in-some-system-setting)
  * [How to restore hidden footer?](#how-to-restore-hidden-footer)
  * [How to ignore copies from Universal Clipboard?](#how-to-ignore-copies-from-universal-clipboard)
  * [My keyboard shortcut stopped working in password fields. How do I fix this?](#my-keyboard-shortcut-stopped-working-in-password-fields-how-do-i-fix-this)
* [Translations](#translations)
* [Motivation](#motivation)
* [License](#license)

<!-- vim-markdown-toc -->

## Features

* Lightweight and fast
* Keyboard-first
* Migemo-powered Japanese search (this fork)
* Secure and private
* Native UI
* Open source and free

## Install

This branch does not currently publish a prebuilt Migemo-enabled application.
To use the features documented below, build this fork from source as described
in [Building this fork](#building-this-fork).

The releases and Homebrew commands below install upstream Maccy and do not
include the Migemo features from this branch. Download upstream Maccy from its
[releases](https://github.com/p0deje/Maccy/releases/latest) page, or use
[Homebrew](https://brew.sh/):

```sh
brew install maccy
```

## Usage

1. <kbd>SHIFT (⇧)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>C</kbd> to popup Maccy or click on its icon in the menu bar.
2. Type what you want to find.
3. To select the history item you wish to copy, press <kbd>ENTER</kbd>, or click the item, or use <kbd>COMMAND (⌘)</kbd> + `n` shortcut.
4. To choose the history item and paste, press <kbd>OPTION (⌥)</kbd> + <kbd>ENTER</kbd>, or <kbd>OPTION (⌥)</kbd> + <kbd>CLICK</kbd> the item, or use <kbd>OPTION (⌥)</kbd> + `n` shortcut.
5. To choose the history item and paste without formatting, press <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + <kbd>ENTER</kbd>, or <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + <kbd>CLICK</kbd> the item, or use <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + `n` shortcut.
6. To delete the history item, press <kbd>OPTION (⌥)</kbd> + <kbd>DELETE (⌫)</kbd>.
7. To see the full text of the history item, wait a couple of seconds for tooltip.
8. To pin the history item so that it remains on top of the list, press <kbd>OPTION (⌥)</kbd> + <kbd>P</kbd>. The item will be moved to the top with a random but permanent keyboard shortcut. To unpin it, press <kbd>OPTION (⌥)</kbd> + <kbd>P</kbd> again.
9. To clear all unpinned items, select _Clear_ in the menu, or press <kbd>OPTION (⌥)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>DELETE (⌫)</kbd>. To clear all items including pinned, select _Clear_ in the menu with  <kbd>OPTION (⌥)</kbd> pressed, or press <kbd>SHIFT (⇧)</kbd> + <kbd>OPTION (⌥)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>DELETE (⌫)</kbd>.
10. To disable Maccy and ignore new copies, click on the menu icon with <kbd>OPTION (⌥)</kbd> pressed.
11. To ignore only the next copy, click on the menu icon with <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> pressed.
12. To customize the behavior, check "Preferences…" window, or press <kbd>COMMAND (⌘)</kbd> + <kbd>,</kbd>.

## Advanced

### Migemo Search

This fork adds Japanese incremental search powered by
[C/Migemo](https://github.com/koron/cmigemo). It lets a Roman-letter query such
as `nihon` match clipboard entries containing `日本`, without switching the
input method to Japanese.

#### Search behavior

Select **Migemo (Japanese)** under **Preferences > General > Search**.

Migemo mode searches in this order:

1. Compile the Roman-letter query with Migemo and search clipboard item titles.
2. If Migemo is unavailable or returns no candidates, run the fuzzy search.

Migemo and fuzzy results are not merged. A successful Migemo search is used as
is; fuzzy search is only the fallback.

#### Dictionary setup

The app intentionally does not bundle or redistribute a Japanese dictionary.
To enable Migemo search:

1. Open **Preferences > General**.
2. Find **Migemo dictionary** and click **Download Page**.
3. Download `SKK-JISYO.L.gz` from the
   [SKK dictionary project](https://skk-dev.github.io/dict/), or use an existing
   `SKK-JISYO.L` file.
4. Click **Import SKK Dictionary...** and select the downloaded file.
5. Confirm that the dictionary status changes to **Imported**.

Maccy accepts gzip-compressed or uncompressed SKK dictionaries encoded as
UTF-8, EUC-JP, or Shift-JIS. It converts the selected dictionary locally and
stores the result only in the Maccy Application Support directory. The original
file is not modified. Use **Replace SKK Dictionary...** to update it or
**Remove** to disable Migemo dictionary lookup.

If no dictionary is installed, selecting Migemo remains safe: searches fall
back to fuzzy matching.

#### Input source behavior

Enable **Switch to ASCII input when opening** under
**Preferences > General > Search** to temporarily switch to Roman/ASCII input
when the Maccy popup opens. Maccy restores the input source that was active
before the popup appeared when the popup closes, including after text has been
entered in the search field.

#### Building this fork

Choose a bundle identifier before building. The repository intentionally does
not provide a default identifier, so neither the upstream identifier nor the
fork owner's namespace is reused by derived builds. For a persistent local
setting:

```sh
cp Config/Local.xcconfig.example Config/Local.xcconfig
# Edit MACCY_BUNDLE_ID in Config/Local.xcconfig, then:
scripts/build-migemo-app.sh
```

`Config/Local.xcconfig` is ignored by Git. You can instead set the identifier
for a single build:

```sh
MACCY_BUNDLE_ID=com.example.MaccyMigemo scripts/build-migemo-app.sh
```

By default, the script builds for the current Mac and applies an ad-hoc
signature suitable for local use. A signing certificate is not required, but
an ad-hoc signature has a different identity after each rebuild. For a stable
local identity, create a self-signed code-signing certificate in Keychain and
add its name to the ignored local configuration:

```xcconfig
MACCY_BUNDLE_ID = com.example.MaccyMigemo
CODESIGN_IDENTITY = Local Development Code Signing
```

Keep that certificate and its private key in the login keychain. Rebuilds that
use the same bundle identifier and certificate retain the same signing
identity. Moving to or from this certificate can require macOS permissions to
be granted once more. A self-signed certificate is for local use only; it does
not replace Developer ID signing and notarization for distribution. Because
the private key stays in the local keychain and `Config/Local.xcconfig` is not
tracked, this setup is specific to that Mac and is not transferred with the
repository; another machine uses ad-hoc signing unless configured separately.

To use a locally installed Apple Development or Developer ID certificate,
specify its identity in `Config/Local.xcconfig` or explicitly for one build.
The script stops instead of silently falling back to ad-hoc signing if the
identity cannot be found:

```sh
CODESIGN_IDENTITY="Developer ID Application: Example (TEAMID)" \
DEVELOPMENT_TEAM=TEAMID \
scripts/build-migemo-app.sh
```

Formal distribution also requires the bundle identifier to be registered for
the selected development team. Notarization is not performed by this script.
`CONFIGURATION` and `MACCY_ARCHS` can be used to override the default `Debug`
configuration and current-machine architecture.

After signing, the script copies the app to
`~/Applications/Maccy Migemo.app` and verifies the installed copy. Keeping the
app at a stable user-application path allows macOS privacy settings and login
items to refer to it reliably. Set `MACCY_INSTALL_APP` to another absolute
`.app` path to use a different destination, or set it to an empty value to
leave the result only in Derived Data:

```sh
MACCY_INSTALL_APP="$HOME/Applications/Maccy Test.app" scripts/build-migemo-app.sh
MACCY_INSTALL_APP= scripts/build-migemo-app.sh
```

The build uses `scripts/prepare-cmigemo.sh` to fetch and compile a pinned
C/Migemo revision. Set `CMIGEMO_SOURCE` to use an existing checkout instead:

```sh
CMIGEMO_SOURCE=/path/to/cmigemo scripts/build-migemo-app.sh
```

Generated source archives, build products, dynamic libraries, and dictionaries
are written to ignored build directories and are not committed to this
repository.

#### Licensing and packaged files

The built app contains the C/Migemo dynamic library, its four character
conversion tables, and the C/Migemo MIT license. It does not contain
`SKK-JISYO.L` or a generated `migemo-dict`. Dictionary download, conversion,
and storage happen on the user machine so the SKK dictionary remains separate
from this MIT-licensed repository and application bundle.

### Ignore Copied Items

The `defaults` commands in this section need the bundle identifier chosen for
your build. `Config/Local.xcconfig` is read by the build script but is not
loaded into your shell, so export the same identifier before running them:

```sh
export MACCY_BUNDLE_ID=com.example.MaccyMigemo
defaults write "$MACCY_BUNDLE_ID" ignoreEvents true # default is false
```

This is useful if you have some workflow for copying sensitive data. You can set `ignoreEvents` to true, copy the data and set `ignoreEvents` back to false.

You can also click the menu icon with <kbd>OPTION (⌥)</kbd> pressed. To ignore only the next copy, click with <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> pressed.

### Ignore Custom Copy Types

By default Maccy will ignore certain copy types that are considered to be confidential
or temporary. The default list always include the following types:

* `org.nspasteboard.TransientType`
* `org.nspasteboard.ConcealedType`
* `org.nspasteboard.AutoGeneratedType`

Also, default configuration includes the following types but they can be removed
or overwritten:

* `com.agilebits.onepassword`
* `com.typeit4me.clipping`
* `de.petermaurer.TransientPasteboardType`
* `Pasteboard generator type`
* `net.antelle.keeweb`

You can add additional custom types using settings.
To find what custom types are used by an application, you can use
free application [Pasteboard-Viewer](https://github.com/sindresorhus/Pasteboard-Viewer).
Simply download the application, open it, copy something from the application you
want to ignore and look for any custom types in the left sidebar. [Here is an example
of using this approach to ignore Adobe InDesign](https://github.com/p0deje/Maccy/issues/125).

### Speed up Clipboard Check Interval

By default, Maccy checks clipboard every 500 ms, which should be enough for most users. If you want
to speed it up, you can change it with `defaults`:

```sh
defaults write "$MACCY_BUNDLE_ID" clipboardCheckInterval 0.1 # 100 ms
```

## FAQ

### Why doesn't it paste when I select an item in history?

1. Make sure you have "Paste automatically" enabled in Preferences.
2. Make sure "Maccy" is added to System Settings -> Privacy & Security -> Accessibility.

### When assigning a hotkey to open Maccy, it says that this hotkey is already used in some system setting.

1. Open System settings -> Keyboard -> Keyboard Shortcuts.
2. Find where that hotkey is used. For example, "Convert text to simplified Chinese" is under Services -> Text.
3. Disable that hotkey or remove assigned combination ([screenshot](https://github.com/p0deje/Maccy/assets/576152/446719e6-c3e5-4eb0-95fb-5a811066487f)).
4. Restart Maccy.
5. Assign hotkey in Maccy settings.

### How to restore hidden footer?

1. Open Maccy window.
2. Press <kbd>COMMAND (⌘)</kbd> + <kbd>,</kbd> to open preferences.
3. Enable footer in Appearance section.

If for some reason it doesn't work, run the following command in Terminal.app:

```sh
defaults write "$MACCY_BUNDLE_ID" showFooter 1
```

### How to ignore copies from [Universal Clipboard](https://support.apple.com/en-us/102430)?

1. Open Preferences -> Ignore -> Pasteboard Types.
2. Add `com.apple.is-remote-clipboard`.

### My keyboard shortcut stopped working in password fields. How do I fix this?

If your shortcut produces a character (like `Option+C` → "ç"), macOS security may block it in password fields. Use [Karabiner-Elements](https://karabiner-elements.pqrs.org/) to remap your shortcut to a different combination like `Cmd+Shift+C`. [See detailed solution](docs/keyboard-shortcut-password-fields.md).

## Translations

The translations are hosted in [Weblate](https://hosted.weblate.org/engage/maccy/).
You can use it to suggest changes in translations and localize the application to a new language.

[![Translation status](https://hosted.weblate.org/widget/maccy/multi-auto.svg)](https://hosted.weblate.org/engage/maccy/)

## Motivation

There are dozens of similar applications out there, so why build another?
Over the past years since I moved from Linux to macOS, I struggled to find
a clipboard manager that is as free and simple as [Parcellite](http://parcellite.sourceforge.net),
but I couldn't. So I've decided to build one.

Also, I wanted to learn Swift and get acquainted with macOS application development.


## License

[MIT](./LICENSE)
