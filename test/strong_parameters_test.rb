# frozen_string_literal: true
require 'test_helper'

class Widget
  extend ActiveModel::Naming
  include ActiveModel::Conversion
end

class WidgetsController < InheritedResources::Base
end

# test usage of `permitted_params`
class StrongParametersTest < ActionController::TestCase
  def setup
    draw_routes do
      resources :widgets
    end

    @controller = WidgetsController.new
    @controller.stubs(:widget_url).returns("/")
    @controller.stubs(:permitted_params).returns(widget: {permitted: 'param'})
    class << @controller
      private :permitted_params
    end
  end

  def test_permitted_params_from_new # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with({ permitted: 'param' })
    get :new, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_create # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with({ permitted: 'param' }).returns(mock(save: true))
    post :create, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_update # rubocop:disable Minitest/NoAssertions
    mock_widget = mock
    mock_widget.stubs(:class).returns(Widget)
    mock_widget.expects(:update).with({ permitted: 'param' })
    mock_widget.stubs(:persisted?).returns(true)
    mock_widget.stubs(:to_model).returns(mock_widget)
    mock_widget.stubs(:model_name).returns(Widget.model_name)
    Widget.expects(:find).with('42').returns(mock_widget)
    put :update, params: { id: '42', widget: {permitted: 'param', prohibited: 'param'} }
  end

  # `permitted_params` has greater priority than `widget_params`
  def test_with_permitted_and_resource_methods # rubocop:disable Minitest/NoAssertions
    @controller.stubs(:widget_params).returns(permitted: 'another_param')
    class << @controller
      private :widget_params
    end
    Widget.expects(:new).with({ permitted: 'param' })
    get :new, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end
end

# test usage of `widget_params`
class StrongParametersWithoutPermittedParamsTest < ActionController::TestCase
  def setup
    draw_routes do
      resources :widgets
    end

    @controller = WidgetsController.new
    @controller.stubs(:widget_url).returns("/")
    @controller.stubs(:widget_params).returns(permitted: 'param')
    class << @controller
      private :widget_params
    end
  end

  def test_permitted_params_from_new # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with({ permitted: 'param' })
    get :new, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_create # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with({ permitted: 'param' }).returns(mock(save: true))
    post :create, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_update # rubocop:disable Minitest/NoAssertions
    mock_widget = mock
    mock_widget.stubs(:class).returns(Widget)
    mock_widget.expects(:update).with({ permitted: 'param' })
    mock_widget.stubs(:persisted?).returns(true)
    mock_widget.stubs(:to_model).returns(mock_widget)
    mock_widget.stubs(:model_name).returns(Widget.model_name)
    Widget.expects(:find).with('42').returns(mock_widget)
    put :update, params: { id: '42', widget: {permitted: 'param', prohibited: 'param'} }
  end
end

# test usage of `widget_params` integrated with strong parameters (not using stubs)
class StrongParametersIntegrationTest < ActionController::TestCase
  def setup
    draw_routes do
      resources :widgets
    end

    @controller = WidgetsController.new
    @controller.stubs(:widget_url).returns("/")

    class << @controller
      define_method :widget_params do
        params.require(:widget).permit(:permitted)
      end
      private :widget_params
    end
  end

  def test_permitted_empty_params_from_new # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with({})
    get :new, params: {}
  end

  # Nothing has been permitted by then, so the given params can't be used either.
  def test_unpermitted_params_are_not_used_when_a_required_one_is_missing_from_new
    @controller = build_controller('WidgetsController') do
      def widget_params
        params.require(:token)
        params.require(:widget).permit(:permitted)
      end
      private :widget_params
    end.new
    Widget.expects(:new).with({}).returns(widget = mock)
    get :new, params: { widget: { prohibited: 'param' } }

    assert_equal widget, assigns(:widget)
  end

  # Only :new falls back to empty params; other actions need the resource.
  def test_missing_resource_params_raise_outside_of_new
    Widget.expects(:new).never

    assert_raises(ActionController::ParameterMissing) do
      post :create, params: {}
    end
  end

  def test_permitted_params_from_new # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with(build_parameters({'permitted' => 'param'}).permit!)
    get :new, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_create # rubocop:disable Minitest/NoAssertions
    Widget.expects(:new).with(build_parameters({'permitted' => 'param'}).permit!).returns(mock(save: true))
    post :create, params: { widget: { permitted: 'param', prohibited: 'param' } }
  end

  def test_permitted_params_from_update # rubocop:disable Minitest/NoAssertions
    mock_widget = mock
    mock_widget.stubs(:class).returns(Widget)
    mock_widget.expects(:update).with(build_parameters({'permitted' => 'param'}).permit!)
    mock_widget.stubs(:persisted?).returns(true)
    mock_widget.stubs(:to_model).returns(mock_widget)
    mock_widget.stubs(:model_name).returns(Widget.model_name)
    Widget.expects(:find).with('42').returns(mock_widget)
    put :update, params: { id: '42', widget: {permitted: 'param', prohibited: 'param'} }
  end

  protected

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end
