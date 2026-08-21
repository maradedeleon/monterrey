class Vendedor < ActiveRecord::Base
   has_many :clientes

   validates_presence_of :nombre, :telefono, :email

   def nombre_completo
      nombre+" "+email
   end

end
