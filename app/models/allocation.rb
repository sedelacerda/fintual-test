class Allocation < ApplicationRecord
  belongs_to :portfolio
  belongs_to :stock
  
  validates :target_weight, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 1 }
end
