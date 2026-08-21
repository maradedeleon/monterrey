class BodegasController < ApplicationController


   # GET /bodegas
   # GET /bodegas.xml
   def index
      @bodegas = Bodega.all

      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @bodegas }
      end
   end

   # GET /bodegas/1
   # GET /bodegas/1.xml
   def show
      @bodega = Bodega.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @bodega }
      end
   end

   # GET /bodegas/new
   # GET /bodegas/new.xml
   def new
      @bodega = Bodega.new

      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @bodega }
      end
   end

   # GET /bodegas/1/edit
   def edit
      @bodega = Bodega.find(params[:id])
   end

   # POST /bodegas
   # POST /bodegas.xml
   def create
      @bodega = Bodega.new(params[:bodega])

      respond_to do |format|
         if @bodega.save
            format.html { redirect_to(bodegas_path, :notice => 'Bodega was successfully created.') }
            format.xml  { render :xml => @bodega, :status => :created, :location => @bodega }
         else
            format.html { render :action => "new" }
            format.xml  { render :xml => @bodega.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /bodegas/1
   # PUT /bodegas/1.xml
   def update
      @bodega = Bodega.find(params[:id])

      respond_to do |format|
         if @bodega.update_attributes(params[:bodega])
            format.html { redirect_to(bodegas_path, :notice => 'Bodega was successfully updated.') }
            format.xml  { head :ok }
         else
            format.html { render :action => "edit" }
            format.xml  { render :xml => @bodega.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /bodegas/1
   # DELETE /bodegas/1.xml
   def destroy
      @bodega = Bodega.find(params[:id])
      @bodega.destroy

      respond_to do |format|
         format.html { redirect_to(bodegas_url) }
         format.xml  { head :ok }
      end
   end
end
