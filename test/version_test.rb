# frozen_string_literal: true
require 'test_helper'

class VersionTest < Minitest::Test
  def test_has_a_version_number
    # Bundler loads the version before coverage starts.
    namespace = Module.new
    load File.expand_path('../lib/inherited_resources/version.rb', __dir__), namespace

    assert_match(/\A\d+\.\d+\.\d+/, namespace::InheritedResources::VERSION)
  end
end
