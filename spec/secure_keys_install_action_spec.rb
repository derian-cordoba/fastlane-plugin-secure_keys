RSpec.describe Fastlane::Actions::SecureKeysInstallAction do
  around do |example|
    Dir.mktmpdir do |folder|
      @folder = folder
      FakeSecureKeys.install(folder)
      ENV['PATH'] = "#{folder}:/usr/bin:/bin"
      %w[SECURE_KEYS_COMMAND RUBYOPT BUNDLER_SETUP BUNDLE_GEMFILE].each { |name| ENV.delete(name) }
      Dir.chdir(folder) { example.run }
    end
  end

  it 'installs the build phase' do
    run_lane('secure_keys_install(target: "MyApp")')

    expect(FakeSecureKeys.arguments(@folder)).to eq(%w[source install --target MyApp])
  end

  it 'tells whether the project changed' do
    FileUtils.mkdir_p(File.join(@folder, 'App.xcodeproj'))
    pbxproj = File.join(@folder, 'App.xcodeproj', 'project.pbxproj')
    File.write(pbxproj, "// project\n")

    expect(run_lane('secure_keys_install(target: "MyApp")')).to be(false)

    ENV['FAKE_CHANGE'] = pbxproj
    expect(run_lane('secure_keys_install(target: "MyApp")')).to be(true)
  end

  it 'passes the project, environments, phase command and flags' do
    run_lane(<<~RUBY)
      secure_keys_install(target: "MyApp", xcodeproj: "App.xcodeproj",
                          environments: { "Debug" => "development", "Release" => "production" },
                          phase_command: "/opt/homebrew/bin/secure-keys", strict: true, disable_script_sandboxing: true)
    RUBY

    expect(FakeSecureKeys.arguments(@folder)).to eq(
      ['source', 'install', '--target', 'MyApp', '--xcodeproj', File.join(Dir.pwd, 'App.xcodeproj'),
       '--environments', 'Debug=development,Release=production',
       '--command', '/opt/homebrew/bin/secure-keys', '--strict', '--disable-script-sandboxing']
    )
  end

  it 'takes the environments as secure-keys writes them' do
    run_lane('secure_keys_install(environments: "Debug=development")')

    expect(FakeSecureKeys.arguments(@folder)).to eq(%w[source install --environments Debug=development])
  end

  it "installs from the project's folder" do
    project_folder = File.join(@folder, 'ios')
    FileUtils.mkdir_p(project_folder)

    run_lane("secure_keys_install(xcodeproj: '#{project_folder}/App.xcodeproj')")

    expect(FakeSecureKeys.directory(@folder)).to eq(File.realpath(project_folder))
  end

  it 'stops the lane when the install fails' do
    ENV['FAKE_EXIT'] = '2'

    expect { run_lane('secure_keys_install(target: "Missing")') }
      .to raise_error(FastlaneCore::Interface::FastlaneError, /source install failed/)
  end
end
