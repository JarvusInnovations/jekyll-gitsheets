# frozen_string_literal: true

RSpec.describe "TOML front matter in a Jekyll build" do
  let(:source) { fixture_copy("basic") }
  let(:site) { build(source) }

  it "reads a TOML collection document" do
    doc = site.collections["datasets"].docs.find { |d| d.data["slug"] == "bus-stops" }
    expect(doc.data).to include("title" => "Bus stops", "category" => ["Transportation"])
    expect(doc.data["resources"]).to eq([{ "format" => "CSV", "name" => "Stops (CSV)" }])
    expect(doc.data["modified"]).to eq(Date.new(2024, 3, 5))
    expect(output(site, "datasets/bus-stops/index.html"))
      .to include("<strong>bus stop</strong>")
      .and include(%(data-note="from a TOML layout"))
    expect(output(site, "datasets/bus-stops/index.html")).not_to include("+++")
  end

  it "still reads YAML front matter" do
    doc = site.collections["datasets"].docs.find { |d| d.data["title"] == "A YAML record" }
    expect(doc.data["modified"]).to eq(Date.new(2023, 11, 2))
    expect(output(site, "datasets/yaml-record/index.html")).to include("<em>YAML</em>")
  end

  it "reads a TOML page, including its permalink" do
    expect(output(site, "about/index.html"))
      .to include(%(<h1 id="about-this-catalog">About this catalog</h1>))
      .and include(%(data-note="from a TOML layout"))
  end

  it "reads TOML front matter in a layout" do
    expect(site.layouts["default"].data).to eq("layout_note" => "from a TOML layout")
  end

  it "gives Liquid's date filter real dates" do
    dates = output(site, "dates/index.html")
    expect(dates).to include("Bus stops=March 5, 2024;")
    expect(dates).to include("A YAML record=November 2, 2023;")
    expect(dates).to include("published=2024-03-05 10:30 +0000")
  end

  context "with malformed TOML in a collection document" do
    before { write_file(source, "_datasets/broken.md", "+++\ntitle = \"unterminated\n+++\n\nBody\n") }

    it "fails the build under strict_front_matter" do
      expect { build(source, "strict_front_matter" => true) }
        .to raise_error(Jekyll::Gitsheets::FrontMatterError, /invalid TOML front matter/)
    end

    it "logs and carries on without strict_front_matter" do
      expect { build(source) }.not_to raise_error
    end
  end

  context "with malformed TOML in a page" do
    before { write_file(source, "broken.md", "+++\ntitle = [\n+++\n\nBody\n") }

    it "fails the build under strict_front_matter" do
      expect { build(source, "strict_front_matter" => true) }
        .to raise_error(Jekyll::Gitsheets::FrontMatterError)
    end

    it "logs and carries on without strict_front_matter" do
      expect { build(source) }.not_to raise_error
    end
  end
end
