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

class ApplicationController < ActionController::Base
  self.view_paths = File.join(__dir__, 'views')
end

require 'inherited_resources'

require_relative '../app/controllers/inherited_resources/base'

class ActionController::TestCase
  def after_setup
    super
    @controller.extend(@routes.url_helpers) if @controller && @routes
  end

  private

    def draw_routes(&block)
      @routes = ActionDispatch::Routing::RouteSet.new
      @routes.draw(&block)
    end
end

class ActiveSupport::TestCase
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

  # Builds a mock that Rails can generate URLs for, so tests can assert where a
  # controller redirects to. Polymorphic URLs also need the model, because their
  # route names are derived from it.
  def mock_record(id, expectations = {}, model = nil)
    mock(expectations).tap do |record|
      record.stubs(:to_param).returns(id)

      if model
        record.stubs(:class).returns(model)
        record.stubs(:model_name).returns(model.model_name)
        record.stubs(:to_model).returns(record)
        record.stubs(:persisted?).returns(true)
      end
    end
  end
end
