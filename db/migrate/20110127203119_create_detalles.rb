class CreateDetalles < ActiveRecord::Migration
  def self.up
    create_table :detalles do |t|
      t.integer :inventario_id
      t.string :poliza
      t.string :orden_ml
      t.integer :unidades
      t.integer :tarimas
      t.float :peso_unitario
      t.float :peso_total
      t.text :observ
      t.datetime :fecha
      t.string :piloto
      t.string :placas_vehiculo
      t.string :placas_tc
      t.integer :tipo_transporte
      t.string :transaccion
      t.integer :cuadrilla
      t.string :contenedor
      t.integer :cant_contenedores
      t.float :precio_unitario
      t.float :valor_cif
      t.integer :status
      t.string :marchamo_sat

      t.timestamps
    end
  end

  def self.down
    drop_table :detalles
  end
end
