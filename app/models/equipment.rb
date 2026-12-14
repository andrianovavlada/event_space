class Equipment < ApplicationRecord
  self.table_name = "equipment"

  has_many :venue_equipment_entries, class_name: "VenueEquipment", dependent: :restrict_with_error
  has_many :venues, through: :venue_equipment_entries

  validates :name, presence: true, uniqueness: true
end
