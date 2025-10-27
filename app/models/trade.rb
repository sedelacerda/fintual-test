class Trade < ApplicationRecord
  belongs_to :portfolio
  belongs_to :stock
  
  enum :trade_type, { buy: 'buy', sell: 'sell' }

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :price, numericality: { greater_than: 0 }
  validates :trade_type, presence: true, inclusion: { in: trade_types.keys }
end
