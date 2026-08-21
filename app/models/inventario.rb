class Inventario < ActiveRecord::Base

	include ApplicationHelper

   belongs_to :cliente
   belongs_to :almacen
   has_many :movimientos
   has_many :detalles
   has_many :ajustes


   attr_accessor :transaccion

   validates_presence_of :piloto, :placas_vehiculo, :tipo_transporte, :poliza	, :cant_contenedores
   validates_presence_of :bodega, :orden_ml, :hora, :almacen_id, :posicion, :division, :tipocobro
   validates_presence_of :unidades
   validate :funtarima
   
   validates_numericality_of :unidades, :greater_than => 0, :on => :create

   named_scope :por_poliza, lambda {|codigo|
      if codigo.nil? or codigo.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["inventarios.poliza like ?",codigo] }
      end
   }

   named_scope :por_lotes, lambda {|codigo|
      if codigo.nil? or codigo.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["inventarios.lotes like ?",codigo] }
      end
   }

   named_scope :por_peso_total, lambda {|codigo|
      if codigo.nil? or codigo.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["inventarios.peso_total = ?",codigo] }
      end
   }


   named_scope :por_descripcion, lambda {|codigo|
      if codigo.nil? or codigo.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["inventarios.descripcion like ?",codigo] }
      end
   }

   named_scope :por_codigo_producto, lambda {|codigo|
      if codigo.nil? or codigo.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["inventarios.codigo_producto like ?",codigo] }
      end
   }

def funtarima
	if self.cliente.catalogo==1
		producto=Producto.find(self.producto_id)
		@decimales=((self.unidades/producto.factor)!=(self.unidades/producto.factor).to_i) rescue false
		 errors.add :unidades, "Es una tarima parcial" if (@decimales and self.parciales==0) rescue false
		 
	end
	return true
