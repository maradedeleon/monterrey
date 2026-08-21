class AjustesController < ApplicationController
   # GET /ajustes
   # GET /ajustes.xml

   before_filter :validar

   def validar
      if session[:usuario].nil?
         render 'usuarios/login', :layout => 'simple'
      else
         if session[:usuario].permiso!=0
            render :text =>"No tiene permisos para esta área", :layout => 'application'
         end
      end
   end

   def index
      @ajustes = Ajuste.all

      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @ajustes }
      end
   end

   # GET /ajustes/1
   # GET /ajustes/1.xml
   def show
      @ajuste = Ajuste.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @ajuste }
      end
   end

   # GET /ajustes/new
   # GET /ajustes/new.xml
   def new
      @ajuste = Ajuste.new
      @ajuste.inventario_id=params[:inventario]
      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @ajuste }
      end
   end

   # GET /ajustes/1/edit
   def edit
      @ajuste = Ajuste.find(params[:id])
      @ajuste.inventario_id=params[:inventario]
   end

   # POST /ajustes
   # POST /ajustes.xml
   def create
      @ajuste = Ajuste.new(params[:ajuste])
      respond_to do |format|
         if @ajuste.save
            format.html { redirect_to :controller=>"inventarios", :action=>"buscar_por_poliza",:id=>@ajuste.inventario.poliza }
            format.xml  { render :xml => @ajuste, :status => :created, :location => @ajuste }
         else
            format.html { render :action => "new" }
            format.xml  { render :xml => @ajuste.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /ajustes/1
   # PUT /ajustes/1.xml
   def update
      @ajuste = Ajuste.find(params[:id])

      respond_to do |format|
         if @ajuste.update_attributes(params[:ajuste])
            format.html { redirect_to(@ajuste, :notice => 'Ajuste was successfully updated.') }
            format.xml  { head :ok }
         else
            format.html { render :action => "edit" }
            format.xml  { render :xml => @ajuste.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /ajustes/1
   # DELETE /ajustes/1.xml
   def destroy
      @ajuste = Ajuste.find(params[:id])
      @ajuste.destroy

      respond_to do |format|
         format.html { redirect_to :controller=>"inventarios", :action=>"buscar_por_poliza",:id=>@ajuste.inventario.poliza }
         format.xml  { head :ok }
      end
   end
end
