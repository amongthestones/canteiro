# Guide

How Canteiro works, part by part. For what goes in `canteiro.json`, see [canteiro.json](canteiro-json.md).

- [The window](#the-window)
- [Fields](#fields)
- [The body](#the-body)
- [Saving](#saving)
- [New entries, search and trash](#new-entries-search-and-trash)
- [Quick asides](#quick-asides)
- [Photos](#photos)
- [Podcast episodes](#podcast-episodes)
- [The inbox](#the-inbox)
- [Open in Browser](#open-in-browser)
- [Publish](#publish)
- [Settings](#settings)
- [Keyboard shortcuts](#keyboard-shortcuts)

## The window

Three columns, like Mail.

- **Sidebar:** your collections and singletons, grouped the way your Keystatic config's `ui.navigation` groups them, with a count beside each collection. A singleton named after a collection, such as "Recipes settings" for Recipes or "Kitchen Table Settings" for Kitchen Table episodes, has no row of its own: it's at the top of that collection's list. Anything the navigation leaves out goes in a last "Other" group, so nothing is hidden. To put the sections in another order, choose View › Arrange Sections… (or right-click a heading) and drag them in the list. The order is kept for each site on this Mac, and Restore Default Order goes back to the config's. Problems reading the site (a file that doesn't parse, a broken `canteiro.json`) are listed at the bottom.
- **List:** a collection's entries, newest first when it has a date field, else by its first number field. Drafts have an orange dot. Each row is the title, the date, and two lines of the text.
- **Editor:** an entry with a title and a body is a page: its title, its address, a line with the draft status, date and tags (click any of them to change it), and the text. The rest of its fields are in the inspector. An entry without a body, such as an aside, is a form. Singletons skip the list and open straight into their form.
- **Inspector (⌥⌘I):** the entry's other fields. Empty optional ones fold under "More fields". Each collection remembers whether it's open; podcast episodes start with it open. In a narrow window it opens over the page, and a click on the page closes it. The number on its button counts fields that need attention: required and empty, or too long.
- **Toolbar:** New Entry, one menu to sort and filter the list, Markdown or Read, Open in Browser, search, the inspector, and Publish (with a count of changed files, gray when there's nothing to publish). On a branch other than `main`, its name shows beside Publish.

## Fields

Each Keystatic field type gets a native control. The names link to Keystatic's docs for setting up each field in your config.

| Keystatic field | In Canteiro |
|---|---|
| [`text`](https://keystatic.com/docs/fields/text) (one line or multiline), [`url`](https://keystatic.com/docs/fields/url) | a text field, with a character count when the field has a maximum length. In the inspector, the count and the field's help text show while you're in it |
| [`slug`](https://keystatic.com/docs/fields/slug) | the name as the page's title, or in its own row in a form, and the slug under it. In a collection, changing the slug renames the entry when you press Return or leave the field: its file and folders move, and image paths in it follow. A live entry asks first, since links to its old address would break, and gets a redirect when `canteiro.json` names a `redirects` file |
| [`integer`](https://keystatic.com/docs/fields/integer) | a number field |
| [`checkbox`](https://keystatic.com/docs/fields/checkbox) | a switch |
| [`select`](https://keystatic.com/docs/fields/select) | a menu |
| [`multiselect`](https://keystatic.com/docs/fields/multiselect) | the picked choices as tokens, with a menu to add more, or a single menu when only one can be picked |
| [`date`](https://keystatic.com/docs/fields/date), [`datetime`](https://keystatic.com/docs/fields/datetime) | a date picker |
| [`relationship`](https://keystatic.com/docs/fields/relationship) | a picker over the entries of the related collection |
| [`array`](https://keystatic.com/docs/fields/array) | a list of items you can add to and remove from |
| [`object`](https://keystatic.com/docs/fields/object) | its fields, grouped in a box |
| [`conditional`](https://keystatic.com/docs/fields/conditional) | a menu that swaps in the fields for each choice. A new choice starts its fields fresh |
| [`image`](https://keystatic.com/docs/fields/image), [`file`](https://keystatic.com/docs/fields/file) | the file's name, a preview for an image, and Choose… and Remove. Drop a file on it to use that one |

A field type Canteiro doesn't know is shown as text and left alone. Unknown keys in a file's frontmatter are kept as they are.

Image and file fields follow Keystatic's rules, so either app can edit the entry:

- The file is named after the field, keeping its extension: a `cover` field gets `cover.jpg`.
- With `directory` set, the file goes there, in a folder named after the entry's slug in a collection (`src/assets/posts/my-post/cover.jpg`). Without it, the file goes in a folder next to the entry, named like it.
- The entry stores `publicPath`, the slug and the file name (`/src/assets/posts/my-post/cover.jpg`), or only the file name when there's no `publicPath`.
- A replaced file under another name, a removed one, and the files of an entry you move to the Trash all go to the Trash.
- Inside a list, the field is shown but not edited, since Keystatic names those files by each item.

These files are saved into the repo as they are and show up in Publish with the entry. Photos dropped into the body are different: they're resized and uploaded to R2.

## The body

The body editor grows with its text, so the title and the body scroll together as one page. Smart quotes and dash substitution are off: markdown is saved as typed.

- **Markdown view:** a monospaced font, with the marks (`#`, `**`, `[`, `](…)`, table pipes) faded but visible.
- **Read view (⌘R):** a reading font with the marks hidden. Headings are sized, bold and italics shown, links underlined, quotes indented with a bar beside them, lists with bullets or numbers and lined-up text, and tables laid out in columns with `:---:` alignment. A photo on a line of its own shows in place of its `![](…)` line once it has loaded from its address. Switch to Markdown to edit the line.

Read is not a separate editor that converts to and from markdown. It's the same text drawn differently, so the file on disk is what you typed in either view.

Read can also take your site's type and colors: its fonts, text size, line height, reading width and colors, in light and dark mode. You name them in the `read` block of `canteiro.json`. Writing then looks close to the published page, and Open in Browser shows the real thing.

Your site's own markdown extras can be styled too, if `canteiro.json` names them: `==highlights==`, iA Writer's `[^inline footnotes]`, `^^^callouts^^^` and `{{TOC}}`.

The Format menu writes the marks for you, with iA Writer's shortcuts. Each one takes its marks off again if they're already there. Link (⌘K) uses the URL on the clipboard: copy a link, select some words, press ⌘K, and they become `[words](https://…)`. With no URL on the clipboard, the caret waits in the `()` for one. Highlight and Footnote only work when `canteiro.json` names those extras, so they never write marks your site shows as plain text.

## Saving

- Changes save themselves a moment after you stop typing, on ⌘S, and when you leave the entry.
- In markdown and YAML files, a field you didn't touch keeps its original text, quoting and comments included. Changed and new fields are written the way Keystatic writes them.
- If the file changed on disk since Canteiro read it (another editor, a `git pull`), nothing is saved. A bar offers "Use the File on Disk" or "Keep My Version".
- When you come back to Canteiro and `keystatic.config.ts`, `canteiro.json` or the checked-out branch changed while you were away, the site reloads on its own, so the forms match the files they write. ⇧⌘R does the same by hand.

## New entries, search and trash

- **New Entry (⌘N)** makes an untitled entry with your config's defaults and puts the cursor in its title. Its slug follows the title each time you leave the title field, until the file is first committed; change the slug by hand and it stays. A new entry left with no title and no text goes to the Trash when you select another one. If the collection has a `draft` checkbox, the new entry starts as a draft so a publish can't put it on the site half-written. In an aside collection, ⌘N opens the quick aside window instead; in a podcast collection, it asks for an MP3.
- **Search** (the magnifying glass, or ⌥⌘F) opens a field over the list and filters it by title. Escape closes it.
- **Filter**, in the same menu as Sort, shows drafts or published entries, or the entries with a given choice in any select field.
- **Sort** puts the list in its usual order (by date, order number or title), by Last Edited or Date Added (the file's own dates, newest first), or by title. Each list keeps its choice. Sorted by a file date, each row shows that date.
- **Move to Trash** (Delete, or right-click) moves the file to the Finder's Trash, so a slip can be put back from there, or from git until it's published.

## Quick asides

For a collection of short dated posts with no body. Canteiro spots it by shape: a date field and a text field, no content field.

- File › New Aside (⇧⌘A) in the app, or **⌃⌥A from any app**. The global shortcut needs no Accessibility permission.
- Type, pick a language if the collection has a select field whose key starts with `lang`, and press ⌘↩ to save.
- A count shows the characters left, from the text field's maximum length in your config (280 if it has none).
- The file is named from the date and time, like `2026-10-04-1032`.

## Photos

Drop a photo (JPEG, PNG, HEIC and the rest) into the body. Before anything leaves the Mac:

1. it's turned upright and resized to 1400 pixels wide, never wider than the original,
2. converted to WebP at quality 75,
3. stripped of all metadata, GPS location included,
4. uploaded to your bucket, in the photo folder from `canteiro.json` (by default `uploads/YYYY/MM/`), under a web-safe version of its file name. If a file by that name is already in the bucket, the new one goes up beside it as `-v2`, `-v3` and so on. Canteiro never replaces a file that's already up.

A placeholder marks the spot while it works, then becomes `![](https://your.public.address/uploads/2026/10/name.webp)`. Add alt text between the brackets. A progress bar shows each upload, and errors appear in the same bar.

## Podcast episodes

![A show's episode list with its settings and the drop zone for an MP3 at the top, an episode as a page, and the inspector with its number, audio file, duration and locked guid](images/podcast-episodes.png)

For collections `canteiro.json` names as podcasts. Drop an MP3 on the show's list, or choose New Entry and pick one. Canteiro:

1. reads its length,
2. uploads it to the show's audio folder (by default `podcasts/<show>/`, where the show is the collection's folder name),
3. creates a draft episode titled "Episode N", with the next episode number, a guid such as `myshow-5`, the duration as `HH:MM:SS`, the audio address and `audio/mpeg` as its type.

The guid locks once it's set, since podcast apps track an episode by it.

## The inbox

If `canteiro.json` has an `inbox`, a sidebar section lists the drafts in that folder, newest first. It's meant for a writing app that syncs a folder, such as iA Writer in iCloud: write anywhere, then finish and publish on the Mac.

- **Watching:** the list updates when files are added, changed or removed, and when you switch back to Canteiro. Files iCloud hasn't downloaded yet are fetched.
- **Editing:** select a draft to edit its file in place, with the same body editor as an entry. If the file changes elsewhere (your phone saved it) and you have no unsaved edits, the editor reloads; if you do, it asks which version to keep.
- **Import** makes the draft a new entry in the collection `canteiro.json` names, as a draft, and moves the file to an `Imported` folder inside the inbox, so each piece only lives in one place.
- **The title** comes from the draft's frontmatter `title`, else a `# heading` on its first line (taken out of the body, since your site shows the title), else the file name.
- **Frontmatter** in the draft is carried over for keys that match the collection's fields. Anything else stays in the draft. A tag that isn't in your site's tag list can still break the site's deploy, even on a draft.

Plain `.md`, `.markdown` and `.txt` files are listed. Folders and hidden files are skipped. Choose Folder… sets a different folder on this Mac only, over the one in `canteiro.json`. Each site keeps its own.

## Open in Browser

Open in Browser (⌥⌘P, or the Safari button in the toolbar) opens the selected entry in your browser as your site renders it, drafts included, using the collection's `previewUrl` from your Keystatic config. A settings page opens the home page. Your edits are saved first, and Astro reloads the page in the browser as you go on saving.

- If an `astro dev` server is already running for this site, Canteiro uses it.
- If not, it starts one on a free port between 4321 and 4340, and stops it when Canteiro quits or you open another site. The first time takes a few seconds while Astro starts.

## Publish

![The Publish sheet: a changed file opened to its word-by-word diff, the suggested commit message, and Commit and Push](images/publish.png)

Publish opens a sheet with every changed file. Open one to see what changed in it: each changed line once, with removed words struck through in red and added words in green. Untick any you don't want in this commit.

To undo a change instead, open the file and choose Discard Changes…. The file goes back to the last commit, and your version goes to the Trash, so a slip can be put back from there. A file that's new since the last commit goes to the Trash whole. An entry open in the editor is read again. Canteiro suggests a message from the titles of what changed ("Edit Morning Walk and Tags", "Add Field Notes"), which you can rewrite.

It commits exactly the files you picked, nothing else that's staged, and pushes to your current branch with the system `git`. Canteiro never asks for a password: a push that needs one fails with a message instead of hanging. If the push is turned down because the remote has newer commits, it offers to pull them first (a rebase that sets any other work in progress aside while it runs) and push again.

### Branches

File › Branch ticks the branch you're on, and Publish commits to it. On any branch but `main` (or `master`), the same menu is in the toolbar too, beside Publish. Pick another branch to switch: the whole site reloads from that branch, config included. Branches that are only on GitHub are listed under Only on GitHub; picking one brings it down and switches to it. A post published on a branch other than the one your host builds from won't go live until that branch is merged.

To try things before they go live, choose Make a Staging Branch. It's there until the site has a `staging` branch: Canteiro starts one from `main`, pushes it to GitHub and switches to it. Publish there, look at the host's preview of the branch (with Cloudflare Pages, `staging.<project>.pages.dev`), and merge it into `main` when it's right. That's the only branch Canteiro makes; any others you make with git show up in the menu.

Before it switches, Canteiro saves what's open. If you've changed files the last commit has, it won't switch: those edits would follow you to the other branch. Publish or discard them first. New files do come along, as they do with `git switch`.

After the push, the bar at the bottom of the window follows the build: building, then live, or failed with the reason, and Show Log opens your host's page for that build. Canteiro asks GitHub how the commit's checks are going, which Cloudflare Pages and Netlify both report there, using the [GitHub CLI](https://cli.github.com) (`gh`) you're signed in to. There's nothing to set up in Canteiro. Without `gh`, or with `gh` not signed in (`gh auth login` in Terminal), the build just doesn't show, and Publish works the same.

## Settings

Settings (⌘,) holds what belongs to your Mac, not your site:

- **General** checks the open site, its `keystatic.config.ts` and `canteiro.json`, where Publish pushes, the inbox folder, and the tools Canteiro runs (Node, git, `cwebp`, the site's packages), with a fix for anything missing. Check for updates automatically is here too, off until you turn it on. Canteiro looks for Node in `/opt/homebrew/bin`, `/usr/local/bin` and `~/.volta/bin`, then asks your login shell.
- **Uploads** holds your Cloudflare account ID and R2 API token (an access key ID and secret with Object Read & Write on the bucket). The token is stored in your login keychain, never in a file. Save and Check tries the bucket from the open site's `canteiro.json` with these keys.

The bucket and public address belong to the site and come from its `canteiro.json`. Settings shows them, read-only.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌘N | New entry in the selected collection |
| ⇧⌘A | New aside |
| ⌃⌥A | New aside, from any app |
| ⌘↩ | Save the aside |
| ⌘S | Save now |
| ⌘R | Switch between Markdown and Read |
| ⌥⌘I | Show or hide the inspector |
| ⌥⌘P | Open the entry in the browser |
| ⌘O | Open a site |
| ⌘1 to ⌘9 | Open a recent site (File › Open Recent) |
| ⇧⌘R | Reload the site (rereads the config, the files and `canteiro.json`) |
| ⌘, | Settings |
| Delete | Move the selected entry to the Trash |

In the body, the Format menu follows iA Writer:

| Shortcut | Action |
|---|---|
| ⌘B / ⌘I | Bold / italic |
| ⌥⌘U / ⇧⌘U | Strikethrough / highlight |
| ⌘J / ⇧⌘J | Code / code block |
| ⌘K | Link, with the URL on the clipboard |
| ⌥⌘K / ⌃⌘K | Image / inline footnote |
| ⌘1 to ⌘6 | Heading 1 to 6 |
| ⇧⌘L / ⌥⌘L / ⌥⇧⌘L | Ordered list / task list / ordered task list |
| ⌥⌘X | Mark a task as done or not done |
| ⌥⌘↑ / ⌥⌘↓ | Move the line up or down |
