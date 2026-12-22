# Try the plugin on a real Xcode project, the way an app's lanes use it. Needs full Xcode.
#
#   bundle exec fastlane playground                  # demo values from environment variables, as in CI
#   bundle exec fastlane playground keychain:true    # your Keychain, as in a local build
#   bundle exec fastlane playground_clean

desc 'Install the build phase on a fresh copy of the playground app, check it, build it with gym, and validate it'
desc 'Option: keychain:true reads your Keychain instead of demo values'
lane :playground do |options|
  keychain = options[:keychain].to_s == 'true'

  app = copy_playground_app
  secrets = provide_playground_secrets(keychain:)

  set_up_playground(app:, secrets:, keychain:)
  build_playground(app:)
  verify_generated_secrets(
    generated: app[:generated],
    values: secrets[:values]
  )
  validate_playground(app:)
end

desc "Delete the playground app's working copy"
lane :playground_clean do
  delete_playground_copy
end

# The two ways to add the build phase. Demo runs let secure_keys add it (install: true); Keychain
# runs need the playground environment per configuration, so they use secure_keys_install, which
# takes every install option
private_lane :set_up_playground do |options|
  app = options.fetch(:app)
  secrets = options.fetch(:secrets)

  if options.fetch(:keychain)
    secure_keys_install(
      target: app[:target],
      xcodeproj: app[:project],
      environments: secrets[:environments]
    )

    secure_keys(
      target: app[:target],
      xcodeproj: app[:project],
      environment: secrets[:environment]
    )
  else
    secure_keys(
      target: app[:target],
      xcodeproj: app[:project],
      install: true,
      ci: true
    )
  end
end

# gym starts xcodebuild with the lane's environment, so the build phase gets SECURE_KEYS_COMMAND,
# BUNDLE_GEMFILE and the secrets, as in an app's beta lane
private_lane :build_playground do |options|
  app = options.fetch(:app)

  build_app(
    project: app[:project],
    scheme: app[:scheme],
    configuration: 'Debug',
    destination: 'generic/platform=iOS Simulator',
    derived_data_path: File.join(app[:work], 'DerivedData'),
    output_directory: File.join(app[:work], 'output'),
    buildlog_path: File.join(app[:work], 'logs'),
    skip_archive: true,
    skip_codesigning: true,
    xcargs: 'CODE_SIGNING_ALLOWED=NO'
  )
end

# Scan and lint the copy, reporting findings without failing the lane
private_lane :validate_playground do |options|
  app = options.fetch(:app)

  %w[scan lint].each do |check|
    secure_keys_validate(
      check:,
      path: app[:work],
      excludes: app[:build_outputs],
      fail_on_findings: false
    )
  end
end
