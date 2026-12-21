RSpec.describe Fastlane::Actions::SecureKeysValidateAction do
  around do |example|
    Dir.mktmpdir do |folder|
      @folder = folder
      FakeSecureKeys.install(folder)
      ENV['PATH'] = "#{folder}:/usr/bin:/bin"
      %w[SECURE_KEYS_COMMAND RUBYOPT BUNDLER_SETUP BUNDLE_GEMFILE].each { |name| ENV.delete(name) }
      Dir.chdir(folder) { example.run }
    end
  end

  it 'scans by default' do
    expect(run_lane('secure_keys_validate')).to be(true)
    expect(FakeSecureKeys.arguments(@folder)).to eq(%w[validate scan])
  end

  it 'passes every option' do
    run_lane(<<~RUBY)
      secure_keys_validate(check: "lint", path: "App", output: "report.sarif", format: "sarif",
                           baseline: "baseline.json", extensions: [".swift", ".m"], excludes: ["Pods"])
    RUBY

    expect(FakeSecureKeys.arguments(@folder)).to eq(
      %w[validate lint App --output report.sarif --format sarif --baseline baseline.json --extensions .swift,.m --excludes Pods]
    )
  end

  it 'checks staged changes' do
    run_lane('secure_keys_validate(staged: true)')

    expect(FakeSecureKeys.arguments(@folder)).to eq(%w[validate scan --staged])
  end

  it 'stops the lane on findings' do
    ENV['FAKE_EXIT'] = '1'

    expect { run_lane('secure_keys_validate') }
      .to raise_error(FastlaneCore::Interface::FastlaneError, /validate scan found problems/)
  end

  it 'only warns on findings when asked' do
    ENV['FAKE_EXIT'] = '1'

    expect(run_lane('secure_keys_validate(fail_on_findings: false)')).to be(false)
  end

  it 'rejects an unknown check' do
    expect { run_lane('secure_keys_validate(check: "audit")') }
      .to raise_error(FastlaneCore::Interface::FastlaneError, /scan or lint/)
  end
end
