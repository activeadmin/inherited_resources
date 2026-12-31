# frozen_string_literal: true
require 'test_helper'

class User
  extend ActiveModel::Naming
end

module UserTestHelper
  def setup
    draw_routes do
      resources :users
    end

    @controller_class = build_controller('UsersController') do
      respond_to :html, :xml
      respond_to :js, only: [:create, :update, :destroy]
    end
    @controller          = @controller_class.new
    @controller.request  = @request = new_request
    @controller.response = @response = new_response
  end

  protected

    def new_request
      ActionController::TestRequest.create(@controller_class)
    end

    def new_response
      ActionDispatch::TestResponse.create
    end

    def mock_user(expectations={})
      @mock_user ||= begin
        user = mock_record('42', expectations.except(:errors))
        user.stubs(:class).returns(User)
        user.stubs(:errors).returns(expectations.fetch(:errors, {}))
        user.singleton_class.class_eval do
          def method_missing(symbol, *arguments, &block)
            raise NoMethodError.new('this is expected by Array#flatten') if symbol == :to_ary
            super
          end
        end
        user
      end
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class IndexActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_expose_all_users_as_instance_variable
    User.expects(:scoped).returns([mock_user])
    get :index

    assert_equal [mock_user], assigns(:users)
  end

  def test_index_uses_the_relation_returned_by_apply_scopes
    scope = mock('scoped users')
    scope.expects(:all).returns([mock_user])
    @controller.expects(:apply_scopes).with(User).returns(scope)
    # It isn't public in has_scope either.
    @controller.singleton_class.send(:protected, :apply_scopes)
    get :index

    assert_equal [mock_user], assigns(:users)
  end

  def test_controller_should_render_index
    User.stubs(:scoped).returns([mock_user])
    get :index

    assert_response :success
    assert_equal 'Index HTML', @response.body.strip
  end

  def test_render_all_users_as_xml_when_mime_type_is_xml
    @request.accept = 'application/xml'
    User.expects(:scoped).returns(collection = [mock_user])
    collection.expects(:to_xml).returns('Generated XML')
    get :index

    assert_response :success
    assert_equal 'Generated XML', @response.body
  end

  def test_scoped_is_called_only_when_available
    User.stubs(:all).returns([mock_user])
    get :index

    assert_equal [mock_user], assigns(:users)
  end
end

class ShowActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_expose_the_requested_user
    User.expects(:find).with('42').returns(mock_user)
    get :show, params: { id: '42' }

    assert_equal mock_user, assigns(:user)
  end

  def test_controller_should_render_show
    User.stubs(:find).returns(mock_user)
    get :show, params: { id: '42' }

    assert_response :success
    assert_equal 'Show HTML', @response.body.strip
  end

  def test_render_exposed_user_as_xml_when_mime_type_is_xml
    @request.accept = 'application/xml'
    User.expects(:find).with('42').returns(mock_user)
    mock_user.expects(:to_xml).returns("Generated XML")

    get :show, params: { id: '42' }

    assert_response :success
    assert_equal 'Generated XML', @response.body
  end
end

class NewActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_expose_a_new_user
    User.expects(:new).returns(mock_user)
    get :new

    assert_equal mock_user, assigns(:user)
  end

  def test_controller_should_render_new
    User.stubs(:new).returns(mock_user)
    get :new

    assert_response :success
    assert_equal 'New HTML', @response.body.strip
  end

  def test_render_exposed_a_new_user_as_xml_when_mime_type_is_xml
    @request.accept = 'application/xml'
    User.expects(:new).returns(mock_user)
    mock_user.expects(:to_xml).returns("Generated XML")

    get :new

    assert_response :success
    assert_equal 'Generated XML', @response.body
  end
end

class EditActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_expose_the_requested_user
    User.expects(:find).with('42').returns(mock_user)
    get :edit, params: { id: '42' }

    assert_response :success
    assert_equal mock_user, assigns(:user)
  end

  def test_controller_should_render_edit
    User.stubs(:find).returns(mock_user)
    get :edit, params: { id: '42' }

    assert_response :success
    assert_equal 'Edit HTML', @response.body.strip
  end
end

class CreateActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_expose_a_newly_create_user_when_saved_with_success
    User.expects(:new).with(build_parameters({'these' => 'params'})).returns(mock_user(save: true))
    post :create, params: { user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_expose_a_newly_create_user_when_saved_with_success_and_role_setted
    @controller.class.send(:with_role, :admin)
    User.expects(:new).with(build_parameters({'these' => 'params'}), {as: :admin}).returns(mock_user(save: true))
    post :create, params: { user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_expose_a_newly_create_user_when_saved_with_success_and_without_protection_setted
    @controller.class.send(:without_protection, true)
    User.expects(:new).with(build_parameters({'these' => 'params'}), {without_protection: true}).returns(mock_user(save: true))
    post :create, params: { user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_redirect_to_the_created_user
    User.stubs(:new).returns(mock_user(save: true))
    post :create, format: :html

    assert_response :see_other
    assert_redirected_to 'http://test.host/users/42'
  end

  def test_create_saves_the_user_that_was_already_assigned
    User.expects(:new).never
    @controller.instance_variable_set(:@user, mock_user(save: true))
    post :create, params: { user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
    assert_redirected_to 'http://test.host/users/42'
  end

  def test_show_flash_message_when_success
    User.stubs(:new).returns(mock_user(save: true))
    post :create

    assert_equal 'User was successfully created.', flash[:notice]
  end

  def test_show_flash_message_with_javascript_request_when_success
    User.stubs(:new).returns(mock_user(save: true))
    post :create, format: :js

    assert_equal 'Create JS', @response.body.strip
    assert_equal 'User was successfully created.', flash[:notice]
  end

  def test_render_new_template_when_user_cannot_be_saved
    User.stubs(:new).returns(mock_user(save: false, errors: {some: :error}))
    post :create

    assert_response :unprocessable_entity
    assert_equal "New HTML", @response.body.strip
  end

  def test_dont_show_flash_message_when_user_cannot_be_saved
    User.stubs(:new).returns(mock_user(save: false, errors: {some: :error}))
    post :create

    assert_empty flash
  end
end

class UpdateActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_update_the_requested_object
    User.expects(:find).with('42').returns(mock_user)
    mock_user.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    put :update, params: { id: '42', user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_update_the_requested_object_when_setted_role
    @controller.class.send(:with_role, :admin)
    User.expects(:find).with('42').returns(mock_user)
    mock_user.expects(:update).with(build_parameters({'these' => 'params'}), {as: :admin}).returns(true)
    put :update, params: { id: '42', user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_update_the_requested_object_when_setted_without_protection
    @controller.class.send(:without_protection, true)
    User.expects(:find).with('42').returns(mock_user)
    mock_user.expects(:update).with(build_parameters({'these' => 'params'}), {without_protection: true}).returns(true)
    put :update, params: { id: '42', user: {these: 'params'} }

    assert_equal mock_user, assigns(:user)
  end

  def test_redirect_to_the_updated_user
    User.stubs(:find).returns(mock_user(update: true))
    put :update, params: { id: '42' }

    assert_response :see_other
    assert_redirected_to 'http://test.host/users/42'
  end

  def test_redirect_to_the_users_list_if_show_undefined
    @controller.class.send(:actions, :all, except: :show)
    User.stubs(:find).returns(mock_user(update: true))
    put :update, params: { id: '42' }

    assert_redirected_to 'http://test.host/users'
  end

  def test_show_flash_message_when_success
    User.stubs(:find).returns(mock_user(update: true))
    put :update, params: { id: '42' }

    assert_equal 'User was successfully updated.', flash[:notice]
  end

  def test_show_flash_message_with_javascript_request_when_success
    User.stubs(:find).returns(mock_user(update: true))
    put :update, params: { id: '42' }, format: :js

    assert_equal 'Update JS', @response.body.strip
    assert_equal 'User was successfully updated.', flash[:notice]
  end

  def test_render_edit_template_when_user_cannot_be_saved
    User.stubs(:find).returns(mock_user(update: false, errors: {some: :error}))
    put :update, params: { id: '42' }

    assert_response :unprocessable_entity
    assert_equal "Edit HTML", @response.body.strip
  end

  def test_dont_show_flash_message_when_user_cannot_be_saved
    User.stubs(:find).returns(mock_user(update: false, errors: {some: :error}))
    put :update, params: { id: '42' }

    assert_empty flash
  end
end

class DestroyActionBaseTest < ActionController::TestCase
  include UserTestHelper

  def test_the_requested_user_is_destroyed
    User.expects(:find).with('42').returns(mock_user)
    mock_user.expects(:destroy).returns(true)
    delete :destroy, params: { id: '42' }

    assert_equal mock_user, assigns(:user)
  end

  def test_show_flash_message_when_user_can_be_deleted
    User.stubs(:find).returns(mock_user(destroy: true))
    delete :destroy, params: { id: '42' }

    assert_equal 'User was successfully destroyed.', flash[:notice]
  end

  def test_show_flash_message_with_javascript_request_when_user_can_be_deleted
    User.stubs(:find).returns(mock_user(destroy: true))
    delete :destroy, params: { id: '42' }, format: :js

    assert_equal 'Destroy JS', @response.body.strip
    assert_equal 'User was successfully destroyed.', flash[:notice]
  end

  def test_failed_destroy_redirects_to_collection_and_sets_alert
    errors = ActiveModel::Errors.new(User.new)
    user = mock_user(errors: errors)
    user.define_singleton_method(:destroy) do
      errors.add(:base, 'has active subscriptions')
      false
    end
    User.expects(:find).with('42').returns(user)
    delete :destroy, params: { id: '42' }

    assert_response :see_other
    assert_redirected_to 'http://test.host/users'
    assert_equal 'User could not be destroyed.', flash[:alert]
    assert_nil flash[:notice]
  end

  def test_show_flash_message_with_javascript_request_when_user_cannot_be_deleted
    User.stubs(:find).returns(mock_user(destroy: false, errors: { fail: true }))
    delete :destroy, params: { id: '42' }, format: :js

    assert_response :unprocessable_entity
    assert_equal 'User could not be destroyed.', flash[:alert]
  end

  def test_redirects_to_users_list
    User.stubs(:find).returns(mock_user(destroy: true))
    delete :destroy, params: { id: '42' }

    assert_response :see_other
    assert_redirected_to 'http://test.host/users'
  end

  def test_redirects_to_collection_when_destroy_returns_false_without_model_errors
    User.stubs(:find).returns(mock_user(destroy: false))
    delete :destroy, params: { id: '42' }

    assert_response :see_other
    assert_redirected_to 'http://test.host/users'
  end
end
