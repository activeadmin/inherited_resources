# frozen_string_literal: true
source 'https://rubygems.org', cooldown: 5

gemspec path: '.'

group :development do
  gem 'rails', '~> 8.1.0'

  gem 'mocha'
  gem 'minitest'
  gem 'rails-controller-testing'
  gem 'simplecov', '~> 1.3.0', require: false # TODO: remove version lock on dropping Ruby < 3.3 compatibility
  gem 'simplecov-cobertura'
end

group :rubocop do
  gem 'rubocop'
  gem 'rubocop-minitest'
  gem 'rubocop-packaging'
  gem 'rubocop-performance'
end
