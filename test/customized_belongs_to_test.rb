# frozen_string_literal: true
require 'test_helper'

class GreatSchool
end

class Professor
  def self.human_name
    'Professor'
  end
end

class ProfessorsController < InheritedResources::Base
  belongs_to :school, parent_class: GreatSchool, instance_name: :great_school,
                      finder: :find_by_title!, param: :school_title
end

class CustomizedBelongsToTest < ActionController::TestCase
  tests ProfessorsController

  def setup
    draw_routes do
      resources :schools, param: :title do
        resources :professors
      end
    end

    @professors = mock('school professors')
    GreatSchool.expects(:find_by_title!).with('nice').returns(mock_school(professors: @professors))
  end

  def test_parent_type_is_the_parent_model_name
    @professors.stubs(:scoped).returns([])
    mock_school.stubs(:class).returns(GreatSchool)
    get :index, params: { school_title: 'nice' }

    assert_equal :great_school, @controller.send(:parent_type)
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_index
    @professors.stubs(:scoped).returns([mock_professor])
    get :index, params: { school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_show
    @professors.expects(:find).with('42').returns(mock_professor)
    get :show, params: { id: '42', school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_new
    @professors.stubs(:build).returns(mock_professor)
    get :new, params: { school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_edit
    @professors.expects(:find).with('42').returns(mock_professor)
    get :edit, params: { id: '42', school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_create
    @professors.stubs(:build).returns(mock_professor(save: true))
    post :create, params: { school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
    assert_redirected_to 'http://test.host/schools/nice/professors/42'
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_update
    @professors.expects(:find).with('42').returns(mock_professor(update: true))
    put :update, params: { id: '42', school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
    assert_redirected_to 'http://test.host/schools/nice/professors/42'
  end

  def test_expose_the_requested_school_with_chosen_instance_variable_on_destroy
    @professors.expects(:find).with('42').returns(mock_professor(destroy: true))
    delete :destroy, params: { id: '42', school_title: 'nice' }

    assert_equal mock_school, assigns(:great_school)
    assert_redirected_to 'http://test.host/schools/nice/professors'
  end

  protected

    def mock_school(stubs={})
      @mock_school ||= mock_record('nice', stubs)
    end

    def mock_professor(stubs={})
      @mock_professor ||= mock_record('42', stubs)
    end
end
