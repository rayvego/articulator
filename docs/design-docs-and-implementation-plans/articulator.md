# Articulator product decisions

Read this and the [implementation plan](articulator-plan.md) at the start of each session and after context compaction. Update this file when a decision changes. It supersedes the archived [passive assistant](../archive/old-prd.md) and [suggestions](../archive/suggestions-prd.md) PRDs for v1.

Articulator is a native Mac notes app. You can write, save, and reopen notes without a model or a network connection. Writing assistance runs only when you ask for it.

**Version 1.2 (build 23).** Daily use starts with local notes, folders, Trash, Focus Mode, word and phrase lookup, and clarity rewrites. Craft is deferred. The helper lists only the three available writing commands.

Ship no vocabulary lists. For each applicable request, use the corresponding local Markdown file in `~/Library/Application Support/Articulator/Lexicon/` if present. The author's files are symlinks to the Rayvel lexicon. Without a file, use Gemini’s general vocabulary. Never package private Markdown, definitions, or source examples.

> "none of these trigger on their own"

Typing, pausing, selecting text, and opening a note never trigger assistance. There is no passive highlighting or monitoring of other apps. Autosave works independently.

## Writing and revising

| Command | When you use it | What matters most |
| --- | --- | --- |
| Find a word | Mid-sentence, at the cursor | Get useful choices on screen fast enough to keep writing. |
| Find an idiom or phrase | At the cursor or with a description selected | Find a multiword expression that fits the sentence. |
| Rewrite for clarity | With a sentence selected | Preserve meaning and voice. A normal AI response time is fine. |
| Find Rayvel patterns | With a sentence selected on a second pass | Find a genuinely useful technique. A longer wait is fine. |

Each command has its own shortcut. You can keep typing while the helper works. The helper never changes the note on its own.

### Find a word

⌘J and ⌘I show a floating panel when the helper is closed. Keep the writing width and scroll position fixed. Place the panel away from the caret. If the helper is already open, use it for suggestions and leave it open after dismissal.

When you stop at "it's more like ..." or "there's nothing to ...", invoke the command at the gap. The preceding lines give the model context. You can also ask specifically for an adjective or adverb. The helper shows several choices without definitions. You can insert one at the cursor or dismiss the list.

Rayvel's uncommon vocabulary must have a chance to surface even when the model would never suggest it unaided. Include actual lexicon entries **before the final ranking**. Checking a generic answer against the lexicon afterward only identifies coincidences. It cannot recover an omitted word.

Rank Rayvel and general vocabulary together for meaning, grammatical fit, and register. A common word can win. Never force a Rayvel result when none fits.

At the cursor, ⌘J offers up to eight completions. When you select text first, ⌘J treats it as a description of what you mean. Accepting a choice replaces only that description. Escape leaves the note alone. Single words are preferred. Short phrases are welcome when they express the idea better.

If the description or cursor context consists only of obvious keyboard mashing or punctuation, ask for more context locally. Gemini can also decline unclear input. Never interpret random typing as a request for words about confusion.

When the feeling is ambiguous, cover several plausible interpretations. When context establishes the feeling, explore nuances within it. More like this explores a chosen sense without editing the note. Back restores the previous choices. Natural favors everyday phrasing, Precise defaults to the closest fit, and Adventurous allows unusual expressions. All three consider Rayvel and preserve grammar and intent.

For example, "He explained the fix fluently but skipped the hard part" gives **glibly** a reason to appear. "He assumed without a second thought that everyone agreed" points toward **blithely**. Both entries occur in Rayvel. Use the distinction to test whether earlier lines affect the suggestions.

Request a meaning for one suggestion to see a short definition followed by two numbered example sentences. Both examples use the chosen expression in the same sense as the passage. For "a pointed observation", explain the implied criticism. Omit the senses about physical shape.

Use ↑ and ↓ to choose, Tab for a meaning, → for related suggestions, ← to return, and Return to accept. The part of speech starts at Any on each lookup. The app remembers the last style.

The first implementation requests Gemini 3.5 Flash. Before the first lookup, explain what Google receives and request a key. Keep it in memory unless the writer chooses Keychain. Each lookup sends up to 1,200 characters before and 240 after the target, and any selected description (maximum 2,000 UTF-16 units). Suggestions include the local word headings if present. Related suggestions add the chosen word and previous choices. Meanings send the passage and chosen expression only. Never send the source definitions or examples.

### Find an idiom or phrase

⌘I is a separate command. It offers up to eight idioms or phrases of two to twelve words. Use the same keyboard controls as ⌘J, including Tab for the meaning and two examples. The phrase style preference is independent. There is no part-of-speech filter.

