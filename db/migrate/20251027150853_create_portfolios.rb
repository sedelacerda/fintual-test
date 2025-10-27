class CreatePortfolios < ActiveRecord::Migration[8.0]
  def change
    create_table :portfolios do |t|
      t.string :name
      t.decimal :cash, default: 0, null: false

      t.timestamps
    end
  end
end
