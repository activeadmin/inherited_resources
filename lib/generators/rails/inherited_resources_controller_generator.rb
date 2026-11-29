# frozen_string_literal: true

require 'rails/generators/rails/scaffold_controller/scaffold_controller_generator'

module Rails
  module Generators
    class InheritedResourcesControllerGenerator < ScaffoldControllerGenerator
      class_option :singleton, type: :boolean, default: false, desc: "Generate a singleton resource controller"

      def self.source_root
        @source_root ||= File.expand_path("templates", File.dirname(__FILE__))
      end
    end
  end
end
