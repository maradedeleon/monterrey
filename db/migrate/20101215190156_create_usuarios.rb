class CreateUsuarios < ActiveRecord::Migration
  def self.up
    create_table :usuarios do |t|
      t.string :email
      t.string :clave
      t.integer :permiso

      t.timestamps
    end
  end

  def self.down
    drop_table :usuarios
  end
end
