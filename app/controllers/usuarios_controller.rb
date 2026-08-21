class UsuariosController < ApplicationController

   # GET /usuarios
   # GET /usuarios.xml
   def login
      session[:usuario]=nil
      render 'login', :layout => 'simple'
   end

   def logon
      if !session[:usuario].permiso.nil?
		   @usuario = Usuario.find(session[:usuario][:id])
#         @usuario=session[:usuario]
         @usuario.sesion_ant=@usuario.sesion_act
         @usuario.sesion_act=Time.current
         @usuario.visitas=@usuario.visitas+1
         @usuario.save
         render :action=> 'logon'
      else
         render :action=> 'login', :layout=> 'simple'
      end
   end

   def index

      if session[:usuario].permiso!=1
         @usuarios = Usuario.find(:all,:order=>"usu")
      else
         @usuarios = Usuario.find(:all,:conditions=>["permiso = 2"])
      end

      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @usuarios }
      end
   end

   # GET /usuarios/1
   # GET /usuarios/1.xml
   def show
      @usuario = Usuario.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @usuario }
      end
   end

   # GET /usuarios/new
   # GET /usuarios/new.xml
   def new
      @usuario = Usuario.new

      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @usuario }
      end
   end

   # GET /usuarios/1/edit
   def edit
      @usuario = Usuario.find(params[:id])
   end

   def editusu
      respond_to do |format|
         format.html { redirect_to(:controller=>"usuarios", :action=>"edit", :id=>session[:usuario].id) }
      end

   end

   # POST /usuarios
   # POST /usuarios.xml
   def create
      @usuario = Usuario.new(params[:usuario])

      respond_to do |format|
         if @usuario.save
            format.html { redirect_to(usuarios_path, :notice => 'Usuario fue creado correctamente.') }
            #    format.html { redirect_to(@usuario, :notice => 'Usuario was successfully created.') }
            format.xml  { render :xml => @usuario, :status => :created, :location => @usuario }
         else
            format.html { render :action => "new" }
            format.xml  { render :xml => @usuario.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /usuarios/1
   # PUT /usuarios/1.xml
   def update
      @usuario = Usuario.find(params[:id])

      respond_to do |format|
         if @usuario.update_attributes(params[:usuario])

            if (session[:usuario].permiso==2 or session[:usuario].permiso==4)

               format.html { redirect_to(:controller=>"usuarios", :action=>"logon") }

            else
               format.html { redirect_to(usuarios_path, :notice => 'Usuario fue creado correctamente.') }
            end
            #    format.html { redirect_to(@usuario, :notice => 'Usuario was successfully updated.') }
            format.xml  { head :ok }
         else
            format.html { render :action => "edit" }
            format.xml  { render :xml => @usuario.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /usuarios/1
   # DELETE /usuarios/1.xml
   def destroy
      @usuario = Usuario.find(params[:id])
      @usuario.destroy

      respond_to do |format|
         format.html { redirect_to(usuarios_url) }
         format.xml  { head :ok }
      end
   end

   def verificar_clave
      usu=params[:login].to_s.strip
      pas=params[:password].to_s.strip
      usuario=Usuario.find_by_usu(usu)
      if usuario and pas.crypt("mp")==usuario.clave
         session[:usuario]=usuario
        if usuario.permiso==6
            session[:usuario][:permiso]=4
            session[:usuario][:informe]=3
        else
            session[:usuario][:informe]=0
         end

         redirect_to :action=> 'logon'
      else
         session[:usuario]=nil
         redirect_to :action=> 'login'
      end


   end
end

