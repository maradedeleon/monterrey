class Detalle < ActiveRecord::Base
   belongs_to :inventario

   validates_presence_of  :piloto, :placas_vehiculo, :tipo_transporte, :poliza, :contenedor, :cant_contenedores
   validates_presence_of :inventario_id, :orden_ml

   validates_numericality_of :unidades, :greater_than => 0
   
    validate :warnings_validation
 
  def warnings_validation
      if self.inventario.cliente.catalogo==1
      	producto=Producto.find(self.inventario.producto_id)
      	@decimales=((self.unidades/producto.factor)!=(self.unidades/producto.factor).to_i) rescue false
       errors.add :unidades, "Es una tarima parcial" if (@decimales and self.parciales==0) rescue false
     
    	end
  end

   def validate
   
      orden=Orden.find(:first,:conditions=>["orden = ?",self.orden_ml])
      if orden
         if orden.tipo==0
            errors.add :orden_ml, "Orden Existe para ingresos"
         else
            if orden.impreso==1
               errors.add :orden_ml, "Orden ya Impresa"
            end
         end
      end

   end

   def validate_on_create
	      if self.unidades>self.inventario.saldo_unidades
   	      errors.add :unidades, "Número de unidades incorrecto"
   	   end
   	   if self.tarimas>self.inventario.saldo_tarimas
   	      errors.add :tarimas, "Número de tarimas incorrecto"
   	   end
   end

   def validate_on_update
      if self.unidades>self.unidades_was+self.inventario.saldo_unidades
         errors.add :unidades, "Número de unidades incorrecto"
      end
      if self.tarimas>self.tarimas_was+self.inventario.saldo_tarimas
         errors.add :tarimas, "Número de tarimas incorrecto"
      end
   end


   def initialize(attribs={})
      super(attribs)
      self.fecha = Time.now unless self.fecha.present?
      self.unidades = 0 unless self.unidades.present?
       self.parciales = 0 unless self.parciales.present?
      self.tarimas = 0 unless self.tarimas.present?
      self.metros_cuadrados = 0 unless self.metros_cuadrados.present?
      self
   end

   def after_save
      orde=Orden.find(:first,:conditions=>["orden = ?",self.orden_ml])
      if !orde
         orde=Orden.new
         orde.orden=self.orden_ml
         orde.tuplas=1
         orde.tipo=1
         orde.impreso=0
         orde.cliente_id=self.inventario.cliente_id
         orde.save
      else
         orde.tuplas=orde.tuplas.to_i+1
         orde.save
      end
   end


   def documentor

      (self.orden_ml+" - "+self.poliza).upcase
   end


   def before_update
		 ##	
				cambios=self.changes
				if self.changed?
					bitacora=Bitacora.find(session[:usuario].accion)
					accion="<br/><br/>Usuario: "+(session[:usuario].usu rescue nil).to_s+"<br/> IP: "+bitacora.ip+"<br/><br/> Parámetros: "+bitacora.parametros.gsub(/\n/, '<br/>')+"<br>CAMBIOS "+(cambios.to_json rescue "")
					bitacora.accion=bitacora.accion+" - Cliente("+self.inventario.cliente.nombre+") Poliza("+self.poliza+") Producto("+self.inventario.descripcion.to_s+"["+self.inventario.codigo_producto.to_s+"]) "+cambios.to_json
					bitacora.save
			      #Correo.deliver_notificacion(accion) 
				end
			##

		if self.unidades_changed?
	      self.inventario.saldo_unidades=self.inventario.saldo_unidades+self.unidades_was-self.unidades 
		end
		if self.tarimas_changed?
       self.tarimas=self.tarimas.round(3)
	      self.inventario.saldo_tarimas=self.inventario.saldo_tarimas+self.tarimas_was-self.tarimas
		end
		if self.metros_cuadrados_changed?
	      self.inventario.saldo_metros_cuadrados=self.inventario.saldo_metros_cuadrados.to_f+self.metros_cuadrados_was.to_f-self.metros_cuadrados.to_f
		end
	if self.inventario.saldo_unidades==0 and self.inventario.saldo_tarimas>0
			self.tarimas=self.tarimas+self.inventario.saldo_tarimas
	   	self.inventario.saldo_tarimas=0
		end		
		self.inventario.save
  end

 def before_create
      self.tarimas=self.tarimas.round(3)
      self.inventario.saldo_unidades=self.inventario.saldo_unidades-self.unidades 
      self.inventario.saldo_tarimas=self.inventario.saldo_tarimas-self.tarimas
      self.inventario.saldo_metros_cuadrados=self.inventario.saldo_metros_cuadrados.to_f-self.metros_cuadrados.to_f
		if self.inventario.saldo_unidades==0 and self.inventario.saldo_tarimas>0
			self.tarimas=self.tarimas+self.inventario.saldo_tarimas
	   	self.inventario.saldo_tarimas=0
		end
		
		self.inventario.save
   end

   def before_destroy
      self.inventario.saldo_unidades=self.inventario.saldo_unidades+self.unidades
      self.inventario.saldo_tarimas=self.inventario.saldo_tarimas+self.tarimas
      self.inventario.saldo_metros_cuadrados=self.inventario.saldo_metros_cuadrados.to_f+self.metros_cuadrados.to_f
      self.inventario.save
		orde=Orden.find(:first,:conditions=>["orden = ?",self.orden_ml])
      orde.tuplas=orde.tuplas.to_i-1
		if orde.tuplas<=0
			orde.destroy
		end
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

  def bodega_texto
      bodega_hash.index(self.bodega)
   end

   def self.bodega_texto(bodega)
      self.bodega_hash.index(bodega)
   end

   def self.bodega_hash
      {
      	"Todas" => 2,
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
   def status_texto
      status_hash.index(self.status)
   end

end
