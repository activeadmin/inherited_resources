# frozen_string_literal: true
require 'test_helper'

class Post
  include ActiveModel::Model
end

class Journal
  include ActiveModel::Model
end

class PostsController < InheritedResources::Base
  actions :all, except: [:show]
end

class RedirectToIndexWithoutShowTest < ActionController::TestCase
  tests PostsController

  def setup
    draw_routes do
      resources :posts
    end
  end

  def test_redirect_index_url_after_create
    Post.stubs(:new).returns(mock_machine(save: true))

    refute_respond_to @controller, :show
    post :create

    assert_redirected_to 'http://test.host/posts'
  end

  def test_redirect_to_index_url_after_update
    Post.stubs(:find).returns(mock_machine(update: true))

    refute_respond_to @controller, :show
    put :update, params: { id: '42' }

    assert_redirected_to 'http://test.host/posts'
  end

  protected

    def mock_machine(stubs={})
      @mock_machine ||= mock(stubs)
    end
end

# Redirects go to the first of these that has both an action and a route: the
# resource, its collection, the parent, and the root.
class RedirectFallbacksTest < ActionController::TestCase
  def test_redirect_to_the_collection_when_the_resource_has_no_route
    draw_routes do
      resources :posts, only: [:index, :create]
    end
    use_controller { actions :all }
    Post.stubs(:new).returns(mock_record('42', save: true))
    post :create

    assert_redirected_to 'http://test.host/posts'
  end

  def test_redirect_to_the_parent_when_the_collection_has_no_route
    draw_routes do
      resources :journals, :posts
    end
    use_controller { belongs_to :journal }
    Journal.stubs(:find).returns(mock_record('37', posts: stub(build: mock_record('42', save: true))))
    post :create, params: { journal_id: '37' }

    assert_redirected_to 'http://test.host/journals/37'
  end

  def test_redirect_to_the_root_without_a_parent
    draw_routes do
      root to: 'home#index'
      resources :posts
    end
    use_controller { actions :create }
    Post.stubs(:new).returns(mock_record('42', save: true))
    post :create

    assert_redirected_to 'http://test.host/'
  end

  def test_redirect_to_the_root_when_the_parent_has_no_route
    draw_routes do
      root to: 'home#index'
      resources :posts
    end
    use_controller do
      belongs_to :journal
      actions :create
    end
    Journal.stubs(:find).returns(mock_record('37', posts: stub(build: mock_record('42', save: true))))
    post :create, params: { journal_id: '37' }

    assert_redirected_to 'http://test.host/'
  end

  # That's what responders do on their own when no location is given.
  def test_redirect_to_the_resource_within_its_parent_when_nothing_else_has_a_route
    draw_routes do
      resources :journals, only: [] do
        resources :posts
      end
    end
    use_controller do
      belongs_to :journal
      actions :create
    end
    created_post = mock_record('42', { save: true }, Post)
    Journal.stubs(:find).returns(mock_record('37', { posts: stub(build: created_post) }, Journal))
    post :create, params: { journal_id: '37' }

    assert_redirected_to 'http://test.host/journals/37/posts/42'
  end

  private

    def use_controller(&body)
      @controller = build_controller('PostsController', &body).new
      @controller.extend(@routes.url_helpers)
    end
end
