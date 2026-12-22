require 'fastlane_core/fastlane_folder'

module Fastlane
  module Helper
    # The playground app: secure-keys' SwiftUIApp fixture, committed in playground/ without the
    # build phase. Lanes work on a copy in playground/.work (git-ignored), so each run installs the
    # phase from scratch and the committed project never changes. The copy stays inside the
    # repository because Xcode's script sandbox allows writes to the temporary folder, which would
    # hide a denied write.
    module PlaygroundApp
      TARGET = 'SwiftUIApp'.freeze
      SCHEME = 'SwiftUIApp'.freeze
      PROJECT = 'SwiftUIApp.xcodeproj'.freeze

      # What a run copies from playground/
      SOURCES = ['SwiftUIApp', PROJECT, '.secure-keys.yml'].freeze

      # What the build writes into the copy, which validation leaves out
      BUILD_OUTPUTS = %w[DerivedData output logs].freeze

      # The secrets ContentView.swift reads
      SECRET_NAMES = %w[superSecret firebaseApiKey stripeApiKey].freeze

      # The environment in playground/.secure-keys.yml for Keychain runs. It has its own Keychain
      # identifier, so a run never reads another project's secrets under the default one
      KEYCHAIN_ENVIRONMENT = 'playground'.freeze

      GENERATED_FILE = '.secure-keys/Generated/SecureKeys.swift'.freeze

      def self.template
        File.join(File.expand_path('..', FastlaneCore::FastlaneFolder.path), 'playground')
      end

      def self.work
        File.join(template, '.work')
      end

      # Absolute paths, because fastlane runs every action from the repository's root
      #
      # @return [Hash{Symbol => String, Array<String>}]
      def self.layout
        {
          work:,
          project: File.join(work, PROJECT),
          target: TARGET,
          scheme: SCHEME,
          generated: File.join(work, GENERATED_FILE),
          build_outputs: BUILD_OUTPUTS
        }
      end

      # A demo value for each secret. They are not secrets, so the generated file must not hold them
      #
      # @return [Hash{String => String}]
      def self.demo_values
        SECRET_NAMES.to_h { |name| [name, "playground-#{name}"] }
      end
    end
  end
end
