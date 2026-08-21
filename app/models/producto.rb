class Producto < ActiveRecord::Base
  belongs_to :cliente
  
  def validate_on_create
    codigo=Producto.find(:first,:conditions=>["codigo = ? and cliente_id = ?",self.codigo,self.cliente_id])
      if codigo
        errors.add :codigo, "ya fue ingresado"
      end
   end

   def codigoproducto
      (self.codigo+" - "+self.descripcion).upcase
   end
end
