# fastlane-plugin-secure_keys

[![fastlane Plugin Badge](https://rawcdn.githack.com/fastlane/fastlane/master/fastlane/assets/plugin-badge.svg)](https://rubygems.org/gems/fastlane-plugin-secure_keys)

Use [secure-keys](https://github.com/derian-cordoba/secure-keys) from fastlane. secure-keys encrypts your app's secrets into a git-ignored Swift file from an Xcode build phase, reading them from the Keychain, environment variables or a secret manager.

This plugin adds two actions:

- **`secure_keys`** (or `setup_secure_keys`) points the build phase at secure-keys, then checks every secret **before** the build.
- **`secure_keys_validate`** scans your source for credentials, or lints it for secrets passed to `print` and logging calls.

## Getting started

```bash
fastlane add_plugin secure_keys
```

The plugin runs the `secure-keys` CLI, which it doesn't install. Install it with Homebrew or Bundler, and add the build phase to your app once:

```bash
brew install derian-cordoba/secure-keys/secure-keys   # or: gem 'secure-keys' in your Gemfile
secure-keys source install --target MyApp
```

## `secure_keys`

```ruby
lane :beta do
  secure_keys(target: "MyApp")   # stops here, with every missing secret, not after a long build
  build_app(scheme: "MyApp")
end
```

`setup_secure_keys` is the same action, for lanes that read better with a verb.

It does three things:

1. **Finds secure-keys.** It uses `bundle exec secure-keys` when your `Gemfile.lock` lists it, and otherwise `secure-keys` on `PATH` or in Homebrew's folders (`/opt/homebrew/bin`, `/usr/local/bin`).
2. **Exports `SECURE_KEYS_COMMAND`** (and `SECURE_KEYS_CI` with `ci: true`). gym, scan and xcodebuild pass it to the build phase, which then runs the same copy.
3. **Runs `secure-keys doctor`.** It checks that every secret resolves and that the project is set up, without printing a value, and fails the lane otherwise.

**Under `bundle exec fastlane`**, Bundler makes every Ruby program it starts load fastlane's bundle. A secure-keys installed with Homebrew or RubyGems then fails with "Could not find … in locally installed gems", and so does the build phase. The action runs secure-keys, and exports the command, with Bundler's variables removed (`/usr/bin/env -u RUBYOPT -u RUBYLIB -u BUNDLER_SETUP …`), so you don't have to add secure-keys to your Gemfile.

| Option | Default | Description |
|---|---|---|
| `target` | every target with the phase | The app target that doctor checks |
| `environment` | `$SECURE_KEYS_ENV` | The environment in `.secure-keys.yml` to check |
| `xcodeproj` | the first in the folder | The Xcode project |
| `ci` | `false` | Read environment variables instead of the Keychain, here and in the build phase. secure-keys detects most CI services on its own |
| `allow_production` | `false` | Report live production credentials as a warning instead of a failure |
| `doctor` | `true` | Run `secure-keys doctor`. With `false`, the action only exports the command |
| `command` | found automatically, or `$SECURE_KEYS_COMMAND` | The secure-keys command, such as `bundle exec secure-keys` |

It returns the command, which is also in `lane_context[SharedValues::SECURE_KEYS_COMMAND]`.

**In CI**, provide the secrets as environment variables. secure-keys reads `SECURE_KEYS_IDENTIFIER` for the names, and each value from the variable with its name (see [CI: environment variables](https://github.com/derian-cordoba/secure-keys#ci-environment-variables)):

```yaml
- run: bundle exec fastlane beta
  env:
    SECURE_KEYS_IDENTIFIER: apiKey,mapsKey
    APIKEY: ${{ secrets.APP_API_KEY }}
    MAPSKEY: ${{ secrets.APP_MAPS_KEY }}
```

## `secure_keys_validate`

```ruby
lane :check do
  secure_keys_validate                    # credentials in source
  secure_keys_validate(check: "lint")     # secrets passed to print and logging calls
  secure_keys_validate(output: "secure-keys.sarif", fail_on_findings: false)   # for GitHub code scanning
end
```

| Option | Default | Description |
|---|---|---|
| `check` | `scan` | `scan` or `lint` |
| `path` | the current folder | The folder to check |
| `staged` | `false` | Check staged git changes instead |
| `output` | | Save the report: JSON, or SARIF for a `.sarif` file |
| `format` | from `output` | `json` or `sarif` |
| `baseline` | `.secure-keys-baseline.json` when it exists | Accepted findings to leave out |
| `extensions` | secure-keys' defaults | File extensions to check, such as `[".swift", ".plist"]` |
| `excludes` | | Folder names to leave out, such as `["Pods"]` |
| `fail_on_findings` | `true` | Stop the lane on findings. With `false`, it warns and returns `false` |
| `command` | found automatically | As in `secure_keys` |

Reports mask what they find, so they are safe to keep as CI artifacts.

## Development

```bash
bundle install
bundle exec rspec      # the specs run a stand-in for secure-keys
bundle exec rubocop
```

## License

MIT. See [LICENSE](LICENSE).
