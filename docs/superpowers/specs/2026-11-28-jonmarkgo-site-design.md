# jonmarkgo.com rebuild — design

Date: 2026-11-28
Status: ready for Jon's approval

## Intent

jonmarkgo.com is Jon Gottfried's personal site. Today it's a WordPress site on WP Engine that stopped being updated in mid-2014: a blog that is mostly press links and Twilio cross-posts, 21 hackathon projects from 2010–2013, and broken widgets (empty Twitter feed, Google+ link). It says almost nothing about the last 13 years, during which Jon has been co-founder of Major League Hacking (MLH).

Jon isn't job hunting. He wants **people who look him up to find him and find out about him**: conference organizers deciding whether to invite him, press, partners, and people he's about to meet. The things he named: how to reach him, his speaking engagements, and his accomplishments and awards.

The site will mostly sit still and get updated occasionally (a new talk, a new award). He writes rarely, and when he does it's on dev.to (personal account and the MLH org), not on this site.

## Goals

- A static site on GitHub Pages, replacing WordPress and WP Engine entirely.
- Present who Jon is now: MLH co-founder, speaker, podcast host, with the Twilio era as history.
- Full, linkable lists of talks, podcasts, press, writing, and awards.
- Adding a talk or an award is a few lines in one file plus a push.
- A distinctive terminal look (option "D" from the mockups, which Jon chose) that's still fast to scan.

## Non-goals

