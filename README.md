# Articulator

Articulator is a free, open-source notes app for macOS. Write offline, organize notes in folders, and ask for help when you’re stuck on a word, a phrase, or a sentence.

| Shortcut | What it does |
| --- | --- |
| ⌘J | Find a word at the cursor or replace a selected description. |
| ⌘I | Find an idiom or phrase. |
| ⌘L | Preview a clearer version of the selected text. |
| ⌘. | Hide or restore the sidebars. |

Press Return to accept a suggestion or Escape to dismiss it.

## Writing assistance

Bring your own [Gemini API key](https://aistudio.google.com/apikey). Enter it under **Writing → Gemini Access** or when you first ask for help. You can keep it in memory for the session or save it in macOS Keychain. Google’s usage limits and charges may apply.

Notes autosave locally. Typing and selecting text never trigger AI requests. When you ask for help, Articulator sends your selection and up to 1,200 characters before it and 240 after it directly to Google. Looking up a meaning also sends the chosen expression. Related searches include earlier suggestions.

## Optional vocabulary

Gemini works without any vocabulary files. To add your own, create `~/Library/Application Support/Articulator/Lexicon/` and add either file with one entry per line:

| File | Example |
| --- | --- |
| `words.md` | `**wistful** - a little sad about something you miss` |
| `idioms-and-phrases.md` | `**play it by ear** - decide as you go` |

⌘J and ⌘L send the single-word headings to Google. ⌘I asks before sharing phrase headings each session. Definitions and examples stay local. Save your edits and the next request picks them up.

## Build

You’ll need macOS 26 or later, Xcode with the macOS 26 SDK or later, and [XcodeGen](https://github.com/yonaskolb/XcodeGen). From the repository root:

```sh
brew install xcodegen
make -C app run
```

## License and credits

Articulator’s code is available under the [MIT License](LICENSE). [GRDB.swift](https://github.com/groue/GRDB.swift) handles SQLite storage. The icon takes inspiration from Apple’s App Store icon. See [credits and third-party notices](app/Notices.txt).

[Manrope](app/Fonts/Manrope-OFL.txt) and [Inter](app/Fonts/Inter-OFL.txt) are bundled under the SIL Open Font License 1.1.
