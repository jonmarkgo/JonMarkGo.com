require "minitest/autorun"
require "nokogiri"
require "yaml"
require "json"

# Tests run against the built site in _site/ (and _site_baseurl/), produced by script/test.
class SiteTest < Minitest::Test
  def page(path, root: "_site")
    file = path =~ /\.(html|xml)\z/ ? File.join(root, path) : File.join(root, path, "index.html")
    assert File.exist?(file), "#{file} was not built"
    Nokogiri::HTML(File.read(file))
  end

  def visible(doc)
    doc = doc.dup
    doc.css("template").each(&:remove)
    doc
  end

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

  # --- Task 2: layout ---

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

  # --- Task 3: data and list pages ---

  LISTS = { "talks" => %w[date title event type], "podcasts" => %w[date show title],
            "press" => %w[date outlet title], "awards" => %w[date title issuer],
            "writing" => %w[date title venue url] }.freeze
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
    row = YAML.safe_load_file("_data/press.yml").find { !_1["url"] }
    skip "no url-less press row in the data right now" unless row
    node = visible(page("press")).xpath("//*[contains(text(), #{row['title'].to_json})]").first
    assert node, "url-less press title not rendered"
    refute node.ancestors("a").any?
  end

  # --- Task 4: homepage and SEO ---

  def test_homepage_static_content
    doc = visible(page(""))
    text = doc.text
    assert_includes text, "Jon Gottfried"
    assert_includes text, "Major League Hacking"
    assert_includes text, "#{Time.now.year - 2013} years"
    YAML.safe_load_file("_data/awards.yml").each { |a| assert_includes text, a["title"] }
    expected = [5, YAML.safe_load_file("_data/talks.yml").size].min
    assert_equal expected, doc.css("#home-talks [data-date]").size
  end

  def test_homepage_featured_talks_first
    talks = YAML.safe_load_file("_data/talks.yml")
    featured = talks.select { _1["featured"] }.map { _1["title"] }
    skip "no featured talks in the data" if featured.empty?
    shown = visible(page("")).css("#home-talks [data-date]").map(&:text)
    featured.first(5).each_with_index { |t, i| assert_includes shown[i], t }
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

  # --- Task 5: speaker kit, contact, headshot ---

  def test_speaker_kit
    doc = visible(page("about"))
    short, long = doc.at("#bio-short").text.split.size, doc.at("#bio-long").text.split.size
    assert_includes 35..70, short
    assert_includes 110..200, long
    assert doc.at('a[href$="jon-gottfried-headshot.jpg"][download]')
    assert doc.at('img[src$="jon-gottfried-headshot-400.jpg"][alt*="Jon Gottfried"]')
  end

  def test_headshots_processed
    { "assets/img/jon-gottfried-headshot.jpg" => 1900..2100,
      "assets/img/jon-gottfried-headshot-400.jpg" => 390..410 }.each do |f, range|
      assert File.exist?(f), "#{f} missing"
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

  # --- Task 6: interactive prompt ---

  def test_homepage_has_command_templates
    doc = page("")
    %w[help about talks podcasts writing press awards contact sudo].each do |c|
      assert doc.at("template#cmd-#{c}"), "missing template cmd-#{c}"
    end
    assert doc.at('label[for="prompt-input"], label input#prompt-input'), "prompt input needs a label"
  end

  # --- Task 8: old WordPress URLs ---

  OLD = { "so-long-and-thanks-for-all-the-shirts" => %r{\Ahttps://web\.archive\.org/},
          "category/press/page/7" => %r{/press/\z}, "articles/page/3" => %r{/writing/\z},
          "projects" => %r{/\z}, "category/twilio" => %r{/writing/\z} }.freeze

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
end
