require 'fileutils'
require 'fastlane/action'
require_relative '../helper/playground_app'

module Fastlane
  module Actions
    # Replaces playground/.work with a fresh copy of the playground app
    class CopyPlaygroundAppAction < Action
      def self.run(_params)
        app = Helper::PlaygroundApp
        FileUtils.rm_rf(app.work)
        FileUtils.mkdir_p(app.work)
        FileUtils.cp_r(app::SOURCES.map { |name| File.join(app.template, name) }, app.work)

        UI.message("Copied the playground app to #{app.work}")
        app.layout
      end

      def self.description
        'Copy the playground app to playground/.work, without the secure-keys build phase'
      end

      def self.return_value
        'The paths and names of the copy: work, project, target, scheme, generated and build_outputs'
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
