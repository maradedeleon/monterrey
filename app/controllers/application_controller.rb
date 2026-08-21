# Filters added to this controller apply to all controllers in the application.
# Likewise, all the methods added will be available for all controllers.

class ApplicationController < ActionController::Base

around_filter :you_dont_have_bloody_clue

   helper :all # include all helpers, all the time
   protect_from_forgery # See ActionController::RequestForgeryProtection for details
   before_filter :bitacora
   # Scrub sensitive parameters from your log
   filter_parameter_logging :password

   def bitacora
		if params[:action]=="destroy" or params[:action]=="update"
      	logger.info "En la bitacora *********************"+$cambios.to_json
		end
		if params[:action]=="destroy" or params[:action]=="update" or params[:action]=="impresion" or params[:action]=="create" or params[:action]=="logon"
	      accion_actual=params[:controller].camelize+","+params[:action]
   	   flash[:ubicacion]=accion_actual
   	   parametros=params.to_yaml.to_s
   	   parametros.gsub!("!map:HashWithIndifferentAccess","")
   	   parametros.gsub!(/authenticity_token: ([a-z]|[A-Z]|[0-9]|=)+/,"")
   	   @bitacora=Bitacora.new
   	   @bitacora.usuario_id=session[:usuario].id rescue nil
	
   	   @bitacora.ip = request.remote_ip
   	   @bitacora.controlador=params[:controller].camelize
   	   @bitacora.accion=params[:action].to_s
   	   @bitacora.elemento=params[:id]
   	   @bitacora.parametros=parametros
   	   @bitacora.save
			if !session[:usuario].nil?
				session[:usuario].accion=@bitacora.id
			end
   	   accion="<br/><br/>Usuario: "+(session[:usuario].usu rescue nil).to_s+"<br/> IP: "+@bitacora.ip+"<br/><br/> Parámetros: "+parametros.gsub(/\n/, '<br/>')+"<br>CAMBIOS "+(session[:usuario].accion.to_json rescue "")
  #    Correo.deliver_notificacion(accion) if params[:action]=="destroy" or params[:action]=="update"
  		end
   end

##
protected

  def you_dont_have_bloody_clue
    klasses = [ActiveRecord::Base, ActiveRecord::Base.class]
    methods = ["session", "cookies", "params", "request"]

    methods.each do |shenanigan|
      oops = instance_variable_get(:"@_#{shenanigan}") 

      klasses.each do |klass|
        klass.send(:define_method, shenanigan, proc { oops })
      end
    end

    yield

    methods.each do |shenanigan|      
      klasses.each do |klass|
        klass.send :remove_method, shenanigan
      end
    end

  end
##

end
