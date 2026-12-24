RSpec.describe 'another domain of the site', type: :request do
  def app = Ofpr::App

  before do
    allow(app.settings).to receive_messages(canonical_host: 'ofpr.info', alias_hosts: %w[ofp.info www.ofp.info])
  end

  it 'sends the whole address on to the site' do
    get 'http://www.ofp.info/index.php?showthis=1000'

    expect(last_response.status).to eq(301)
    expect(last_response.location).to eq('https://ofpr.info/index.php?showthis=1000')
  end

  it 'answers its own host as before' do
    get 'http://ofpr.info/healthz'

    expect(last_response).to be_ok
  end
end
