≈class CreateMovimientos < ActiveRecord::Migration
  def self.up
    create_table :movimientos do |t|
      t.date :fecha
      t.integer :inventario_id
      t.integer :unidades
      t.integer :saldo_unidades
      t.integer :tarimas
      t.integer :saldo_tarimas
      t.string :documento

      t.timestamps
    end
  end

  def self.down
    drop_table :movimientos
  end
end
