class CreateAjustes < ActiveRecord::Migration
  def self.up
    create_table :ajustes do |t|
      t.integer :inventario_id
      t.date :fecha
      t.integer :tarimas

      t.timestamps
    end
  end

  def self.down
    drop_table :ajustes
  end
end
