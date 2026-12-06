class VenueAvailability
  OPENS_AT = 9
  CLOSES_AT = 19

  def self.date(value)
    return unless value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    Date.iso8601(value)
  rescue Date::Error
    nil
  end

  def initialize(venue_ids, dates, now: Time.current)
    @dates = dates
    @now = now
    @bookings = Booking.blocking(now).overlapping(dates.begin.beginning_of_day, (dates.end + 1).beginning_of_day)
      .where(venue_id: venue_ids).group_by(&:venue_id)
  end

  def slots(venue_id, date)
    bookings = @bookings.fetch(venue_id, [])
    (OPENS_AT...CLOSES_AT).filter_map do |hour|
      starts = Time.zone.local(date.year, date.month, date.day, hour)
      ends = starts + 1.hour
      next if starts <= @now
      # Смежные часы допустимы: граница окончания не занимает следующий час.
      next if bookings.any? { |booking| booking.start_at < ends && booking.end_at > starts }

      [ starts, ends ]
    end
  end

  def calendar(venue_id)
    @dates.each_with_object({}) do |date, days|
      hours = slots(venue_id, date)
      days[date] = hours if hours.any?
    end
  end
end
