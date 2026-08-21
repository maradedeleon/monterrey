class Usuario < ActiveRecord::Base
   belongs_to :cliente

   attr_accessor :clave_pedida
   validates_presence_of :email
   validates_presence_of :clave_pedida, :on => :create
   #validates_uniqueness_of :email
   validates_length_of :clave_pedida, :minimum => 6, :on => :create
   validates_confirmation_of :clave_pedida, :email, :on => :create

   def initialize(attribs={})
      super(attribs)
      self.visitas = 0 unless self.visitas.present?
      self
   end


   def before_save

      self.clave=clave_pedida.crypt("mp") if clave_pedida.to_s.strip.size>0
   end

   def permiso_hash
      {
         "Administrador" => 0,
         "Creación de Usuarios" => 1,
         "Cliente" => 2,
         "Supervisor" => 3,
         "Gerente" => 4,
         "Supervisor y Reportes" => 5,
         "Gerente y Reporte" => 6
      }
   end

   def permiso_usuario_hash
      {
         "Cliente" => 2
      }
   end

   def permiso_texto
      permiso_hash.index(self.permiso)
   end

end
