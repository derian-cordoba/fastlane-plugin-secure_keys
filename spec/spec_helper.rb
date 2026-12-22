$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

# fastlane skips shell commands in tests unless asked, and recognizes tests by this constant
module SpecHelper; end
ENV['FORCE_SH_DURING_TESTS'] = '1'

require 'fastlane'
require 'fastlane/plugin/secure_keys'
require 'tmpdir'
require 'fileutils'

Fastlane.load_actions

module FakeSecureKeys
  # A secure-keys stand-in that records its arguments, appends to $FAKE_CHANGE when it's set (as
  # an install that changes the project), and exits with $FAKE_EXIT
  def self.install(folder)
    path = File.join(folder, 'secure-keys')
    File.write(path, <<~SH)
      #!/bin/sh
      printf '%s\\n' "$@" > "#{folder}/arguments"
      echo "$*" >> "#{folder}/calls"
      pwd -P > "#{folder}/directory"
      if [ -n "$FAKE_CHANGE" ]; then echo changed >> "$FAKE_CHANGE"; fi
      exit "${FAKE_EXIT:-0}"
    SH
    File.chmod(0o755, path)
    path
  end

  # Where the stand-in ran, with symbolic links resolved
  def self.directory(folder)
    File.read(File.join(folder, 'directory')).strip
  end

  # Every run, one line of arguments each
  def self.calls(folder)
    File.read(File.join(folder, 'calls')).split("\n")
  end

  def self.arguments(folder)
    File.read(File.join(folder, 'arguments')).split("\n")
  end
end

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random

  # The secure-keys gem is in this bundle, as a dependency; examples use the stand-in instead
  config.before do
    # Tests choose whether they run on CI, whatever runs them
    allow(FastlaneCore::Helper).to receive(:ci?).and_return(false)
    allow(Fastlane::Helper::SecureKeysCommand).to receive(:installed_executable).and_return(nil) unless RSpec.current_example.metadata[:installed_gem]
  end

  # Actions export variables; keep each example's environment to itself
  config.around do |example|
    saved = ENV.to_h
    example.run
  ensure
    ENV.replace(saved)
  end
end

def run_lane(code)
  Fastlane::FastFile.new.parse("lane :test do\n#{code}\nend").runner.execute(:test)
end
