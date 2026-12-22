require 'fastlane/action'
require_relative '../helper/playground_app'

module Fastlane
  module Actions
    # Provides the playground app's secrets: demo values in environment variables, as CI would, or
    # the Keychain through the playground environment, as in a local build
    class ProvidePlaygroundSecretsAction < Action
      def self.run(params)
        params[:keychain] ? keychain : demo
      end

      def self.keychain
        environment = Helper::PlaygroundApp::KEYCHAIN_ENVIRONMENT
        UI.message("Reading the secrets from your Keychain, through the '#{environment}' environment in .secure-keys.yml. " \
                   "Add them with `bundle exec secure-keys keys add <name> --env #{environment}` from playground/")

        { environment:, environments: "Debug=#{environment}", values: {} }
      end

      def self.demo
        names = Helper::PlaygroundApp::SECRET_NAMES
        values = Helper::PlaygroundApp.demo_values
        ENV['SECURE_KEYS_IDENTIFIER'] = names.join(',')
        values.each { |name, value| ENV[name] = value }
        UI.message("Set demo values for #{names.join(', ')}")

        { environment: nil, environments: nil, values: }
      end

      private_class_method :keychain, :demo

      def self.description
        "Provide the playground app's secrets, as demo environment variables or from the Keychain"
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :keychain,
                                       description: 'Read the secrets from the Keychain, through the playground environment, instead of demo values',
                                       type: Fastlane::Boolean,
                                       default_value: false)
        ]
      end

      def self.return_value
        'environment (for doctor), environments (for the build phase) and values (the demo values, by name)'
      end

      def self.return_type
        :hash
      end

      def self.authors
        ['derian-cordoba']
      end

      def self.is_supported?(platform)
        %i[ios mac].include?(platform)
      end
    end
  end
end
