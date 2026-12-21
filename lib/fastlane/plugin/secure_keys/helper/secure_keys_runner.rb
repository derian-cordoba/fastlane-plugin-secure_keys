require 'fastlane/action'

module Fastlane
  module Helper
    # Runs secure-keys and reports whether it succeeded. Its output never holds a secret value:
    # doctor prints names and sources, and scan and lint mask what they find.
    module SecureKeysRunner
      # @param command [SecureKeysCommand]
      # @param arguments [Array<String>]
      # @return [Boolean] whether the command exited with 0
      def self.run(command, arguments)
        command.export
        # With a block, sh reports a failure instead of raising, so the action can explain it
        Fastlane::Actions.sh(*command.argv, *arguments) { |status, _output, _shell_command| status.exitstatus.zero? }
      end
    end
  end
end
