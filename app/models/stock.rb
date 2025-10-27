class Stock < ApplicationRecord
  has_many :allocations, dependent: :destroy
  has_many :portfolios, through: :allocations
  has_many :trades, dependent: :destroy

  validates :name, presence: true
  validates :abbr, presence: true, uniqueness: true

  def current_price
    # We will return a random number to "simulate" it's behavior, but isn't very realistic
    # For known stocks will use values based on price ranges from last 6 months
    if abbr == "AAPL"
      (245..270).to_a.sample.to_f
    elsif abbr == "MSFT"
      (390..540).to_a.sample.to_f
    elsif abbr == "AMZN"
      (185..230).to_a.sample.to_f
    else
      (50..150).to_a.sample.to_f
    end
  end
end
