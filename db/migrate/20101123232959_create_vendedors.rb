class CreateVendedors < ActiveRecord::Migration
  def self.up
    create_table :vendedors do |t|
      t.string :nombre
      t.string :telefono
      t.string :email

      t.timestamps
    end
  end

  def self.down
    drop_table :vendedors
  end
end
