# This file is copied to spec/ when you run 'rails generate rspec:install'
require 'spec_helper'
ENV['RAILS_ENV'] ||= 'test'
require_relative '../config/environment'

abort("The Rails environment is running in production mode!") if Rails.env.production?

require 'rspec/rails'
require "webmock/rspec"
WebMock.disable_net_connect!(allow_localhost: true)

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end
Rails.logger = Logger.new($stdout)
Rails.logger.level = Logger::INFO

RSpec.configure do |config|

  config.fixture_paths = [
    Rails.root.join('spec/fixtures')
  ]
 config.before(:each) do
  ENV["PROVIDER_BASE_URL"] = "https://provider.example.com"
  ENV["PUBLIC_HOST"] = "our-app.test"
  ENV["PUBLIC_SCHEME"] = "http"
end

  config.use_transactional_fixtures = true
  config.filter_rails_from_backtrace!
end
