# frozen_string_literal: true

RSpec.describe Jekyll::Gitsheets::FrontMatter do
  it "has a version number" do
    expect(Jekyll::Gitsheets::VERSION).not_to be_nil
  end

  describe ".split" do
    it "returns the TOML data and the body" do
      data, body = described_class.split(%(+++\ntitle = "Hi"\n+++\n\nBody\n))
      expect(data).to eq("title" => "Hi")
      expect(body).to eq("\nBody\n")
    end

    it "accepts empty front matter" do
      expect(described_class.split("+++\n+++\nBody")).to eq([{}, "Body"])
    end

    it "returns nil for YAML front matter" do
      expect(described_class.split("---\ntitle: Hi\n---\n")).to be_nil
    end

    it "keeps a later +++ line in the body" do
      _, body = described_class.split("+++\na = 1\n+++\nx\n+++\ny\n")
      expect(body).to eq("x\n+++\ny\n")
    end

    it "raises FrontMatterError on bad TOML" do
      expect { described_class.split("+++\ntitle = \n+++\n") }
        .to raise_error(Jekyll::Gitsheets::FrontMatterError, /invalid TOML front matter/)
    end
  end

  describe ".liquid_safe" do
    let(:data) do
      Tomlrb.parse(<<~TOML)
        day = 2024-03-05
        at = 2024-03-05T10:30:00
        offset = 2024-03-05T10:30:00-05:00
        clock = 07:45:00
        nested = { days = [2024-01-01] }
      TOML
    end

    it "turns TOML dates into Ruby Date and Time" do
      safe = described_class.liquid_safe(data)
      expect(safe["day"]).to eq(Date.new(2024, 3, 5))
      expect(safe["at"]).to eq(Time.utc(2024, 3, 5, 10, 30))
      expect(safe["offset"]).to eq(Time.new(2024, 3, 5, 10, 30, 0, "-05:00"))
      expect(safe["clock"]).to eq("07:45:00")
      expect(safe["nested"]["days"]).to eq([Date.new(2024, 1, 1)])
    end
  end

  describe ".json_safe" do
    it "turns TOML dates into ISO 8601 strings" do
      safe = described_class.json_safe(Tomlrb.parse("day = 2024-03-05\nat = 2024-03-05T10:30:00Z"))
      expect(safe).to eq("day" => "2024-03-05", "at" => "2024-03-05T10:30:00+00:00")
    end
  end
end
