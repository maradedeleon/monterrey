class CreateBodegas < ActiveRecord::Migration
  def self.up
    create_table :bodegas do |t|
      t.string :nombre
      t.string :descripcion

      t.timestamps
    end
  end

  def self.down
    drop_table :bodegas
  end
end
