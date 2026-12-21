require 'fastlane/action'
require_relative '../helper/secure_keys_command'
require_relative '../helper/secure_keys_runner'

module Fastlane
  module Actions
    # Runs `secure-keys validate scan` (credentials in source) or `validate lint` (secrets passed
    # to print and logging calls)
    class SecureKeysValidateAction < Action
      CHECKS = %w[scan lint].freeze

      def self.run(params)
        command = Helper::SecureKeysCommand.locate(explicit: params[:command])
        passed = Helper::SecureKeysRunner.run(command, arguments(params))
        return true if passed

        message = "secure-keys validate #{params[:check]} found problems; see the findings above"
        params[:fail_on_findings] ? UI.user_error!(message) : UI.important(message)
        false
      end

      def self.arguments(params)
        arguments = ['validate', params[:check]]
        arguments << params[:path] if params[:path]
        arguments << '--staged' if params[:staged]
        arguments += ['--output', params[:output]] if params[:output]
        arguments += ['--format', params[:format]] if params[:format]
        arguments += ['--baseline', params[:baseline]] if params[:baseline]
        arguments += ['--extensions', params[:extensions].join(',')] if params[:extensions]
        arguments += ['--excludes', params[:excludes].join(',')] if params[:excludes]
        arguments
      end

      def self.description
        'Scan the source for credentials, or lint it for secrets passed to print and logging calls'
      end

      def self.details
        'Runs `secure-keys validate scan` or `validate lint`. Reports mask what they find, and a .sarif ' \
          'output can be uploaded to GitHub code scanning. .secure-keys-baseline.json is read when it exists.'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :check,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_CHECK',
                                       description: 'scan (credentials in source) or lint (secrets passed to print and logging calls)',
                                       type: String,
                                       default_value: 'scan',
                                       verify_block: proc do |value|
                                         UI.user_error!("check must be scan or lint, got '#{value}'") unless CHECKS.include?(value)
                                       end),
          FastlaneCore::ConfigItem.new(key: :path,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_PATH',
                                       description: 'The folder to check. By default, the current folder',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :staged,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_STAGED',
                                       description: 'Check staged git changes instead of a folder',
                                       type: Fastlane::Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :output,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_OUTPUT',
                                       description: 'Save the report to this file: JSON, or SARIF for a .sarif file',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :format,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_FORMAT',
                                       description: 'The report format for output: json or sarif',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :baseline,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_BASELINE',
                                       description: 'Accepted findings to leave out. By default, .secure-keys-baseline.json when it exists',
                                       optional: true,
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :extensions,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_EXTENSIONS',
                                       description: 'File extensions to check, such as [".swift", ".plist"]',
                                       optional: true,
                                       type: Array),
          FastlaneCore::ConfigItem.new(key: :excludes,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_EXCLUDES',
                                       description: 'Folder names to leave out, such as ["Pods", "Carthage"]',
                                       optional: true,
                                       type: Array),
          FastlaneCore::ConfigItem.new(key: :fail_on_findings,
                                       env_name: 'FL_SECURE_KEYS_VALIDATE_FAIL_ON_FINDINGS',
                                       description: 'Stop the lane when something is found. With false, it only warns',
                                       type: Fastlane::Boolean,
                                       default_value: true),
          FastlaneCore::ConfigItem.new(key: :command,
                                       env_name: 'SECURE_KEYS_COMMAND',
                                       description: 'The secure-keys command, such as `bundle exec secure-keys`. Found automatically by default',
                                       optional: true,
                                       type: String)
        ]
      end

      def self.return_value
        'Whether the check passed'
      end

      def self.return_type
        :bool
      end

      def self.authors
        ['derian-cordoba']
      end

      def self.is_supported?(_platform)
        true
      end

      def self.example_code
        [
          'secure_keys_validate',
          'secure_keys_validate(check: "lint")',
          'secure_keys_validate(output: "secure-keys.sarif", fail_on_findings: false)   # for GitHub code scanning'
        ]
      end

      def self.category
        :misc
      end
    end
  end
end