If `idioms-and-phrases.md` exists, the first phrase request each session asks whether to include its headings alongside general vocabulary. Some headings contain complete sentences. General Only omits the bank. Both options send the selected description and nearby context to Google. The dedicated phrase bank is exclusive to ⌘I.

### Rewrite for clarity

Select a passage and press ⌘L. Review one version in the helper. Return or Replace selection accepts it. Escape dismisses it. Undo restores the original. Typing, moving the selection or switching notes cancels the preview.

First cut filler and false starts. Then bring the point forward or untangle clauses where needed. Finally consider whether a single Rayvel word can replace a longer description in the same register. Keep meaningful uses of “like” and genuine uncertainty. Leave clear text alone and decline edits that need missing information.

The current implementation uses the Gemini Flash endpoint and the same optional word list as ⌘J. It sends the selection (up to 2,000 UTF-16 units) and the same limited surrounding context. Source examples, definitions and historical drafts stay local. Show only a complete preview. Preserve leading and trailing whitespace.

Keep facts, intent, uncertainty, and voice. "It might help" must never become "It will help." Leave clear writing alone. Keep craft recommendations separate from this command.

Gemini judges wording and meaning. Let the writer review complete rewrites without local keyword, number or grammar checks. Preserve the courtesy of a request without requiring the same modal verb. “If you could let us know” can become “Please let us know.”

### Find Rayvel patterns (after v1)

> "i'd use it only on the second pass of the doc."

The helper shows applicable techniques from Rayvel, why each fits the selection, and the library example when available. You decide how to use the technique and write the revision yourself. This command offers no replacement sentence. It can say that nothing fits.

For example, "He was remarkably confident for someone who was consistently wrong" offers two qualities that can combine into a comic payoff. Rayvel's **A then B then AB** pattern might fit a playful paragraph. The same device could undermine a serious account. The helper should consider the surrounding passage and your taste even when the subject shares no words with the pattern description.

## Editor

The center is a plain text editor. The left sidebar holds saved notes and folders. The right sidebar holds the helper. Both can collapse so the editor can occupy the window. Notes save locally and automatically.

### Local notes

Store `created_at` and `updated_at` as UTC ISO 8601 timestamps with milliseconds. Both start when a note is created. Only a saved change to the body advances `updated_at`. Leave unknown dates on older notes null. Reusing a blank note preserves its original creation date.

Open the last selected note at launch. Start with a blank note on first use. Use the first nonempty line for the title and show "New Note" when blank. ⌘N and the compose button reuse a blank note in the current folder before creating one. A folder’s plus button follows the same rule in that folder. Whitespace alone counts as blank. Keep one level of folders and a general Notes section. Drag a note onto a folder heading or any note in the destination folder, or use the note's context menu.

Use File → Move Note to Trash, or right-click a note and choose Move to Trash. Deleting the last note opens a blank note. Trash appears in the sidebar when it contains notes and never empties automatically. Restore opens the note in its original folder, or in Notes if the folder is gone. Permanent deletion requires confirmation.

⌘Backspace deletes to the beginning of the line. Keep AppKit’s native undo and redo for typing. Start a new group on Return or after a pause of at least one second. Switching notes clears undo history.

Expand Trash and click Delete All… to permanently remove all trashed notes. The confirmation shows how many notes will be removed.

Right-click a folder and choose Delete Folder to remove it after confirmation. Its active notes move to Notes. Trashed notes stay in Trash.

The editor owns unsaved text. After a typing pause, send a snapshot to the serial SQLite writer. Before switching notes or quitting, finish saving the latest text. If the write fails, keep the draft open, show an error, and allow retry with ⌘S. Never let undo from one note change another. Use one font preference across notes.

### Window and typography

Hover over the editor’s bottom-right corner for a floating word count. With text selected, show the selection and total together. The badge reserves no space and ignores clicks. Hide it in Focus Mode and while inactive. View → Show Word Count enables hover by default and remembers the preference.

When Articulator loses focus, replace the note title with “Articulator” and increase the Gaussian blur radius to 7 over 100 ms. Keep the shapes of lines visible. Clear it in 180 ms on return. Reduce Motion makes both changes immediate. This protects against casual glances. It does not lock notes or control macOS window previews.

Type `---` alone on a line for a one-point divider. It follows the text margins as the editor resizes. Keep the three hyphens in the saved note. The third hyphen moves the caret to a blank line below. From the start of that line, Backspace, Left or Up selects the whole divider. Backspace then removes it. Keep automatic dash substitution off in the editor.

Type `_rich_` to display *rich*, or select a word or single-line phrase and choose Edit → Italic (⌘⇧I). Repeat to remove the emphasis. ⌘I still finds phrases. The note keeps the underscores as plain text. Hide paired markers in the editor and titles. Leave underscores inside identifiers alone.

