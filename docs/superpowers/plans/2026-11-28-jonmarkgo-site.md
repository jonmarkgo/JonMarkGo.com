# jonmarkgo.com Rebuild Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the 2014-era WordPress jonmarkgo.com with a terminal-styled static Jekyll site on GitHub Pages that lists Jon's talks, podcasts, press, writing and awards, plus a speaker kit.

**Architecture:** Content lives in YAML files under `_data/`. Each list renders through one shared include (`_includes/out/<name>.html`); that include is used both by the list's own page (`/talks/` etc.) and inside a `<template>` on the homepage, so the JS prompt prints exactly what the pages show. GitHub Pages builds the site natively (no Actions). JS is progressive enhancement only.

**Tech Stack:** Jekyll via the `github-pages` gem (GitHub's pinned versions), Liquid, plain CSS, one vanilla ES module, minitest + Nokogiri for built-HTML tests, `node --test` for the prompt logic, ImageMagick for the headshot, `cf` CLI for Cloudflare DNS, `gh` CLI for GitHub.

**Spec:** `docs/superpowers/specs/2026-11-28-jonmarkgo-site-design.md`. Read it before starting; this plan argues from it.

## Global Constraints

- Working directory: `/Users/jonmarkgo/Documents/GitHub/jonmarkgo.com`. GitHub repo: `jonmarkgo/JonMarkGo.com` (currently empty and private; made public in Task 9).
- **Never commit `research/` or `.superpowers/`.** They're in `.gitignore` from the first commit. `research/private-sources.md` holds data from Jon's Gmail.
- Jekyll plugins: only `jekyll-seo-tag`, `jekyll-sitemap`, `jekyll-redirect-from`. No GitHub Actions build.
- Every internal link and asset goes through `| relative_url` (the site is previewed under the `/JonMarkGo.com` subpath before the custom domain is attached).
- No-JS baseline: all content is in the static HTML of its page. `<template>` copies are extras, never the only copy.
- Contact email: `hello@jonmarkgo.com`, plain `mailto:` link.
- MLH start year: `2013`. Durations are computed at build: `site.time | date: "%Y" | minus: site.mlh_start_year`.
- Shell prompt string: `jon@nyc:~$`.
- Font: IBM Plex Mono (400, 500, 600) from Google Fonts with a `ui-monospace, monospace` fallback.
- Palettes (WCAG AA checked against each background). Dark, the default: bg `#0e1013`, fg `#d7dae0`, dim `#8b929e`, green `#8bd49c`, amber `#f2c063`, blue `#79b8ff`, pink `#f29fc5`, selection `#25303d`. Light, under `prefers-color-scheme: light`: bg `#f7f4ec`, fg `#24221e`, dim `#6f6a5f`, green `#2f7d45`, amber `#9a6200`, blue `#1f5fbf`, pink `#b03a78`, selection `#e8e2d3`. (The mockup's dim values failed AA; these replace them.)
- Visual reference: option D in `.superpowers/brainstorm/74951-1795882907/content/homepages-terminal.html`. Match its look; don't copy its placeholder copy or data.
- Publish only content Jon approved in `research/review.md` (Task 7). Seed data before that is limited to high-confidence items.
- Dates in data files are strings: `YYYY`, `YYYY-MM` or `YYYY-MM-DD`. They sort correctly as strings.
- Run everything with `script/test` (created in Task 1). It must pass before every commit.

## Review Focus

1. **Visitor or crawler without JS.** Every list item, link and award must be readable in the page HTML outside any `<template>`. Test: Task 3 `test_list_pages_show_every_item_without_js`, Task 4 `test_homepage_static_content`.
2. **Typed input containing HTML** (`<img src=x onerror=alert(1)>`). It must echo as literal text, never as markup. Test: Task 6 `notFoundHtml escapes input` plus `echo uses textContent`.
3. **Jon adds a talk with a typo** later (date "Sept 2023", missing title, URL without a scheme). The test run must fail loudly, naming the file and entry, before the push. A missing `url` is allowed and renders unlinked. Test: Task 3 `test_data_files_valid`.
4. **Phone at 320px with long titles.** No horizontal page scroll; table rows wrap or stack. Check: Task 2 and Task 3 manual browser check at 320px.
5. **Old links from the WordPress era**, including `/category/press/page/7/`, `/articles/page/3/` and the five personal-post slugs. Each must land somewhere sensible, not a 404. Test: Task 8 `test_old_urls_redirect`.

---

## File Structure

```
.gitignore                     research/, .superpowers/, _site*, .jekyll-cache, vendor/, .bundle/
Gemfile                        github-pages + Ruby 3.4 stdlib gems + minitest
_config.yml                    site metadata, author, links, mlh_start_year, plugins
script/test                    builds twice (root + /JonMarkGo.com baseurl), runs ruby + node tests
test/site_test.rb              minitest over _site/ and _site_baseurl/
test/terminal.test.mjs         node:test over assets/js/terminal.mjs
_layouts/terminal.html         html shell: head (seo), header (~ link), prompt line for page.command, content, footer
_includes/prompt.html          one "jon@nyc:~$ <cmd>" line (param: cmd)
_includes/person-jsonld.html   schema.org Person
_includes/out/{help,about,talks,podcasts,press,writing,awards,contact,links,sudo}.html
                               command output blocks; list ones take an optional `limit` param
assets/css/site.css            palettes, type, layout
assets/js/terminal.mjs         prompt logic (pure functions + DOM wiring)
assets/img/jon-gottfried-headshot.jpg       ~2000px tall download copy, metadata stripped
assets/img/jon-gottfried-headshot-400.jpg   400px tall display copy
favicon.svg                    a green ">_" glyph
index.html                     homepage
talks.html podcasts.html press.html writing.html awards.html contact.html about.html 404.html
_data/{talks,podcasts,press,awards,writing}.yml
redirects/<slug>.html          five old personal-post stubs (redirect_to)
CNAME                          jonmarkgo.com (Task 9 only)
docs/superpowers/...           spec + this plan (committed)
```

---

### Task 1: Repo, Jekyll skeleton, test harness, privacy guard

**Files:**
- Create: `.gitignore`, `Gemfile`, `_config.yml`, `script/test`, `test/site_test.rb`, `test/terminal.test.mjs` (placeholder `test('harness', () => {})`), `index.html` (front matter + "hello" body)

**Interfaces:**
- Produces: `script/test` (exit 0 = green); `test/site_test.rb` helpers `page(path, root: "_site") -> Nokogiri::HTML::Document` (reads `<root>/<path>/index.html`, or `<root>/<path>` when the path ends in `.html`/`.xml`) and `visible(doc) -> Nokogiri doc with all <template> nodes removed`; `_config.yml` keys `title`, `description`, `url: "https://jonmarkgo.com"`, `mlh_start_year: 2013`, `author: { name: "Jon Gottfried", alternate_names: ["Jonathan Gottfried", "jonmarkgo"], email: "hello@jonmarkgo.com" }`, `links:` (list of `{label, url}`: GitHub `https://github.com/jonmarkgo`, DEV `https://dev.to/jonmarkgo`; LinkedIn is added in Task 7 from Jon's review).

- [ ] **Step 1: Initialize git and connect the empty repo**

```bash
git init -b main
git remote add origin git@github.com:jonmarkgo/JonMarkGo.com.git
```

- [ ] **Step 2: Write `.gitignore` first**, with exactly: `research/`, `.superpowers/`, `_site/`, `_site_baseurl/`, `.jekyll-cache/`, `.sass-cache/`, `vendor/`, `.bundle/`, `.DS_Store`.

- [ ] **Step 3: Write the failing privacy and config tests** in `test/site_test.rb`

```ruby
def test_private_dirs_ignored_and_untracked
  gi = File.read(".gitignore")
  assert_includes gi.lines.map(&:strip), "research/"
  assert_includes gi.lines.map(&:strip), ".superpowers/"
  assert_equal "", `git ls-files research .superpowers`.strip
  refute Dir.exist?("_site/research"), "research/ leaked into the build"
end

def test_only_github_pages_plugins
  cfg = YAML.safe_load_file("_config.yml")
  assert_equal %w[jekyll-redirect-from jekyll-seo-tag jekyll-sitemap], cfg["plugins"].sort
end

def test_site_builds
  assert File.exist?("_site/index.html")
end
```

- [ ] **Step 4: Write `script/test`** (bash, `set -euo pipefail`, executable): `bundle exec jekyll build --quiet`, then `bundle exec jekyll build --quiet -d _site_baseurl --baseurl /JonMarkGo.com`, then `bundle exec ruby -Itest test/site_test.rb`, then `node --test test/`.

- [ ] **Step 5: Run `script/test` to see it fail**, either because `Gemfile`/`_config.yml` are missing or because of the plugins assertion.

- [ ] **Step 6: Write `Gemfile` and `_config.yml`**
  - `Gemfile`: `source "https://rubygems.org"`. Add `gem "github-pages", group: :jekyll_plugins`. Ruby 3.4 dropped some default gems that Jekyll 3 needs, so add `webrick`, `csv`, `base64`, `bigdecimal` and `logger`. Add `group :test { gem "minitest" }` (Nokogiri arrives with github-pages).
  - `_config.yml`: the keys from Interfaces, `plugins: [jekyll-seo-tag, jekyll-sitemap, jekyll-redirect-from]`, and `exclude: [research, docs, test, script, Gemfile, Gemfile.lock, vendor, README.md]`. `.superpowers` is excluded automatically because it's a dotfile.
  - Run `bundle install`. If `bundle exec jekyll build` fails on Ruby 3.4 for a reason other than a missing stdlib gem, pin Ruby with `mise use ruby@3.3` (this writes `.mise.toml`; commit it) and retry.

- [ ] **Step 7: Run `script/test`.** Expected: all pass.

- [ ] **Step 8: Commit.** Run `git status` first and confirm no `research/` or `.superpowers/` paths are listed.

```bash
git add .gitignore Gemfile Gemfile.lock _config.yml script test index.html docs
git commit -m "chore: jekyll skeleton, test harness, privacy guard"
```

---

### Task 2: Terminal layout, theme, 404, favicon

**Files:**
- Create: `_layouts/terminal.html`, `_includes/prompt.html`, `assets/css/site.css`, `404.html`, `favicon.svg`
- Modify: `index.html` (use `layout: terminal`)
- Test: `test/site_test.rb`

**Interfaces:**
- Consumes: `page`, `visible` helpers (Task 1).
- Produces:
  - Layout `terminal`. Front matter it reads: `title`, `description`, `command` (string; when present, rendered as a prompt line above the content).
  - `{% include prompt.html cmd="..." %}` renders `<p class="line"><span class="p">jon@nyc<span class="dim">:</span><span class="path">~</span>$</span> <cmd></p>`.
  - CSS classes to reuse from the mockup: `.line .p .path .dim .am .bl .pk .blk .tag .cmd`. Plus `.list` for `<ul>` lists and `.rows` for date-title rows.
  - The header shows `~` linking home. The footer reads `© {{ site.time | date: "%Y" }} Jon Gottfried`.

- [ ] **Step 1: Write the failing tests**

```ruby
def test_layout_basics_on_every_page
  doc = page("")
  assert_equal "en", doc.at("html")["lang"]
  assert doc.at('meta[name="viewport"]')
  assert doc.at('link[rel="icon"][href$="favicon.svg"]')
  assert_match(/© #{Time.now.year} Jon Gottfried/, doc.text)
end

def test_404_is_terminal_style
  doc = page("404.html")
  assert_match(/command not found/i, doc.text)
  assert doc.at('a[href="/"]'), "404 links home"
end

def test_internal_links_respect_baseurl
  Dir["_site_baseurl/**/*.html"].each do |f|
    Nokogiri::HTML(File.read(f)).css("a[href^='/'], link[href^='/'], script[src^='/'], img[src^='/']").each do |n|
      v = n["href"] || n["src"]
      assert v.start_with?("/JonMarkGo.com"), "#{f}: #{v} skips relative_url"
    end
  end
end
```

- [ ] **Step 2: Run `script/test`.** Expected: the 3 new tests fail.

- [ ] **Step 3: Implement the layout, prompt include, CSS, 404 and favicon.**
  - Head: `{% seo %}`, then Google Fonts for IBM Plex Mono, then `site.css`.
  - CSS uses the Global Constraints palettes as custom properties on `:root`, with a light override under `@media (prefers-color-scheme: light)`.
  - Layout: content max-width 860px with 24px side padding, base type 15px/1.65.
  - Under 600px: base 13.5px, and `.rows` items stack (date on its own line) instead of a table.
  - Keep a visible `:focus-visible` outline in green.
  - 404 body: a prompt line with `cd $REQUEST`, then `command not found`, then a link to `~` and a hint listing the main pages.

- [ ] **Step 4: Run `script/test`.** Expected: pass.

- [ ] **Step 5: Manual check.** Run `bundle exec jekyll serve` and open http://localhost:4000 at full width and at 320px. Expected: it matches mockup D's feel and has no horizontal scroll at 320px.

- [ ] **Step 6: Commit** with message `feat: terminal layout, theme, 404`.

---

### Task 3: Data schema, validation, and list pages

**Files:**
- Create: `_data/talks.yml`, `_data/podcasts.yml`, `_data/press.yml`, `_data/awards.yml`, `_data/writing.yml` (seed with 2–3 **high**-confidence rows each from `research/public-sources.md`). Create `_includes/out/talks.html`, `podcasts.html`, `press.html`, `writing.html` and `awards.html`. Create the pages `talks.html`, `podcasts.html`, `press.html`, `writing.html` and `awards.html`.
- Test: `test/site_test.rb`

**Interfaces:**
- Consumes: layout `terminal`, `prompt.html` (Task 2).
- Produces:
  - Data fields (exact names):
    - `talks`: `date, title, event, type, location?, url?, video_url?, slides_url?, featured?`
    - `podcasts`: `date, show, title, url?, host?`
    - `press`: `date, outlet, title, url?`
    - `awards`: `date, title, issuer, url?`
    - `writing`: `date, title, venue, url`
    - `type` is one of `talk keynote panel workshop demo livestream fireside judge`.
  - `{% include out/<name>.html limit=N %}` renders the list newest first (`sort: "date" | reverse`). `limit` is optional, and when it applies, the include ends with a link to the full page. A missing `url` renders the title as plain text.
  - Commands shown on each page: `ls -t talks/`, `ls -t podcasts/`, `cat press.log`, `ls -t writing/`, `cat awards.txt`.
  - Tags: talks get `[video]` when there's a `video_url`, `[slides]` when there's a `slides_url`, otherwise `[<type>]`. Podcasts list `host: true` entries first under a "host" label. Press gets an `<h2>` per year. Writing ends with a link to `https://dev.to/jonmarkgo`.

- [ ] **Step 1: Write the failing tests**

```ruby
LISTS = { "talks" => %w[date title event type], "podcasts" => %w[date show title],
          "press" => %w[date outlet title], "awards" => %w[date title issuer],
          "writing" => %w[date title venue url] }
DATE = /\A\d{4}(-\d{2}(-\d{2})?)?\z/

def test_data_files_valid
  LISTS.each do |name, required|
    YAML.safe_load_file("_data/#{name}.yml").each_with_index do |row, i|
      where = "_data/#{name}.yml entry #{i + 1} (#{row['title'].inspect})"
      required.each { |k| refute row[k].to_s.strip.empty?, "#{where}: missing #{k}" }
      assert_match DATE, row["date"].to_s, "#{where}: date must be YYYY, YYYY-MM or YYYY-MM-DD"
      %w[url video_url slides_url].each do |k|
        assert_match %r{\Ahttps?://}, row[k], "#{where}: #{k} needs http(s)://" if row[k]
      end
    end
  end
end

def test_list_pages_show_every_item_without_js
  LISTS.each_key do |name|
    text = visible(page(name)).text
    YAML.safe_load_file("_data/#{name}.yml").each do |row|
      assert_includes text, row["title"], "/#{name}/ missing #{row['title']}"
    end
  end
end

def test_lists_newest_first
  dates = visible(page("talks")).css("[data-date]").map { _1["data-date"] }
  assert_equal dates.sort.reverse, dates
end

def test_press_grouped_by_year
  years = visible(page("press")).css("h2").map(&:text).grep(/\A\d{4}\z/)
  assert_equal years.sort.reverse, years
  refute_empty years
end

def test_item_without_url_renders_unlinked
  # seed data must include one press row with no url
  row = YAML.safe_load_file("_data/press.yml").find { !_1["url"] }
  assert row, "seed press.yml with one url-less row"
  node = visible(page("press")).xpath("//*[contains(text(), #{row['title'].to_json})]").first
  refute node.ancestors("a").any?
end
```

Each rendered list item carries `data-date="<date>"`.

- [ ] **Step 2: Run `script/test`.** Expected: the new tests fail.

- [ ] **Step 3: Write the seed data, the five output includes and the five pages.** Each page is `layout: terminal`, with `command`, `title` (e.g. "Talks · Jon Gottfried"), `description`, `permalink: /talks/` and so on, and a body of `{% include out/talks.html %}`.

- [ ] **Step 4: Run `script/test`.** Expected: pass.

- [ ] **Step 5: Manual check at 320px** using a long title in the seed data. Expected: it wraps with no horizontal scroll.

- [ ] **Step 6: Commit** with message `feat: data files and list pages`.

---

### Task 4: Homepage session and SEO

**Files:**
- Create: `_includes/out/about.html`, `_includes/out/links.html`, `_includes/person-jsonld.html`
- Modify: `index.html`, `_layouts/terminal.html` (include the JSON-LD on the homepage only), `_includes/out/talks.html` (add `featured_first`)
- Test: `test/site_test.rb`

**Interfaces:**
- Consumes: `out/talks.html` and `out/awards.html` (Task 3); `site.author` and `site.links` (Task 1).
- Produces:
  - `out/about.html` holds the whoami line and about paragraph. The copy is a placeholder until Task 7 replaces it with Jon-approved text, and it must contain the computed years: `{{ site.time | date: "%Y" | minus: site.mlh_start_year }} years`.
  - `out/links.html` renders `site.links` plus a `mailto:hello@jonmarkgo.com` link labelled `email`.
- Homepage order matches mockup D:
  1. A box banner (`jonmarkgo.com · personal homepage · est. 2010 · NYC`) and a "Last login" line.
  2. `whoami`
  3. `cat about.txt`
  4. `ls -t talks/ | head -5` (featured talks first, then most recent, 5 total; implement as `out/talks.html limit=5 featured_first=true`)
  5. `cat awards.txt`
  6. `ls ~/links`
  7. The prompt (Task 6).

- [ ] **Step 1: Write the failing tests**

```ruby
def test_homepage_static_content
  text = visible(page("")).text
  assert_includes text, "Jon Gottfried"
  assert_includes text, "Major League Hacking"
  assert_includes text, "#{Time.now.year - 2013} years"
  YAML.safe_load_file("_data/awards.yml").each { |a| assert_includes text, a["title"] }
  assert_equal 5, visible(page("")).css("#home-talks [data-date]").size
end

def test_homepage_links_and_email
  doc = visible(page(""))
  assert doc.at('a[href="mailto:hello@jonmarkgo.com"]')
  YAML.safe_load_file("_config.yml")["links"].each { |l| assert doc.at("a[href='#{l['url']}']"), l["label"] }
end

def test_seo_tags_every_page
  ["", "talks", "podcasts", "press", "writing", "awards"].each do |p|
    d = page(p)
    refute_empty d.at("title").text
    assert d.at('meta[name="description"]'), "/#{p} description"
    assert d.at('meta[property="og:title"]'), "/#{p} og:title"
  end
  assert File.exist?("_site/sitemap.xml")
end

def test_person_structured_data
  ld = JSON.parse(page("").at('script[type="application/ld+json"]#person').text)
  assert_equal "Person", ld["@type"]
  assert_includes ld["alternateName"], "Jonathan Gottfried"
  assert_includes ld["sameAs"], "https://github.com/jonmarkgo"
end
```

The homepage talks block is wrapped in `<div id="home-talks">`.

- [ ] **Step 2: Run `script/test`.** Expected: the new tests fail.

- [ ] **Step 3: Implement the includes and homepage.** Add `featured_first` to `out/talks.html`, which sorts `featured: true` rows ahead of the rest before applying `limit`. Fields for `person-jsonld.html`:
  - `name`
  - `alternateName` from `site.author.alternate_names`
  - `jobTitle` "Co-founder"
  - `worksFor` with `{ "@type": "Organization", "name": "Major League Hacking", "url": "https://mlh.io" }`
  - `url`
  - `sameAs` from `site.links` urls
  - `email`
  - `image`, the absolute URL of the 400px headshot

- [ ] **Step 4: Run `script/test`.** Expected: pass.

- [ ] **Step 5: Commit** with message `feat: homepage session and SEO`.

---

### Task 5: Speaker kit (`/about/`), contact page, headshot

**Files:**
- Create: `about.html`, `contact.html`, `_includes/out/contact.html`, `assets/img/jon-gottfried-headshot.jpg`, `assets/img/jon-gottfried-headshot-400.jpg`
- Test: `test/site_test.rb`

**Interfaces:**
- Consumes: layout, `out/links.html`.
- Produces:
  - `/about/` (command `cat bio.txt`): a short bio (~50 words) in `<blockquote id="bio-short">` and a long bio (~150 words) in `<blockquote id="bio-long">`. Each has a "copy" button `<button class="cmd" data-copy="#bio-short">`; copying uses `navigator.clipboard`, and the button is hidden when JS is off (`hidden` attribute, removed by JS). Then the 400px headshot, with a link to download the large one.
  - `/contact/` (command `cat contact.txt`): `out/contact.html`, which shows the email, links, and a "for speaking invites, include: event, date, location or virtual, audience, topic" line. The bio copy is a placeholder until Task 7.

- [ ] **Step 1: Write the failing tests**

```ruby
def test_speaker_kit
  doc = visible(page("about"))
  short, long = doc.at("#bio-short").text.split.size, doc.at("#bio-long").text.split.size
  assert_includes 35..70, short
  assert_includes 110..200, long
  assert doc.at('a[href$="jon-gottfried-headshot.jpg"][download]')
  assert doc.at('img[src$="jon-gottfried-headshot-400.jpg"][alt*="Jon Gottfried"]')
end

def test_headshots_processed
  big = "assets/img/jon-gottfried-headshot.jpg"
  small = "assets/img/jon-gottfried-headshot-400.jpg"
  { big => 1900..2100, small => 390..410 }.each do |f, range|
    w, h = `magick identify -format "%w %h" #{f}`.split.map(&:to_i)
    assert h > w, "#{f} should be portrait (rotation baked in)"
    assert_includes range, h
    refute_includes File.binread(f, 65_536), "Exif\0\0", "#{f} still has EXIF metadata"
  end
end

def test_contact_page
  doc = visible(page("contact"))
  assert doc.at('a[href="mailto:hello@jonmarkgo.com"]')
  assert_match(/speaking/i, doc.text)
end
```

- [ ] **Step 2: Run `script/test`.** Expected: the new tests fail.

- [ ] **Step 3: Process the headshot.** Source: `~/Downloads/V00A1220.JPG`.

```bash
magick ~/Downloads/V00A1220.JPG -auto-orient -strip -resize x2000 -quality 85 assets/img/jon-gottfried-headshot.jpg
magick ~/Downloads/V00A1220.JPG -auto-orient -strip -resize x400 -quality 82 assets/img/jon-gottfried-headshot-400.jpg
```

- [ ] **Step 4: Write `about.html`, `contact.html` and `out/contact.html`**, including the tiny copy-button script.

- [ ] **Step 5: Run `script/test`.** Expected: pass.

- [ ] **Step 6: Commit** with message `feat: speaker kit and contact page`.

---

### Task 6: Interactive prompt

**Files:**
- Create: `assets/js/terminal.mjs`, `_includes/out/help.html`, `_includes/out/sudo.html`
- Modify: `index.html` (add the `<template>`s, prompt input and hint chips; load the module), `test/terminal.test.mjs`
- Test: `test/terminal.test.mjs`, `test/site_test.rb`

**Interfaces:**
- Consumes: every `out/*.html` include.
- Produces (exports of `assets/js/terminal.mjs`):
  - `ALIASES`: `{ ls: "help", man: "help", "?": "help", whoami: "about", "cat about.txt": "about", "cat awards.txt": "awards", "cat press.log": "press", "cat contact.txt": "contact", "cat bio.txt": "about" }`
  - `resolveCommand(input: string, available: string[]) -> { kind: "empty" } | { kind: "clear" } | { kind: "template", id: string } | { kind: "notfound", name: string }`. Input is trimmed, lowercased, and has whitespace collapsed. Any input starting with `sudo` resolves to template `sudo`. `available` lists the template ids on the page.
  - `notFoundHtml(name: string) -> string`: HTML-escaped `<name>: command not found.` plus a `help` chip.
  - `initTerminal(doc: Document) -> void`: wires the Enter key on `#prompt-input` and clicks on `[data-run]`; appends output to `#log`.
- Homepage templates: `<template id="cmd-<x>">` for x in `help about talks podcasts writing press awards contact sudo`. Each is generated from `out/<x>.html`. The list ones use `limit=10`, so they end with a link to the full page.
- The echoed command line is built with `textContent`, never `innerHTML`.

- [ ] **Step 1: Write the failing JS tests** in `test/terminal.test.mjs`

```js
import { test } from "node:test";
import assert from "node:assert/strict";
import { resolveCommand, notFoundHtml } from "../assets/js/terminal.mjs";

const avail = ["help","about","talks","podcasts","writing","press","awards","contact","sudo"];

test("aliases and normalization", () => {
  assert.deepEqual(resolveCommand("  Talks ", avail), { kind: "template", id: "talks" });
  assert.deepEqual(resolveCommand("whoami", avail), { kind: "template", id: "about" });
  assert.deepEqual(resolveCommand("cat   about.txt", avail), { kind: "template", id: "about" });
  assert.deepEqual(resolveCommand("ls", avail), { kind: "template", id: "help" });
});
test("clear, empty, sudo", () => {
  assert.deepEqual(resolveCommand("clear", avail), { kind: "clear" });
  assert.deepEqual(resolveCommand("   ", avail), { kind: "empty" });
  assert.deepEqual(resolveCommand("sudo rm -rf /", avail), { kind: "template", id: "sudo" });
});
test("unknown command", () => {
  assert.deepEqual(resolveCommand("vim notes", avail), { kind: "notfound", name: "vim" });
  assert.deepEqual(resolveCommand("press", ["help"]), { kind: "notfound", name: "press" });
});
test("notFoundHtml escapes input", () => {
  const html = notFoundHtml('<img src=x onerror=alert(1)>');
  assert.ok(!html.includes("<img"));
  assert.ok(html.includes("&lt;img"));
});
```

The module must import cleanly in Node: no top-level DOM access. The browser entry point calls `initTerminal(document)` from an inline `<script type="module">` on the homepage.

- [ ] **Step 2: Write the failing Ruby test**

```ruby
def test_homepage_has_command_templates
  doc = page("")
  %w[help about talks podcasts writing press awards contact sudo].each do |c|
    assert doc.at("template#cmd-#{c}"), "missing template cmd-#{c}"
  end
  assert doc.at('label[for="prompt-input"], label input#prompt-input'), "prompt input needs a label"
end
```

- [ ] **Step 3: Run `script/test`.** Expected: these fail.

- [ ] **Step 4: Implement `terminal.mjs`, `out/help.html`, `out/sudo.html`, and the homepage wiring.**
  - Help output lists each command as a clickable `.cmd` chip with a one-line description.
  - Sudo output: `jon is not in the sudoers file. This incident will be reported.`
  - Hint chips under the prompt: `help · talks · podcasts · press · writing`.
  - After printing, scroll the input into view.

- [ ] **Step 5: Run `script/test`.** Expected: pass.

- [ ] **Step 6: Manual check in the browser.** Run each command and click each chip. Type `<img src=x onerror=alert(1)>` and expect it to print literally. Turn JS off and expect the homepage to still show the full session, with no stray empty prompt or broken hint chips (hide them with the `hidden` attribute until JS removes it).

- [ ] **Step 7: Commit** with message `feat: interactive prompt`.

---

### Task 7: Content review with Jon, then real data and copy

**Files:**
- Create: `research/review.md`. This file is local only and never committed.
- Modify: all `_data/*.yml`, `_config.yml` (`links`), `_includes/out/about.html`, `about.html` (bios)
- Test: the existing suite

**Interfaces:**
- Consumes: the schema from Task 3.
- Inputs:
  - `research/public-sources.md`
  - `research/public-sources-2.md`, from the second public pass. It's on disk, and its "updates to part 1" notes raise some part-1 rows' confidence (e.g. SXSW 2019 to high).
  - `research/private-sources.md`

- [ ] **Step 1: Build `research/review.md`.** Merge and deduplicate the three files (same event and year counts as the same item, keeping the richer row and the higher confidence).
  - Group items into Talks, Podcasts, Press, Awards and Writing, newest first. Each line looks like `- [x] 2023-09 · DevRelCon London · DevRel insights from 650k developers · <url> · high`.
  - Pre-check (`[x]`) items by the spec's rules: high, and medium (self-listed). Leave medium and low items unchecked (`[ ]`).
  - Add an "Invited, unclear" section, all unchecked.
  - Add a "Copy" section with drafted whoami, about paragraph, short bio (~50 words), long bio (~150 words) and the contact-page line. Write these from checked facts only, and include the Baking Show in the about text, not in awards.
  - Add a "Links" section asking for his LinkedIn URL and any other profiles.

- [ ] **Step 2: STOP and hand `research/review.md` to Jon.** He checks, unchecks or edits lines, and fills in the Copy and Links sections. Don't continue until he says it's done.

- [ ] **Step 3: Transcribe the checked items into the `_data/*.yml` files**, replacing the seed data. Apply the copy and links. Set `featured: true` on up to 5 talks Jon marked, or if he marked none, the 5 most recent high-confidence talks.

- [ ] **Step 4: Run `script/test`.** Expected: pass. A failure in `test_data_files_valid` names the entry to fix.

- [ ] **Step 5: Commit** with message `content: Jon-reviewed talks, press, awards, writing and copy`. Before committing, `git status` must show no `research/` paths.

---

### Task 8: Redirects for old WordPress URLs

**Files:**
- Create: `redirects/twilio-holiday-app-contest-the-snowman-of-babel.html`, `redirects/a-month-on-the-bleeding-edge.html`, `redirects/lmnd-st-at-nytm.html`, `redirects/verizon-makes-customers-unhappy.html`, `redirects/so-long-and-thanks-for-all-the-shirts.html`
- Modify: `press.html`, `writing.html` and `index.html` front matter (`redirect_from`)
- Test: `test/site_test.rb`

**Interfaces:**
- Each stub's front matter: `permalink: /<slug>/`, `redirect_to: <Wayback URL>`, `sitemap: false`.
- `press.html` `redirect_from`: `/category/press/` and `/category/press/page/2/` through `/page/10/`.
- `writing.html` `redirect_from`: `/articles/` and `/articles/page/2/` through `/page/15/`, plus `/category/twilio/`, `/category/personal/`, `/category/echo-nest/` and `/category/hacker-union/`.
- `index.html` `redirect_from`: `/projects/`.

- [ ] **Step 1: Find a Wayback snapshot for each of the 5 slugs.**

```bash
for s in twilio-holiday-app-contest-the-snowman-of-babel a-month-on-the-bleeding-edge lmnd-st-at-nytm verizon-makes-customers-unhappy so-long-and-thanks-for-all-the-shirts; do
  curl -s "https://archive.org/wayback/available?url=jonmarkgo.com/$s/" | python3 -c 'import sys,json; print(json.load(sys.stdin)["archived_snapshots"].get("closest",{}).get("url","MISSING"))'
done
```

For any `MISSING`, capture one while WP Engine is still live: `curl -s "https://web.archive.org/save/https://www.jonmarkgo.com/<slug>/"`. Then re-check.

- [ ] **Step 2: Write the failing test**

```ruby
OLD = { "so-long-and-thanks-for-all-the-shirts" => %r{\Ahttps://web\.archive\.org/},
        "category/press/page/7" => %r{/press/\z}, "articles/page/3" => %r{/writing/\z},
        "projects" => %r{/\z}, "category/twilio" => %r{/writing/\z} }

def test_old_urls_redirect
  OLD.each do |path, target|
    refresh = page(path).at('meta[http-equiv="refresh"]')
    assert refresh, "/#{path}/ has no redirect"
    assert_match target, refresh["content"][/url=(.*)\z/i, 1]
  end
  %w[twilio-holiday-app-contest-the-snowman-of-babel a-month-on-the-bleeding-edge lmnd-st-at-nytm
     verizon-makes-customers-unhappy].each { |s| assert page(s).at('meta[http-equiv="refresh"]'), s }
  refute_match(/web\.archive\.org/, File.read("_site/sitemap.xml"))
end
```

- [ ] **Step 3: Run `script/test`.** Expected: fails.

- [ ] **Step 4: Write the five stubs and the `redirect_from` lists.**

- [ ] **Step 5: Run `script/test`.** Expected: pass.

- [ ] **Step 6: Commit** with message `feat: redirects for old WordPress URLs`.

Later, after the dev.to import, repoint each stub's `redirect_to` at its dev.to URL. That change belongs to the import project.

---

### Task 9: Publish, preview, cut over DNS

**Files:**
- Create: `CNAME` (contents: `jonmarkgo.com`), added in Step 5, not before.

- [ ] **Step 1: Final privacy check before going public.**

```bash
git log --all --name-only --pretty=format: | grep -E '^(research|\.superpowers)/' && echo "LEAK" || echo "clean"
```

Expected: `clean`. If it prints `LEAK`, stop and rewrite history before going public.

- [ ] **Step 2: Push, make the repo public, enable Pages**

```bash
git push -u origin main
gh repo edit jonmarkgo/JonMarkGo.com --visibility public --accept-visibility-change-consequences
gh api -X POST repos/jonmarkgo/JonMarkGo.com/pages -f "source[branch]=main" -f "source[path]=/"
gh api repos/jonmarkgo/JonMarkGo.com/pages/builds/latest --jq .status   # repeat until "built"
```

- [ ] **Step 3: Preview** at `https://jonmarkgo.github.io/JonMarkGo.com/`. Check every page, a click on every command chip, and the headshot download. Check that the module is served as JavaScript: `curl -sI https://jonmarkgo.github.io/JonMarkGo.com/assets/js/terminal.mjs | grep -i content-type`. Expected: no broken links or assets. Don't test old-URL redirects here: on the preview they point at `https://jonmarkgo.com/JonMarkGo.com/...` because `site.url` is the production domain. They're checked after cutover in Step 7.

- [ ] **Step 4: Back up and inspect the current Cloudflare DNS for jonmarkgo.com.** Load the `plugin_cloudflare_cloudflare:cf-cli` skill for the `cf` syntax. Export every record to `research/dns-backup-2026-11-28.json` (local only). List which records serve the website (the apex and `www` A/AAAA/CNAME records pointing at WP Engine) and which serve email (MX, SPF/DKIM/DMARC TXT, Email Routing). **Don't touch the email records.**

- [ ] **Step 5: Add `CNAME`, commit and push**, then set the custom domain:

```bash
echo jonmarkgo.com > CNAME && git add CNAME && git commit -m "chore: custom domain" && git push
gh api -X PUT repos/jonmarkgo/JonMarkGo.com/pages -f cname=jonmarkgo.com
```

- [ ] **Step 6: Point DNS at GitHub Pages with `cf`.** Get Jon's go-ahead first; this takes the WordPress site off the domain. Replace only the website records:
  - Apex `A` records: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`.
  - Apex `AAAA` records: `2606:50c0:8000::153`, `2606:50c0:8001::153`, `2606:50c0:8002::153`, `2606:50c0:8003::153`.
  - `www` `CNAME` → `jonmarkgo.github.io`.
  - Set all of these to DNS-only (not proxied) so GitHub can issue the HTTPS certificate.

- [ ] **Step 7: Verify.** Repeat until GitHub reports a certificate, then enforce HTTPS:

```bash
gh api repos/jonmarkgo/JonMarkGo.com/pages --jq '.https_certificate.state'   # expect "approved"
gh api -X PUT repos/jonmarkgo/JonMarkGo.com/pages -F https_enforced=true
curl -sI https://jonmarkgo.com/ | head -1                                       # 200
curl -sI https://www.jonmarkgo.com/ | grep -i '^location'                       # → https://jonmarkgo.com/
curl -sL https://jonmarkgo.com/category/press/page/7/ | grep -o '<title>[^<]*'  # Press page
dig +short MX jonmarkgo.com                                                     # unchanged Cloudflare MX
```

- [ ] **Step 8: Hand back to Jon.** He can now cancel WP Engine. Remind him to move `~/Downloads/site-archive-jonmarkgo-live-…` and `research/dns-backup-2026-11-28.json` somewhere durable. Next up is the dev.to import project, which repoints the five redirect stubs.
