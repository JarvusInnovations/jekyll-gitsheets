# frozen_string_literal: true

RSpec.describe "gitsheets sheets" do
  let(:source) { fixture_copy("sheets") }

  describe "schema validation" do
    it "passes a build whose records match the schema" do
      site = build(source)
      expect(site.config.dig("gitsheets", "validate")).to be(true)
    end

    it "fails the build with file: field: message lines" do
      write_file(source, "_datasets/bad.md", <<~MD)
        +++
        extra = true
        modified = "March 5"
        slug = "Bad Slug"

        [[resources]]
        format = "XLS"
        name = "Sheet"
        +++
      MD

      validator = Jekyll::Gitsheets::Validator.new(site_for(source), Jekyll::Gitsheets::Sheet.all(site_for(source)).first)
      issues = validator.issues
      expect(issues).to include(
        "_datasets/bad.md: title: is required",
        a_string_starting_with("_datasets/bad.md: slug: "),
        a_string_starting_with("_datasets/bad.md: modified: "),
        a_string_starting_with("_datasets/bad.md: resources.0.format: "),
        a_string_starting_with("_datasets/bad.md: extra: "),
        a_string_starting_with("_datasets/bad.md: body: ")
      )
      expect(issues.grep(/bus-stops|trolley-lines/)).to be_empty

      expect { build(source) }.to raise_error(Jekyll::Gitsheets::ValidationError, /6 gitsheets schema errors/)
    end

    it "reports a record without TOML front matter" do
      write_file(source, "_datasets/yaml.md", "---\ntitle: x\n---\n")
      expect { build(source) }.to raise_error(Jekyll::Gitsheets::ValidationError, /1 gitsheets schema error;/)
    end

    it "reports a file $ref as unsupported" do
      write_file(source, ".gitsheets/datasets.toml",
                 File.read(File.join(source, ".gitsheets/datasets.toml"))
                   .sub(%(minLength = 1\n), %(minLength = 1\n"$ref" = "./title.schema.json"\n)))
      sheet = Jekyll::Gitsheets::Sheet.all(site_for(source)).first
      issues = Jekyll::Gitsheets::Validator.new(site_for(source), sheet).issues
      expect(issues).to eq([".gitsheets/datasets.toml: (schema): $ref to json-schemer://schema/title.schema.json " \
                            "is not supported; inline the schema in [gitsheet.schema] " \
                            "(see https://github.com/JarvusInnovations/gitsheets/issues/391)"])
    end

    it "does nothing unless validate is true" do
      write_file(source, "_datasets/bad.md", "+++\nslug = \"Bad Slug\"\n+++\n")
      expect { build(source, "gitsheets" => { "validate" => false }) }.not_to raise_error
    end
  end

  describe "collections: auto" do
    it "registers a collection for a sheet rooted in an underscore directory" do
      site = build(source, "gitsheets" => { "collections" => "auto" })
      expect(site.collections.keys).to include("datasets")
      expect(site.collections["datasets"].docs.map { |d| d.data["slug"] }).to eq(%w[bus-stops trolley-lines])
      expect(site.collections.keys).not_to include("notes")
    end

    it "leaves a collection the site declares alone" do
      site = build(source, "gitsheets" => { "collections" => "auto" },
                           "collections" => { "datasets" => { "output" => true } })
      expect(site.collections["datasets"].metadata).to include("output" => true)
      expect(File).to exist(File.join(site.dest, "datasets/bus-stops.html"))
    end

    it "registers nothing by default" do
      expect(build(source).collections.keys).not_to include("datasets")
    end
  end

  describe Jekyll::Gitsheets::Sheet do
    let(:site) { site_for(source) }

    it "maps a sheet root to a collection label" do
      sheets = described_class.all(site).to_h { |s| [s.name, s] }
      expect(sheets["datasets"].collection_label(site)).to eq("datasets")
      expect(sheets["notes"].collection_label(site)).to be_nil
    end

    it "honors collections_dir" do
      write_file(source, ".gitsheets/datasets.toml", %([gitsheet]\nroot = "my_collections/_datasets"\n))
      site = site_for(source, "collections_dir" => "my_collections")
      expect(described_class.all(site).first.collection_label(site)).to eq("datasets")
    end
  end
end
