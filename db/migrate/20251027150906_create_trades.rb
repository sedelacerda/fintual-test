class CreateTrades < ActiveRecord::Migration[8.0]
  def change
    create_table :trades do |t|
      t.references :portfolio, null: false, foreign_key: true
      t.references :stock, null: false, foreign_key: true
      t.integer :quantity, null: false, default: 0
      t.decimal :price, null: false, precision: 10, scale: 2
      t.string :trade_type, null: false

      t.timestamps
    end
  end
end
