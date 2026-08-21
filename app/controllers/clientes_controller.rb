class ClientesController < ApplicationController
   # GET /clientes
   # GET /clientes.xml
   before_filter :validar

   def validar

      if session[:usuario].nil?
         render 'usuarios/login', :layout => 'simple'
      else
         if (session[:usuario].permiso!=0 and session[:usuario].permiso!=3 and session[:usuario].permiso!=5)
            render :text =>"No tiene permisos para esta área", :layout => 'application'
         end
      end
   end


   def index
   	cliente=session[:usuario][:cliente_id].to_i
		logger.info "**** CLIENTE"+cliente.to_s
		if cliente>0
			@clientes = Cliente.find(:all,:conditions=>["id = ?",cliente],:order=>"nombre")
		else
	      @clientes = Cliente.find(:all,:order=>"nombre")
		end
      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @clientes }
      end
   end

   # GET /clientes/1
   # GET /clientes/1.xml
   def show
      @cliente = Cliente.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @cliente }
      end
   end

   # GET /clientes/new
   # GET /clientes/new.xml
   def new
      @cliente = Cliente.new

      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @cliente }
      end
   end

   # GET /clientes/1/edit
   def edit
      @cliente = Cliente.find(params[:id])
   end

   # POST /clientes
   # POST /clientes.xml
   def create
      @cliente = Cliente.new(params[:cliente])

      respond_to do |format|
         if @cliente.save
            format.html { redirect_to(:controller=>"clientes", :action=>"edit", :id=>@cliente.id) }
            #      format.html { redirect_to(clientes_path, :notice => 'Cliente was successfully created.') }
            format.xml  { render :xml => @cliente, :status => :created, :location => @cliente }
         else
            format.html { render :action => "new" }
            format.xml  { render :xml => @cliente.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /clientes/1
   # PUT /clientes/1.xml
   def update
      @cliente = Cliente.find(params[:id])

      respond_to do |format|
         if @cliente.update_attributes(params[:cliente])

            format.html { redirect_to(clientes_path, :notice => 'Cliente was successfully updated.') }
            format.xml  { head :ok }
         else
            format.html { render :action => "edit" }
            format.xml  { render :xml => @cliente.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /clientes/1
   # DELETE /clientes/1.xml
   def destroy
      @cliente = Cliente.find(params[:id])
      @cliente.destroy

      respond_to do |format|
         format.html { redirect_to(clientes_url) }
         format.xml  { head :ok }
      end
   end

   def buscar
      @cliente = Cliente.find(params[:id])
   end

end