end

   def validate_on_create
		
      orden=Orden.find(:first,:conditions=>["orden = ?",self.orden_ml])
      if orden
         if orden.tipo==1
            errors.add :orden_ml, "Orden Existe para salidas"
         else
            if orden.impreso==1
               errors.add :orden_ml, "Orden ya Impresa"
            end
         end
      end
   end


   def initialize(attribs={})
      super(attribs)
      self.ingreso = Date.current unless self.ingreso.present?
      self.unidades = 0 unless self.unidades.present?
      self.tarimas = 0 unless self.tarimas.present?
      self.parciales = 0 unless self.parciales.present?
      self.metros_cuadrados = 0 unless self.metros_cuadrados.present?
      self
   end

   def after_create
      orde=Orden.find(:first,:conditions=>["orden = ?",self.orden_ml])
      if !orde
         orde=Orden.new
         orde.orden=self.orden_ml
         orde.tuplas=1
         orde.tipo=0
         orde.impreso=0
         orde.cliente_id=self.cliente_id
         orde.save
      else
         orde.tuplas=orde.tuplas.to_i+1
         orde.save
      end
   end

   named_scope :con_saldo, :conditions => "inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:codigo_producto


   def self.tarimas
							self.tarimas.round(3)
			end
   
   def self.codigos_unicos
      Inventario.find(:all,:conditions=>"inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:codigo_producto).collect(&:codigo_producto).uniq
   end
   
   def self.lotes_unicos
      Inventario.find(:all,:conditions=>"inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:lotes).collect(&:lotes).uniq
   end

   def self.presentaciones_unicas
      Inventario.find(:all,:conditions=>"inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:presentacion).collect(&:presentacion).uniq
   end


   def self.orden_compra_unicos
      Inventario.find(:all,:conditions=>"inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:orden_compra).collect(&:orden_compra).uniq
   end

   def self.facturas_unicas
      Inventario.find(:all,:conditions=>"inventarios.saldo_tarimas>0 or inventarios.saldo_unidades>0",:order=>:factura).collect(&:factura).uniq
   end
   
   def documentor
      (self.orden_ml+" - "+self.poliza).upcase
   end

	def descripcion_in
		fesp(self.ingreso)+" * "+self.poliza.to_s+" * "+self.descripcion.to_s+" * "+self.presentacion.to_s+" * ("+self.codigo_producto.to_s+") * U: "+self.saldo_unidades.to_s+" * T: "+self.saldo_tarimas.to_s+" * P: "+self.peso_unitario.to_s+" * Cif: "+self.valor_cif.to_s+" * Lot: "+self.lotes.to_s+" * Venci.: "+fesp(self.fecha_vencimiento)+" * PT: "+self.peso_total.to_s
	end

   def contenedores_valor
      self.cant_contenedores ||=0
   end

	def before_update
 ##	
			a=0
			if self.saldo_tarimas_changed? or self.saldo_unidades_changed? or self.saldo_metros_cuadrados_changed?
				a=100
			end
			if self.tarimas_changed?
					self.saldo_tarimas=self.saldo_tarimas.round(3)
     self.tarimas=self.tarimas.round(3)
				self.saldo_tarimas=self.tarimas
				a=a+1
			end
			if self.unidades_changed?
				self.saldo_unidades=self.unidades
				a=a+1
			end
			if self.metros_cuadrados_changed?
				self.saldo_metros_cuadrados=self.metros_cuadrados
				a=a+1
			end
				if self.changed? and a<100
					cambios=self.changes
					bitacora=Bitacora.find(session[:usuario].accion)
					accion="<br/><br/>Usuario: "+(session[:usuario].usu rescue nil).to_s+"<br/> IP: "+bitacora.ip+"<br/><br/> Parámetros: "+bitacora.parametros.gsub(/\n/, '<br/>')+"<br>CAMBIOS "+(cambios.to_json rescue "")
					bitacora.accion=bitacora.accion+" - Cliente("+self.cliente.nombre+") Poliza("+self.poliza+") Producto("+self.descripcion.to_s+"["+self.codigo_producto.to_s+"]) "+cambios.to_json
					bitacora.save
			      #Correo.deliver_notificacion(accion) 
				end
			##
end

   def before_create
					
						self.saldo_tarimas=self.saldo_tarimas.round(3)
     
						self.tarimas=self.tarimas.round(3)
      self.poliza=self.poliza.strip.upcase
   end



   def tipo_transporte_hash
      {
         "Camion" => 0,
         "Furgon" => 1,
         "Cabezal" => 2,
         "Pick-Up" => 3,
         "Contenedor" => 4,
         "Plataforma" => 5,
         "Rastra" => 6,
         "Panel" => 7,
	 "Pancha" => 8,
	 "Dolly" => 9
      }
   end

   def tipo_transporte_texto
      tipo_transporte_hash.index(self.tipo_transporte)
   end

   #def peso_total
   #   self.peso_unitario*self.unidades
   #end


   def bodega_hash
      {
         "Fiscal" => 4,
         "General" => 5,
         "Daños" => 0
      }
   end
   
   def self.tipo_transporte_hash
      {
         "Camion" => 0,
         "Furgon" => 1,
         "Cabezal" => 2,
         "Pick-Up" => 3,
         "Contenedor" => 4,
         "Plataforma" => 5,
         "Rastra" => 6,
         "Panel" => 7
      }
   end

 def self.bodega1_texto(bodega)
      self.bodega1_hash.index(bodega)
   end

   def bodega1_texto
      bodega1_hash.index(self.bodega)
   end

	def bodega1_hash
      {
         
         "General" => 5,
         "Daños" => 0
      }
   end

	def self.bodega1_hash
      {
         
         "Daños" => 0,
         "General" => 5
      }
   end

   def bodega_texto
      bodega_hash.index(self.bodega)
   end

   def self.bodega_texto(bodega)
      self.bodega_hash.index(bodega)
   end

  
   def self.bodega_hash
      {
         "Fiscal" => 4,
         "General" => 5,
         "Daños" => 0
      }
   end

   def status_hash
      {
         "Buen estado" => 1,
         "Mal estado" => 2
      }
   end

   def self.status_hash
      {
         "Buen estado" => 1,
         "Mal estado" => 2
      }
   end

   def status_texto
      status_hash.index(self.status)
   end

   def compuesta
      #self.poliza.to_s.strip+"/"+self.orden_ml.to_s.strip
      return self.orden_ml.to_s.strip if self.poliza.to_s.strip.size < 5
      return self.poliza.to_s.strip if self.poliza.to_s.strip.size >= 5
   end

   def self.productos_unicos
      Inventario.find_by_sql("select distinct descripcion from inventarios order by 1")
   end

   def descripcion_up
      descripcion.strip.upcase
   end


end
