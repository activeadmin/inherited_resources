# frozen_string_literal: true
require 'test_helper'

class BlankSlateTest < ActiveSupport::TestCase
  # It takes the place of the success or failure block that doesn't apply, where
  # any format can be called: even one named like a method every object has.
  def test_discards_every_message
    blank_slate = InheritedResources::BlankSlate.new

    assert_nil blank_slate.html
    assert_nil blank_slate.json { flunk 'The block must not be called' }

    [:class, :display, :inspect, :method, :respond_to?, :send, :to_s].each do |name|
      assert_nil blank_slate.__send__(name), "Expected #{name} to be discarded"
    end
  end
end
