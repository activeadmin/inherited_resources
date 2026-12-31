# frozen_string_literal: true
require 'test_helper'

class Subfaculty
end

class Speciality
end

module Plan
  class Group
  end

  class Education
  end
end

class GroupsController < InheritedResources::Base
  defaults resource_class: Plan::Group, finder: :find_by_slug
  belongs_to :subfaculty, shallow: true do
    belongs_to :speciality
  end
end

class EducationsController < InheritedResources::Base
  defaults resource_class: Plan::Education
  belongs_to :subfaculty, shallow: true do
    belongs_to :speciality do
      belongs_to :group, parent_class: Plan::Group,
                         instance_name: :plan_group,
                         param: :group_id,
                         finder: :find_by_slug
    end
  end
end

class NestedModelWithShallowTest < ActionController::TestCase
  tests GroupsController

  def setup
    draw_routes do
      resources :subfaculties, shallow: true do
        resources :specialities do
          resources :groups
        end
      end
    end

    mock_speciality.expects(:subfaculty).returns(mock_subfaculty)

    specialities = mock('subfaculty specialities')
    Subfaculty.expects(:find).with('13').returns(mock_subfaculty)
    mock_subfaculty.expects(:specialities).returns(specialities)
    specialities.expects(:find).with('37').returns(mock_speciality)

    @groups = mock('speciality groups')
    mock_speciality.expects(:groups).returns(@groups)
  end

  def test_assigns_subfaculty_and_speciality_and_group_on_edit
    should_find_parents
    get :edit, params: { id: 'forty_two' }

    assert_equal mock_subfaculty, assigns(:subfaculty)
    assert_equal mock_speciality, assigns(:speciality)
    assert_equal mock_group, assigns(:group)
  end

  def test_expose_a_newly_create_group_with_speciality
    Speciality.expects(:find).with('37').returns(mock_speciality)
    @groups.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_group(save: true))
    post :create, params: { speciality_id: '37', group: {'these' => 'params'} }

    assert_equal mock_group, assigns(:group)
    assert_redirected_to 'http://test.host/groups/forty_two'
  end

  def test_expose_a_update_group_with_speciality
    should_find_parents
    mock_group.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    post :update, params: { id: 'forty_two', group: {'these' => 'params'} }

    assert_equal mock_group, assigns(:group)
    assert_redirected_to 'http://test.host/groups/forty_two'
  end

  protected

    # The group is found by its slug alone to get to the speciality, and then
    # again through the speciality's groups.
    def should_find_parents
      Plan::Group.expects(:find_by_slug).with('forty_two').returns(mock_group)
      mock_group.expects(:speciality).returns(mock_speciality)
      @groups.expects(:find_by_slug).with('forty_two').returns(mock_group)
    end

    def mock_group(stubs={})
      @mock_group ||= mock_record('forty_two', stubs)
    end

    def mock_speciality(stubs={})
      @mock_speciality ||= mock_record('37', stubs)
    end

    def mock_subfaculty(stubs={})
      @mock_subfaculty ||= mock_record('13', stubs)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class TwoNestedModelWithShallowTest < ActionController::TestCase
  tests EducationsController

  def setup
    draw_routes do
      resources :educations
    end
  end

  def test_assigns_subfaculty_and_speciality_and_group_on_new
    # From the group up to the subfaculty...
    Plan::Group.expects(:find_by_slug).with('forty_two').returns(mock_group)
    mock_group.expects(:speciality).returns(mock_speciality)
    mock_speciality.expects(:subfaculty).returns(mock_subfaculty)

    # ...and back down through each association.
    specialities = mock('subfaculty specialities')
    groups = mock('speciality groups')
    educations = mock('group educations')
    Subfaculty.expects(:find).with('13').returns(mock_subfaculty)
    mock_subfaculty.expects(:specialities).returns(specialities)
    specialities.expects(:find).with('37').returns(mock_speciality)
    mock_speciality.expects(:groups).returns(groups)
    groups.expects(:find_by_slug).with('forty_two').returns(mock_group)
    mock_group.expects(:educations).returns(educations)
    educations.expects(:build).returns(mock_education)
    get :new, params: { group_id: 'forty_two' }

    assert_equal mock_subfaculty, assigns(:subfaculty)
    assert_equal mock_speciality, assigns(:speciality)
    assert_equal mock_group, assigns(:plan_group)
    assert_equal mock_education, assigns(:education)
  end

  protected

    def mock_group(stubs={})
      @mock_group ||= mock_record('forty_two', stubs)
    end

    def mock_education(stubs={})
      @mock_education ||= mock(stubs)
    end

    def mock_speciality(stubs={})
      @mock_speciality ||= mock_record('37', stubs)
    end

    def mock_subfaculty(stubs={})
      @mock_subfaculty ||= mock_record('13', stubs)
    end
end
