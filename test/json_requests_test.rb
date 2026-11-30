# frozen_string_literal: true
require 'test_helper'
require 'action_dispatch/testing/integration'

module JsonRequestFixtures
  class Article
    include ActiveModel::Model
    include ActiveModel::Serializers::JSON

    attr_accessor :id, :title, :visibility

    validates :title, presence: true

    def attributes
      { 'id' => nil, 'title' => nil, 'visibility' => nil }
    end

    def save
      return false unless valid?

      self.id = '7'
      true
    end

    def persisted?
      id.present?
    end
  end

  class ArticlesController < InheritedResources::Base
    respond_to :json

    private

      def article_params
        params.require(:article).permit(:title)
      end
  end

  ROUTES = ActionDispatch::Routing::RouteSet.new
  ROUTES.draw do
    namespace :json_request_fixtures, path: '' do
      resources :articles, only: [:create, :show]
    end
  end
  ArticlesController.include ROUTES.url_helpers
end

class JsonRequestsTest < ActionDispatch::IntegrationTest
  def app
    JsonRequestFixtures::ROUTES
  end

  def test_create_returns_the_article_with_only_permitted_attributes
    post '/articles', params: { article: { title: 'Test article', visibility: 'internal' } }, as: :json

    assert_response :created
    assert_equal 'http://www.example.com/articles/7', response.location
    assert_equal 'application/json', response.media_type
    assert_equal({ 'id' => '7', 'title' => 'Test article', 'visibility' => nil }, response.parsed_body)
  end

  def test_create_returns_model_errors_when_validation_fails
    post '/articles', params: { article: { title: '' } }, as: :json

    assert_response 422
    assert_nil response.location
    assert_equal({ 'errors' => { 'title' => ["can't be blank"] } }, response.parsed_body)
  end
end
