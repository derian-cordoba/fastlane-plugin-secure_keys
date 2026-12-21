# Changelog

## 0.1.0

First release.

- **`secure_keys`**, also available as `setup_secure_keys`, finds secure-keys and exports `SECURE_KEYS_COMMAND`, so the Xcode build phase that gym, scan or xcodebuild runs uses the same copy. Then it runs `secure-keys doctor`, which stops the lane with every missing secret before the build.
  - It finds secure-keys in your `Gemfile.lock`, on `PATH` or in Homebrew's folders.
  - Under `bundle exec fastlane`, it keeps fastlane's bundle away from secure-keys and from the build phase. Without this, a secure-keys installed with Homebrew or RubyGems fails with "Could not find … in locally installed gems".
- **`secure_keys_validate`** runs `secure-keys validate scan` or `validate lint`. It can save a JSON or SARIF report and use a baseline, and it can only warn instead of failing the lane.
