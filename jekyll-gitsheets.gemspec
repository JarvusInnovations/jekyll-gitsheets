# frozen_string_literal: true

require_relative "lib/jekyll/gitsheets/version"

Gem::Specification.new do |spec|
  spec.name = "jekyll-gitsheets"
  spec.version = Jekyll::Gitsheets::VERSION
  spec.authors = ["Chris Alfano"]
  spec.email = ["chris@jarv.us"]

  spec.summary = "Use gitsheets sheets (TOML front matter records) as Jekyll collections"
  spec.description = <<~TEXT.tr("\n", " ").strip
    A Jekyll plugin that reads TOML front matter between +++ lines, maps
    gitsheets sheets onto Jekyll collections, and can validate records
    against each sheet's JSON Schema at build time.
  TEXT
  spec.homepage = "https://github.com/JarvusInnovations/jekyll-gitsheets"
  spec.required_ruby_version = ">= 3.2.0"
  spec.license = "Apache-2.0"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/JarvusInnovations/jekyll-gitsheets"

  # Uncomment the line below to require MFA for gem pushes.
  # This helps protect your gem from supply chain attacks by ensuring
  # no one can publish a new version without multi-factor authentication.
  # See: https://guides.rubygems.org/mfa-requirement-opt-in/
  spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile gemfiles/ .gitignore .rspec spec/ .github/ .rubocop.yml sig/])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "jekyll", ">= 4.0", "< 5.0"
  spec.add_dependency "json_schemer", "~> 2.0"
  spec.add_dependency "tomlrb", ">= 2.0", "< 4"

  # For more information and examples about making a new gem, check out our
  # guide at: https://guides.rubygems.org/make-your-own-gem/
end
