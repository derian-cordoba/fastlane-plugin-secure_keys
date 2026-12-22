require 'fastlane/action'

module Fastlane
  module Helper
    # Runs secure-keys and reports whether it succeeded. Its output never holds a secret value:
    # doctor prints names and sources, and scan and lint mask what they find.
    module SecureKeysRunner
      # @param command [SecureKeysCommand]
      # @param arguments [Array<String>]
      # @param chdir [String, nil] where to run it; fastlane's own directory by default
      # @return [Boolean] whether the command exited with 0
      def self.run(command, arguments, chdir: nil)
        command.export
        # With a block, sh reports a failure instead of raising, so the action can explain it
        Fastlane::Actions.sh(*command.argv, *arguments, chdir:) { |status, _output, _shell_command| status.exitstatus.zero? }
      end

      # The folder of the given Xcode project, where the build phase runs (it starts with
      # `cd "$SRCROOT"`), so secure-keys reads the same .secure-keys.yml there. fastlane runs
      # actions from the folder above fastlane/, which may be another one.
      #
      # @param xcodeproj [String, nil]
      # @return [String, nil]
      def self.project_directory(xcodeproj)
        File.dirname(File.expand_path(xcodeproj)) if xcodeproj
      end
    end
  end
end
