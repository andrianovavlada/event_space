ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors, with: :threads)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    def create_venue(**attributes)
      defaults = {
        city: cities(:sample), venue_type: venue_types(:sample), address: "ул. Тестовая, 1",
        capacity: 20, hourly_rate: 1000, description: "Описание площадки"
      }
      Venue.create!(**defaults.merge(attributes))
    end
  end
end
