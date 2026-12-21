require 'fastlane/plugin/secure_keys/version'

module Fastlane
  # fastlane actions for secure-keys: secure_keys and secure_keys_validate
  module SecureKeys
    # fastlane loads a plugin's actions and helpers through this list
    def self.all_classes
      Dir[File.expand_path('**/{actions,helper}/*.rb', File.dirname(__FILE__))]
    end
  end
end

Fastlane::SecureKeys.all_classes.sort.each do |current|
  require current
end
