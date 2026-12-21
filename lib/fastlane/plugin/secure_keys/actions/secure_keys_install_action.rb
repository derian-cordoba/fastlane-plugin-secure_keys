require 'fastlane/action'
require_relative '../helper/secure_keys_command'
require_relative '../helper/secure_keys_runner'

module Fastlane
  module Actions
    # Adds the secure-keys build phase to an app target (`secure-keys source install`). Run it once
    # and commit the project; running it again updates the phase.
    class SecureKeysInstallAction < Action
      def self.run(params)
        command = Helper::SecureKeysCommand.locate(explicit: params[:command])
        passed = Helper::SecureKeysRunner.run(command, arguments(params))
        UI.user_error!('secure-keys source install failed; see the message above') unless passed

        UI.success('Added the secure-keys build phase. Commit the project, and keep .secure-keys/ out of git')
        true
      end

      def self.arguments(params)
        arguments = %w[source install]
        arguments += ['--target', params[:target]] if params[:target]
        arguments += ['--xcodeproj', params[:xcodeproj]] if params[:xcodeproj]
        arguments += ['--environments', environments(params[:environments])] if params[:environments]
        arguments += ['--command', params[:phase_command]] if params[:phase_command]
        arguments << '--strict' if params[:strict]
        arguments << '--disable-script-sandboxing' if params[:disable_script_sandboxing]
        arguments
      end

      # { "Debug" => "development" } or "Debug=development", as secure-keys takes it
      def self.environments(value)
        value.is_a?(Hash) ? value.map { |configuration, environment| "#{configuration}=#{environment}" }.join(',') : value.to_s
      end

      def self.description
        'Add the secure-keys build phase to an app target'
      end

      def self.details
        'Runs `secure-keys source install`, which adds a Run Script phase that generates the encrypted ' \
          '.secure-keys/Generated/SecureKeys.swift on every build and adds that file to the target. It changes the ' \
          'Xcode project, so run it once (`bundle exec fastlane run secure_keys_install target:MyApp`) and commit the result.'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :target,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_TARGET',
                                       description: 'The app target that compiles the secrets. Needed when the project has several',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :xcodeproj,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_XCODEPROJ',
                                       description: 'The Xcode project. By default, the first one in the current folder',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :environments,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_ENVIRONMENTS',
                                       description: 'The environment in .secure-keys.yml for each build configuration, ' \
                                                    'such as { "Debug" => "development", "Release" => "production" }',
                                       optional: true,
                                       skip_type_validation: true,
                                       verify_block: proc do |value|
                                         UI.user_error!('environments must be a Hash or a String like Debug=development') unless value.is_a?(Hash) || value.is_a?(String)
                                       end),
          FastlaneCore::ConfigItem.new(key: :strict,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_STRICT',
                                       description: 'Generate redacted secrets, and fail the build when one is printed or logged (Swift 6.1+)',
                                       type: Fastlane::Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :disable_script_sandboxing,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_DISABLE_SCRIPT_SANDBOXING',
                                       description: "Set ENABLE_USER_SCRIPT_SANDBOXING=NO on the target. secure-keys works with Xcode's sandbox, so it's rarely needed",
                                       type: Fastlane::Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :phase_command,
                                       env_name: 'FL_SECURE_KEYS_INSTALL_PHASE_COMMAND',
                                       description: 'What the build phase runs when SECURE_KEYS_COMMAND is not set, as in a build from Xcode. ' \
                                                    'By default, secure-keys',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :command,
                                       env_name: 'SECURE_KEYS_COMMAND',
                                       description: 'The secure-keys command that installs the phase. Found automatically by default',
                                       optional: true,
                                       type: String)
        ]
      end

      def self.return_value
        'true when the phase was added or updated'
      end

      def self.return_type
        :bool
      end

      def self.authors
        ['derian-cordoba']
      end

      def self.is_supported?(platform)
        %i[ios mac].include?(platform)
      end

      def self.example_code
        [
          'secure_keys_install(target: "MyApp")',
          'secure_keys_install(target: "MyApp", strict: true)',
          'secure_keys_install(target: "MyApp", environments: { "Debug" => "development", "Release" => "production" })'
        ]
      end

      def self.category
        :project
      end
    end
  end
end
