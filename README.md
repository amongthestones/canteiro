# Canteiro

A native Mac editor for an Astro site that uses [Keystatic](https://keystatic.com). It makes its forms from the site's own `keystatic.config.ts`, edits the markdown, YAML and JSON files in place, uploads photos and podcast audio to Cloudflare R2, and publishes by committing and pushing with git.

![Canteiro with a post open in the Read view: the sidebar, the list of posts, the post as a page, and the inspector with its description and cover photo](docs/images/editor.png)

It started as the editor for one site and is in daily use there, but nothing about any site is written into the app. What Canteiro can't learn from the Keystatic config comes from a small `canteiro.json` in the site's repo, so any Keystatic site should open.

## What it does

- **Forms from your Keystatic config.** Every collection and singleton gets a place in the sidebar and a form, with Keystatic's labels, help text, options, defaults and limits. Add a field in Keystatic and it shows up in Canteiro.
- **An entry reads as a page.** The title, the draft status, date and tags, then the text. The other fields wait in an inspector on the right, and its button counts the ones that need attention.
- **Edits the files themselves.** No database and no copy of your content. A save changes only the lines you changed, so git diffs stay small, and it never writes over a change made on disk by something else.
- **Markdown or Read.** Two views of the same text: one with the marks faded, one with them hidden and the result shown, photos included. Read can take your site's own fonts and colors. The file is always exactly what you typed.
- **Photos to R2.** Drop a photo into the body. It's resized, converted to WebP, stripped of its metadata (location included), uploaded and linked.
- **Podcast episodes from an MP3.** Drop an MP3 on a show's list and it becomes a draft episode with its number, guid and duration filled in. Drop several and they're numbered in order.
- **An inbox for drafts written elsewhere,** such as iA Writer in iCloud, ready to finish and import.
- **Quick asides** from a small window, or from any app with a global shortcut.
- **Open in Browser** with the site's own `astro dev` server, drafts included.
- **Publish:** pick the changed files, read what changed word by word, commit and push. Then follow the build on Cloudflare Pages or Netlify until it's live.
- **Branches.** Switch the site to another branch, or start a `staging` branch to try things before they go live.

## What it needs

- **macOS 26** (Tahoe) or later.
- **An Astro site with a `keystatic.config.ts`** at the root of its repo, with `node_modules` installed. Keystatic's [Astro guide](https://keystatic.com/docs/installation-astro) sets one up.
- **Node** (Homebrew's is fine) and **git**, already signed in to your remote.
- For photos: **`cwebp`** (`brew install webp`) and **a Cloudflare R2 bucket** with a public address. Without them, everything else still works.
- To follow the build after a publish: the **[GitHub CLI](https://cli.github.com)** (`gh`), signed in. Also optional.

## Install

Download `Canteiro-<version>.zip` from [Releases](https://github.com/amongthestones/canteiro/releases/latest), unzip it, and move `Canteiro.app` to Applications. It's signed and notarized, so it opens like any other app. After that, Canteiro › Check for Updates… installs new versions (0.1.0 doesn't have it, so replace that one by hand). What's new in each version is in the [changelog](CHANGELOG.md).

To make it from the sources instead (Xcode 26 or its command line tools):

```sh
git clone https://github.com/amongthestones/canteiro.git
cd canteiro
./scripts/package-app.sh   # makes Canteiro.app and installs it in /Applications
```

## First run

No Keystatic site of your own yet? The [demo site](demo/README.md) has one of everything: `npm install` in `demo/`, then open that folder.

1. **Open your site:** File › Open Site… (⌘O), and choose the folder with `keystatic.config.ts`. File › Open Recent switches between sites you've opened, and each one comes back where you left it. If the config can't be read, the window says why: usually Node wasn't found or `node_modules` is missing.
2. **Add a `canteiro.json`** to the site's repo if you want uploads, MP3 import, the inbox or your site's own markdown extras. Every part is optional:

   ```json
   {
     "uploads": {
       "bucket": "my-site-media",
       "publicBase": "https://media.example.com"
     },
     "podcasts": { "collections": ["episodes-*"] }
   }
   ```

   All the options are in [canteiro.json](docs/canteiro-json.md).
3. **For uploads,** open Settings (⌘,), enter your Cloudflare account ID and R2 API token, and choose Save and Check. The token is kept in your keychain.

## Limits

- **Keystatic only.** A site described only by Astro's own collection schemas won't open.
- **R2 only** for photos and audio, for now (see the [roadmap](#roadmap)). Image fields save into the repo instead.
- **One site and one person at a time.** No accounts, sharing or locking.
- **Mac only.** The inbox is the way to write on a phone.
- **Some fields are shown but not edited:** Keystatic's `document` and other rich-content fields, and image and file fields inside a list.

Canteiro sends nothing anywhere except your files to your own R2 bucket and your commits to your own git remote. No analytics, no crash reports, no account. It asks GitHub whether there's a new version only when you choose Check for Updates…, or once a day if you turn that on in Settings.

## Roadmap

- **Other storage services.** Uploads go only to Cloudflare R2 today. Support for other S3-compatible services, such as Amazon S3 or Backblaze B2, is on the way.

## More

- [Guide](docs/guide.md): the window, every field type, photos, podcast episodes, the inbox, opening in the browser, publish and keyboard shortcuts.
- [canteiro.json](docs/canteiro-json.md): everything the file can hold.
- [Development](docs/development.md): how it works, tests and the source files.

## The name

*Canteiro* is Galician for a stonemason. Canteiro was made for [Among the Stones](https://amongthestones.com). Its icon is a dry stone wall, laid in rows like lines of text. The pale stone is the one being laid, and the yellow is the lichen that grows on granite in Galicia.

## License

MIT. See [LICENSE](LICENSE).
