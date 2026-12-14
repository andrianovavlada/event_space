class VenueType < ApplicationRecord
  has_many :venues, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
end
