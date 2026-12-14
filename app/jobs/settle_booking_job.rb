class SettleBookingJob < ApplicationJob
  def perform(booking_id = nil)
    scope = booking_id ? Booking.where(id: booking_id) : Booking.all
    now = Time.current
    scope.with_status("confirmed").where(end_at: ..now).find_each do |booking|
      booking.transition_to("completed", automatic: true)
    end
  end
end
