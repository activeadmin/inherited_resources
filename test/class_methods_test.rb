# frozen_string_literal: true
require 'test_helper'

class Book
end

class Folder
end

class BooksController < InheritedResources::Base
  custom_actions collection: :search, resource: [:delete]
  actions :index, :show
end

class ReadersController < InheritedResources::Base
  actions :all, except: [ :edit, :update ]
end

class FoldersController < InheritedResources::Base
end

module Controller
  class User
  end

  class Invoice
  end

  class UsersController < InheritedResources::Base
  end

  module Admin
    class Invoice
    end

    class UsersController < InheritedResources::Base
    end

    class InvoicesController < InheritedResources::Base
    end
  end
end

class ControllerGroup
end

module Controller
  class GroupsController < InheritedResources::Base
  end
end

module Library
  class Base
  end

  class Category
  end

  class Subcategory
  end

  # There's also a Folder without a namespace.
  class Folder
  end
end

module MyEngine
  class Engine < Rails::Engine
    isolate_namespace MyEngine
  end

  class PeopleController < InheritedResources::Base
  end
end

module MyPlainEngine
  class Engine < Rails::Engine
  end

  class PeopleController < InheritedResources::Base
  end
end

module MyNamespace
  class PeopleController < InheritedResources::Base
  end
end

class ActionsClassMethodTest < ActionController::TestCase
  tests BooksController

  def setup
    draw_routes do
      resources :books
    end
  end

  def test_cannot_render_actions
    assert_raise AbstractController::ActionNotFound do
      get :new
    end
  end

  def test_actions_are_undefined
    assert_equal ['delete', 'index', 'search', 'show'], BooksController.action_methods.sort

    instance_methods = BooksController.instance_methods

    [:new, :edit, :create, :update, :destroy].each do |action|
      refute_includes instance_methods, action
      refute_includes instance_methods, :"#{action}!"
    end
  end

  def test_actions_are_undefined_when_except_option_is_given
    assert_equal ['create', 'destroy', 'index', 'new', 'show'], ReadersController.action_methods.sort
  end

  def test_actions_can_be_given_as_strings
    only = build_controller('BooksController') { actions 'new', 'create' }
    except = build_controller('BooksController') { actions :all, except: ['index', 'destroy'] }

    assert_equal ['create', 'new'], only.action_methods.sort
    assert_equal ['create', 'edit', 'new', 'show', 'update'], except.action_methods.sort
  end

  # Singleton controllers have already removed index, for example.
  def test_actions_ignores_actions_that_are_already_undefined
    controller = build_controller('BooksController') do
      defaults singleton: true
      actions :all, except: [:index, :destroy]
    end

    assert_equal ['create', 'edit', 'new', 'show', 'update'], controller.action_methods.sort
  end

  def test_actions_raises_when_no_actions_are_given
    error = assert_raises(ArgumentError) { build_controller('BooksController').send(:actions) }

    assert_match(/You have to provide which actions you want to keep/, error.message)
  end
end

# Any public method of a controller can be routed to, so the helpers that these
# features add must not be public.
class ActionMethodsTest < ActiveSupport::TestCase
  RESTFUL_ACTIONS = ['create', 'destroy', 'edit', 'index', 'new', 'show', 'update']

  def test_base_only_exposes_restful_actions
    assert_equal RESTFUL_ACTIONS, build_controller('BooksController').action_methods.sort
  end

  def test_belongs_to_does_not_expose_its_helpers
    controller = build_controller('BooksController') { belongs_to :folder }

    assert_equal RESTFUL_ACTIONS, controller.action_methods.sort
  end

  def test_shallow_belongs_to_does_not_expose_its_helpers
    controller = build_controller('BooksController') { belongs_to :folder, shallow: true }

    assert_equal RESTFUL_ACTIONS, controller.action_methods.sort
  end

  def test_polymorphic_belongs_to_does_not_expose_its_helpers
    controller = build_controller('BooksController') { polymorphic_belongs_to :folder }

    assert_equal RESTFUL_ACTIONS, controller.action_methods.sort
  end

  def test_singleton_does_not_expose_its_helpers
    controller = build_controller('BooksController') { defaults singleton: true }

    assert_equal RESTFUL_ACTIONS - ['index'], controller.action_methods.sort
  end
end

