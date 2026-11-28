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
end
