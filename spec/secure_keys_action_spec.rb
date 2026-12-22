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
      .to eq(['doctor', '--target', 'MyApp', '--env', 'production', '--xcodeproj', File.join(Dir.pwd, 'App.xcodeproj'), '--ci', '--allow-production'])
    expect(ENV.fetch('SECURE_KEYS_CI')).to eq('true')
  end

  it "runs doctor in the project's folder, where the build phase runs" do
    project_folder = File.join(@folder, 'ios')
    FileUtils.mkdir_p(project_folder)

    run_lane("secure_keys(xcodeproj: '#{project_folder}/App.xcodeproj')")

    expect(FakeSecureKeys.directory(@folder)).to eq(File.realpath(project_folder))
    expect(FakeSecureKeys.arguments(@folder).last).to eq(File.join(project_folder, 'App.xcodeproj'))
  end

  describe 'install: true' do
    before do
      FileUtils.mkdir_p(File.join(@folder, 'App.xcodeproj'))
      @pbxproj = File.join(@folder, 'App.xcodeproj', 'project.pbxproj')
      File.write(@pbxproj, "// project\n")
    end

    it 'installs the build phase, then runs doctor' do
      run_lane('secure_keys(target: "MyApp", install: true)')

      expect(FakeSecureKeys.calls(@folder)).to eq(['source install --target MyApp', 'doctor --target MyApp'])
    end

    it 'asks for a commit when the install changed the project' do
      ENV['FAKE_CHANGE'] = @pbxproj
      allow(Fastlane::UI).to receive(:important).and_call_original

      run_lane('secure_keys(target: "MyApp", install: true)')

      expect(Fastlane::UI).to have_received(:important).with(/Added the secure-keys build phase to App.xcodeproj. Commit the project/)
      expect(FakeSecureKeys.calls(@folder).last).to eq('doctor --target MyApp')
    end

    it 'stops on CI when the install changed the project, because the change would be lost' do
      allow(FastlaneCore::Helper).to receive(:ci?).and_return(true)
      ENV['FAKE_CHANGE'] = @pbxproj

      expect { run_lane('secure_keys(target: "MyApp", install: true)') }
        .to raise_error(FastlaneCore::Interface::FastlaneError, /on CI, where the change is lost.*secure_keys_install target:MyApp/)
      expect(FakeSecureKeys.calls(@folder)).to eq(['source install --target MyApp'])
    end

    it 'goes on on CI when the build phase was already installed' do
      allow(FastlaneCore::Helper).to receive(:ci?).and_return(true)

      run_lane('secure_keys(target: "MyApp", install: true)')

      expect(FakeSecureKeys.calls(@folder).last).to eq('doctor --target MyApp')
    end

    it 'needs a target' do
      expect { run_lane('secure_keys(install: true)') }
        .to raise_error(FastlaneCore::Interface::FastlaneError, /install: true needs target:/)
    end
  end

  it "doesn't install anything by default" do
    run_lane('secure_keys(target: "MyApp")')

    expect(FakeSecureKeys.calls(@folder)).to eq(['doctor --target MyApp'])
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
