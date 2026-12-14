class VenueEquipment < ApplicationRecord
  self.table_name = "venue_equipment"

  belongs_to :venue
  belongs_to :equipment

  validates :equipment_id, uniqueness: { scope: :venue_id }
end
