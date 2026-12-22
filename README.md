# fastlane-plugin-secure_keys

[![fastlane Plugin Badge](https://rawcdn.githack.com/fastlane/fastlane/master/fastlane/assets/plugin-badge.svg)](https://rubygems.org/gems/fastlane-plugin-secure_keys)

Use [secure-keys](https://github.com/derian-cordoba/secure-keys) from fastlane. secure-keys encrypts your app's secrets into a git-ignored Swift file from an Xcode build phase, reading them from the Keychain, environment variables or a secret manager.

This plugin installs secure-keys with your bundle, and adds three actions:

- **`secure_keys_install`** adds the secure-keys build phase to your app target, once.
- **`secure_keys`** (or `setup_secure_keys`) points the build phase at secure-keys, then checks every secret **before** the build.
- **`secure_keys_validate`** scans your source for credentials, or lints it for secrets passed to `print` and logging calls.

## Getting started

```bash
fastlane add_plugin secure_keys
```

The plugin depends on the `secure-keys` gem, so `bundle install` installs the CLI too. Then add the build phase to your app once, and commit the project:

```bash
bundle exec fastlane run secure_keys_install target:MyApp
```

Or let your lane add it the first time it runs, with `install: true`:

```ruby
secure_keys(target: "MyApp", install: true)
```

**Building from Xcode** (⌘B) runs the same build phase, but without fastlane, so it can't use the copy in your bundle: Xcode doesn't see rbenv, asdf or your bundle's gems. Anyone who builds from Xcode needs a `secure-keys` that Xcode finds, and Homebrew is the simplest:

```bash
brew install derian-cordoba/secure-keys/secure-keys
```

Builds through fastlane, locally or in CI, need nothing else.

## `secure_keys_install`

```bash
bundle exec fastlane run secure_keys_install target:MyApp
```

```ruby
secure_keys_install(target: "MyApp", environments: { "Debug" => "development", "Release" => "production" })
```

It runs `secure-keys source install`, which adds a Run Script phase that writes the encrypted `.secure-keys/Generated/SecureKeys.swift` on every build, and adds that file to the target. It changes the Xcode project, so run it once and commit the result rather than in every lane. Running it again updates the phase, or leaves the project untouched when nothing changed. It returns whether the project changed.

| Option | Default | Description |
|---|---|---|
| `target` | the only app target | The app target that compiles the secrets |
| `xcodeproj` | the first in the folder | The Xcode project. secure-keys runs in its folder, and reads the `.secure-keys.yml` there |
| `environments` | | The environment in `.secure-keys.yml` for each build configuration, as a Hash or as `"Debug=development,Release=production"` |
| `strict` | `false` | Generate redacted secrets, and fail the build when one is printed or logged (Swift 6.1+) |
| `disable_script_sandboxing` | `false` | Set `ENABLE_USER_SCRIPT_SANDBOXING=NO`. secure-keys works with Xcode's sandbox, so it's rarely needed |
| `phase_command` | `secure-keys` | What the phase runs when `SECURE_KEYS_COMMAND` isn't set, as in a build from Xcode |
| `command` | found automatically | As in `secure_keys` |

## `secure_keys`

```ruby
lane :beta do
  secure_keys(target: "MyApp")   # stops here, with every missing secret, not after a long build
  build_app(scheme: "MyApp")
end
```

`setup_secure_keys` is the same action, for lanes that read better with a verb.

**With `install: true`**, it first adds the build phase to `target` when it's missing or out of date, as `secure_keys_install` does. Installing again with the same options leaves the project untouched, so the option is off by default only because it may change your project:

- **Locally**, when the project changes, it asks you to commit it, and goes on.
- **On CI**, when the project changes, it stops the lane. The change would be lost with the checkout, and builds from Xcode would still have no phase, so run `secure_keys_install` locally and commit the project instead. When the phase is already committed, nothing changes, and the lane goes on.

For other install options (`environments`, `strict`, `phase_command`), use `secure_keys_install`.

It does three things:

1. **Finds secure-keys.** It uses `bundle exec secure-keys` when your `Gemfile.lock` lists it, which it does once the plugin is in your `Pluginfile`. Without Bundler, it uses the gem installed with the plugin, and then `secure-keys` on `PATH` or in Homebrew's folders (`/opt/homebrew/bin`, `/usr/local/bin`).
2. **Exports `SECURE_KEYS_COMMAND`** (and `SECURE_KEYS_CI` with `ci: true`, and `BUNDLE_GEMFILE` with an absolute path for the bundle). gym, scan and xcodebuild pass them to the build phase, which then runs the same copy from `$SRCROOT`.
3. **Runs `secure-keys doctor`.** It checks that every secret resolves and that the project is set up, without printing a value, and fails the lane otherwise. With `xcodeproj`, it runs in the project's folder, as the build phase does (`cd "$SRCROOT"`), so it reads the same `.secure-keys.yml` even though fastlane runs actions from the folder above `fastlane/`.

**Under `bundle exec fastlane`**, Bundler makes every Ruby program it starts load fastlane's bundle. The copy in your bundle works there, but one installed with Homebrew or RubyGems (with `command:`, or a bundle without the plugin) fails with "Could not find … in locally installed gems", and so does the build phase. For those, the action runs secure-keys, and exports the command, with Bundler's variables removed (`/usr/bin/env -u RUBYOPT -u RUBYLIB -u BUNDLER_SETUP …`).

| Option | Default | Description |
|---|---|---|
| `target` | every target with the phase | The app target that doctor checks |
| `environment` | `$SECURE_KEYS_ENV` | The environment in `.secure-keys.yml` to check |
| `xcodeproj` | the first in the folder | The Xcode project |
| `ci` | `false` | Read environment variables instead of the Keychain, here and in the build phase. secure-keys detects most CI services on its own |
| `allow_production` | `false` | Report live production credentials as a warning instead of a failure |
| `install` | `false` | Add the build phase to `target` first when it's missing. On CI, a change stops the lane |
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

### Playground

The `playground` lane tries the plugin on a real app (`playground/`, the SwiftUIApp from secure-keys' fixtures, without the build phase). Each run copies it to `playground/.work` (git-ignored), adds the phase (with `secure_keys(install: true)` for demo values, and with `secure_keys_install` and the `playground` environment for the Keychain), runs doctor, builds with gym for the simulator, checks that `SecureKeys.swift` was generated encrypted with `0600` permissions, and runs `secure_keys_validate`. It needs full Xcode.

```bash
bundle exec fastlane playground                  # demo values from environment variables, as in CI
bundle exec fastlane playground keychain:true    # your Keychain, as in a local build
bundle exec fastlane playground_clean
```

The Fastfile only imports lane files. Each group of lanes lives in `fastlane/lanes`, its steps are local actions in `fastlane/actions`, which fastlane loads on its own, and their shared settings live in `fastlane/helper`:

| File | Role |
|---|---|
| `fastlane/lanes/playground.rb` | `playground` and `playground_clean`, and the private lanes `set_up_playground`, `build_playground` and `validate_playground` |
| `fastlane/actions/copy_playground_app.rb` | Copies the app to `playground/.work` and returns its paths |
| `fastlane/actions/provide_playground_secrets.rb` | Sets the demo values, or leaves the secrets to the Keychain |
| `fastlane/actions/verify_generated_secrets.rb` | Checks the generated file: present, `0600`, no plain values |
| `fastlane/actions/delete_playground_copy.rb` | Deletes `playground/.work` |
| `fastlane/helper/playground_app.rb` | The app's target, scheme, secret names and paths |

With `keychain:true`, the playground reads the `playground` environment in `playground/.secure-keys.yml`. That environment has its own Keychain identifier, `secure-keys-playground`, so a run never picks up another project's secrets under the default `secure-keys` identifier. Add the app's secrets first, from `playground/`:

```bash
cd playground
bundle exec secure-keys keys add superSecret --env playground
bundle exec secure-keys keys add firebaseApiKey --env playground
bundle exec secure-keys keys add stripeApiKey --env playground
```

If one is missing, `secure_keys` stops the lane before the build and names it.

## Releasing

1. Bump `lib/fastlane/plugin/secure_keys/version.rb` and add a `## X.Y.Z` section to `CHANGELOG.md`.
2. Push a `release/vX.Y.Z` branch and open a pull request to `main`.
3. Merging it runs `publish-gem.yml` in the `release` environment, which allows deployments from `main` only. The workflow:
   - checks that the version matches `version.rb` and has a changelog section;
   - builds the gem reproducibly and generates a CycloneDX SBOM;
   - attests the build provenance and the SBOM;
   - pushes to RubyGems with trusted publishing (no API key) and a Sigstore attestation;
   - creates the `vX.Y.Z` tag and the GitHub Release, with the changelog section as notes.

The job is safe to re-run: when the version is already on RubyGems, it doesn't push again, and only finishes the missing steps. To publish a version that is already on `main` without a release pull request, such as the first one, run `gh workflow run publish-gem.yml --ref main -f version=X.Y.Z`.

Publishing to RubyGems can't be undone, and a version number can never be reused.

## License

MIT. See [LICENSE](LICENSE).
