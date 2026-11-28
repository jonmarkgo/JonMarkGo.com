require "minitest/autorun"
require "yaml"
require "date"

# Runs BEFORE the Jekyll build (see script/test): a bad row should name itself,
# not crash the build with an anonymous Liquid sort error.
class DataTest < Minitest::Test
  LISTS = { "talks" => %w[date title event type], "podcasts" => %w[date show title],
            "press" => %w[date outlet title], "awards" => %w[date title issuer],
            "writing" => %w[date title venue url] }.freeze
  DATE = /\A\d{4}(-\d{2}(-\d{2})?)?\z/
  TALK_TYPES = %w[talk keynote panel workshop demo livestream fireside judge].freeze

  def test_data_files_valid
    errors = []
    LISTS.each do |name, required|
      YAML.safe_load_file("_data/#{name}.yml", permitted_classes: [Date]).each_with_index do |row, i|
        where = "_data/#{name}.yml entry #{i + 1} (#{row['title'].inspect})"
        required.each { |k| errors << "#{where}: missing #{k}" if row[k].to_s.strip.empty? }
        if !row["date"].is_a?(String)
          errors << "#{where}: quote the date, e.g. date: \"2024-05-10\""
        elsif row["date"] !~ DATE
          errors << "#{where}: date must be YYYY, YYYY-MM or YYYY-MM-DD"
        end
        %w[url video_url slides_url].each do |k|
          errors << "#{where}: #{k} needs http(s)://" if row[k] && row[k] !~ %r{\Ahttps?://}
        end
        if name == "talks" && !TALK_TYPES.include?(row["type"])
          errors << "#{where}: type must be one of #{TALK_TYPES.join(' ')}"
        end
      end
    end
    assert errors.empty?, "\n" + errors.join("\n")
  end
end
