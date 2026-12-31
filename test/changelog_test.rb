# frozen_string_literal: true
require 'test_helper'

class ChangelogTest < ActiveSupport::TestCase
  def setup
    path = File.join(File.dirname(__dir__), "CHANGELOG.md")
    @changelog = File.read(path)
  end

  def test_has_definitions_for_all_implicit_links
    implicit_link_names = @changelog.scan(/\[([^\]]+)\]\[\]/).flatten.uniq

    refute_empty implicit_link_names

    implicit_link_names.each do |name|
      assert_includes @changelog, "[#{name}]: https"
    end
  end

  def test_entries_do_not_end_with_punctuation
    lines = @changelog.each_line
    entries = lines.grep(/^\*/)

    refute_empty entries

    entries.each do |entry|
      assert_no_match(/(\.|\:)$/, entry)
    end
  end
end
