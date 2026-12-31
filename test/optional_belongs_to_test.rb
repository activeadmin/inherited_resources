# frozen_string_literal: true
require 'test_helper'

class Brand
end

class Category
  include ActiveModel::Model
end

class Product
  include ActiveModel::Model
end

class ProductsController < InheritedResources::Base
  belongs_to :brand, :category, polymorphic: true, optional: true
end

class OptionalTest < ActionController::TestCase
  tests ProductsController

  def setup
    draw_routes do
      resources :products
      resources :categories do
        resources :products
      end
    end
  end

  def test_expose_all_products_as_instance_variable_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:scoped).returns([mock_product])
    get :index, params: { category_id: '37' }

    assert_equal mock_category, assigns(:category)
    assert_equal [mock_product], assigns(:products)
  end

  def test_expose_all_products_as_instance_variable_without_category
    Product.expects(:scoped).returns([mock_product])
    get :index

    assert_nil assigns(:category)
    assert_equal [mock_product], assigns(:products)
  end

  def test_expose_the_requested_product_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:find).with('42').returns(mock_product)
    get :show, params: { id: '42', category_id: '37' }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_the_requested_product_without_category
    Product.expects(:find).with('42').returns(mock_product)
    get :show, params: { id: '42' }

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_a_new_product_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:build).returns(mock_product)
    get :new, params: { category_id: '37' }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_a_new_product_without_category
    Product.expects(:new).returns(mock_product)
    get :new

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_the_requested_product_for_edition_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:find).with('42').returns(mock_product)
    get :edit, params: { id: '42', category_id: '37' }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_the_requested_product_for_edition_without_category
    Product.expects(:find).with('42').returns(mock_product)
    get :edit, params: { id: '42' }

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
  end

  def test_expose_a_newly_create_product_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:build).with(build_parameters({'these' => 'params'})).returns(mock_product(save: true))
    post :create, params: { category_id: '37', product: {these: 'params'} }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/categories/37/products/42'
  end

  def test_expose_a_newly_create_product_without_category
    Product.expects(:new).with(build_parameters({'these' => 'params'})).returns(mock_product(save: true))
    post :create, params: { product: {these: 'params'} }

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/products/42'
  end

  def test_update_the_requested_object_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:find).with('42').returns(mock_product)
    mock_product.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)

    put :update, params: { id: '42', category_id: '37', product: {these: 'params'} }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/categories/37/products/42'
  end

  def test_update_the_requested_object_without_category
    Product.expects(:find).with('42').returns(mock_product)
    mock_product.expects(:update).with(build_parameters({'these' => 'params'})).returns(true)

    put :update, params: { id: '42', product: {these: 'params'} }

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/products/42'
  end

  def test_the_requested_product_is_destroyed_with_category
    Category.expects(:find).with('37').returns(mock_category)
    mock_category.expects(:products).returns(category_products)
    category_products.expects(:find).with('42').returns(mock_product)
    mock_product.expects(:destroy).returns(true)

    delete :destroy, params: { id: '42', category_id: '37' }

    assert_equal mock_category, assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/categories/37/products'
  end

  def test_the_requested_product_is_destroyed_without_category
    Product.expects(:find).with('42').returns(mock_product)
    mock_product.expects(:destroy).returns(true)

    delete :destroy, params: { id: '42' }

    assert_nil assigns(:category)
    assert_equal mock_product, assigns(:product)
    assert_redirected_to 'http://test.host/products'
  end

  def test_polymorphic_helpers
    Product.expects(:scoped).returns([mock_product])
    get :index

    refute @controller.send(:parent?)
    assert_nil assigns(:parent_type)
    assert_nil @controller.send(:parent_type)
    assert_nil @controller.send(:parent_class)
    assert_nil assigns(:category)
    assert_nil @controller.send(:parent)
  end

  protected

    def category_products
      @category_products ||= mock('category products')
    end

    def mock_category(stubs={})
      @mock_category ||= mock_record('37', stubs, Category)
    end

    def mock_product(stubs={})
      @mock_product ||= mock_record('42', stubs, Product)
    end

    def build_parameters(hash)
      ActionController::Parameters.new(hash)
    end
end

class OptionalParentAfterRegularParentTest < ActiveSupport::TestCase
  def test_builds_through_the_regular_parent_when_the_optional_one_is_missing
    company_class = Class.new
    controller = build_controller('ProductsController') do
      belongs_to :company, parent_class: company_class
      optional_belongs_to :category
    end.new
    controller.params = ActionController::Parameters.new(company_id: '1')

    product = mock
    company_class.expects(:find).with('1').returns(company = mock)
    company.expects(:products).returns(products = mock)
    products.expects(:build).returns(product)

    assert controller.send(:parent?)
    assert_nil controller.send(:parent_type)
    assert_same product, controller.send(:build_resource)
  end
end
