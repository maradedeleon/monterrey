class CreateAlmacenes < ActiveRecord::Migration
  def self.up
    create_table :almacenes do |t|
      t.string :descripcion

      t.timestamps
    end
  end

  def self.down
    drop_table :almacenes
  end
end
