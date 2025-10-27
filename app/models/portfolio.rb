class Portfolio < ApplicationRecord
  has_many :allocations, dependent: :destroy
  has_many :stocks, through: :allocations
  has_many :trades, dependent: :destroy

  validates :name, presence: true
  validates :cash, numericality: { greater_than_or_equal_to: 0 }

  # IMPORTANT: Cash is the liquid part of the portfolio
  # IMPORTANT: We will assume that when we rebalance the portfolio, we do it at current prices and the target to invest is the current stocks value + cash
  
  # Returns a hash with stock_id as key and current balance (units) as value
  def current_balance
    trades.group(:stock_id).sum(
      Arel.sql("CASE WHEN trade_type = 'buy' THEN quantity ELSE -quantity END")
    )
  end

  # Returns the current balance (units) for a specific stock
  def stock_balance(stock)
    current_balance[stock.id]
  end

  # Returns the current investment value (cash value of all stocks based on current prices)
  def current_investment_value
    current_balance.sum do |stock_id, quantity|
      stock = Stock.find(stock_id)
      quantity * stock.current_price
    end
  end

  # Returns total portfolio value (cash + investment value)
  def portfolio_value
    cash + current_investment_value
  end

  def print_current_status
    civ = current_investment_value
    pv = portfolio_value
    stocks_msgs = []
    stocks.each do |stock|
      qty = stock_balance(stock) || 0
      price = stock.current_price
      total_value = qty * price
      stocks_msgs << "##     #{stock.abbr}: #{qty} units"
    end
    puts "## Portfolio #{name} current status:"
    puts "##   Cash: $#{cash}"
    puts "##   Investment Value: $#{civ}"
    puts "##   Total Portfolio Value: $#{pv}"
    stocks_msgs.each { |msg| puts msg }
    nil
  end

  # Returns a hash with the target balance (units) for each stock based on allocations
  def target_balance
    allocs = allocations.includes(:stock).to_a
    return {} if allocs.empty?
    raise "Allocations target weights do not sum to 1.0" unless allocs.sum { |a| a.target_weight }.round(6) == 1.0

    total_value = portfolio_value # Total value to distribute = cash + current_investment_value

    # Build entries with ideal shares (as if they could be fractional), floor shares and remainder
    entries = allocs.map do |a|
      price = a.stock.current_price
      ideal_shares = a.target_weight * (total_value / price)
      floor_shares = ideal_shares.floor
      remainder = ideal_shares - floor_shares

      {
        stock:    a.stock,
        stock_id: a.stock.id,
        price:    price,
        ideal:    ideal_shares,
        qty:      floor_shares,
        remainder: remainder
      }
    end.compact

    return {} if entries.empty?

    # Available budget after initial flooring
    spent  = entries.sum { |e| e[:qty] * e[:price] }
    budget = total_value - spent

    # Incremental buying with remainders while budget allows
    min_price = entries.map { |e| e[:price] }.min

    while budget >= min_price
      # Order by highest remainder, try to buy the first one that fits
      bought = false
      
      entries.sort_by! { |e| -e[:remainder] }
      entries.each do |e|
        next if e[:price] > budget
        e[:qty] += 1
        budget  -= e[:price]
        # New remainder = ideal - current_qty
        e[:remainder] = e[:ideal] - e[:qty]
        bought = true
        break
      end
      break unless bought
    end

    # Return hash stock_id => { price:, qty: }
    entries.map { |e| [e[:stock_id], { price: e[:price], qty: e[:qty].to_i }] }.to_h
  end
  
  # Determines the trades (sells/buys) needed to rebalance the portfolio according to allocations
  def rebalance
    tb = target_balance
    return {} if tb.empty?

    cb = current_balance

    # trades_to_execute: [{stock_id: , stock_abbr:, trade_type:, units:}] }]
    trades_to_execute = []

    stocks = Stock.where(id: tb.keys)

    tb.each do |stock_id, info|
      current_units = cb[stock_id] || 0
      diff = info[:qty] - current_units
      next if diff == 0

      stock = stocks.find { |s| s.id == stock_id } # Avoid N+1 query
      trades_to_execute << {
        stock_id: stock.id,
        stock_abbr: stock.abbr,
        trade_type: diff > 0 ? 'buy' : 'sell',
        units: diff.abs,
        price: info[:price] # Uses the price calculated in target_balance
      }
    end

    # Sell first, then buy, otherwise cash might be insufficient
    trades_to_execute = trades_to_execute.sort_by { |t| [t[:trade_type] == 'sell' ? 0 : 1, t[:stock_abbr]] }

    trades_to_execute.each { |t| puts "Portfolio #{name}: Need to #{t[:trade_type]} #{t[:units]} units of #{t[:stock_abbr]} at $#{t[:price]} each" }
    trades_to_execute
  end

  # Executes the necessary trades to rebalance the portfolio according to allocations
  def rebalance!
    trades_to_execute = rebalance
    return if trades_to_execute.empty?

    new_trades = []
    stocks = Stock.where(id: trades_to_execute.map { |t| t[:stock_id] })

    trades_to_execute.each do |t|
      stock = stocks.find { |s| s.id == t[:stock_id] } # Avoid N+1 query

      new_trades << Trade.new(
        portfolio: self,
        stock: stock,
        quantity: t[:units],
        price: t[:price],
        trade_type: t[:trade_type]
      )

      # Update cash
      total_trade_value = t[:units] * t[:price]

      if t[:trade_type] == 'buy'
        self.cash -= total_trade_value
      else
        self.cash += total_trade_value
      end
      puts "## #{t[:trade_type] == 'buy' ? 'Buying' : 'Selling'} #{t[:units]} of #{stock.abbr} at $#{t[:price]} each --> New cash balance: #{self.cash}"
    end
    
    # Ensure portfolio cash is updated after saving trades
    ActiveRecord::Base.transaction do
      new_trades.each { |trade| trade.save! }
      save!
      puts "## [OK] Portfolio #{name} rebalanced successfully."
      print_current_status
    rescue => e
      puts "#### [ERROR] rebalancing portfolio #{name}: #{e.message}"
    end
  end
end
