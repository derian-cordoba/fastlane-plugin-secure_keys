require 'fastlane/action'

module Fastlane
  module Actions
    # Checks what the build phase generated: the file exists, only its owner can read it, and it
    # holds none of the values in plain text
    class VerifyGeneratedSecretsAction < Action
      PERMISSIONS = 0o600

      def self.run(params)
        generated = params[:generated]
        UI.user_error!("The build phase didn't generate #{generated}") unless File.file?(generated)

        mode = File.stat(generated).mode & 0o777
        UI.user_error!(format('%<file>s should have permissions 0600, not %<mode>04o', file: generated, mode:)) unless mode == PERMISSIONS

        content = File.read(generated)
        leaked = params[:values].select { |_name, value| content.include?(value) }.keys
        UI.user_error!("#{generated} holds the plain values of #{leaked.join(', ')}") unless leaked.empty?

        UI.success('The build phase generated an encrypted SecureKeys.swift')
        true
      end

      def self.description
        'Check the SecureKeys.swift the build phase generated'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :generated,
                                       description: 'The generated file',
                                       type: String),
          FastlaneCore::ConfigItem.new(key: :values,
                                       description: 'Values, by name, that must not appear in plain text',
                                       type: Hash,
                                       default_value: {})
        ]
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
    end
  end
end
