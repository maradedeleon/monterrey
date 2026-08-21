class Bodega < ActiveRecord::Base
   has_many :inventarios
   validates_presence_of :nombre, :descripcion
end
