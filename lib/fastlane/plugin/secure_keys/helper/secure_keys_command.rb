require 'fastlane_core/ui/ui'

module Fastlane
  UI = FastlaneCore::UI unless Fastlane.const_defined?(:UI)

  module Helper
    # The secure-keys command a lane runs, and that the Xcode build phase runs through
    # SECURE_KEYS_COMMAND. The plugin depends on the secure-keys gem, so a bundle with the plugin
    # has it, but it always runs as a separate program and is never loaded into fastlane's process.
    class SecureKeysCommand
      # Where Homebrew links executables; a lane started from Xcode or CI may not have them on PATH
      SEARCH_PATHS = %w[/opt/homebrew/bin /usr/local/bin].freeze

      # `bundle exec fastlane` sets these, and they make any other Ruby program load fastlane's
      # bundle, which doesn't include secure-keys ("secure-keys is not currently included in the
      # bundle"). The build phase inherits them through gym and xcodebuild.
      BUNDLER_VARIABLES = %w[RUBYOPT RUBYLIB BUNDLER_SETUP].freeze

      LOCKFILE_ENTRY = /^ {4}secure-keys \(/

      # The secure-keys releases this plugin works with, as in the gemspec
      REQUIREMENT = '~> 3.3'.freeze

      attr_reader :argv, :source, :environment

      # Looks, in order, for the command it is given, secure-keys in the bundle (where the plugin's
      # Pluginfile puts it), the gem installed with the plugin, and secure-keys on PATH or in Homebrew.
      #
      # @param explicit [String, nil] a command given to the action, or SECURE_KEYS_COMMAND
      # @param env [Hash{String => String}]
      # @param directory [String] where the lane runs; its Gemfile.lock is checked for secure-keys
      # @param installed [String, nil] the RubyGems executable of the secure-keys gem, if installed
      # @return [SecureKeysCommand]
      def self.locate(explicit: nil, env: ENV, directory: Dir.pwd, installed: installed_executable)
        return new(explicit.split, :option) if explicit && !explicit.strip.empty?

        gemfile = File.expand_path(env['BUNDLE_GEMFILE'] || File.join(directory, 'Gemfile'), directory)
        # The build phase runs from $SRCROOT, which may not be where the Gemfile is
        return new(%w[bundle exec secure-keys], :bundler, 'BUNDLE_GEMFILE' => gemfile) if bundled?(gemfile)

        return new(without_bundler(installed, env), :gem) if installed

        executable = find_executable(env)
        UI.user_error!(missing_message) unless executable

        new(without_bundler(executable, env), :path)
      end

      # RubyGems' wrapper for secure-keys: its shebang names the Ruby the gem is installed for, and
      # it activates the gem's own dependency versions
      def self.installed_executable
        spec = Gem::Specification.find_all_by_name('secure-keys', REQUIREMENT).max_by(&:version)
        return nil unless spec

        wrapper = File.join(Gem.bindir(spec.base_dir), 'secure-keys')
        File.file?(wrapper) && File.executable?(wrapper) ? wrapper : nil
      end

      def self.bundled?(gemfile)
        lockfile = "#{gemfile}.lock"
        File.file?(lockfile) && File.foreach(lockfile).any? { |line| LOCKFILE_ENTRY.match?(line) }
      end

      def self.without_bundler(executable, env)
        return [executable] unless bundler_active?(env)

        ['/usr/bin/env'] + BUNDLER_VARIABLES.flat_map { |name| ['-u', name] } + [executable]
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
        "Couldn't find secure-keys, which this plugin installs as a dependency. Run `bundle install`, " \
          'install it with `brew install derian-cordoba/secure-keys/secure-keys`, or pass `command:`'
      end

      private_class_method :bundled?, :without_bundler, :bundler_active?, :find_executable, :missing_message

      # @param environment [Hash{String => String}] variables the command needs, here and in the build phase
      def initialize(argv, source, environment = {})
        @argv = argv.freeze
        @source = source
        @environment = environment.freeze
      end

      # What the build phase runs. It expands SECURE_KEYS_COMMAND without quotes, so words are
      # split on spaces and a path can't contain one.
      def to_s
        argv.join(' ')
      end

      # Sets the variables the command needs. They stay set, so the build phase that gym, scan or
      # xcodebuild starts later inherits them too.
      def export(env = ENV)
        environment.each { |name, value| env[name] = value }
      end

      def phase_safe?
        argv.none? { |word| word.match?(/\s/) }
      end
    end
  end
end
