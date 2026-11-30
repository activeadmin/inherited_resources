# frozen_string_literal: true
ENV["RAILS_ENV"] = "test"

if ENV.fetch('COVERAGE', false)
  require 'simplecov'
  require 'simplecov-cobertura'
  SimpleCov.start do
    enable_coverage :branch
    cover 'app/**/*.rb', 'lib/**/*.rb'
    minimum_coverage line: 98, branch: 98
    maximum_coverage_drop line: 0.2
    formatter SimpleCov::Formatter::CoberturaFormatter
  end
end

require 'minitest/autorun'
require 'mocha/minitest'
require "active_model"
require "action_controller"

require 'rails-controller-testing'
Rails::Controller::Testing.install

I18n.load_path += [File.join(__dir__, 'locales/en.yml')]

class ApplicationController < ActionController::Base
end

require 'inherited_resources'

ActionController::Base.view_paths = File.join(File.dirname(__FILE__), 'views')

InheritedResources::Routes = ActionDispatch::Routing::RouteSet.new

def draw_routes(&block)
  InheritedResources::Routes.draw(&block)
end

def clear_routes
  InheritedResources::Routes.draw { }
end

ActionController::Base.send :include, InheritedResources::Routes.url_helpers

require_relative '../app/controllers/inherited_resources/base'

class ActiveSupport::TestCase
  setup do
    @routes = InheritedResources::Routes
  end

  # Builds an anonymous controller that uses Inherited Resources, so a test can
  # configure a controller of its own instead of one shared with other tests.
  #
  # Inherited Resources derives the model, instance variable names, and routes
  # from the controller's name. The name is defined before calling
  # `inherit_resources`, which a class created with Class.new wouldn't have yet.
  # Subclasses of the returned controller have the same name.
  def build_controller(name, &body)
    Class.new(ApplicationController) do
      define_singleton_method(:name) { name }
      inherit_resources
      class_eval(&body) if body
    end
  end
end
