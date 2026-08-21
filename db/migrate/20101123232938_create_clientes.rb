class CreateClientes < ActiveRecord::Migration
  def self.up
    create_table :clientes do |t|
      t.string :nombre
      t.string :direccion
      t.string :email
      t.string :contacto
      t.string :telefono
      t.integer :vendedor_id

      t.timestamps
    end
  end

  def self.down
    drop_table :clientes
  end
end
