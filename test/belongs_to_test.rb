# frozen_string_literal: true
require 'test_helper'

class Article
  extend ActiveModel::Naming
end

class Comment
  extend ActiveModel::Naming
end

class CommentsController < InheritedResources::Base
  belongs_to :article
end

class BelongsToTest < ActionController::TestCase
  tests CommentsController

  def setup
    draw_routes do
      resources :articles do
        resources :comments
      end
    end

    @comments = mock('article comments')
    Article.expects(:find).with('37').returns(mock_article)
    mock_article.expects(:comments).returns(@comments)
  end

  def test_expose_all_comments_as_instance_variable_on_index
    @comments.expects(:scoped).returns([mock_comment])
    get :index, params: { article_id: '37' }

    assert_equal mock_article, assigns(:article)
    assert_equal [mock_comment], assigns(:comments)
  end

  def test_scopes_are_applied_to_the_comments_of_the_article
    scoped_comments = mock('scoped comments')
    scoped_comments.expects(:all).returns([mock_comment])
    @controller.expects(:apply_scopes).with(@comments).returns(scoped_comments)
    get :index, params: { article_id: '37' }

    assert_equal [mock_comment], assigns(:comments)
  end

  def test_expose_the_requested_comment_on_show
    @comments.expects(:find).with('42').returns(mock_comment)
    get :show, params: { id: '42', article_id: '37' }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
  end

  def test_expose_a_new_comment_on_new
    @comments.expects(:build).returns(mock_comment)
    get :new, params: { article_id: '37' }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
  end

  def test_expose_the_requested_comment_on_edit
    @comments.expects(:find).with('42').returns(mock_comment)
    get :edit, params: { id: '42', article_id: '37' }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
  end

  def test_expose_a_newly_create_comment_on_create
    @comments.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_comment(save: true))
    post :create, params: { article_id: '37', comment: {these: 'params'} }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
    assert_redirected_to 'http://test.host/articles/37/comments/42'
  end

  def test_update_the_requested_object_on_update
    @comments.expects(:find).with('42').returns(mock_comment)
    mock_comment.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)
    put :update, params: { id: '42', article_id: '37', comment: {these: 'params'} }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
    assert_redirected_to 'http://test.host/articles/37/comments/42'
  end

  def test_the_requested_comment_is_destroyed_on_destroy
    @comments.expects(:find).with('42').returns(mock_comment)
    mock_comment.expects(:destroy)
    delete :destroy, params: { id: '42', article_id: '37' }

    assert_equal mock_article, assigns(:article)
    assert_equal mock_comment, assigns(:comment)
    assert_redirected_to 'http://test.host/articles/37/comments'
  end

  def helper_methods
    @controller.class._helpers.instance_methods.map {|m| m.to_s }
  end

  def test_helpers
    @comments.expects(:scoped).returns([mock_comment])
    get :index, params: { article_id: '37' }

    assert_includes helper_methods, 'parent?'
    assert @controller.send(:parent?)
    assert_equal mock_article, assigns(:article)
    assert_includes helper_methods, 'parent'
    assert_equal mock_article, @controller.send(:parent)
  end

  protected

    def mock_article(stubs={})
      @mock_article ||= mock_record('37', stubs)
    end

    def mock_comment(stubs={})
      @mock_comment ||= mock_record('42', stubs)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class Reply
  extend ActiveModel::Naming
end

class RepliesController < InheritedResources::Base
  belongs_to :article
  actions :all, except: [:show, :index]
end

class BelongsToWithRedirectsTest < ActionController::TestCase
  tests RepliesController

  def setup
    # The routes for show and index exist: it's the controller not having those
    # actions that sends the redirects to the article.
    draw_routes do
      resources :articles do
        resources :replies
      end
    end

    @replies = mock('article replies')
    Article.expects(:find).with('37').returns(mock_article)
    mock_article.expects(:replies).returns(@replies)
  end

  def test_redirect_to_the_article_on_create_if_show_and_index_undefined
    @replies.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_reply(save: true))
    post :create, params: { article_id: '37', reply: { these: 'params' } }

    assert_redirected_to 'http://test.host/articles/37'
  end

  def test_redirect_to_the_article_on_update_if_show_and_index_undefined
    @replies.expects(:find).with('42').returns(mock_reply(update: true))
    put :update, params: { id: '42', article_id: '37', reply: { these: 'params' } }

    assert_redirected_to 'http://test.host/articles/37'
  end

  def test_redirect_to_the_article_on_destroy_if_show_and_index_undefined
    @replies.expects(:find).with('42').returns(mock_reply)
    mock_reply.expects(:destroy)
    delete :destroy, params: { id: '42', article_id: '37' }

    assert_redirected_to 'http://test.host/articles/37'
  end

  protected

    def mock_article(stubs={})
      @mock_article ||= mock_record('37', stubs)
    end

    def mock_reply(stubs={})
      @mock_reply ||= mock_record('42', stubs)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class ParentLookupTest < ActiveSupport::TestCase
  def test_parent_that_is_already_assigned_is_not_fetched_again
    article = mock
    controller = build_controller('CommentsController') { belongs_to :article }.new
    controller.instance_variable_set(:@article, article)
    Article.expects(:find).never

    assert_same article, controller.send(:parent)
    assert_equal [article], controller.send(:association_chain)
  end

  def test_collection_name_is_the_association_that_a_nested_parent_is_found_through
    article = mock
    author = mock
    controller = build_controller('CommentsController') do
      belongs_to :article
      belongs_to :author, parent_class: Class.new, collection_name: :guest_authors
    end.new
    controller.params = ActionController::Parameters.new(article_id: '37', author_id: '42')

    Article.expects(:find).with('37').returns(article)
    article.expects(:guest_authors).returns(guest_authors = mock)
    guest_authors.expects(:find).with('42').returns(author)

    assert_equal [article, author], controller.send(:association_chain)
  end
end

class SingletonParentTest < ActiveSupport::TestCase
  def test_singleton_parent_is_fetched_from_the_beginning_of_the_chain
    user = mock
    office = mock
    user.expects(:office).returns(office)
    controller = build_reports_controller { define_method(:begin_of_association_chain) { user } }.new

    assert_equal [user, office], controller.send(:association_chain)
    assert_same office, controller.send(:parent)
  end

  # Singleton parents are reached through the object before them; they're never
  # looked up by id, so there's nothing to fetch without a chain.
  def test_singleton_parent_is_nil_without_anything_before_it_in_the_chain
    controller = build_reports_controller.new
    controller.params = ActionController::Parameters.new(office_id: '1')

    assert_empty controller.send(:association_chain)
    assert_nil controller.send(:parent)
  end

  private

    def build_reports_controller(&body)
      build_controller('ReportsController') do
        belongs_to :office, singleton: true, parent_class: Class.new
        class_eval(&body) if body
      end
    end
end