class CustomActionsDispatchTest < ActionController::TestCase
  def setup
    @controller = build_controller('BooksController') do
      custom_actions collection: :search, resource: :delete
      respond_to :json

      def search
        search! do |format|
          format.json { render json: { matches: collection } }
        end
      end

      def delete
        delete! do |format|
          format.html { render plain: resource }
        end
      end
    end.new

    draw_routes do
      resources :books do
        get :search, on: :collection
        get :delete, on: :member
      end
    end
  end

  def test_custom_collection_action_renders_the_collection
    Book.expects(:all).returns(['first', 'second'])
    get :search, format: :json

    assert_response :ok
    assert_equal({ 'matches' => ['first', 'second'] }, response.parsed_body)
  end

  def test_custom_member_action_renders_the_selected_resource
    Book.expects(:find).with('42').returns('selected')
    get :delete, params: { id: '42' }

    assert_response :ok
    assert_equal 'selected', response.body
  end
end

class DefaultsClassMethodTest < ActiveSupport::TestCase
  def setup
    @controller_class = build_controller('BooksController')
  end

  def test_resource_class_is_set_to_nil_when_resource_model_cannot_be_found
    assert_nil ReadersController.send(:resource_class)
  end

  def test_defaults_are_set
    assert_equal Folder, FoldersController.send(:resource_class)
    assert_equal :folder, FoldersController.send(:resources_configuration)[:self][:instance_name]
    assert_equal :folders, FoldersController.send(:resources_configuration)[:self][:collection_name]
  end

  def test_defaults_can_be_overwriten
    @controller_class.send(:defaults, resource_class: String, instance_name: 'string', collection_name: 'strings')

    assert_equal String, @controller_class.send(:resource_class)
    assert_equal :string, @controller_class.send(:resources_configuration)[:self][:instance_name]
    assert_equal :strings, @controller_class.send(:resources_configuration)[:self][:collection_name]

    @controller_class.send(:defaults, class_name: 'Integer', instance_name: :integer, collection_name: :integers)

    assert_equal Integer, @controller_class.send(:resource_class)
    assert_equal :integer, @controller_class.send(:resources_configuration)[:self][:instance_name]
    assert_equal :integers, @controller_class.send(:resources_configuration)[:self][:collection_name]
  end

  def test_defaults_accept_string_keys
    @controller_class.send(:defaults, 'instance_name' => 'string')

    assert_equal :string, @controller_class.send(:resources_configuration)[:self][:instance_name]
  end

  # The request name is the param that has the resource's attributes.
  def test_defaults_derive_the_request_name_from_the_resource_class
    @controller_class.send(:defaults, resource_class: Library::Category)

    assert_equal 'library_category', @controller_class.send(:resources_configuration)[:self][:request_name]

    @controller_class.send(:defaults, class_name: 'Library::Subcategory')

    assert_equal 'library_subcategory', @controller_class.send(:resources_configuration)[:self][:request_name]
  end

  def test_defaults_do_not_change_the_superclass
    subclass = Class.new(@controller_class)
    subclass.send(:defaults, resource_class: String, instance_name: 'string', collection_name: 'strings')

    assert_equal Book, @controller_class.send(:resource_class)
    assert_equal :book, @controller_class.send(:resources_configuration)[:self][:instance_name]
    assert_equal :books, @controller_class.send(:resources_configuration)[:self][:collection_name]
  end

  def test_defaults_raises_invalid_key
    error = assert_raises(ArgumentError) { @controller_class.send(:defaults, boom: String) }

    assert_match(/Unknown key: :boom/, error.message)
  end

  def test_defaults_raises_when_options_are_not_a_hash
    error = assert_raises(ArgumentError) { @controller_class.send(:defaults, :magazine) }

    assert_equal 'Class method :defaults expects a hash of options.', error.message
  end

  def test_defaults_singleton_option_can_be_given_more_than_once
    @controller_class.send(:defaults, singleton: true)
    @controller_class.send(:defaults, singleton: true)

    assert @controller_class.send(:resources_configuration)[:self][:singleton]
    refute_includes @controller_class.action_methods, 'index'
  end

  def test_subclass_copies_configuration_without_copying_scalar_values
    configuration = @controller_class.resources_configuration
    configuration[:metadata] = +'value'
    configuration[:extensions] = [:example]

    subclass_configuration = Class.new(@controller_class).resources_configuration

    assert_same configuration[:metadata], subclass_configuration[:metadata]
    assert_equal [:example], subclass_configuration[:extensions]
    refute_same configuration[:extensions], subclass_configuration[:extensions]
    refute_same configuration[:self], subclass_configuration[:self]
  end

  def test_url_helpers_are_recreated_when_defaults_change # rubocop:disable Minitest/NoAssertions
    @controller_class.expects(:create_resources_url_helpers!).returns(true).once
    @controller_class.send(:defaults, instance_name: 'string', collection_name: 'strings')
  end
