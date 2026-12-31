# frozen_string_literal: true
require 'test_helper'
require 'rails/generators'
require 'tmpdir'

class EngineTest < ActiveSupport::TestCase
  def test_inherited_resources_can_be_configured_through_the_application_config
    assert_same InheritedResources, InheritedResources::Railtie.config.inherited_resources
  end

  def test_scaffold_generates_inherited_resources_controllers
    generator = InheritedResources::Railtie.config.app_generators.options.fetch(:rails).fetch(:scaffold_controller)

    Dir.mktmpdir do |dir|
      stdout, stderr = capture_io do
        Rails::Generators.invoke(
          'rails:scaffold',
          ['ScaffoldReceipt', 'title:string', 'enabled:boolean', '--orm=active_record', '--no-resource-route',
           '--skip-test-framework', '--skip-helper', "--scaffold-controller=#{generator}"],
          destination_root: dir
        )
      end

      path = File.join(dir, 'app/controllers/scaffold_receipts_controller.rb')

      assert_path_exists path, stdout + stderr

      controller = File.read(path)

      assert_match(/^class ScaffoldReceiptsController < InheritedResources::Base$/, controller)
      assert_match(/^    def scaffold_receipt_params$/, controller)
      assert_includes controller, 'params.require(:scaffold_receipt).permit(:title, :enabled)'
      refute_includes controller, 'defaults :singleton'
    end
  end

  def test_singleton_option_generates_a_singleton_controller
    Dir.mktmpdir do |dir|
      stdout, stderr = capture_io do
        Rails::Generators.invoke(
          'rails:inherited_resources_controller',
          ['ScaffoldReceipt', 'title:string', '--singleton', '--no-resource-route', '--skip-test-framework', '--skip-helper'],
          destination_root: dir
        )
      end

      path = File.join(dir, 'app/controllers/scaffold_receipts_controller.rb')

      assert_path_exists path, stdout + stderr

      controller = File.read(path)

      assert_match(/^class ScaffoldReceiptsController < InheritedResources::Base$/, controller)
      assert_match(/^  defaults :singleton => true$/, controller)
      assert_includes controller, 'params.require(:scaffold_receipt).permit(:title)'
    end
  end
end
