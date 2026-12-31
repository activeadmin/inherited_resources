# frozen_string_literal: true
require 'test_helper'

class Factory
  include ActiveModel::Model
end

class Company
  include ActiveModel::Model
end

class Photographer
end

class Photo
end

class Employee
  include ActiveModel::Model
end

class EmployeesController < InheritedResources::Base
  belongs_to :factory, :company, polymorphic: true
end

class PhotosController < InheritedResources::Base
  belongs_to :photographer, :task, polymorphic: true

  def index
    parent
    # Overwrite index
  end
end

class PolymorphicFactoriesTest < ActionController::TestCase
  tests EmployeesController

  def setup
    draw_routes do
      resources :factories do
        resources :employees
      end
    end

    @employees = mock('factory employees')
    Factory.expects(:find).with('37').returns(mock_factory)
    mock_factory.expects(:employees).returns(@employees)
  end

  def test_expose_all_employees_as_instance_variable_on_index
    @employees.expects(:scoped).returns([mock_employee])
    get :index, params: { factory_id: '37' }

    assert_equal mock_factory, assigns(:factory)
    assert_equal [mock_employee], assigns(:employees)
  end

  def test_expose_the_requested_employee_on_show
    @employees.expects(:find).with('42').returns(mock_employee)
    get :show, params: { id: '42', factory_id: '37' }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
  end

  def test_expose_a_new_employee_on_new
    @employees.expects(:build).returns(mock_employee)
    get :new, params: { factory_id: '37' }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
  end

  def test_expose_the_requested_employee_on_edit
    @employees.expects(:find).with('42').returns(mock_employee)
    get :edit, params: { id: '42', factory_id: '37' }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
    assert_response :success
  end

  def test_expose_a_newly_create_employee_on_create
    @employees.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_employee(save: true))
    post :create, params: { factory_id: '37', employee: {these: 'params'} }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/factories/37/employees/42'
  end

  def test_update_the_requested_object_on_update
    @employees.expects(:find).with('42').returns(mock_employee)
    mock_employee.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    put :update, params: { id: '42', factory_id: '37', employee: {these: 'params'} }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/factories/37/employees/42'
  end

  def test_the_requested_employee_is_destroyed_on_destroy
    @employees.expects(:find).with('42').returns(mock_employee)
    mock_employee.expects(:destroy)
    delete :destroy, params: { id: '42', factory_id: '37' }

    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/factories/37/employees'
  end

  def test_polymorphic_helpers
    @employees.expects(:scoped).returns([mock_employee])
    get :index, params: { factory_id: '37' }

    assert @controller.send(:parent?)
    assert_equal :factory, assigns(:parent_type)
    assert_equal :factory, @controller.send(:parent_type)
    assert_equal Factory, @controller.send(:parent_class)
    assert_equal mock_factory, assigns(:factory)
    assert_equal mock_factory, @controller.send(:parent)

    view = @controller.view_context

    assert_predicate view, :parent?
    assert_equal :factory, view.parent_type
    assert_equal Factory, view.parent_class
    assert_equal mock_factory, view.parent
  end

  protected

    def mock_factory(stubs={})
      @mock_factory ||= mock_record('37', stubs, Factory)
    end

    def mock_employee(stubs={})
      @mock_employee ||= mock_record('42', stubs, Employee)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class PolymorphicCompanyTest < ActionController::TestCase
  tests EmployeesController

  def setup
    draw_routes do
      resources :companies do
        resources :employees
      end
    end

    @employees = mock('company employees')
    Company.expects(:find).with('37').returns(mock_company)
    mock_company.expects(:employees).returns(@employees)
  end

  def test_expose_all_employees_as_instance_variable_on_index
    @employees.expects(:scoped).returns([mock_employee])
    get :index, params: { company_id: '37' }

    assert_equal mock_company, assigns(:company)
    assert_equal [mock_employee], assigns(:employees)
  end

  def test_expose_the_requested_employee_on_show
    @employees.expects(:find).with('42').returns(mock_employee)
    get :show, params: { id: '42', company_id: '37' }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
  end

  def test_expose_a_new_employee_on_new
    @employees.expects(:build).returns(mock_employee)
    get :new, params: { company_id: '37' }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
  end

  def test_expose_the_requested_employee_on_edit
    @employees.expects(:find).with('42').returns(mock_employee)
    get :edit, params: { id: '42', company_id: '37' }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
    assert_response :success
  end

  def test_expose_a_newly_create_employee_on_create
    @employees.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_employee(save: true))
    post :create, params: { company_id: '37', employee: {these: 'params'} }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/companies/37/employees/42'
  end

  def test_update_the_requested_object_on_update
    @employees.expects(:find).with('42').returns(mock_employee)
    mock_employee.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    put :update, params: { id: '42', company_id: '37', employee: {these: 'params'} }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/companies/37/employees/42'
  end

  def test_the_requested_employee_is_destroyed_on_destroy
    @employees.expects(:find).with('42').returns(mock_employee)
    mock_employee.expects(:destroy)
    delete :destroy, params: { id: '42', company_id: '37' }

    assert_equal mock_company, assigns(:company)
    assert_equal mock_employee, assigns(:employee)
    assert_redirected_to 'http://test.host/companies/37/employees'
  end

  def test_polymorphic_helpers
    @employees.expects(:scoped).returns([mock_employee])
    get :index, params: { company_id: '37' }

    assert @controller.send(:parent?)
    assert_equal :company, assigns(:parent_type)
    assert_equal :company, @controller.send(:parent_type)
    assert_equal Company, @controller.send(:parent_class)
    assert_equal mock_company, assigns(:company)
    assert_equal mock_company, @controller.send(:parent)

    view = @controller.view_context

    assert_predicate view, :parent?
    assert_equal :company, view.parent_type
    assert_equal Company, view.parent_class
    assert_equal mock_company, view.parent
  end

  protected

    def mock_company(stubs={})
      @mock_company ||= mock_record('37', stubs, Company)
    end

    def mock_employee(stubs={})
      @mock_employee ||= mock_record('42', stubs, Employee)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class PolymorphicMissingParentTest < ActionController::TestCase
  tests PhotosController

  def setup
    draw_routes do
      resources :photos
    end
  end

  def test_raises_when_no_polymorphic_parent_param_is_given
    error = assert_raises(ScriptError) { get :index, params: { album_id: '37' } }

    assert_match(/Could not find param for polymorphic association/, error.message)
    assert_match(/The request parameters are \[.*"album_id".*\]/, error.message)
    assert_match(/\[:photographer, :task\]/, error.message)
  end
