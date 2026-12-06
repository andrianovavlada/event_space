class Booking < ApplicationRecord
  ADMIN_COMMENT_LIMIT = 2000

  belongs_to :user
  belongs_to :venue
  belongs_to :booking_status, default: -> { BookingStatus.find_by!(code: "pending") }
  has_one :review

  scope :with_status, ->(*codes) { joins(:booking_status).where(booking_statuses: { code: codes }) }
  # Просроченная заявка на рассмотрении освобождает время без смены статуса.
  scope :blocking, ->(now = Time.current) {
    with_status("confirmed").or(with_status("pending").where("bookings.start_at > ?", now))
  }
  scope :overlapping, ->(start_at, end_at) { where("start_at < ? AND end_at > ?", end_at, start_at) }

  validates :start_at, :end_at, presence: true
  validates :end_at, comparison: { greater_than: :start_at }, if: -> { start_at && end_at }

  # Для исторических записей число участников и сумма могли не сохраняться.
  validates :guest_count, :total_price, presence: true, on: :create
  validates :guest_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :total_price, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :total_price, numericality: { less_than_or_equal_to: Venue::MAX_PRICE,
    message: "Итоговая стоимость слишком велика. Выберите меньше часов." }, allow_nil: true
  validates :event_name, length: { maximum: 120 }, allow_blank: true
  validates :comment, length: { maximum: 2000 }, allow_blank: true
  validates :admin_comment, length: { maximum: ADMIN_COMMENT_LIMIT }, allow_nil: true
  validate :guests_fit_venue, on: :create

  def completed?
    booking_status&.code == "completed"
  end

  def reviewable?
    completed? && end_at && end_at <= Time.current
  end

  def cancellable?
    %w[pending confirmed].include?(booking_status.code) && start_at.future?
  end

  def rejectable?
    booking_status.code == "pending" || (booking_status.code == "confirmed" && start_at.future?)
  end

  def submit_request(date, start_hour, end_hour)
    # Все заявки площадки проверяются и сохраняются под одной блокировкой.
    venue.with_lock do
      unless venue.is_active? && date && start_hour && end_hour &&
          start_hour.between?(VenueAvailability::OPENS_AT, VenueAvailability::CLOSES_AT - 1) &&
          end_hour.between?(start_hour + 1, VenueAvailability::CLOSES_AT)
        errors.add(:base, "Выберите последовательные часы с 09:00 до 19:00.")
        return false
      end

      slots = VenueAvailability.new(venue_id, date..date).slots(venue_id, date)
      free_hours = slots.map { |starts, _| starts.hour }
      unless (start_hour...end_hour).all? { |hour| free_hours.include?(hour) }
        errors.add(:base, :unavailable, message: "Доступность изменилась. Выберите свободные часы.")
        return false
      end

      self.start_at = Time.zone.local(date.year, date.month, date.day, start_hour)
      self.end_at = Time.zone.local(date.year, date.month, date.day, end_hour)
      # Фиксируем цену заявки на момент создания, чтобы сохранить историю.
      self.total_price = venue.hourly_rate * (end_hour - start_hour)
      self.booking_status = BookingStatus.find_by!(code: "pending")
      save
    end
  end

  def transition_to(code, automatic: false, admin_comment: nil)
    venue.with_lock do
      reload
      current = booking_status.code
      now = Time.current
      allowed = case code
      when "confirmed" then current == "pending" && start_at > now
      when "rejected" then !automatic && rejectable?
      when "cancelled" then cancellable?
      when "completed" then automatic && current == "confirmed" && end_at <= now
      end
      return false unless allowed

      self.admin_comment = admin_comment if code == "rejected" && admin_comment
      update!(booking_status: BookingStatus.find_by!(code: code))
    end
  end

  private

  def guests_fit_venue
    return unless guest_count && venue&.capacity && guest_count > venue.capacity

    errors.add(:guest_count, "превышает вместимость площадки")
  end
end