end

# A NameError raised while loading a model, about some other constant, has to
# reach the developer. It must not be mistaken for the model not existing.
module BrokenModelLoading
  private

    # Makes BrokenModel autoload from a file that raises a NameError.
    # stub_const removes the constant, and so the autoload, afterwards.
    def with_broken_model
      stub_const(Object, :BrokenModel, nil, exists: false) do
        Object.send(:remove_const, :BrokenModel)
        Object.autoload(:BrokenModel, File.expand_path('fixtures/broken_model.rb', __dir__))
        yield
      end
    end
end

class ResourceClassLookupErrorsTest < ActiveSupport::TestCase
  include BrokenModelLoading

  def test_name_errors_raised_while_loading_the_model_are_not_swallowed
    error = assert_raises(NameError) do
      with_broken_model { build_controller('BrokenModelsController') }
    end

    assert_match(/SomeDependency::Missing/, error.message)
  end
end

class BelongsToErrorsTest < ActiveSupport::TestCase
  include BrokenModelLoading

  def setup
    @controller_class = build_controller('DeansController') { belongs_to :school }
  end

  def test_belongs_to_raise_errors_with_invalid_arguments
    error = assert_raises(ArgumentError) { @controller_class.send(:belongs_to) }

    assert_equal 'You have to give me at least one association name.', error.message

    error = assert_raises(ArgumentError) { @controller_class.send(:belongs_to, :nice, invalid_key: '') }

    assert_match(/Unknown key: :invalid_key/, error.message)
  end

  def test_belongs_to_raises_an_error_when_multiple_associations_are_given_with_options
    error = assert_raises(ArgumentError) do
      @controller_class.send(:belongs_to, :arguments, :with_options, parent_class: Book)
    end

    assert_match(/cannot define multiple associations with options: \[:parent_class\]/, error.message)
  end

  def test_belongs_to_does_not_swallow_name_errors_raised_while_loading_the_parent
    error = assert_raises(NameError) do
      with_broken_model { @controller_class.send(:belongs_to, :broken_model) }
    end

    assert_match(/SomeDependency::Missing/, error.message)
  end

  def test_url_helpers_are_recreated_just_once_when_belongs_to_is_called_with_block # rubocop:disable Minitest/NoAssertions
    @controller_class.expects(:create_resources_url_helpers!).returns(true).once
    @controller_class.send(:belongs_to, :school) do
      belongs_to :association
    end
  end

  def test_url_helpers_are_recreated_just_once_when_belongs_to_is_called_with_multiple_blocks # rubocop:disable Minitest/NoAssertions
    @controller_class.expects(:create_resources_url_helpers!).returns(true).once
    @controller_class.send(:belongs_to, :school) do
      belongs_to :association do
        belongs_to :nested
      end
    end
  end

  def test_belongs_to_accepts_strings
    @controller_class.send(:belongs_to, 'book', 'param' => :isbn)

    assert_equal [:school, :book], @controller_class.parents_symbols
    assert_equal :isbn, @controller_class.resources_configuration[:book][:param]
  end

  def test_nested_belongs_to_adds_each_parent_in_order
    @controller_class.send(:nested_belongs_to, :folder, :book)

    assert_equal [:school, :folder, :book], @controller_class.parents_symbols
  end

  def test_polymorphic_and_optional_belongs_to_evaluate_their_block
    polymorphic = build_controller('DeansController') do
      polymorphic_belongs_to(:folder) { belongs_to :book }
    end
    optional = build_controller('DeansController') do
      optional_belongs_to(:folder) { belongs_to :book }
    end

    assert_equal [:polymorphic, :book], polymorphic.parents_symbols
    assert_equal [:polymorphic, :book], optional.parents_symbols
  end

  def test_optional_parents_stay_optional_when_a_polymorphic_one_is_added
    @controller_class.send(:optional_belongs_to, :book)
    @controller_class.send(:polymorphic_belongs_to, :folder)

    assert @controller_class.resources_configuration[:polymorphic][:optional]
  end

  def test_polymorphic_belongs_to_can_be_called_more_than_once
    @controller_class.send(:polymorphic_belongs_to, :book)
    @controller_class.send(:polymorphic_belongs_to, :folder)

    assert_equal [:school, :polymorphic], @controller_class.send(:parents_symbols)
    assert_equal [:book, :folder], @controller_class.send(:resources_configuration)[:polymorphic][:symbols]
  end

  def test_belongs_to_does_not_change_the_superclass
    subclass = Class.new(@controller_class)
    subclass.send(:belongs_to, :book)

    assert_equal [:school, :book], subclass.send(:parents_symbols)
    assert_equal [:school], @controller_class.send(:parents_symbols)
    refute_includes @controller_class.send(:resources_configuration).keys, :book
  end

  def test_subclass_can_add_a_polymorphic_parent_without_changing_the_superclass
    @controller_class.send(:polymorphic_belongs_to, :book)
    sibling = Class.new(@controller_class)
    subclass = Class.new(@controller_class)
    subclass.send(:polymorphic_belongs_to, :folder)

    assert_equal [:book, :folder], subclass.resources_configuration[:polymorphic][:symbols]
    assert_equal [:book], @controller_class.resources_configuration[:polymorphic][:symbols]
    assert_equal [:book], sibling.resources_configuration[:polymorphic][:symbols]
  end

  def test_belongs_to_for_namespaced_controller_and_namespaced_model_fetches_model_in_the_namespace_firstly
    controller = build_controller('Library::SubcategoriesController')
    controller.send(:belongs_to, :folder)

    assert_equal Library::Folder, controller.resources_configuration[:folder][:parent_class]
  end

  def test_belongs_to_for_namespaced_controller_and_non_namespaced_model_sets_parent_class_properly
    controller = build_controller('Library::SubcategoriesController')
    controller.send(:belongs_to, :book)

    assert_equal Book, controller.resources_configuration[:book][:parent_class]
  end

  def test_belongs_to_for_namespaced_model_sets_parent_class_properly
    controller = build_controller('Library::SubcategoriesController')
    controller.send(:belongs_to, :library, class_name: 'Library::Base')

    assert_equal Library::Base, controller.resources_configuration[:library][:parent_class]
  end

  def test_belongs_to_without_namespace_sets_parent_class_properly
    controller = build_controller('ShelvesController')
    controller.send(:belongs_to, :book)

    assert_equal Book, controller.resources_configuration[:book][:parent_class]
  end
