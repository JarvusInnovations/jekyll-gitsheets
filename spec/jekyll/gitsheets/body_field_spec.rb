# frozen_string_literal: true

RSpec.describe "A sheet's body field" do
  let(:source) { fixture_copy("body_field") }
  let(:site) { build(source) }

  def doc(site, collection, title)
    site.collections[collection].docs.find { |d| d.data["title"] == title }
  end

  it "gives the markdown body to the sheet's body field, as gitsheets reads it" do
    expect(doc(site, "datasets", "Bus stops").data["notes"])
      .to eq("Every **bus stop** in the region.\n\nUpdated nightly.")
    expect(output(site, "datasets/bus-stops/index.html"))
      .to include(%(<section class="notes"><p>Every <strong>bus stop</strong> in the region.</p>))
  end

  it "keeps the body as the document's content by default" do
    expect(output(site, "datasets/bus-stops/index.html"))
      .to include(%(<section class="content">\n<p>Every <strong>bus stop</strong>))
      .and include(%(<p class="excerpt">Every bus stop in the region.</p>))
  end

  it "leaves the content empty with content: false" do
    site = build(source, "gitsheets" => { "content" => false })
    expect(doc(site, "datasets", "Bus stops").data["notes"]).to start_with("Every **bus stop**")
    expect(output(site, "datasets/bus-stops/index.html"))
      .to include(%(<section class="content">\n</section>))
      .and include(%(<p class="excerpt"></p>))
  end

  it "takes the body from the file even when the front matter has the field too" do
    write_file(source, "_datasets/both.md",
               %(+++\nnotes = "from the front matter"\ntitle = "Both"\n+++\n\nFrom the body.\n))
    expect(doc(build(source), "datasets", "Both").data["notes"]).to eq("From the body.")
  end

  it "leaves YAML documents in the sheet's folder alone" do
    expect(doc(site, "datasets", "A YAML record").data["notes"]).to eq("Written in YAML.")
  end

  it "adds nothing to documents outside any sheet" do
    note = doc(site, "notes", "Not in a sheet")
    expect(note.data).not_to have_key("notes")
    expect(output(site, "notes/hello/index.html")).to include(%(<section class="content">\n<p>A note body.</p>))
  end
end
