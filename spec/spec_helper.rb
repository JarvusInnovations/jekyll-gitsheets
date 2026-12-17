# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "jekyll-gitsheets"

Jekyll.logger.log_level = :error

module SiteHelpers
  FIXTURES = File.expand_path("fixtures", __dir__)

  # Copies a fixture site into a temporary directory, so a test can add or
  # change files, and returns the copy's path.
  def fixture_copy(name)
    dir = Dir.mktmpdir("jekyll-gitsheets-")
    @tmpdirs << dir
    source = File.join(dir, "source")
    FileUtils.cp_r(File.join(FIXTURES, name), source)
    source
  end

  def write_file(source, relative, text)
    path = File.join(source, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def site_for(source, overrides = {})
    config = Jekyll.configuration(
      { "source" => source, "destination" => File.join(File.dirname(source), "_site"), "quiet" => true }
        .merge(overrides)
    )
    Jekyll::Site.new(config)
  end

  def build(source, overrides = {})
    site_for(source, overrides).tap(&:process)
  end

  def output(site, relative)
    File.read(File.join(site.dest, relative))
  end
end

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.include SiteHelpers
  config.before { @tmpdirs = [] }
  config.after { @tmpdirs.each { |dir| FileUtils.remove_entry(dir) } }
end
