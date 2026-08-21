class CreateInventarios < ActiveRecord::Migration
  def self.up
    create_table :inventarios do |t|
      t.integer :clinte_id
      t.text :descripcion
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
      t.string :posicion
      t.date :fecha_vencimiento
      t.integer :bodega_id
      t.integer :saldo_unidades
      t.integer :saldo_tarimas
      t.date :fecha_saldo
      t.integer :danos

      t.timestamps
    end
  end

  def self.down
    drop_table :inventarios
  end
end
