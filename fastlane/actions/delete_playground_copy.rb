require 'fileutils'
require 'fastlane/action'
require_relative '../helper/playground_app'

module Fastlane
  module Actions
    # Deletes the playground app's working copy
    class DeletePlaygroundCopyAction < Action
      def self.run(_params)
        FileUtils.rm_rf(Helper::PlaygroundApp.work)
        UI.success("Deleted #{Helper::PlaygroundApp.work}")
      end

      def self.description
        "Delete the playground app's working copy, playground/.work"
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
