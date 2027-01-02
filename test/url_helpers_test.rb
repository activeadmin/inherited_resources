# frozen_string_literal: true
require 'test_helper'

class ModelBase
  extend ActiveModel::Naming
  include ActiveModel::Conversion
end

class Universe < ModelBase
end

class UniversesController < InheritedResources::Base
  defaults singleton: true, route_instance_name: 'universum'
end

class House < ModelBase
end

class HousesController < InheritedResources::Base
end

class News < ModelBase
end

class NewsController < InheritedResources::Base
end

class Backpack < ModelBase
end

module Admin
end

class Admin::BackpacksController < InheritedResources::Base
  defaults route_collection_name: 'tour_backpacks'
end

class Table < ModelBase
end

class TablesController < InheritedResources::Base
  belongs_to :house
end

class RoomsController < InheritedResources::Base
  belongs_to :house, route_name: 'big_house'
end

class ChairsController < InheritedResources::Base
  belongs_to :house do
    belongs_to :table
  end
end

class OwnersController < InheritedResources::Base
  defaults singleton: true

  belongs_to :house
end

class Fireplace
  extend ActiveModel::Naming
end

class Flame
  extend ActiveModel::Naming
end

class FlamesController < InheritedResources::Base
  belongs_to :house do
    belongs_to :fireplace, singleton: true
  end
end

class Bed
  extend ActiveModel::Naming
  include ActiveModel::Conversion
end

class BedsController < InheritedResources::Base
  optional_belongs_to :house, :building
end

class Sheep < ModelBase
end

class SheepController < InheritedResources::Base
  belongs_to :news, :table, polymorphic: true
end

class Fish < ModelBase
end

class FishController < InheritedResources::Base
  belongs_to :bed, shallow: true
end

class Desk < ModelBase
end

module Admin
  class DesksController < InheritedResources::Base
    optional_belongs_to :house
  end
end

class Dish < ModelBase
end

class DishesController < InheritedResources::Base
  belongs_to :house do
    polymorphic_belongs_to :table, :kitchen
  end
end

class Dishwasher < ModelBase
end

class Fork < ModelBase
end

class Spot < ModelBase
end

class SpotsController < InheritedResources::Base
  belongs_to :house do
    singleton_belongs_to :dishwasher do
      polymorphic_belongs_to :dish, :fork
    end
  end
end

class Center
  extend ActiveModel::Naming
end

class CentersController < InheritedResources::Base
  acts_as_singleton!

  belongs_to :house do
    belongs_to :table, :kitchen, polymorphic: true
  end
end

class Mirror
  extend ActiveModel::Naming
end

class MirrorsController < InheritedResources::Base
  belongs_to :house, shallow: true
end

class Admin::MirrorsController < InheritedResources::Base
  belongs_to :house, shallow: true
end

class Display
  extend ActiveModel::Naming
end

class Window
  extend ActiveModel::Naming
end

class Button
  extend ActiveModel::Naming
end

class ButtonsController < InheritedResources::Base
  belongs_to :display, :window, shallow: true
  custom_actions resource: :delete, collection: :search
end

class ImageButtonsController < ButtonsController
end

class Lamp < ModelBase
end

class LampsController < InheritedResources::Base
  optional_belongs_to :house
  custom_actions resource: :dim, collection: :search
end

