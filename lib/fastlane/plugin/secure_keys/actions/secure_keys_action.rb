require 'fastlane/action'
require_relative '../helper/secure_keys_command'
require_relative '../helper/secure_keys_runner'

module Fastlane
  module Actions
    module SharedValues
      SECURE_KEYS_COMMAND = :SECURE_KEYS_COMMAND
    end

    # Points the Xcode build phase at secure-keys and checks the secrets before a build
    class SecureKeysAction < Action
      def self.run(params)
        command = Helper::SecureKeysCommand.locate(explicit: params[:command])
        UI.important("The build phase splits SECURE_KEYS_COMMAND on spaces, so '#{command}' won't run from it") unless command.phase_safe?

        # gym, scan and xcodebuild pass the environment through to the build phase
        command.export
        ENV['SECURE_KEYS_COMMAND'] = command.to_s
        ENV['SECURE_KEYS_CI'] = 'true' if params[:ci]
        lane_context[SharedValues::SECURE_KEYS_COMMAND] = command.to_s
        UI.message("The secure-keys build phase runs '#{command}'")

        if params[:doctor]
          passed = Helper::SecureKeysRunner.run(command, doctor_arguments(params))
          UI.user_error!('secure-keys doctor found a problem; see the failed checks above') unless passed
        end

        command.to_s
      end

      def self.doctor_arguments(params)
        arguments = ['doctor']
        arguments += ['--target', params[:target]] if params[:target]
        arguments += ['--env', params[:environment]] if params[:environment]
        arguments += ['--xcodeproj', params[:xcodeproj]] if params[:xcodeproj]
        arguments << '--ci' if params[:ci]
        arguments << '--allow-production' if params[:allow_production]
        arguments
      end

      def self.description
        'Point the Xcode build phase at secure-keys, and check the secrets before the build'
      end

      def self.details
        'Finds secure-keys (in your bundle, where the plugin installs it, or on PATH or in Homebrew), exports SECURE_KEYS_COMMAND so the ' \
          'build phase that gym or scan runs uses the same copy, and runs `secure-keys doctor`. doctor fails with every ' \
          'missing secret at once, before a long build, and never prints a value.'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :command,
                                       env_name: 'SECURE_KEYS_COMMAND',
                                       description: 'The secure-keys command, such as `bundle exec secure-keys`. Found automatically by default',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :doctor,
                                       env_name: 'FL_SECURE_KEYS_DOCTOR',
                                       description: 'Run `secure-keys doctor`',
                                       type: Fastlane::Boolean,
                                       default_value: true),
          FastlaneCore::ConfigItem.new(key: :target,
                                       env_name: 'FL_SECURE_KEYS_TARGET',
                                       description: 'The app target to check. By default, every target with the secure-keys phase',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :environment,
                                       env_name: 'FL_SECURE_KEYS_ENVIRONMENT',
                                       description: 'The environment in .secure-keys.yml to check. By default, $SECURE_KEYS_ENV',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :xcodeproj,
                                       env_name: 'FL_SECURE_KEYS_XCODEPROJ',
                                       description: 'The Xcode project. By default, the first one in the current folder',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :ci,
                                       env_name: 'FL_SECURE_KEYS_CI',
                                       description: 'Read environment variables instead of the Keychain, here and in the build phase. Detected on most CI services',
                                       type: Fastlane::Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :allow_production,
                                       env_name: 'FL_SECURE_KEYS_ALLOW_PRODUCTION',
                                       description: 'Report live production credentials as a warning instead of a failure',
                                       type: Fastlane::Boolean,
                                       default_value: false)
        ]
      end

      # The action prepares the build; the build phase generates the secrets
      def self.aliases
        ['setup_secure_keys']
      end

      def self.output
        [['SECURE_KEYS_COMMAND', 'The command the build phase runs']]
      end

      def self.return_value
        'The command the build phase runs'
      end

      def self.authors
        ['derian-cordoba']
      end

      def self.is_supported?(platform)
        %i[ios mac].include?(platform)
      end

      def self.example_code
        [
          'secure_keys',
          'secure_keys(target: "MyApp", environment: "production")',
          'setup_secure_keys(target: "MyApp")   # the same action',
          <<~RUBY
            lane :beta do
              secure_keys(target: "MyApp")   # fails here, not after a long build
              build_app(scheme: "MyApp")
            end
          RUBY
        ]
      end

      def self.category
        :building
      end
    end
  end
end