When the caret lands on a divider, select it as a single full-width line, including at the end of a note.

On a click, start the glide as soon as AppKit moves the caret. Releasing the mouse button must not replay the motion.

While waiting for suggestions, meanings or rewrites, sweep a highlight across the loading label every two seconds. Remove the label when results arrive. The native insertion caret glides for 100 ms horizontally, vertically and diagonally within the viewport. Text and selection update immediately. Reduce Motion disables both effects.

Use the native Articulator menu for Hide Articulator (⌘H), Hide Others (⌥⌘H), and Show All.

Use [Apple Notes on Mac](https://support.apple.com/guide/notes/welcome/mac) as the window reference. Place the notes toggle next to the window controls, the font menu under the Aa symbol, and the helper toggle on the right. Use native Liquid Glass toolbar items and full-height sidebar and inspector panes. Keep the title and controls in one row. Check the complete window whenever changing the layout.

When clicked, each pane slides from its own edge and can reverse mid-transition. Use the drawer curve from `animate` with a 250 ms entrance and a 200 ms exit. Skip sliding for keyboard actions and Reduce Motion. Keep typing and word navigation immediate.

Use ⌘. to hide both panels and press it again to restore the previous layout. If both panels were already hidden manually, ⌘. opens Notes. Moving the cursor or editing while focused discards stale suggestions. The text inset is 32 points on either side and 16 vertically.

Dark mode defaults to `#141414` with `#C8C8C8` text. Offer White Mode only in the menu bar under View. Remember the choice across launches. White Mode uses `#FFFFFF` across the editor and both panels with `#141414` editor text. Keep the `#FF6B80` accent and use deeper coral for selected suggestions on white.

Bundle Manrope and Inter for use inside Articulator. Offer Kalam, Helvetica, JetBrains Mono and Georgia when installed.

## Architecture and existing material

| Responsibility | Decision |
| --- | --- |
| Typing, selection, and undo | Swift 6 with AppKit `NSTextView` and TextKit 2. Keep the editor alive across helper updates. |
| Window and sidebars | SwiftUI controls around the editor, with native split views. |
| Notes and preferences | SQLite through GRDB for notes and folders. Use `UserDefaults` for preferences and Keychain for any provider credentials. |
| Assistance | Capture the note, revision, target range, and relevant context when invoked. Run inference asynchronously. The editor owns all accepted edits. |
| Experiments | Use Python outside the app. Pick a model and context strategy per command. Use `URLSession` for hosted streaming if selected. |

The adjacent `../2026-rayvel/craft/` directory is the source of truth. Treat it as read-only. Any local search index or prompt cache must be rebuildable.

* `lexicon/words.md` and `lexicon/idioms-and-phrases.md` contain entries, senses, and examples.
* `indexes/patterns.jsonl` and `indexes/compound-patterns.jsonl` point to the canonical Markdown files. Read those files for requirements, mechanisms, and examples that the indexes omit.
* `taste/current-taste-model.md` describes current preferences. Historical snapshots are evidence of earlier tastes.

The [initial clarity trial](../../experiments/clarity/initial-trial/) groups the prompt, runner, local annotated drafts, reviewed results, and raw replies. Reuse relevant examples and meaning-preservation rules. Earlier full-draft workflows do not define the selection commands.

## Development and verification

Start with Swift Command Line Tools and a native window. Keep typing, selection, and undo in one live text view. The helper reads a snapshot on demand. Test the interaction with fixed examples before adding persistence or inference. Mark temporary notes and examples clearly.

Verify changes at three levels. Test data and editing behavior with repeatable fixtures. Exercise the running app with XCUITest and inspect screenshots for focus, selection, spacing, and clipping. Profile optimized builds with Instruments on the target Mac. An in-process AppKit check can catch editing errors early, but cannot establish that system shortcuts, launch, and desktop interaction work end to end.

Keep verification data separate from personal notes. Report which checks ran, what failed, and what still needs Xcode or permission. The writer judges voice, suggestion quality, and typing feel.

## Proposals to confirm during implementation

* Try `⌘J` for words, `⌘L` for clarity, and `⌘K` for craft. Check native shortcut conflicts. Try arrow keys, Return to insert, and Escape to dismiss. Decide how to request a part of speech in the prototype.
* Disable selection commands without a selection. Discard stale results if the target changes. Show a retry option on failure. If Rayvel is unavailable, disclose the limitation before offering general vocabulary alone.
* Decide what note text and Rayvel material may leave the Mac before testing hosted providers with private data.

No model, vector database, prompt format, or latency threshold is settled. Keyword or vector similarity alone can miss a structural opportunity. Compare retrieval against a model that can see the whole pattern catalog before narrowing the search.
