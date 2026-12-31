# frozen_string_literal: true
require 'test_helper'

class Student
  extend ActiveModel::Naming
end

class StudentsController < ApplicationController
  include InheritedResources::DSL

  inherit_resources
  respond_to :html, :xml

  def edit
    edit! do |format|
      format.xml { render plain: 'Render XML' }
    end
  end

  def new
    @something = 'magical'
    new!
  end

  create!(location: "http://test.host/") do |success, failure|
    success.html { render plain: "I won't redirect!" }
    failure.xml { render plain: "I shouldn't be rendered" }
  end

  update! do |success, failure|
    success.html { redirect_to(resource_url) }
    failure.html { render plain: "I won't render!" }
  end

  destroy! do |format|
    format.html { render plain: "Destroyed!" }
  end
end

class AliasesTest < ActionController::TestCase
  tests StudentsController

  def setup
    draw_routes do
      resources :students
    end
  end

  def test_assignments_before_calling_alias
    Student.stubs(:new).returns(mock_student)
    get :new

    assert_response :success
    assert_equal 'magical', assigns(:something)
  end

  def test_controller_should_render_new
    Student.stubs(:new).returns(mock_student)
    get :new

    assert_response :success
    assert_equal 'New HTML', @response.body.strip
  end

  def test_expose_the_requested_student_on_edit
    Student.expects(:find).with('42').returns(mock_student)
    get :edit, params: { id: '42' }

    assert_equal mock_student, assigns(:student)
    assert_response :success
  end

  def test_controller_should_render_edit
    Student.stubs(:find).returns(mock_student)
    get :edit, params: { id: '42' }

    assert_response :success
    assert_equal 'Edit HTML', @response.body.strip
  end

  def test_render_xml_when_it_is_given_as_a_block
    @request.accept = 'application/xml'
    Student.stubs(:find).returns(mock_student)
    get :edit, params: { id: '42' }

    assert_response :success
    assert_equal 'Render XML', @response.body
  end

  def test_is_not_redirected_on_create_with_success_if_success_block_is_given
    Student.stubs(:new).returns(mock_student(save: true))
    post :create

    assert_response :success
    assert_equal "I won't redirect!", @response.body
  end

  def test_dumb_responder_quietly_receives_everything_on_failure
    @request.accept = 'text/html'
    Student.stubs(:new).returns(mock_student(save: false, errors: {some: :error}))
    post :create

    assert_response :unprocessable_entity
    assert_equal "New HTML", @response.body.strip
  end

  def test_html_is_the_default_when_only_xml_is_overwritten
    @request.accept = '*/*'
    Student.stubs(:new).returns(mock_student(save: false, errors: {some: :error}))
    post :create

    assert_response :unprocessable_entity
    assert_equal "New HTML", @response.body.strip
  end

  def test_wont_render_edit_template_on_update_with_failure_if_failure_block_is_given
    Student.stubs(:find).returns(mock_student(update: false, errors: { fail: true }))
    put :update, params: { id: '42' }

    assert_response :success
    assert_equal "I won't render!", @response.body
  end

  def test_dumb_responder_quietly_receives_everything_on_success
    Student.stubs(:find).returns(mock_student(update: true))
    put :update, params: { id: '42', student: {these: 'params'} }

    assert_equal mock_student, assigns(:student)
    assert_redirected_to 'http://test.host/students/42'
  end

  def test_block_is_called_when_student_is_destroyed
    Student.stubs(:find).returns(mock_student(destroy: true))
    delete :destroy, params: { id: '42' }

    assert_response :success
    assert_equal "Destroyed!", @response.body
  end

  def test_block_with_one_argument_is_also_called_when_student_cannot_be_destroyed
    Student.stubs(:find).returns(mock_student(destroy: false, errors: { fail: true }))
    delete :destroy, params: { id: '42' }

    assert_equal "Destroyed!", @response.body
  end

  def test_formats_missing_from_the_block_keep_their_default_response
    @request.accept = 'application/xml'
    Student.stubs(:find).returns(mock_student(destroy: false, errors: { fail: true }))
    delete :destroy, params: { id: '42' }

    assert_response :unprocessable_entity
    assert_match(/<fail type="boolean">true<\/fail>/, @response.body)
  end

  def test_options_are_used_in_respond_with
    @request.accept = "application/xml"
    mock_student = mock_student(save: true, to_xml: "XML")
    Student.stubs(:new).returns(mock_student)

    post :create

    assert_response :created
    assert_equal "http://test.host/", @response.location
    assert_equal "XML", @response.body
  end

  protected

    def mock_student(expectations={})
      @mock_student ||= begin
        student = mock_record('42', expectations.except(:errors))
        student.stubs(:class).returns(Student)
        student.stubs(:errors).returns(expectations.fetch(:errors, {}))
        student
      end
    end
end

# The options and block given to an action through the DSL reach respond_with:
# html has no block here, so it's rendered with the options.
class GetActionAliasesTest < ActionController::TestCase
  def setup
    draw_routes do
      resources :students
    end

    @controller = build_controller('StudentsController') do
      include InheritedResources::DSL
      respond_to :html, :xml

      index!(plain: 'Index options') { |format| format.xml { render plain: 'Index block' } }
      show!(plain: 'Show options') { |format| format.xml { render plain: 'Show block' } }
      new!(plain: 'New options') { |format| format.xml { render plain: 'New block' } }
      edit!(plain: 'Edit options') { |format| format.xml { render plain: 'Edit block' } }
    end.new
  end

  def test_index_uses_its_options_and_block
    Student.stubs(:all).returns([])

    assert_options_and_block_are_used :index, 'Index'
  end

  def test_show_uses_its_options_and_block
    Student.stubs(:find).returns(mock)

    assert_options_and_block_are_used :show, 'Show', id: '42'
  end

  def test_new_uses_its_options_and_block
    Student.stubs(:new).returns(mock)

    assert_options_and_block_are_used :new, 'New'
  end

  def test_edit_uses_its_options_and_block
    Student.stubs(:find).returns(mock)

    assert_options_and_block_are_used :edit, 'Edit', id: '42'
  end

  private

    def assert_options_and_block_are_used(action, text, params = {})
      get action, params: params

      assert_equal "#{text} options", @response.body

      get action, params: params, format: :xml

      assert_equal "#{text} block", @response.body
    end
end
