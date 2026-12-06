require "test_helper"

class BookingConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "two PostgreSQL connections cannot reserve the same hour" do
    venue = create_venue(name: "Зал проверки блокировки")
    user_id = users(:one).id
    date = Date.current + 1
    ready = Queue.new
    start = Queue.new

    requests = 2.times.map do
      Thread.new do
        Booking.connection_pool.with_connection do |connection|
          booking = Booking.new(venue: Venue.find(venue.id), user_id: user_id, guest_count: 1)
          ready << connection.raw_connection.backend_pid
          start.pop
          booking.submit_request(date, 10, 11)
        end
      end
    end

    connections = 2.times.map { ready.pop(timeout: 10) }
    2.times { start << true }
    assert_equal 2, connections.uniq.size
    assert_equal 1, requests.map(&:value).count(true)
    assert_equal 1, venue.bookings.count
  ensure
    if requests
      2.times { start << true }
      requests.each(&:join)
    end
    if venue
      Booking.where(venue_id: venue.id).delete_all
      venue.destroy!
    end
  end
end
