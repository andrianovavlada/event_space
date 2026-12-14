class Venue < ApplicationRecord
  MAX_PRICE = BigDecimal("9999999999.99")

  belongs_to :city
  belongs_to :venue_type
  has_many :venue_equipment_entries, class_name: "VenueEquipment", dependent: :destroy
  has_many :equipment_items, through: :venue_equipment_entries, source: :equipment
  has_many :reviews, dependent: :restrict_with_error
  has_many :bookings, dependent: :restrict_with_error
  has_many :favorites, dependent: :destroy
  has_many_attached :images

  scope :published, -> { where(is_active: true) }
  scope :with_review_rating, -> {
    select("venues.*", "(SELECT AVG(reviews.rating) FROM reviews WHERE reviews.venue_id = venues.id) AS average_rating")
  }

  validates :name, :address, :description, presence: true
  validates :capacity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 2_147_483_647 }
  validates :hourly_rate, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: MAX_PRICE }

  # При равном среднем балле выше площадка с большим числом отзывов.
  def self.ranked_by_reviews
    joins(:reviews)
      .select("venues.*", "AVG(reviews.rating) AS average_rating", "COUNT(reviews.id) AS review_count")
      .group("venues.id")
      .order("average_rating DESC", "review_count DESC", :name, :id)
  end

  # Для поиска по дате достаточно хотя бы одного свободного интервала.
  def self.available_on(date)
    ids = published.pluck(:id)
    availability = VenueAvailability.new(ids, date..date)
    where(id: ids.select { |id| availability.slots(id, date).any? })
  end

  # Загружаем занятые интервалы на весь календарь двумя запросами.
  def available_calendar(first_day, last_day)
    return {} unless is_active?

    VenueAvailability.new(id, first_day..last_day).calendar(id)
  end
end