- Hosting blog posts. Writing lives on dev.to; the site links to it. Moving the 47 old posts to dev.to is a **separate project** with its own design.
- Comments, a contact form, a CMS, newsletters, or analytics.
- The old Projects page (21 hackathon projects, 2010–2013). Dropped. (Proposed in conversation; Jon didn't object.)
- The Twitter widget, Google+ link, and old jonathangottfried.com press link.

## Anti-goals (would make this a failure even if it works)

- **Content hidden behind the gimmick.** Every piece of content must be in the HTML on page load, readable with JavaScript off, and crawlable. The typing prompt is a bonus, never the only way in.
- **Upkeep.** No dependencies that need patching, no build pipeline that rots. GitHub's native Jekyll build only.
- **Breaking old links** that people have pointed at jonmarkgo.com for 15 years (see Redirects).
- **Unverified claims.** Nothing goes on the site from the research drafts without Jon's review.

## Constraints

- **Hosting:** GitHub Pages, built by GitHub's native Jekyll support (no GitHub Actions build). Only plugins GitHub Pages allows: `jekyll-seo-tag`, `jekyll-sitemap`, `jekyll-redirect-from` are the ones expected.
- **Repo:** reuse `jonmarkgo/JonMarkGo.com` (exists, empty, private, created 2012) and **make it public** (Jon's decision). Because it's public, `.gitignore` must exclude `research/` and `.superpowers/` from the very first commit, and the plan includes a check that nothing from `research/` is ever committed.
- **Domain:** jonmarkgo.com. DNS (and email routing, via Cloudflare MX) is on Cloudflare. The site needs `www` and the apex pointed at GitHub Pages, with HTTPS. Existing email routing must not be disturbed. Use the `cf` CLI for Cloudflare changes (Jon's standing preference).
- **Contact email:** `hello@jonmarkgo.com` (Jon's decision), set up as a Cloudflare Email Routing forward. The destination inbox is Jon's to name; Cloudflare requires verifying it. Shown on the site as a plain `mailto:` link, no obfuscation (my call: obfuscation would need JS, which conflicts with the no-JS baseline).
- **Cutover:** WP Engine stays live until the new site is verified on the real domain; then WP Engine can be cancelled. Keep the WP Engine backup (in `~/Downloads/site-archive-jonmarkgo-live-…`) as the archive of record. Move the backup somewhere durable (it's in Downloads).
- **Private research stays private.** `research/private-sources.md` comes from Jon's Gmail/Calendar and must never be committed to a public repo. `research/` and `.superpowers/` stay out of the repo (gitignored).

## Approaches considered

1. **Jekyll, built natively by GitHub Pages — chosen.** Content in YAML data files, Liquid templates render the homepage and list pages. Zero build setup; GitHub rebuilds on push. Cost: local preview needs Ruby (optional).
2. **Eleventy or Astro via GitHub Actions.** Same data-in, pages-out model, nicer templating, but a CI workflow to maintain. More machinery than this site needs.
3. **Hand-written HTML.** No tooling, but each talk is typed into markup and recent items appear in two places. Updates become tedious with ~35 talks and ~107 press items.

Jon picked Jekyll.

## What Jon decided

- Static, GitHub Pages, Jekyll.
- **Look: the terminal design ("D").** Reference mockup: `.superpowers/brainstorm/74951-1795882907/content/homepages-terminal.html` (option D). Its key traits:
  - The homepage reads as a shell session: `whoami`, `cat about.txt`, `ls -t talks/ | head -5`, `cat awards.txt`, `ls ~/links`, each followed by its output.
  - A live prompt at the bottom accepts commands (`help`, `about`, `talks`, `podcasts`, `writing`, `press`, `awards`, `contact`, `clear`), printing output inline; unknown commands print "command not found, try help". Highlighted commands are clickable everywhere, so nobody has to type. Easter eggs (`sudo` → "not in the sudoers file") stay.
  - Monospace type (IBM Plex Mono in the mockup), dark by default, a cream "paper terminal" palette for visitors whose system is set to light.
  - Works at phone width.
  - Inspirations Jon named: simonwillison.net (simplicity), cassidoo.co, lizziesiegle.com.
- **Each command is also a real page** with its own URL in the same style, so lists can be linked to directly and found by search engines. Jon approved this.
- Content sections: talks, podcasts, press, writing, awards, contact/links.
- Research the content (talks, awards, press) from public sources and Jon's Gmail/Calendar, under all name variants (Jon Gottfried, Jonathan Gottfried, jonmarkgo). Jon then prunes it.
- The 47 posts Jon actually wrote move to dev.to (separate project); press links and the Twilio copies in WordPress are not posts to import.

## Content model

One YAML file per list in `_data/`. Suggested fields (builder may adjust):

| File | Fields |
|---|---|
| `talks.yml` | date (YYYY-MM-DD or YYYY-MM), title, event, type (talk/keynote/panel/workshop/demo/livestream), location, url, video_url, slides_url, featured (bool) |
| `podcasts.yml` | date, show, episode_title, url, host (bool, for Jon's own show) |
| `press.yml` | date, outlet, title, url |
| `awards.yml` | date/year, title, issuer, url |
| `writing.yml` | date, title, venue (DEV, MLH blog, Twilio blog…), url |
| `links.yml` (or `_config.yml`) | email (`hello@jonmarkgo.com`), GitHub, LinkedIn, DEV by default; Jon may add others |

**Sources for the data**, all needing Jon's review before publishing:
- `research/public-sources.md`: 35 talks/podcasts, 6 awards, 107 press items (99 from the old WordPress Press category, 2010–2014), 28 dev.to posts.
- `research/public-sources-2.md` and `research/private-sources.md`: second public pass and Gmail/Calendar pass (in progress at time of writing).
- WordPress backup database (`wp-content/mysql.sql`): authoritative for the 99 press items and the 47 posts.

**Review process (my call):** once all three research files are in, I merge them into one deduplicated review list (`research/review.md`), grouped by section, each item with its source and confidence. Jon strikes or corrects items in that one file; the builder then turns the result into the YAML files. Publishing rules:
- **high** confidence: published unless Jon strikes it.
- **medium (self-listed)**, meaning the 99 old WordPress press items Jon curated himself in 2010–2014: treated as confirmed and published unless struck. So `/press/` launches with ~107 items.
- **medium** (other): listed for Jon to confirm; published only if he confirms.
- **low**: excluded unless Jon confirms.

**Copy (my call):** I draft all prose (whoami line, about text, contact/speaking text, bios) from verified facts only, and Jon approves it as part of the same review. The mockup's copy is placeholder. The Great American Baking Show (2023) is an appearance, not an award: it goes in the about text and under press/TV, not `awards.yml`.

## Pages and URLs

| URL | Content |
|---|---|
| `/` | Terminal homepage: whoami, about, 5 featured/recent talks, awards, links, prompt |
| `/talks/` | All talks, newest first, with video/slides tags |
| `/podcasts/` | Jon's own show first, then guest appearances |
| `/press/` | All press, newest first, grouped by year |
| `/writing/` | Selected writing, newest first, plus a link to the full dev.to profile |
| `/awards/` | All awards and honors |
| `/contact/` | Email and links, and what to include in a speaking invite |
| `/about/` | **Speaker kit** (Jon's decision): short bio (~50 words) and long bio (~150 words), each with a copy button, plus a downloadable high-res headshot. Headshot source: `~/Downloads/V00A1220.JPG` (Canon original, 5760×3840 stored sideways with an EXIF rotation flag, 6.3 MB, no GPS data). Bake in the rotation and strip metadata before committing; publish a download copy around 2000px tall and a small display copy (roughly 400px). Command: `about`. |
| `/404.html` | Terminal-style "command not found" |

Each list page looks like the output of its command (e.g. `jon@nyc:~$ ls -t talks/` followed by the list) and links back to `~` (home).

## Behavior

- **No-JS baseline:** all homepage content and every list page render fully as static HTML. Links work without JS.
- **Prompt (progressive enhancement):** typing a command prints that command's output inline on the homepage, matching the mockup. Output for each command is generated at build time from the same data files (e.g. into `<template>` elements or hidden sections) so it never drifts from the list pages. `clear` empties the log. Clickable command chips run the same commands. Each inline output also offers a link to its full page.
- **Accessibility:** semantic headings and lists under the terminal styling; the prompt input has a label; visible focus; color contrast meeting WCAG AA in both palettes; works by keyboard.
- **SEO:** page titles and descriptions, Open Graph tags (`jekyll-seo-tag`), sitemap (`jekyll-sitemap`), `Person` structured data with name variants (Jon Gottfried, Jonathan Gottfried) and `sameAs` profile links, a favicon.
- **Freshness:** "13 years" style durations are computed from 2013 at build time, not hard-coded. Footer year computed at build.

## Redirects (old WordPress URLs)

WordPress permalinks were `/%postname%/`. Old URLs worth keeping alive (via `jekyll-redirect-from` or stub pages):

- Five personal posts with full text on jonmarkgo.com: `/twilio-holiday-app-contest-the-snowman-of-babel/`, `/a-month-on-the-bleeding-edge/`, `/lmnd-st-at-nytm/`, `/verizon-makes-customers-unhappy/`, `/so-long-and-thanks-for-all-the-shirts/` → their dev.to copies once the import project lands.
- Old pages: `/articles/` → `/writing/`, `/projects/` → `/`, `/contact/` → `/contact/` (same), `/category/press/` (and its `/page/N/`) → `/press/`.
- The 42 Twilio/Echo Nest/nyhacker entries always linked off-site, so they have no jonmarkgo.com URLs worth preserving.

**Sequencing (my call, Jon can override):** go live on jonmarkgo.com as soon as the site is built and checked on GitHub's default Pages URL. Until the dev.to import lands, the five personal-post URLs redirect to their Internet Archive (Wayback Machine) copies; afterwards they're repointed to the dev.to copies. This doesn't block launch on the import project and lets WP Engine be cancelled sooner.

## Left to the builder

- Exact Jekyll layout/include structure, CSS organization, and the JS for the prompt (vanilla JS, no framework).
- Font loading (Google Fonts vs. self-hosted IBM Plex Mono).
- Exact YAML field names and how featured items are chosen for the homepage.
- Command aliases (`ls`, `whoami`, `cat about.txt`, `man`) and additional easter eggs, keeping them tasteful.
- How redirect pages are implemented within GitHub Pages' allowed plugins.

## Still needed from Jon (during the build, not blocking the plan)

- Email forwarding for `hello@jonmarkgo.com`: Jon configures it in Cloudflare himself; the build doesn't touch it.
- Any profiles beyond GitHub, LinkedIn and DEV.
- His pass over `research/review.md` (content and copy approval) before the data files are filled.
