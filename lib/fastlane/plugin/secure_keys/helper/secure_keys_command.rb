require 'fastlane_core/ui/ui'

module Fastlane
  UI = FastlaneCore::UI unless Fastlane.const_defined?(:UI)

  module Helper
    # The secure-keys command a lane runs, and that the Xcode build phase runs through
    # SECURE_KEYS_COMMAND. secure-keys is a separate program with its own Ruby, so it is never
    # loaded into fastlane's process.
    class SecureKeysCommand
      # Where Homebrew links executables; a lane started from Xcode or CI may not have them on PATH
      SEARCH_PATHS = %w[/opt/homebrew/bin /usr/local/bin].freeze

      # `bundle exec fastlane` sets these, and they make any other Ruby program load fastlane's
      # bundle, which doesn't include secure-keys ("secure-keys is not currently included in the
      # bundle"). The build phase inherits them through gym and xcodebuild.
      BUNDLER_VARIABLES = %w[RUBYOPT RUBYLIB BUNDLER_SETUP].freeze

      LOCKFILE_ENTRY = /^ {4}secure-keys \(/

      attr_reader :argv, :source

      # @param explicit [String, nil] a command given to the action, or SECURE_KEYS_COMMAND
      # @param env [Hash{String => String}]
      # @param directory [String] where the lane runs; its Gemfile.lock is checked for secure-keys
      # @return [SecureKeysCommand]
      def self.locate(explicit: nil, env: ENV, directory: Dir.pwd)
        return new(explicit.split, :option) if explicit && !explicit.strip.empty?
        return new(%w[bundle exec secure-keys], :bundler) if bundled?(env, directory)

        executable = find_executable(env)
        UI.user_error!(missing_message) unless executable

        argv = bundler_active?(env) ? ['/usr/bin/env'] + BUNDLER_VARIABLES.flat_map { |name| ['-u', name] } + [executable] : [executable]
        new(argv, :path)
      end

      def self.bundled?(env, directory)
        gemfile = env['BUNDLE_GEMFILE'] || File.join(directory, 'Gemfile')
        lockfile = "#{gemfile}.lock"
        File.file?(lockfile) && File.foreach(lockfile).any? { |line| LOCKFILE_ENTRY.match?(line) }
      end

      def self.bundler_active?(env)
        env['RUBYOPT'].to_s.include?('bundler/setup') || !env['BUNDLER_SETUP'].to_s.empty?
      end

      def self.find_executable(env)
        (env['PATH'].to_s.split(File::PATH_SEPARATOR) + SEARCH_PATHS).uniq.each do |folder|
          candidate = File.join(folder, 'secure-keys')
          return candidate if File.file?(candidate) && File.executable?(candidate)
        end
        nil
      end

      def self.missing_message
        "Couldn't find secure-keys. Install it with `brew install derian-cordoba/secure-keys/secure-keys`, " \
          "add `gem 'secure-keys'` to your Gemfile, or pass `command:`"
      end

      private_class_method :bundled?, :bundler_active?, :find_executable, :missing_message

      def initialize(argv, source)
        @argv = argv.freeze
        @source = source
      end

      # What the build phase runs. It expands SECURE_KEYS_COMMAND without quotes, so words are
      # split on spaces and a path can't contain one.
      def to_s
        argv.join(' ')
      end

      def phase_safe?
        argv.none? { |word| word.match?(/\s/) }
      end
    end
  end
end
