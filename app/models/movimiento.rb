class Movimiento < ActiveRecord::Base
   belongs_to :inventario

   def documentor

      (self.documento+" - "+self.poliza_salida).upcase
   end


   def before_save
      self.saldo_unidades=self.inventario.saldo_unidades-self.unidades
      self.saldo_tarimas=self.inventario.saldo_tarimas-self.tarimas
      self.inventario.saldo_unidades=self.saldo_unidades
      self.inventario.saldo_tarimas=self.saldo_tarimas
      self.inventario.save
   end

   def before_destroy
      self.saldo_unidades=self.inventario.saldo_unidades+self.unidades
      self.saldo_tarimas=self.inventario.saldo_tarimas+self.tarimas
      self.inventario.saldo_unidades=self.saldo_unidades
      self.inventario.saldo_tarimas=self.saldo_tarimas
      self.inventario.save
   end

end
