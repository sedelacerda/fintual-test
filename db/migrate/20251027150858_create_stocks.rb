class CreateStocks < ActiveRecord::Migration[8.0]
  def change
    create_table :stocks do |t|
      t.string :name
      t.string :abbr, null: false, index: { unique: true } # Ensure this is unique

      t.timestamps
    end
  end
end