end

class SpecialCasesClassMethodTest < ActionController::TestCase
  def test_resource_class_to_corresponding_model_class
    assert_equal Controller::User, Controller::UsersController.send(:resource_class)
    assert_equal Controller::User, Controller::Admin::UsersController.send(:resource_class)
    assert_equal ControllerGroup, Controller::GroupsController.send(:resource_class)
  end

  def test_model_in_the_whole_namespace_comes_before_the_one_in_the_top_namespace
    assert_equal Controller::Admin::Invoice, Controller::Admin::InvoicesController.send(:resource_class)
  end
end

class MountableEngineTest < ActiveSupport::TestCase
  def test_route_prefix_do_not_include_engine_name
    assert_nil MyEngine::PeopleController.send(:resources_configuration)[:self][:route_prefix]
  end

  def test_route_prefix_present_when_parent_module_is_not_a_engine
    assert_equal :my_namespace, MyNamespace::PeopleController.send(:resources_configuration)[:self][:route_prefix]
  end

  # The routes of an engine that isn't isolated are the application's.
  def test_route_prefix_present_when_engine_is_not_isolated
    assert_equal :my_plain_engine, MyPlainEngine::PeopleController.send(:resources_configuration)[:self][:route_prefix]
  end

  def test_route_prefix_includes_every_namespace
    assert_equal :controller_admin, Controller::Admin::UsersController.send(:resources_configuration)[:self][:route_prefix]
  end
end

class EngineLoadErrorTest < ActiveSupport::TestCase
  # Looking up the namespace's engine must not blow up when loading it fails,
  # e.g. when the file it's autoloaded from is missing.
  def test_does_not_crash_on_engine_load_error
    namespace = Module.new
    namespace.autoload(:Engine, File.join(__dir__, 'missing_engine'))

    stub_const(Object, :EmptyNamespace, namespace, exists: false) do
      assert_raises(LoadError) { EmptyNamespace::Engine }

      controller = build_controller('EmptyNamespace::PeopleController')

      assert_equal :empty_namespace, controller.send(:resources_configuration)[:self][:route_prefix]
    end
  end
end
