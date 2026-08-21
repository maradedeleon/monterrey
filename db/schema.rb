# This file is auto-generated from the current state of the database. Instead of editing this file, 
# please use the migrations feature of Active Record to incrementally modify your database, and
# then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your database schema. If you need
# to create the application database on another system, you should be using db:schema:load, not running
# all the migrations from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended to check this file into your version control system.

ActiveRecord::Schema.define(:version => 20110610022950) do

  create_table "ajustes", :force => true do |t|
    t.integer  "inventario_id"
    t.date     "fecha"
    t.integer  "tarimas"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "almacenes", :force => true do |t|
    t.string   "descripcion"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "nombre",      :limit => nil
  end

  create_table "clientes", :force => true do |t|
    t.string   "nombre"
    t.string   "direccion"
    t.string   "email"
    t.string   "contacto"
    t.string   "telefono"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "division",   :limit => nil
  end

  create_table "contactos", :force => true do |t|
    t.integer "cliente_id"
    t.string  "nombre"
    t.string  "puesto"
    t.string  "email"
    t.string  "telefono"
  end

  create_table "detalles", :force => true do |t|
    t.integer  "inventario_id"
    t.string   "poliza"
    t.string   "orden_ml"
    t.integer  "unidades"
    t.integer  "tarimas"
    t.float    "peso_unitario"
    t.float    "peso_total"
    t.text     "observ"
    t.datetime "fecha"
    t.string   "piloto"
    t.string   "placas_vehiculo"
    t.string   "placas_tc"
    t.integer  "tipo_transporte"
    t.string   "transaccion"
    t.integer  "cuadrilla"
    t.string   "contenedor"
    t.integer  "cant_contenedores"
    t.float    "precio_unitario"
    t.float    "valor_cif"
    t.integer  "status"
    t.string   "marchamo_sat"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.float    "metros_cuadrados"
  end

  create_table "inventarios", :force => true do |t|
    t.integer  "cliente_id"
    t.text     "descripcion"
    t.string   "no_pedido"
    t.string   "factura"
    t.date     "ingreso"
    t.string   "poliza"
    t.string   "orden_ml"
    t.integer  "unidades"
    t.integer  "tarimas"
    t.string   "lotes"
    t.float    "peso_total"
    t.text     "observ"
    t.string   "poliza_salida"
    t.date     "fecha_salida"
    t.string   "posicion"
    t.date     "fecha_vencimiento"
    t.integer  "bodega"
    t.integer  "saldo_unidades"
    t.integer  "saldo_tarimas"
    t.date     "fecha_saldo"
    t.string   "danos"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "piloto",                 :limit => nil
    t.string   "placas_vehiculo",        :limit => nil
    t.string   "placas_tc",              :limit => nil
    t.decimal  "tipo_transporte"
    t.string   "transaccion",            :limit => nil
    t.string   "registro",               :limit => nil
    t.decimal  "cuadrilla"
    t.time     "hora"
    t.string   "contenedor",             :limit => nil
    t.integer  "cant_contenedores"
    t.string   "presentacion",           :limit => nil
    t.float    "precio_unitario"
    t.float    "valor_cif"
    t.string   "codigo_producto",        :limit => nil
    t.decimal  "status"
    t.string   "calibre",                :limit => nil
    t.string   "espesor",                :limit => nil
    t.string   "dureza",                 :limit => nil
    t.string   "no_serie",               :limit => nil
    t.string   "no_modelo",              :limit => nil
    t.float    "metros_cuadrados"
    t.float    "peso_unitario"
    t.integer  "entrada_id"
    t.string   "marchamo_sat",           :limit => nil
    t.string   "vision",                 :limit => nil
    t.string   "division",               :limit => nil
    t.string   "tipocobro"
    t.integer  "almacen_id"
    t.float    "saldo_metros_cuadrados"
  end

  create_table "movimientos", :force => true do |t|
    t.string   "poliza_salida"
    t.date     "fecha"
    t.integer  "inventario_id"
    t.integer  "unidades"
    t.integer  "saldo_unidades"
    t.integer  "tarimas"
    t.integer  "saldo_tarimas"
    t.string   "documento"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.float    "peso_total"
    t.float    "valor_cif"
  end

  create_table "ordenes", :force => true do |t|
    t.integer "orden"
    t.integer "tuplas"
    t.integer "tipo"
    t.integer "impreso"
    t.integer "cliente_id"
  end

  create_table "usuarios", :force => true do |t|
    t.string   "email"
    t.string   "clave"
    t.integer  "permiso"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "usu",        :limit => nil
    t.integer  "cliente_id"
    t.datetime "sesion_ant"
    t.datetime "sesion_act"
    t.integer  "visitas"
  end

end
