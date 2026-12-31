# frozen_string_literal: true
require 'test_helper'

# This test file is instead to test the how controller flow and actions
# using a belongs_to association. This is done using mocks a la rspec.
#
class Party
  extend ActiveModel::Naming
end

class Venue
  extend ActiveModel::Naming
end

class Address
  extend ActiveModel::Naming
end

class VenueController < InheritedResources::Base
  defaults singleton: true
  belongs_to :party
end

# for the slightly pathological
# /party/37/venue/address case
class AddressController < InheritedResources::Base
  defaults singleton: true
  belongs_to :party do
    belongs_to :venue, singleton: true
  end
end

#and the more pathological case
class GeolocationController < InheritedResources::Base
  defaults singleton: true
  belongs_to :party do
    belongs_to :venue, singleton: true do
      belongs_to :address, singleton: true
    end
  end
end

class NestedSingletonTest < ActionController::TestCase
  tests AddressController

  def setup
    draw_routes do
      resources :party do
        resource :venue, controller: :venue do
          resource :address, controller: :address do
            resource :geolocation, controller: :geolocation
          end
        end
      end
    end
  end

  def test_does_not_break_parent_controller
    @controller = VenueController.new
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    get :show, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
  end

  def test_does_not_break_child_controller
    @controller = GeolocationController.new
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:address).returns(mock_address)
    mock_address.expects(:geolocation).returns(mock_geolocation)
    get :show, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_equal mock_geolocation, assigns(:geolocation)
  end

  def test_expose_a_new_address_on_new
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:build_address).returns(mock_address)
    get :new, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
  end

  def test_expose_the_address_on_edit
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:address).returns(mock_address)
    get :edit, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_response :success
  end

  def test_expose_the_address_on_show
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:address).returns(mock_address)
    get :show, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_response :success
  end

  def test_expose_a_newly_create_address_on_create
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:build_address).with(build_parameters({'these' => 'params'})).returns(mock_address(save: true))
    post :create, params: { party_id: '37', address: {these: 'params'} }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_redirected_to 'http://test.host/party/37/venue/address'
  end

  def test_update_the_requested_object_on_update
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue(address: mock_address))
    mock_address.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    put :update, params: { party_id: '37', address: {these: 'params'} }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_redirected_to 'http://test.host/party/37/venue/address'
  end

  def test_the_requested_address_is_destroyed_on_destroy
    Party.expects(:find).with('37').returns(mock_party)
    mock_party.expects(:venue).returns(mock_venue)
    mock_venue.expects(:address).returns(mock_address)
    mock_address.expects(:destroy)
    delete :destroy, params: { party_id: '37' }

    assert_equal mock_party, assigns(:party)
    assert_equal mock_venue, assigns(:venue)
    assert_equal mock_address, assigns(:address)
    assert_redirected_to 'http://test.host/party/37/venue'
  end

  # Singletons don't have a collection, so its url is the parent's.
  def test_collection_url_is_the_parent_url
    @controller.instance_variable_set(:@party, mock_party)

    assert_equal '/party/37/venue', @controller.send(:collection_path)
    assert_equal '/party/37/venue', @controller.send(:parent_path)
  end

  protected

    def mock_party(stubs={})
      @mock_party ||= mock_record('37', stubs)
    end

    def mock_venue(stubs={})
      @mock_venue ||= mock('venue',stubs)
    end

    def mock_address(stubs={})
      @mock_address ||= mock('address',stubs)
    end

    def mock_geolocation(stubs={})
      @mock_geolocation ||= mock('geolocation', stubs)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end
