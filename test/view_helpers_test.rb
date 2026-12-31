# frozen_string_literal: true
require 'test_helper'

class Magazine
end

class Issue
end

class IssuesController < InheritedResources::Base
  belongs_to :magazine
end

# Covers the controller methods that views can call.
class ViewHelpersTest < ActionController::TestCase
  tests IssuesController

  def setup
    draw_routes do
      resources :magazines do
        resources :issues
      end
    end

    @controller.instance_variable_set(:@magazine, '37')
    @controller.instance_variable_set(:@issue, '42')
    @controller.instance_variable_set(:@issues, ['42', '43'])
  end

  def test_resource_helpers
    view = @controller.view_context

    assert_equal '42', view.resource
    assert_equal ['42', '43'], view.collection
    assert_equal Issue, view.resource_class
    assert_equal :issue, view.resource_instance_name
    assert_equal :issues, view.resource_collection_name
  end

  def test_parent_helpers
    view = @controller.view_context

    assert_predicate view, :parent?
    assert_equal '37', view.parent
    assert_equal ['37'], view.association_chain
  end

  def test_path_helpers
    view = @controller.view_context

    assert_equal '/magazines/37/issues/42', view.resource_path
    assert_equal '/magazines/37/issues', view.collection_path
    assert_equal '/magazines/37/issues/new', view.new_resource_path
    assert_equal '/magazines/37/issues/42/edit', view.edit_resource_path
    assert_equal '/magazines/37', view.parent_path
  end

  def test_url_helpers
    view = @controller.view_context

    assert_equal 'http://test.host/magazines/37/issues/42', view.resource_url
    assert_equal 'http://test.host/magazines/37/issues', view.collection_url
    assert_equal 'http://test.host/magazines/37/issues/new', view.new_resource_url
    assert_equal 'http://test.host/magazines/37/issues/42/edit', view.edit_resource_url
    assert_equal 'http://test.host/magazines/37', view.parent_url
    assert_equal 'http://test.host/magazines/37/issues/42', view.smart_resource_url
    assert_equal 'http://test.host/magazines/37/issues', view.smart_collection_url
  end
end
