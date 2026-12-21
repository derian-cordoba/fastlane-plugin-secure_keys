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
  # A secure-keys stand-in that records its arguments and exits with $FAKE_EXIT
  def self.install(folder)
    path = File.join(folder, 'secure-keys')
    File.write(path, <<~SH)
      #!/bin/sh
      printf '%s\\n' "$@" > "#{folder}/arguments"
      exit "${FAKE_EXIT:-0}"
    SH
    File.chmod(0o755, path)
    path
  end

  def self.arguments(folder)
    File.read(File.join(folder, 'arguments')).split("\n")
  end
end

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random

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