# Create a TestHelper module with some helpers
class UrlHelpersTest < ActiveSupport::TestCase
  def mock_polymorphic(controller, route)
    @polymorphic_routes ||= ActionDispatch::Routing::RouteSet.new
    controller.extend(@polymorphic_routes.url_helpers)
    controller.expects(route)
  end

  def test_url_helpers_on_simple_inherited_resource
    controller = HousesController.new
    controller.instance_variable_set(:@house, :house)

    [:url, :path].each do |path_or_url|
      controller.expects("houses_#{path_or_url}").with({}).returns('collection location')

      assert_equal 'collection location', controller.send(:"collection_#{path_or_url}")

      controller.expects("house_#{path_or_url}").with(:house, {}).returns('resource location')

      assert_equal 'resource location', controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_#{path_or_url}").with({}).returns('new resource location')

      assert_equal 'new resource location', controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_house_#{path_or_url}").with(:house, {}).returns('edit resource location')

      assert_equal 'edit resource location', controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_#{path_or_url}").with(:arg, {}).returns('explicit resource location')

      assert_equal 'explicit resource location', controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("house_#{path_or_url}").with(:arg, { page: 1 }).returns('location with options')

      assert_equal 'location with options', controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_nested_helpers_return_paths_and_urls_from_rails_routes
    controller = table_route_controller(shallow: false)

    assert_equal '/houses/11/tables', controller.send(:collection_path)
    assert_equal '/houses/11/tables/new', controller.send(:new_resource_path)
    assert_equal 'http://example.test/houses/11/tables/22', controller.send(:resource_url)
    assert_equal '/houses/11/tables/22/edit', controller.send(:edit_resource_path)
  end

  # Only polymorphic controllers take the parent as an argument.
  def test_nested_collection_and_new_helpers_ignore_arguments_but_not_options
    controller = table_route_controller(shallow: false)

    assert_equal '/houses/11/tables?page=1', controller.send(:collection_path, '99', page: 1)
    assert_equal '/houses/11/tables/new?page=1', controller.send(:new_resource_path, '99', page: 1)
  end

  def test_shallow_singleton_helpers_do_not_need_a_collection
    controller = build_controller('OwnersController') do
      defaults singleton: true
      belongs_to :house, shallow: true
    end.new
    controller.instance_variable_set(:@house, :house)
    controller.expects(:house_url).with(:house, {}).returns('parent location')

    assert_equal 'parent location', controller.send(:parent_url)
  end

  def test_shallow_helpers_keep_the_parent_only_for_collection_and_new_routes
    controller = table_route_controller(shallow: true)

    assert_equal '/houses/11/tables', controller.send(:collection_path)
    assert_equal '/houses/11/tables/new', controller.send(:new_resource_path)
    assert_equal 'http://example.test/tables/22', controller.send(:resource_url)
    assert_equal '/tables/22/edit', controller.send(:edit_resource_path)
  end

  def test_shallow_url_helper_preserves_segments_for_an_unknown_kind
    result = ButtonsController.send(
      :handle_shallow_resource, nil, :unknown,
      [:display, :window, :button], [:@display, :@window, :@button]
    )

    assert_equal [[:display, :window, :button], [:@display, :@window, :@button]], result
  end

  def test_url_helpers_on_simple_inherited_resource_using_uncountable # rubocop:disable Minitest/NoAssertions
    controller = NewsController.new
    controller.instance_variable_set(:@news, :news)

    [:url, :path].each do |path_or_url|
      controller.expects("news_index_#{path_or_url}").with({}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("news_#{path_or_url}").with(:news, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_news_#{path_or_url}").with({}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_news_#{path_or_url}").with(:news, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      # With arg
      controller.expects("news_#{path_or_url}").with(:arg, {}).once
      controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("edit_news_#{path_or_url}").with(:arg, {}).once
      controller.send(:"edit_resource_#{path_or_url}", :arg)

      # With options
      controller.expects("news_#{path_or_url}").with(:arg, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_simple_inherited_namespaced_resource
    controller = Admin::BackpacksController.new
    controller.instance_variable_set(:@backpack, :backpack)

    assert_equal :admin, controller.class.resources_configuration[:self][:route_prefix]

    [:url, :path].each do |path_or_url|
      controller.expects("admin_tour_backpacks_#{path_or_url}").with({}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("admin_backpack_#{path_or_url}").with(:backpack, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_admin_backpack_#{path_or_url}").with({}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_admin_backpack_#{path_or_url}").with(:backpack, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      # With arg
      controller.expects("admin_backpack_#{path_or_url}").with(:arg, {}).once
      controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("edit_admin_backpack_#{path_or_url}").with(:arg, {}).once
      controller.send(:"edit_resource_#{path_or_url}", :arg)

      # With options
      controller.expects("admin_backpack_#{path_or_url}").with(:arg, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_simple_inherited_singleton_resource # rubocop:disable Minitest/NoAssertions
    controller = UniversesController.new
    controller.instance_variable_set(:@universe, :universe)

    [:url, :path].each do |path_or_url|
      controller.expects("root_#{path_or_url}").with({}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("universum_#{path_or_url}").with({}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_universum_#{path_or_url}").with({}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_universum_#{path_or_url}").with({}).once
      controller.send(:"edit_resource_#{path_or_url}")

      # With options
      # Also tests that argument sent are not used
      controller.expects("universum_#{path_or_url}").with({ page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_singleton_belongs_to # rubocop:disable Minitest/NoAssertions
    controller = FlamesController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@fireplace, :fireplace)
    controller.instance_variable_set(:@flame, :flame)

    [:url, :path].each do |path_or_url|
      controller.expects("house_fireplace_flames_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("house_fireplace_flame_#{path_or_url}").with(:house, :flame, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_fireplace_flame_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_house_fireplace_flame_#{path_or_url}").with(:house, :flame, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_fireplace_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_house_fireplace_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")

      # With arg and options
      controller.expects("house_fireplace_flame_#{path_or_url}").with(:house, :arg, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_belongs_to # rubocop:disable Minitest/NoAssertions
    controller = TablesController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@table, :table)

    [:url, :path].each do |path_or_url|
      controller.expects("house_tables_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("house_table_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_table_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_house_table_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")

      # With arg
      controller.expects("house_table_#{path_or_url}").with(:house, :arg, {}).once
      controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("edit_house_table_#{path_or_url}").with(:house, :arg, {}).once
      controller.send(:"edit_resource_#{path_or_url}", :arg)

      controller.expects("house_#{path_or_url}").with(:arg, {}).once
      controller.send(:"parent_#{path_or_url}", :arg)

      # With options
      controller.expects("house_table_#{path_or_url}").with(:house, :arg, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_not_default_belongs_to # rubocop:disable Minitest/NoAssertions
    controller = RoomsController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@room, :room)

    [:url, :path].each do |path_or_url|
      controller.expects("big_house_rooms_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("big_house_room_#{path_or_url}").with(:house, :room, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_big_house_room_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_big_house_room_#{path_or_url}").with(:house, :room, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("big_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_big_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")

      # With args
      controller.expects("big_house_room_#{path_or_url}").with(:house, :arg, {}).once
      controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("edit_big_house_room_#{path_or_url}").with(:house, :arg, {}).once
      controller.send(:"edit_resource_#{path_or_url}", :arg)

      controller.expects("big_house_#{path_or_url}").with(:arg, {}).once
      controller.send(:"parent_#{path_or_url}", :arg)

      # With options
      controller.expects("big_house_room_#{path_or_url}").with(:house, :arg, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_nested_belongs_to # rubocop:disable Minitest/NoAssertions
    controller = ChairsController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@table, :table)
    controller.instance_variable_set(:@chair, :chair)

    [:url, :path].each do |path_or_url|
      controller.expects("house_table_chairs_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("house_table_chair_#{path_or_url}").with(:house, :table, :chair, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_table_chair_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_house_table_chair_#{path_or_url}").with(:house, :table, :chair, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_table_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_house_table_#{path_or_url}").with(:house, :table, {}).once
      controller.send(:"edit_parent_#{path_or_url}")

      # With args
      controller.expects("edit_house_table_chair_#{path_or_url}").with(:house, :table, :arg, {}).once
      controller.send(:"edit_resource_#{path_or_url}", :arg)

      controller.expects("house_table_chair_#{path_or_url}").with(:house, :table, :arg, {}).once
      controller.send(:"resource_#{path_or_url}", :arg)

      controller.expects("house_table_#{path_or_url}").with(:house, :arg, {}).once
      controller.send(:"parent_#{path_or_url}", :arg)

      # With options
      controller.expects("edit_house_table_chair_#{path_or_url}").with(:house, :table, :arg, { page: 1 }).once
      controller.send(:"edit_resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_singletons_with_belongs_to # rubocop:disable Minitest/NoAssertions
    controller = OwnersController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@owner, :owner)

    [:url, :path].each do |path_or_url|
      controller.expects("house_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("house_owner_#{path_or_url}").with(:house, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_owner_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_house_owner_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")

      # With options
      # Also tests that argument sent are not used
      controller.expects("house_owner_#{path_or_url}").with(:house, { page: 1 }).once
      controller.send(:"resource_#{path_or_url}", :arg, page: 1)
    end
  end

  def test_url_helpers_on_singleton_and_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    house = House.new
    dishwasher = Dishwasher.new
    fork = Fork.new
    fork.stubs(:persisted?).returns(true)
    spot = Spot.new
    spot.stubs(:persisted?).returns(true)

    new_spot = Spot.new
    Spot.stubs(:new).returns(new_spot)
    new_spot.stubs(:persisted?).returns(false)

    controller = SpotsController.new
    controller.instance_variable_set(:@parent_type, :fork)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@dishwasher, dishwasher)
    controller.instance_variable_set(:@fork, fork)
    controller.instance_variable_set(:@spot, spot)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "house_dishwasher_fork_spots_#{path_or_url}").with(house, fork).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "house_dishwasher_fork_spot_#{path_or_url}").with(house, fork, spot).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_house_dishwasher_fork_spot_#{path_or_url}").with(house, fork).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_dishwasher_fork_spot_#{path_or_url}").with(house, fork, spot).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "house_dishwasher_fork_#{path_or_url}").with(house, fork).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_dishwasher_fork_#{path_or_url}").with(house, fork).once
      controller.send(:"edit_parent_#{path_or_url}")
    end
  end

  def test_url_helpers_on_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    house = House.new
    house.stubs(:persisted?).returns(true)
    bed   = Bed.new
    bed.stubs(:persisted?).returns(true)

    new_bed = Bed.new
    Bed.stubs(:new).returns(new_bed)
    new_bed.stubs(:persisted?).returns(false)

    controller = BedsController.new
    controller.instance_variable_set(:@parent_type, :house)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@bed, bed)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "house_beds_#{path_or_url}").with(house).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "house_bed_#{path_or_url}").with(house, bed).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_house_bed_#{path_or_url}").with(house).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_bed_#{path_or_url}").with(house, bed).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "house_#{path_or_url}").with(house).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_#{path_or_url}").with(house).once
      controller.send(:"edit_parent_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "house_bed_url").with(house, bed, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    mock_polymorphic(controller, "house_url").with(house, { page: 1 }).once
    controller.send(:parent_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([:arg, new_bed], {}).once
    controller.send(:collection_url, :arg)

    controller.expects("polymorphic_url").with([house, :arg], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("edit_polymorphic_url").with([house, :arg], {}).once
    controller.send(:edit_resource_url, :arg)

    controller.expects("polymorphic_url").with([:arg], {}).once
    controller.send(:parent_url, :arg)
  end

  def test_url_helpers_on_polymorphic_belongs_to_using_uncountable # rubocop:disable Minitest/NoAssertions
    sheep  = Sheep.new
    sheep.stubs(:persisted?).returns(true)
    news = News.new
    news.stubs(:persisted?).returns(true)

    new_sheep = Sheep.new
    Sheep.stubs(:new).returns(new_sheep)
    new_sheep.stubs(:persisted?).returns(false)

    controller = SheepController.new
    controller.instance_variable_set(:@parent_type, :news)
    controller.instance_variable_set(:@news, news)
    controller.instance_variable_set(:@sheep, sheep)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "news_sheep_index_#{path_or_url}").with(news).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "news_sheep_#{path_or_url}").with(news, sheep).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_news_sheep_#{path_or_url}").with(news).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_news_sheep_#{path_or_url}").with(news, sheep).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "news_#{path_or_url}").with(news).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_news_#{path_or_url}").with(news).once
      controller.send(:"edit_parent_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "news_sheep_url").with(news, sheep, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    mock_polymorphic(controller, "news_url").with(news, { page: 1 }).once
    controller.send(:parent_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([:arg, new_sheep], {}).once
    controller.send(:collection_url, :arg)

    controller.expects("polymorphic_url").with([news, :arg], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("edit_polymorphic_url").with([news, :arg], {}).once
    controller.send(:edit_resource_url, :arg)

    controller.expects("polymorphic_url").with([:arg], {}).once
    controller.send(:parent_url, :arg)
  end

  def test_url_helpers_on_shallow_belongs_to_using_uncountable # rubocop:disable Minitest/NoAssertions
    fish = Fish.new
    bed  = Bed.new

    controller = FishController.new
    controller.instance_variable_set(:@bed, bed)
    controller.instance_variable_set(:@fish, fish)

    [:url, :path].each do |path_or_url|
      controller.expects("bed_fish_index_#{path_or_url}").with(bed, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("fish_#{path_or_url}").with(fish, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_bed_fish_#{path_or_url}").with(bed, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_fish_#{path_or_url}").with(fish, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("bed_#{path_or_url}").with(bed, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_bed_#{path_or_url}").with(bed, {}).once
      controller.send(:"edit_parent_#{path_or_url}")
    end
  end

  def test_url_helpers_on_namespaced_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    house = House.new
    house.stubs(:persisted?).returns(true)
    desk  = Desk.new
    desk.stubs(:persisted?).returns(true)

    new_desk = Desk.new
    Desk.stubs(:new).returns(new_desk)
    new_desk.stubs(:persisted?).returns(false)

    controller = Admin::DesksController.new
    controller.instance_variable_set(:@parent_type, :house)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@desk, desk)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "admin_house_desks_#{path_or_url}").with(house).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "admin_house_desk_#{path_or_url}").with(house, desk).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_admin_house_desk_#{path_or_url}").with(house).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_admin_house_desk_#{path_or_url}").with(house, desk).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "admin_house_#{path_or_url}").with(house).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_admin_house_#{path_or_url}").with(house).once
      controller.send(:"edit_parent_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "admin_house_desk_url").with(house, desk, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    mock_polymorphic(controller, "admin_house_url").with(house, { page: 1 }).once
    controller.send(:parent_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([:admin, :arg, new_desk], {}).once
    controller.send(:collection_url, :arg)

    controller.expects("polymorphic_url").with([:admin, house, :arg], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("edit_polymorphic_url").with([:admin, house, :arg], {}).once
    controller.send(:edit_resource_url, :arg)

    controller.expects("polymorphic_url").with([:admin, :arg], {}).once
    controller.send(:parent_url, :arg)
  end

  def test_url_helpers_on_nested_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    house = House.new
    table = Table.new
    table.stubs(:persisted?).returns(true)
    dish  = Dish.new
    dish.stubs(:persisted?).returns(true)

    new_dish = Dish.new
    Dish.stubs(:new).returns(new_dish)
    new_dish.stubs(:persisted?).returns(false)

    controller = DishesController.new
    controller.instance_variable_set(:@parent_type, :table)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@table, table)
    controller.instance_variable_set(:@dish, dish)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "house_table_dishes_#{path_or_url}").with(house, table).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "house_table_dish_#{path_or_url}").with(house, table, dish).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_house_table_dish_#{path_or_url}").with(house, table).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_table_dish_#{path_or_url}").with(house, table, dish).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "house_table_#{path_or_url}").with(house, table).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_table_#{path_or_url}").with(house, table).once
      controller.send(:"edit_parent_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "house_table_dish_url").with(house, table, dish, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    mock_polymorphic(controller, "house_table_url").with(house, table, { page: 1 }).once
    controller.send(:parent_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([house, table, :arg], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("edit_polymorphic_url").with([house, table, :arg], {}).once
    controller.send(:edit_resource_url, :arg)

    controller.expects("polymorphic_url").with([house, :arg], {}).once
    controller.send(:parent_url, :arg)
  end

  def test_url_helpers_on_singleton_nested_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    # This must not be useful in singleton controllers...
    # Center.new
    house = House.new
    house.stubs(:persisted?).returns(true)
    table = Table.new
    table.stubs(:persisted?).returns(true)

    controller = CentersController.new
    controller.instance_variable_set(:@parent_type, :table)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@table, table)

    # This must not be useful in singleton controllers...
    # controller.instance_variable_set('@center', :center)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "house_table_#{path_or_url}").with(house, table).once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "house_table_center_#{path_or_url}").with(house, table).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_house_table_center_#{path_or_url}").with(house, table).once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_table_center_#{path_or_url}").with(house, table).once
      controller.send(:"edit_resource_#{path_or_url}")

      mock_polymorphic(controller, "house_table_#{path_or_url}").with(house, table).once
      controller.send(:"parent_#{path_or_url}")

      mock_polymorphic(controller, "edit_house_table_#{path_or_url}").with(house, table).once
      controller.send(:"edit_parent_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "house_table_center_url").with(house, table, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    mock_polymorphic(controller, "house_table_url").with(house, table, { page: 1 }).once
    controller.send(:parent_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([house, table, :center], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("polymorphic_url").with([house, :arg], {}).once
    controller.send(:parent_url, :arg)
  end

  def test_url_helpers_on_optional_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    bed   = Bed.new
    bed.stubs(:persisted?).returns(true)
    new_bed = Bed.new
    Bed.stubs(:new).returns(new_bed)
    new_bed.stubs(:persisted?).returns(false)

    controller = BedsController.new
    controller.stubs(:parent_type).returns(nil)
    controller.instance_variable_set(:@bed, bed)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "beds_#{path_or_url}").with().once
      controller.send(:"collection_#{path_or_url}")

      mock_polymorphic(controller, "bed_#{path_or_url}").with(bed).once
      controller.send(:"resource_#{path_or_url}")

      mock_polymorphic(controller, "new_bed_#{path_or_url}").with().once
      controller.send(:"new_resource_#{path_or_url}")

      mock_polymorphic(controller, "edit_bed_#{path_or_url}").with(bed).once
      controller.send(:"edit_resource_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "bed_url").with(bed, { page: 1 }).once
    controller.send(:resource_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([:arg], {}).once
    controller.send(:resource_url, :arg)

    controller.expects("edit_polymorphic_url").with([:arg], {}).once
    controller.send(:edit_resource_url, :arg)
  end

  def test_url_helpers_on_belongs_to_with_shallowed_route # rubocop:disable Minitest/NoAssertions
    controller = MirrorsController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@mirror, :mirror)

    [:url, :path].each do |path_or_url|
      controller.expects("house_mirrors_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("mirror_#{path_or_url}").with(:mirror, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_house_mirror_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_mirror_#{path_or_url}").with(:mirror, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("house_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")
    end
  end

  def test_url_helpers_on_nested_belongs_to_with_shallowed_route # rubocop:disable Minitest/NoAssertions
    controller = ButtonsController.new
    controller.instance_variable_set(:@display, :display)
    controller.instance_variable_set(:@window, :window)
    controller.instance_variable_set(:@button, :button)

    [:url, :path].each do |path_or_url|
      controller.expects("window_buttons_#{path_or_url}").with(:window, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("button_#{path_or_url}").with(:button, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_window_button_#{path_or_url}").with(:window, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_button_#{path_or_url}").with(:button, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("window_#{path_or_url}").with(:window, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_window_#{path_or_url}").with(:window, {}).once
      controller.send(:"edit_parent_#{path_or_url}")
    end
  end

  def test_url_helpers_with_custom_actions # rubocop:disable Minitest/NoAssertions
    controller = ButtonsController.new
    controller.instance_variable_set(:@display, :display)
    controller.instance_variable_set(:@window, :window)
    controller.instance_variable_set(:@button, :button)
    [:url, :path].each do |path_or_url|
      controller.expects("delete_button_#{path_or_url}").with(:button, {}).once
      controller.send(:"delete_resource_#{path_or_url}")

      controller.expects("search_window_buttons_#{path_or_url}").with(:window, {}).once
      controller.send(:"search_resources_#{path_or_url}")
    end
  end

  def test_url_and_helper_methods_with_several_custom_actions
    controller = build_controller('ButtonsController') do
      custom_actions resource: [:press, :hold], collection: [:search, :export]
    end.new
    controller.instance_variable_set(:@button, :button)
    helper_methods = controller.class._helpers.instance_methods

    [:press, :hold].each do |action|
      controller.expects("#{action}_button_path").with(:button, {}).returns("#{action} location")

      assert_equal "#{action} location", controller.send(:"#{action}_resource_path")
      assert_includes helper_methods, :"#{action}_resource_path"
    end

    [:search, :export].each do |action|
      controller.expects("#{action}_buttons_path").with({}).returns("#{action} location")

      assert_equal "#{action} location", controller.send(:"#{action}_resources_path")
      assert_includes helper_methods, :"#{action}_resources_path"
    end
  end

  def test_url_helpers_with_custom_actions_on_polymorphic_belongs_to # rubocop:disable Minitest/NoAssertions
    house = House.new
    house.stubs(:persisted?).returns(true)
    lamp = Lamp.new
    lamp.stubs(:persisted?).returns(true)

    new_lamp = Lamp.new
    Lamp.stubs(:new).returns(new_lamp)
    new_lamp.stubs(:persisted?).returns(false)

    controller = LampsController.new
    controller.instance_variable_set(:@parent_type, :house)
    controller.instance_variable_set(:@house, house)
    controller.instance_variable_set(:@lamp, lamp)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "dim_house_lamp_#{path_or_url}").with(house, lamp).once
      controller.send(:"dim_resource_#{path_or_url}")

      mock_polymorphic(controller, "search_house_lamps_#{path_or_url}").with(house).once
      controller.send(:"search_resources_#{path_or_url}")
    end

    # With options
    mock_polymorphic(controller, "dim_house_lamp_url").with(house, lamp, { page: 1 }).once
    controller.send(:dim_resource_url, page: 1)

    mock_polymorphic(controller, "search_house_lamps_url").with(house, { page: 1 }).once
    controller.send(:search_resources_url, page: 1)

    # With args
    controller.expects("polymorphic_url").with([house, :arg], { action: :dim }).once
    controller.send(:dim_resource_url, :arg)

    controller.expects("polymorphic_url").with([:arg, new_lamp], { action: :search }).once
    controller.send(:search_resources_url, :arg)
  end

  def test_url_helpers_with_custom_actions_on_optional_belongs_to # rubocop:disable Minitest/NoAssertions
    lamp = Lamp.new
    lamp.stubs(:persisted?).returns(true)

    new_lamp = Lamp.new
    Lamp.stubs(:new).returns(new_lamp)
    new_lamp.stubs(:persisted?).returns(false)

    controller = LampsController.new
    controller.instance_variable_set(:@parent_type, nil)
    controller.instance_variable_set(:@lamp, lamp)

    [:url, :path].each do |path_or_url|
      mock_polymorphic(controller, "dim_lamp_#{path_or_url}").with(lamp).once
      controller.send(:"dim_resource_#{path_or_url}")

      mock_polymorphic(controller, "search_lamps_#{path_or_url}").with().once
      controller.send(:"search_resources_#{path_or_url}")
    end
  end

  def test_helper_methods_with_custom_actions
    controller = ButtonsController.new
    helper_methods = controller.class._helpers.instance_methods.map {|m| m.to_s }
    [:url, :path].each do |path_or_url|
      assert_includes helper_methods, "delete_resource_#{path_or_url}"
      assert_includes helper_methods, "search_resources_#{path_or_url}"
    end
  end

  def test_helpers_on_inherited_controller # rubocop:disable Minitest/NoAssertions
    controller = ImageButtonsController.new
    controller.instance_variable_set(:@image_button, :image_button)
    controller.expects("edit_image_button_path").with(:image_button, {}).once
    controller.send(:edit_resource_path)
    controller.expects("delete_image_button_path").with(:image_button, {}).once
    controller.send(:delete_resource_path)
  end

  def test_url_helpers_on_namespaced_resource_with_shallowed_route # rubocop:disable Minitest/NoAssertions
    controller = Admin::MirrorsController.new
    controller.instance_variable_set(:@house, :house)
    controller.instance_variable_set(:@mirror, :mirror)

    [:url, :path].each do |path_or_url|

      controller.expects("admin_house_mirrors_#{path_or_url}").with(:house, {}).once
      controller.send(:"collection_#{path_or_url}")

      controller.expects("admin_mirror_#{path_or_url}").with(:mirror, {}).once
      controller.send(:"resource_#{path_or_url}")

      controller.expects("new_admin_house_mirror_#{path_or_url}").with(:house, {}).once
      controller.send(:"new_resource_#{path_or_url}")

      controller.expects("edit_admin_mirror_#{path_or_url}").with(:mirror, {}).once
      controller.send(:"edit_resource_#{path_or_url}")

      controller.expects("admin_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"parent_#{path_or_url}")

      controller.expects("edit_admin_house_#{path_or_url}").with(:house, {}).once
      controller.send(:"edit_parent_#{path_or_url}")
    end
  end

  def test_url_helpers_with_action_controller_parameters # rubocop:disable Minitest/NoAssertions
    parameters = ActionController::Parameters.new(page: 2)
    parameters.permit!

    controller = HousesController.new
    controller.instance_variable_set(:@house, :house)

    [:url, :path].each do |path_or_url|
      controller.expects("houses_#{path_or_url}").with({'page' => 2}).once
      controller.send(:"collection_#{path_or_url}", parameters)
    end
  end

  private

    def table_route_controller(shallow:)
      routes = ActionDispatch::Routing::RouteSet.new
      routes.draw do
        resources :houses do
          resources :tables, shallow: shallow
        end
      end

      controller = build_controller('TablesController') { belongs_to :house, shallow: shallow }.new
      controller.extend(routes.url_helpers)
      controller.stubs(:url_options).returns(host: 'example.test')
      controller.instance_variable_set(:@house, '11')
      controller.instance_variable_set(:@table, '22')
      controller
    end
end
