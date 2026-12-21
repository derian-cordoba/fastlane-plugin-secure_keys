RSpec.describe Fastlane::Helper::SecureKeysCommand do
  around do |example|
    Dir.mktmpdir { |folder| @folder = folder and example.run }
  end

  before { stub_const("#{described_class}::SEARCH_PATHS", []) }

  def locate(env: {}, explicit: nil)
    described_class.locate(explicit: explicit, env: env, directory: @folder)
  end

  it 'uses the command it is given, split on spaces as the build phase does' do
    command = locate(explicit: 'bundle exec secure-keys', env: { 'PATH' => '' })

    expect(command.argv).to eq(%w[bundle exec secure-keys])
    expect(command.source).to eq(:option)
  end

  it 'runs through Bundler when Gemfile.lock lists secure-keys' do
    File.write(File.join(@folder, 'Gemfile.lock'), "GEM\n  specs:\n    secure-keys (3.3.0)\n      json (~> 2.10)\n")

    expect(locate.argv).to eq(%w[bundle exec secure-keys])
  end

  it 'reads the lockfile next to BUNDLE_GEMFILE' do
    gemfile = File.join(@folder, 'tools', 'Gemfile')
    FileUtils.mkdir_p(File.dirname(gemfile))
    File.write("#{gemfile}.lock", "    secure-keys (3.3.0)\n")

    expect(locate(env: { 'BUNDLE_GEMFILE' => gemfile }).source).to eq(:bundler)
  end

  it "doesn't take a dependency of secure-keys for secure-keys itself" do
    File.write(File.join(@folder, 'Gemfile.lock'), "      secure-keys (~> 3.3)\n")
    path = FakeSecureKeys.install(@folder)

    expect(locate(env: { 'PATH' => @folder }).argv).to eq([path])
  end

  it 'finds the executable on PATH' do
    path = FakeSecureKeys.install(@folder)

    command = locate(env: { 'PATH' => "/nonexistent:#{@folder}" })

    expect(command.argv).to eq([path])
    expect(command.to_s).to eq(path)
  end

  it "looks in Homebrew's folders, which a lane started from Xcode may not have on PATH" do
    stub_const("#{described_class}::SEARCH_PATHS", [@folder])
    path = FakeSecureKeys.install(@folder)

    expect(locate(env: { 'PATH' => '/usr/bin' }).argv).to eq([path])
  end

  it "keeps fastlane's bundle away from secure-keys under `bundle exec fastlane`" do
    path = FakeSecureKeys.install(@folder)

    command = locate(env: { 'PATH' => @folder, 'RUBYOPT' => '-rbundler/setup' })

    expect(command.argv).to eq(['/usr/bin/env', '-u', 'RUBYOPT', '-u', 'RUBYLIB', '-u', 'BUNDLER_SETUP', path])
    expect(command.to_s).to eq("/usr/bin/env -u RUBYOPT -u RUBYLIB -u BUNDLER_SETUP #{path}")
  end

  it 'explains how to install secure-keys when it is missing' do
    expect { locate(env: { 'PATH' => @folder }) }
      .to raise_error(FastlaneCore::Interface::FastlaneError, /brew install derian-cordoba/)
  end

  it "knows when the build phase can't run a command" do
    spaced = File.join(@folder, 'My Tools')
    FileUtils.mkdir_p(spaced)
    FakeSecureKeys.install(spaced)

    expect(locate(env: { 'PATH' => spaced })).not_to be_phase_safe
    expect(locate(explicit: '/usr/local/bin/secure-keys')).to be_phase_safe
  end
end
