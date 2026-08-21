class CreateBitacoras < ActiveRecord::Migration
  def self.up
    create_table :bitacoras do |t|
      t.integer :usuario_id
      t.string :ip
      t.string :controlador
      t.string :accion
      t.integer :elemento
      t.string :parametros

      t.timestamps
    end
  end

  def self.down
    drop_table :bitacoras
  end
end
