class Role < ApplicationRecord
  has_many :users, dependent: :restrict_with_error

  validates :name, :code, presence: true, uniqueness: true
  validates :code, inclusion: { in: %w[client admin] }
end
