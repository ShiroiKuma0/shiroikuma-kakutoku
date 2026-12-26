<div align="center">

<img src="assets/graphics/icon.png" width="120" alt="白い熊 獲得 icon" />

# 白い熊 獲得

**Get app updates straight from the source — in black and yellow.**

A fork of [Obtainium](https://github.com/ImranR98/Obtainium) with **major additions**: tracking an
upstream project while comparing it against **your own build of it** (releases *or* git commits),
**waving through a push not worth rebuilding for**, **updating several apps at once**, a black-yellow theme in which **every item has a colour of its own**, set on a folding 白い熊 獲得 UI
page (colours, fonts, borders, sizes — all live-previewed), **category Export/Import** of the whole setup,
**headless backup and restore** driven by a sister app whose identity is checked rather than
trusted, and a tightened edge-to-edge main screen.

Installs **side-by-side** with Obtainium (app id `shiroikuma.kakutoku`).

**📥 Latest release: [`1.7.6+002`](https://github.com/ShiroiKuma0/shiroikuma-kakutoku/releases/latest)** — [all releases & APK downloads »](https://github.com/ShiroiKuma0/shiroikuma-kakutoku/releases)

</div>

---

## 🔗 Track upstream, compare against your own build
For every project you follow only because you patch and build the fork yourself, an entry can be
**linked to the build installed on this phone**. Its "installed" version is then read from that
package with the fork's `+N` build counter stripped, so upstream `1.6.10` and your
`1.6.10+015` are recognised as the same release — and an update is reported only when upstream is
**genuinely higher**, never merely different. A suffix that only names the **build variant** counts
the same way: an upstream that cuts every release as `1.0.52-oss` is the same release as your
`1.0.52`, not an update that can never be cleared. Anything carrying a digit — `-hotfix2`, a date, a
commit sha — stays a real difference. Rebuild your fork, install it, and the entry clears
itself; the endless "mark updated" tapping is gone. Pick the local build from a searchable dialog of
installed apps (icon, label, package, version, and a ✨ mark on the one that already matches). The
entry then wears **that build's icon and label** — even when the tracked upstream is installed on
the same phone — reads **`白い熊 獲得 ⇒ Obtainium`**, ours first, and names your build in full,
`+NNN` counter included, so you can see at a glance which one is on the device. When upstream moves
ahead, the entry raises the **same download arrow as any other app with an update**; pressing it
says which fork to rebase and onto which upstream version, since that APK is yours to build.

## 🪪 Our build on the page of the app it follows
Open an entry linked to one of our own builds and the page starts with a **version band** — our
version and its build time beside upstream’s and its publish time — glowing **orange** the moment
upstream is ahead, green when we are level. Below it sits **our build**: the GitHub repository,
the latest release and every file of it (APK, DEB, ZIP), each with a **share** and a **copy**
button; upstream’s card follows. In the list, an app with an update wears an **orange frame on
an orange ground**, plain to see even for colour-blind eyes.

## 🧺 Filters in one row
The filter sheet is gone: a row of chips under the search bar narrows the list — update
available, not installed, a category, a source, an author, the sort order — with a bar of state
colours showing the split and a “shown / all” count. Hold a chip to move or pin it, or to have it
explained.

## ✏️ Name each entry yourself
Every entry's **Title** is editable and leads its Edit page, opening filled with the title it
currently shows — so renaming is an edit, not a retype. A hand-set title replaces the whole line,
which is what lets two entries tracking **sibling repos of one project** (a desktop repo and its
Android port, say) be told apart. Leave it as found and it stays automatic, following the source
and your build's label.

## 🌱 Follow git commits, not just releases
For a **GitHub or GitLab** project whose releases stand still for months while its branch moves
daily, follow **commits** instead: the head is reported as
`<upstream version>+<commit date>.<HH-MM>.g<8-char sha>` (UTC) — exactly the string our
git-versioned forks carry, so an up-to-date entry shows the same line twice — and "up to date"
means *your build is rebased onto that commit*. No version arithmetic, no false updates when
a tag is re-cut; the sha decides. A fork rebased onto **several** upstreams pins one sha per
upstream, and **every** sha in the version is read, so each upstream gets its own entry and each
matches its own pin. A repository with no releases gets no made-up prefix: a tag counts as the
upstream version only when it looks like one, so the Emacs mirror’s `ttn-vms-21-2-B4` is passed
over — and when no tag looks like a version (termux-x11 tags only `nightly`), the installed
build’s own version stands in front, so both lines read alike. Pick a branch to follow, and the release-only options grey themselves out
while commits are followed rather than quietly undoing the setting. Where the project's version
lives in a **file** rather than in a tag — Jami keeps `versionName = "20260731-01"` in its
`build.gradle.kts` and tags only `android/release_502` — name that file and, if the default
`versionName` literal (Kotlin `= "…"` or Groovy `'…'`) does not fit, a regex; it is read **at the followed commit's own sha**, so the
version and the sha always describe the same commit. And an entry that still follows
**releases** no longer cries wolf at a git-pinned build: `4.8.5+2026-11-28.08-05.g5bfabd01`
measured against the release `4.8.5` is current, until a release above 4.8.5 appears.

## ✅ Wave a push through without rebuilding
Not every commit upstream is worth a rebase and a rebuild — but until now the download arrow sat
there all the same, and nothing short of building could clear it. **Set as updated** sits left of
**Rebase & build** and does exactly that: it records the upstream version you waved through, and the
entry reads as current until upstream **moves past it** — for a followed branch, until the next
push, matched by the commit's identity rather than by the version literal around it. The mark is
kept with the entry rather than faked into its installed version (which is read from your local
build and would overwrite it within seconds), so it survives every refresh, every edit of the
entry's options, and a restart. The detail page states plainly when an entry is current only by that
mark and at which version, and **Reset install status** takes it back.

## 🔄 Refresh one source, not all of them
Every app page carries a **Refresh from upstream** pill next to its primary button, so a single
source can be re-checked without a full sweep of everything you track — and the page answers a
**pull-down** too, with the same running yellow line the main window shows while it refreshes. Our
own builds sort to the **top of every block** in the list — updates available, installed, and not
installed alike — each still alphabetical within.

## ⚡ Update several apps at once
Stock disables **every** app's download button the moment one download starts. Here each button
watches only its own app, so you can tap as many as you like and they all run. Downloads go three
at a time; installs go through a single lock, because the platform installer shows one prompt at a
time — so install prompts never overlap and a download never waits on one. Each app installs the
instant its own download lands, apps waiting their turn read **`Queued`**, and the same app can
never be started twice by a double tap, a swipe, or a bulk run overlapping a single one. A
self-update still goes last and alone.

## 🎨 白い熊 獲得 UI — one page, folded by section
A dedicated theming screen in the sister-repo house style, reached from the top of Settings **or by
long-pressing the Settings cog** on the main screen. A thick **App settings** pill leads it, then an
index of small chips — one per section, each with its section's icon in one of seven colours that
say what kind of thing the section is. Tap a chip and its section unfolds and scrolls into view;
**long-press and drag** a chip and the sections reorder to match. Every section folds, and the fold
state and the order are remembered and travel in the export. Rows that do something are pills that
hug their label, rows that set something stay plain, and every row carries an icon coloured by what
it does. **Everything previews live** — the whole app, and the page itself, restyles as you drag.

## 🔕 Update notifications: with sound, silent or off
Background checks no longer have to beep. **Update notifications** decides how found updates are
announced: with sound and a heads-up as upstream does, **silently** in the shade (on a quiet
channel of its own, since Android cannot quieten an existing one), or **not at all** — the list
in the app shows them either way.

## 🌐 App language first — and Japanese throughout
**App language** is the first section of the UI page. Its list is short on purpose: System
default, 日本語, English, and only the languages the app is really translated into. 日本語 and
English are pinned pills; the rest scroll in a framed box, each row with a flag, its name in its
own language, its country and its tag, and the current one in a thick pill. The list is
measured again at every upstream sync: a language is listed while four fifths or more of its
strings are translated. The whole fork layer is translated into Japanese, down to the name of
every colour role, and so is every upstream string that upstream’s Japanese leaves in English.

## 📦 Category Export / Import
The Export / Import section of the UI page backs up **everything** by category — **Sources (tracked apps)
first**, then app settings, source credentials, categories, and the 白い熊 獲得 UI itself (knobs,
recent colours, and your imported font files ride along inside the export). A settable export
directory is checked on opening for the latest export (loud red warning until one is set); **exactly
one ZIP per backup** (`shiroikuma-kakutoku_<yyyy-MM-dd_HH-mm-ss>.zip`, a `manifest.json` plus one
`<category>.json` inside); import **merges, never wipes**, and offers an in-place app restart.
Round pill buttons — Cancel left, Import/Export right — and black-yellow result dialogs that close
the whole chain on success.

## 🤖 Headless backup — and restore — on demand
The app can back **itself** up with no Activity and no tapping: a companion automation app asks, and
白い熊 獲得 writes the very same ZIP and answers with its absolute path, byte count, and human size.
The switch under the export rows is **on out of the box**, because the moment this matters most is a
phone that has just been wiped, where nothing has been configured and nobody has pasted anything. An
authorization token is still there for when you want one — a second switch turns it on and the
copy-on-tap row appears — but it is an extra a caller may be asked for, not the gate, and one sent
to an app that is not asking is ignored rather than refused. It is generated on first sight,
compared in constant time, and deliberately kept **out of the backup**. While it works the app
reports **real counts, never a percentage** — `区分 3/5 — Sources`, `アプリ 128/240` — so a long
export is legible from the outside. A running export can be **stopped from outside**, and a stopped
one leaves the backup directory *exactly* as it found it — no short archive, no leftovers, and a
terminal answer that proves the run ended rather than carrying on unseen.

## 🔐 A data door that checks who is knocking
Backing an app up *with its data* needs something a broadcast cannot give you: **a broadcast cannot
tell you who sent it.** So the restore half lives behind a `ContentProvider`, where the framework
names the caller and this fork checks that name three ways — the **exact package** (never a prefix,
which is not an identity: any sideloaded app may call itself `shiroikuma.anything`), the **uid the
kernel reports**, and a **pinned signing certificate**. The archive itself moves through a file
descriptor *the caller opens*, never a path, so the backup is encrypted and checksummed by the app
that owns it instead of arriving as a foreign file inside someone else's archive. **Restore lives
only here** — the broadcast side is exported without a permission, and an import there would let any
app on the phone wipe this one. A companion can also read what this app would export, and whether it
can read a given archive back, **without waking it up**: the answer is in the manifest, which is the
only thing you can ask of an app that is currently frozen.

## 🔌 Silent installs through 白い熊 雫
Obtainium's Shizuku installer, taught to work with **白い熊 雫** (`shiroikuma.shizuku`) directly.
That manager defines its own permission name because stock Shizuku owns the classic one and two
apps cannot define the same permission and still install side by side — so this fork declares
`af.shizuku.plus.permission.API_V23` explicitly, and the authorization you grant in the manager
actually lands instead of failing silently. The classic name is kept alongside it as the
stock-Shizuku fallback, so one build works against either server with no compatibility stub in
between.

## 🌈 Every item its own colour
Some 170 **colour roles** in place of a dozen slots: the text, the frame and the ground of a button
are three of them; so are a dialog's title, body and ground, a switch's outline and dot, on and off,
a list's first and second line, the bars, the fields, the chips, the progress line. Each is set in
the section its item belongs to — Buttons, Dialogs, Switches, Menus, Lists, Text, Bars — with a
reset beside it, and **Reset all colours** under Maintenance. Each picker has **four R/G/B/A sliders
(0–255)**, an old→new preview with a checkerboard behind translucent colours, and a row of
**one-click recent-colour boxes** shared across every picker.

## 💊 Pills, never filled
Every button is an **outlined pill**: a thick 3 dp frame and bold label for the main action of a
block, a thin 1.25 dp frame for every other, and the delete red on frame and label of whatever
deletes. Dialog buttons follow the same rule, floating buttons are outlined rings, and a **switch**
is an outlined pill too, with a solid dot — right and yellow when on, left and dim when off. An
action with nothing to do fades, rather than sitting there in full yellow looking like work waiting
to be done.

## 🔤 External fonts, rendered in their own glyphs
Import any `.ttf`/`.otf` and the app loads it as a selectable family. The font list draws **each
entry in its own typeface** (with a Latin + 白い熊 kanji + diacritics sample), alongside the app
default, the system font, and monospace. Pick, apply, delete — all persisted.

## 📏 Size & shape sliders — everything to zero
Font size, font weight, **corner roundness (0–32 dp)**, **border thickness (0–6 dp, 0 = none)**, icon
size, and row density are all sliders with an inline live preview.

## ⬛🟨 Black-yellow by default
Pure yellow `#FFFF00` on black `#000000` (never the muddy material yellow) out of the box. The two
primaries are only the defaults — written once, and every role that starts from them can be moved.
Colours that carry meaning keep theirs: green for what calls or runs, blue for what messages, orange
for what shares, red for what deletes. One switch, **Use 白い熊 獲得 UI**, hands the whole look back
to stock.

## 📱 Tightened main screen
A compact app bar (no tall expanding header), full-width content with no dead side margins, and app
cards that run nearly edge-to-edge. The **Install/update apps** banner is off by default — the
per-app buttons and the selection menu already do the job — and can be switched back on in Settings.
The search bar finds an app by its **app ID** as well as by its name — the entry’s own package or the
linked build’s, so `shiroikuma.kakutoku`, or just `kakutoku`, finds this app.

## 🩸 A removal dialog that reads like one
The confirm button says **Remove**, not "Continue", and sits at the far left with Cancel at the far
right, so the destructive action is nowhere near the reflex tap. Dark blood red `#8B0000` by default, with **both of its colours settable in Settings**.

---

## Built on Obtainium
A fork of [Obtainium](https://github.com/ImranR98/Obtainium) (app id `shiroikuma.kakutoku`, so it
coexists with the official build). Obtainium lets you install and update Android apps directly from
their releases — GitHub, GitLab, F-Droid, and many more sources — with no central store in between.
All upstream functionality is intact; this fork only layers the 白い熊 identity and theming on top.
The code remains under **GPL-3.0**.

## Building
```bash
git clone git@github.com:ShiroiKuma0/shiroikuma-kakutoku.git
cd shiroikuma-kakutoku
./build-fork.sh    # signed release APK -> ~/tmp/shiroikuma-kakutoku_<version>_arm64-v8a.apk
```
Signing needs a `keystore.properties` at the repository root (template
`keystore.properties.example`). Versioning lives in `fork.properties`: `VERSION_NAME` is upstream
Obtainium’s version, `BUILD_NUMBER` the fork’s counter on it — `versionName =
"<VERSION_NAME>+<NNN>"`, zero-padded so builds and tags sort in build order, restarting at `+000`
on a new upstream version — and `FORK_VERSION_CODE` a plain `versionCode`, one higher with every
build. The script refuses to overwrite an earlier APK or to hand over one not signed with the
release key.
