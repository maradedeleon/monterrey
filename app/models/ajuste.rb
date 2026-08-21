class Ajuste < ActiveRecord::Base
   belongs_to :inventario
   validates_presence_of :tarimas

   def before_save
      self.inventario.saldo_tarimas=self.inventario.saldo_tarimas+self.tarimas
      self.inventario.save
   end

   def before_destroy
      self.inventario.saldo_tarimas=self.inventario.saldo_tarimas-self.tarimas
      self.inventario.save
   end
end
