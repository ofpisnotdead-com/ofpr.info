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

  it 'shows a field as the characters it holds' do
    expect(view.inline('#TMO#')).to eq('#TMO#')
    expect(view.inline('{B|o|G}')).to eq('{B|o|G}')
  end

  it 'reads a card written a field to a row as labelled fields' do
    card = {'labels' => [], 'rows' => [%w[Author Thru], ['# missions', '17'], ['Size', '1.07 MB']]}

    expect(view.card_fields(card)).to eq([%w[Author Thru], ['# missions', '17'], ['Size', '1.07 MB']])
    expect(view.card_size(card)).to eq('1.07 MB')
  end

  it 'translates the Czech labels and finds the size under them' do
    card = {'labels' => %w[Autor Velikost], 'rows' => [['Rubbbbel', '15 MB']]}

    expect(view.card_fields(card).map(&:first)).to eq(%w[Author Size])
    expect(view.card_size(card)).to eq('15 MB')
  end

  it 'names a download by its own words and leaves out which mirror it was' do
    link = {'label' => 'DOWNLOAD (FTP#1) - Changeable IR signature [0.71 MB]', 'file' => 'dkmm_rsc_v1.exe',
            'size' => '0.71 MB', 'mirror' => 1}

    expect(view.download_about(link)).to eq('Changeable IR signature - dkmm_rsc_v1.exe - 0.71 MB')
    expect(view.download_about({'label' => '', 'file' => 'a.zip', 'mirror' => 1}, '2 MB')).to eq('a.zip - 2 MB')
  end
end
