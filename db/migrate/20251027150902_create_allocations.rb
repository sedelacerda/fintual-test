class CreateAllocations < ActiveRecord::Migration[8.0]
  def change
    create_table :allocations do |t|
      t.references :portfolio, null: false, foreign_key: true
      t.references :stock, null: false, foreign_key: true
      t.decimal :target_weight, null: false, default: 0

      t.timestamps
    end
    # Ensure a portfolio cannot have multiple allocations for the same stock and speed up lookups
    add_index :allocations, [:portfolio_id, :stock_id], unique: true
  end
end
