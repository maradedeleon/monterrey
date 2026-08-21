class Cliente < ActiveRecord::Base
   has_many :inventarios
   has_many :contactos
   has_many :usuarios
   has_many :productos

   validates_presence_of :nombre, :division


   def nombre_division

      (self.nombre+" - "+self.division).upcase
   end

   def self.nombres_ordenados
      Cliente.all.sort {|a,b| a.nombre.upcase <=> b.nombre.upcase}
   end

   def documentos_actuales
      Inventario.find(:all,:conditions=>["(saldo_unidades>0 or saldo_tarimas>0) and cliente_id=?",self.id]).group_by {|i| i.poliza}
   end

   def documentos_actual
      Inventario.find(:all,:select=>"distinct(poliza)",:conditions=>["(saldo_unidades>0 or saldo_tarimas>0) and cliente_id=?",self.id], :order=>"upper(poliza)")
   end

   def documentos_actualb(bodega)
   
   	if bodega.size>0
	      Inventario.find(:all,:select=>"distinct(poliza)",:conditions=>["(saldo_unidades>0 or saldo_tarimas>0) and cliente_id=? and bodega=?",self.id,bodega], :order=>"upper(poliza)")
	   else
		   Inventario.find(:all,:select=>"distinct(poliza)",:conditions=>["(saldo_unidades>0 or saldo_tarimas>0) and cliente_id=?",self.id], :order=>"upper(poliza)")
	   end
   end

   def codigos_unicos
      self.inventarios.con_saldo.collect(&:codigo_producto).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
   end
   
   def lotes_unicos
      self.inventarios.con_saldo.collect(&:lotes).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
   end

   def presentaciones_unicas
       self.inventarios.con_saldo.collect(&:presentacion).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
    end


   def facturas_unicas
      self.inventarios.con_saldo.collect(&:factura).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
   end

   def orden_compra_unicos
      self.inventarios.con_saldo.collect(&:orden_compra).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
   end
   
    def almacen_unicos
      self.inventarios.con_saldo.collect(&:almacen_id).uniq.sort { |x, y| x.to_s.strip <=> y.to_s.strip }
   end
    
      def fiscal_hash
      {
         "No" => 0,
         "Si" => 1
      }
   end

   def fiscal_texto
      fiscal_hash.index(self.fiscal)
   end
   
      def catalogo_hash
      {
         "No" => 0,
         "Si" => 1
      }
   end

   def catalogo_texto
      catalogo_hash.index(self.catalogo)
   end
   
      def activo_hash
      {
         "No" => 0,
         "Si" => 1
      }
   end

   def activo_texto
      activo_hash.index(self.activo)
   end
   
      def reportes_hash
      {
         "No" => 0,
         "Si" => 1
      }
   end

   def reportes_texto
      reportes_hash.index(self.reportes)
   end
    
end