end

class PolymorphicPhotosTest < ActionController::TestCase
  tests PhotosController

  def setup
    draw_routes do
      resources :photos
    end

    Photographer.expects(:find).with('37').returns(mock_photographer)
  end

  def test_parent_as_instance_variable_on_index_when_method_overwritten
    get :index, params: { photographer_id: '37' }

    assert_equal mock_photographer, assigns(:photographer)
  end

  protected

    def mock_photographer(stubs={})
      @mock_photographer ||= mock(stubs)
    end
end

class PolymorphicParentAfterRegularParentTest < ActiveSupport::TestCase
  def test_association_chain_includes_both_parents
    factory_class = Class.new
    controller = build_controller('MachinesController') do
      belongs_to :factory, parent_class: factory_class
      polymorphic_belongs_to :line, :cell
    end.new
    controller.params = ActionController::Parameters.new(factory_id: '1', cell_id: '2')

    factory = mock
    cell = mock
    factory_class.expects(:find).with('1').returns(factory)
    factory.expects(:cells).returns(cells = mock)
    cells.expects(:find).with('2').returns(cell)

    # Asking for the parent first has to load the parents before it too.
    assert_same cell, controller.send(:parent)
    assert_equal :cell, controller.send(:parent_type)
    assert_equal [factory, cell], controller.send(:association_chain)
  end
end
