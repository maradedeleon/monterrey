class Bitacora < ActiveRecord::Base
   belongs_to :usuario

   default_scope :order=>"created_at"

   named_scope :por_usuario, lambda {|id|
      if id.nil? or id.blank?
         {:conditions => "1=1"}
      else
         {:conditions => ["bitacoras.usuario_id = ?", id]}
      end
   }
   named_scope :por_fecha, lambda {|desde, hasta| {:conditions => ["bitacoras.created_at between ? and ?",desde,hasta]}}
end

