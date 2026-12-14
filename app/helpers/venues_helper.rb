module VenuesHelper
  def favorite_venue?(venue)
    return false unless logged_in?

    @favorite_venue_ids ||= current_user.favorites.pluck(:venue_id).to_set
    @favorite_venue_ids.include?(venue.id)
  end

  def venue_photo(venue)
    return venue.images.first if venue.images.attached?

    case venue.venue_type.name.downcase
    when "конференц-зал" then "venue-conference.jpg"
    when "переговорная" then "venue-meeting.jpg"
    when "зал для семинаров" then "venue-seminar.jpg"
    when "лекторий" then "venue-lectoriy.jpg"
    when "лофт" then "venue-loft.jpg"
    when "студия" then "venue-studio.jpg"
    when "учебный зал" then "venue-training.jpg"
    else "hero-background.jpg"
    end
  end

  def venue_rating(venue)
    return "Пока нет оценок" if venue.average_rating.nil?

    "#{number_with_precision(venue.average_rating, precision: 2, separator: ',')} из 5"
  end

  def venue_full_address(venue)
    city = venue.city.name
    return venue.address if venue.address.start_with?(city)

    "#{city}, #{venue.address}"
  end

  def venue_capacity(venue)
    venue.capacity ? "До #{venue.capacity} чел." : "Вместимость не указана"
  end

  def venue_hourly_rate(venue)
    return "Уточняется" unless venue.hourly_rate

    number_to_currency(venue.hourly_rate, unit: "₽", format: "%n %u/час", separator: ",", delimiter: " ")
  end

  def venue_time_interval(date, start_at, end_at)
    end_label = end_at.to_date > date ? "24:00" : end_at.strftime("%H:%M")
    "#{start_at.strftime('%H:%M')}–#{end_label}"
  end
end
