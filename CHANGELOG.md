# Changelog

## 0.1.0

First release.

- **The plugin depends on the `secure-keys` gem** (`~> 3.3`), so `bundle install` installs the CLI with it. Builds through fastlane need nothing else; building from Xcode still needs a `secure-keys` that Xcode finds, such as Homebrew's.
- **`secure_keys_install`** adds the secure-keys build phase to an app target (`secure-keys source install`). Run it once and commit the project.
- **`secure_keys`**, also available as `setup_secure_keys`, finds secure-keys and exports `SECURE_KEYS_COMMAND`, so the Xcode build phase that gym, scan or xcodebuild runs uses the same copy. Then it runs `secure-keys doctor`, which stops the lane with every missing secret before the build.
  - It finds secure-keys in your bundle, where the plugin puts it, then the gem installed with the plugin, then on `PATH` or in Homebrew's folders. With the bundle, it exports `BUNDLE_GEMFILE` with an absolute path, because the build phase runs from `$SRCROOT`.
  - Under `bundle exec fastlane`, it keeps fastlane's bundle away from secure-keys and from the build phase. Without this, a secure-keys installed with Homebrew or RubyGems fails with "Could not find … in locally installed gems".
- **`secure_keys_validate`** runs `secure-keys validate scan` or `validate lint`. It can save a JSON or SARIF report and use a baseline, and it can only warn instead of failing the lane.
