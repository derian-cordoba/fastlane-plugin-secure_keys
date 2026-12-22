lib = File.expand_path('lib', __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)

require 'fastlane/plugin/secure_keys/version'

Gem::Specification.new do |spec|
  spec.name = 'fastlane-plugin-secure_keys'
  spec.version = Fastlane::SecureKeys::VERSION
  spec.author = 'Derian Córdoba'
  spec.summary = 'Run secure-keys from fastlane: check the secrets before a build, and scan or lint for leaks'
  spec.description = 'Installs the secure-keys CLI with your bundle, adds its Xcode build phase, points the phase at it, ' \
                     'runs `secure-keys doctor` before gym or scan, and runs `secure-keys validate scan|lint`.'
  spec.homepage = 'https://github.com/derian-cordoba/fastlane-plugin-secure_keys'
  spec.license = 'MIT'

  spec.files = Dir['lib/**/*.rb'] + %w[README.md LICENSE]
  spec.require_paths = ['lib']

  # fastlane's own minimum, and secure-keys'
  spec.required_ruby_version = '>= 3.3'

  # Keep in step with Helper::SecureKeysCommand::REQUIREMENT. secure-keys still runs as a
  # separate process, never inside fastlane's.
  spec.add_dependency 'secure-keys', '~> 3.3'

  spec.metadata = {
    'homepage_uri' => spec.homepage,
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'allowed_push_host' => 'https://rubygems.org',
    'rubygems_mfa_required' => 'true'
  }
end
