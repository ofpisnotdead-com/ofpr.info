RSpec.describe Ofpr::Presenter do
  let(:view) { Class.new { include Ofpr::Presenter }.new }

  it 'reads a card with no prose beside it as plain text in a listing' do
    card = {'type' => 'card', 'labels' => %w[Author Size Language],
            'rows' => [['[BoweryBaker](mailto:test@test.cz)', '1,05 MB', '![](/ofpgm/images/en.jpg)']]}

    expect(view.intro(body_blocks: [card])).to eq('BoweryBaker - 1,05 MB')
  end

  it 'shows a file linked from its button and its mirror once' do
    links = [{'url' => 'https://files.example/a.zip', 'file' => 'a.zip'},
             {'url' => 'https://files.example/a.zip', 'file' => 'a.zip', 'mirror' => 'FTP#2'},
             {'url' => 'https://files.example/b.zip', 'file' => 'b.zip'}]

    expect(view.distinct_links(links).map { it['url'] }).to eq(%w[https://files.example/a.zip https://files.example/b.zip])
  end
end
