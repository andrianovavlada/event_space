# Отзыв пользователя о площадке с оценкой от 1 до 5.
class Review < ApplicationRecord
  belongs_to :venue
  belongs_to :user
  belongs_to :booking

  validates :body, presence: true, length: { maximum: 2000 }
  validates :rating, numericality: { only_integer: true, in: 1..5, message: "Выберите оценку от 1 до 5." }
  validates :booking_id, uniqueness: true
  validate :matches_completed_booking, if: :booking

  private

  def matches_completed_booking
    return if booking.reviewable? &&
      booking.user_id == user_id && booking.venue_id == venue_id

    errors.add(:booking, "должно быть завершено и принадлежать автору отзыва и этой площадке")
  end
end
