class BookingStatus < ApplicationRecord
  has_many :bookings, dependent: :restrict_with_error

  validates :name, :code, presence: true, uniqueness: true
end
