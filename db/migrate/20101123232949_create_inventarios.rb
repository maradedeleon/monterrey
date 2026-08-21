class CreateInventarios < ActiveRecord::Migration
  def self.up
    create_table :inventarios do |t|
      t.integer :cliente_id
      t.text :descripcion
      t.string :presentacion
      t.string :no_pedido
      t.string :factura
      t.date :ingreso
      t.string :poliza
      t.string :orden_ml
      t.integer :unidades
      t.integer :tarimas
      t.string :lotes
      t.float :peso_total
      t.text :observ
      t.string :poliza_salida
      t.date :fecha_salida

      t.timestamps
    end
  end

  def self.down
    drop_table :inventarios
  end
end
