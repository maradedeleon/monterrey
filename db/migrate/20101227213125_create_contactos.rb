class CreateContactos < ActiveRecord::Migration
  def self.up
    create_table :contactos do |t|
      t.integer :cliente_id
      t.string :nombre
      t.string :puesto
      t.string :email
      t.string :telefono

      t.timestamps
    end
  end

  def self.down
    drop_table :contactos
  end
end
