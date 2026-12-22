require 'digest'
require 'fastlane_core/ui/ui'
require_relative 'secure_keys_runner'

module Fastlane
  module Helper
    # Adds the secure-keys build phase (`secure-keys source install`) and tells whether the Xcode
    # project changed. Installing again with the same options leaves the project untouched, so a
    # change means the phase was added or updated, and the project needs a commit.
    class SecureKeysInstaller
      # { "Debug" => "development" } or "Debug=development", as secure-keys takes it
      def self.environments(value)
        value.is_a?(Hash) ? value.map { |configuration, environment| "#{configuration}=#{environment}" }.join(',') : value.to_s
      end

      # @param command [SecureKeysCommand]
      # @param xcodeproj [String, nil] the Xcode project; the first one in the current folder by default
      def initialize(command, xcodeproj: nil)
        @command = command
        @xcodeproj = xcodeproj
      end

      # @param options [Hash] target, environments, phase_command, strict, disable_script_sandboxing
      # @return [SecureKeysInstaller] self, to ask #changed?
      def install(**)
        before = project_digest
        passed = SecureKeysRunner.run(@command, arguments(**), chdir: SecureKeysRunner.project_directory(@xcodeproj))
        UI.user_error!('secure-keys source install failed; see the message above') unless passed

        @changed = project_digest != before
        self
      end

      # Whether the last install changed the project: the phase was added or updated
      def changed?
        @changed == true
      end

      # The project bundle's name, for messages
      def project_name
        project ? File.basename(project) : 'the Xcode project'
      end

      private

      def arguments(target: nil, environments: nil, phase_command: nil, strict: false, disable_script_sandboxing: false)
        arguments = %w[source install]
        arguments += ['--target', target] if target
        arguments += ['--xcodeproj', File.expand_path(@xcodeproj)] if @xcodeproj
        arguments += ['--environments', self.class.environments(environments)] if environments
        arguments += ['--command', phase_command] if phase_command
        arguments << '--strict' if strict
        arguments << '--disable-script-sandboxing' if disable_script_sandboxing
        arguments
      end

      def project
        @xcodeproj ? File.expand_path(@xcodeproj) : Dir.glob('*.xcodeproj').min
      end

      # The files directly inside the bundle: project.pbxproj, or Xcode 27's project.xcproj.
      # Folders hold user data and workspace settings, which installing never changes.
      def project_digest
        return nil unless project && File.directory?(project)

        Dir.children(project).sort.each_with_object(Digest::SHA256.new) do |name, digest|
          path = File.join(project, name)
          digest << name << File.binread(path) if File.file?(path)
        end.hexdigest
      end
    end
  end
end
