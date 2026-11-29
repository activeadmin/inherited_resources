# frozen_string_literal: true
require "minitest/autorun"
require "bundler"
require "open3"
require "tmpdir"

class GemfilesTest < Minitest::Test
  def test_gemfile_is_up_to_date
    gemfile = File.expand_path(ENV.fetch("BUNDLE_GEMFILE", "Gemfile"))
    current_lockfile = File.read("#{gemfile}.lock")

    new_lockfile = Dir.mktmpdir do |dir|
      lockfile = File.join(dir, "Gemfile.lock")
      File.write(lockfile, current_lockfile)
      output, status = Bundler.with_original_env do
        Open3.capture2e("bundle", "lock", "--gemfile", gemfile, "--lockfile", lockfile)
      end

      assert_predicate status, :success?, output
      File.read(lockfile)
    end

    msg = "Please update #{gemfile}'s lock file with `BUNDLE_GEMFILE=#{gemfile} bundle install` and commit the result"

    # The BUNDLED WITH section only records the Bundler version that wrote the
    # lockfile, so ignore it to avoid failing when only that version differs.
    assert_equal strip_bundled_with(current_lockfile), strip_bundled_with(new_lockfile), msg
  end

  def test_strip_bundled_with_ignores_only_the_bundler_version
    lockfile = "GEM\r\n  specs:\r\n    rake (13.0.0)\r\n\r\nBUNDLED WITH\r\n   2.5.0\r\n"

    assert_equal "GEM\n  specs:\n    rake (13.0.0)", strip_bundled_with(lockfile)
    assert_equal strip_bundled_with(lockfile), strip_bundled_with(lockfile.sub("2.5.0", "4.0.1"))
    assert_equal "GEM\n  specs:", strip_bundled_with("GEM\n  specs:\n")
  end

  private

    def strip_bundled_with(lockfile)
      lockfile.gsub("\r\n", "\n").sub(/^BUNDLED WITH\n.*\z/m, "").strip
    end
end
