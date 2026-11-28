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
end
