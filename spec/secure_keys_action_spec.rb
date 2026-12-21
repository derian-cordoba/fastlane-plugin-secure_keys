RSpec.describe Fastlane::Actions::SecureKeysAction do
  around do |example|
    Dir.mktmpdir do |folder|
      @folder = folder
      @path = FakeSecureKeys.install(folder)
      ENV['PATH'] = "#{folder}:/usr/bin:/bin"
      %w[SECURE_KEYS_COMMAND SECURE_KEYS_CI RUBYOPT BUNDLER_SETUP BUNDLE_GEMFILE].each { |name| ENV.delete(name) }
      Dir.chdir(folder) { example.run }
    end
  end

  it 'points the build phase at secure-keys and runs doctor' do
    result = run_lane('secure_keys')

    expect(result).to eq(@path)
    expect(ENV.fetch('SECURE_KEYS_COMMAND')).to eq(@path)
    expect(Fastlane::Actions.lane_context[Fastlane::Actions::SharedValues::SECURE_KEYS_COMMAND]).to eq(@path)
    expect(FakeSecureKeys.arguments(@folder)).to eq(['doctor'])
  end

  it 'runs as setup_secure_keys too' do
    expect(run_lane('setup_secure_keys(target: "MyApp")')).to eq(@path)
    expect(FakeSecureKeys.arguments(@folder)).to eq(%w[doctor --target MyApp])
  end

  it 'passes the target, environment, project and flags to doctor' do
    run_lane('secure_keys(target: "MyApp", environment: "production", xcodeproj: "App.xcodeproj", ci: true, allow_production: true)')

    expect(FakeSecureKeys.arguments(@folder))
      .to eq(%w[doctor --target MyApp --env production --xcodeproj App.xcodeproj --ci --allow-production])
    expect(ENV.fetch('SECURE_KEYS_CI')).to eq('true')
  end

  it 'stops the lane when doctor fails' do
    ENV['FAKE_EXIT'] = '1'

    expect { run_lane('secure_keys') }
      .to raise_error(FastlaneCore::Interface::FastlaneError, /doctor found a problem/)
  end

  it 'only exports the command without doctor' do
    run_lane('secure_keys(doctor: false)')

    expect(ENV.fetch('SECURE_KEYS_COMMAND')).to eq(@path)
    expect(File).not_to exist(File.join(@folder, 'arguments'))
  end

  it 'uses SECURE_KEYS_COMMAND when it is set' do
    ENV['SECURE_KEYS_COMMAND'] = "#{@path} "

    expect(run_lane('secure_keys(doctor: false)')).to eq(@path)
  end
end
