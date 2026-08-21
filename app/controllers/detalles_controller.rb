class DetallesController < ApplicationController
   # GET /detalles
   # GET /detalles.xml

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

	def grabar
    @orden=params[:orden]
		if @orden.size>0
   	   orde=Orden.find(:first,:conditions=>["orden = ?",@orden])
	      if orde
   	      orde.impreso=1
   	      orde.save
   	   end
		end
			flash[:viene]="orden" 
		   respond_to do |format|
				format.html { 
						redirect_to :action=>"salida_nueva",:orden=>@orden
				}
		   end
	end


 def busca_ordend
      @catalogo=0
      if params[:orden].size>0
      
				@otro=0	
  				cliente=session[:usuario].cliente_id.to_i
				@bodega_orden=(params[:bodega][:id] rescue 0)
				@cliente_id=(params[:cliente][:id] rescue 0)
				@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])	
					if cliente > 0
						@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
					   @detalles=Detalle.find(:all,:conditions=>["detalles.orden_ml = ? and inventarios.cliente_id = ? and inventarios.bodega = ?",params[:orden],cliente,@bodega_orden],:joins=>:inventario)
				      @deta=Detalle.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
						if @deta.size>0 and @detalles.size==0 then
							@otro=1					
						end
					else
				      @clientes=Cliente.nombres_ordenados
			      	@detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
 						
					end
		if @inventarios.size>0
			@otro=2
		end
		if (@cliente_id!=0 or @detalles.size>0) and @otro==0
					@mostrar=1
   	   if @detalles.size>0
 		      logger.info "Detalle.size =====>"+@detalles.size.to_s
				@detalle = @detalles.last.clone
				@detalle.poliza=""
   	      @detalle.unidades=0
   	      @detalle.tarimas=0
   	      @detalle.peso_unitario=0
   	      @detalle.peso_total=0
	 		   @detalle.dai_unitario=0
	         @detalle.dai_total=0
				@detalle.iva_unitario=0
	         @detalle.iva_total=0
	         @detalle.cif_total=0
   	      @detalle.valor_cif=0
   	      @detalle.metros_cuadrados=0
   	      @detalle.observ=""

				@clienteid_orden=@detalle.inventario.cliente.id
				@cliente_orden=Cliente.find(@clienteid_orden)
				@bodega_orden=@detalle.inventario.bodega
   	   else
   	      logger.info "Detalle.size =====>"+@detalles.size.to_s
   	      @detalle = Detalle.new
				@clienteid_orden=params[:cliente][:id]
  				@detalle.orden_ml=params[:orden]
				@cliente_orden=Cliente.find(@clienteid_orden)
				@bodega_orden=params[:bodega][:id]
   	   end
		else
					@mostrar=0
		end
		     orden=Orden.find(:first,:conditions=>["orden = ?",params[:orden]])
   	     @orden=params[:orden]
		   	if !orden.nil?
	      		if orden.impreso.to_i==1
	      			@impreso=1
		   		else
	      			@impreso=0
	   	  		end
     			else
     				@impreso=0
	  			end
		   	@catalogo=(@cliente_orden.catalogo rescue 0)
			flash[:viene]="orden" 
			render "salida_nueva"
		 else
    
			render "salida_nueva"         
	    end
   end

 def edit_nuevo

				@otro=0	
  				cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
				else
			      @clientes=Cliente.nombres_ordenados
				end
		      @detalle = Detalle.find(params[:id])
#     		 @inventario_cliente=@inventario.cliente.inventarios
				@orden=@detalle.orden_ml
	   		@detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",@orden])
 				 orden=Orden.find(:first,:conditions=>["orden = ?",@orden])
        
				if !orden.nil?
	   		   if orden.impreso.to_i==1
	   		   	@impreso=1
				   else
	   		   	@impreso=0
	   		  	end
     			else
     				@impreso=0
	  			end
   end

def salida_nueva
				@otro=0	
  				cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
					#@detalles=Detalle.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",params[:orden],cliente])
				   @detalles=Detalle.find(:all,:conditions=>["detalles.orden_ml = ? and inventarios.cliente_id = ?",params[:orden],cliente],:joins=>:inventario)
			      @deta=Detalle.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
					if @deta.size>0 and @detalles.size==0 then
						@otro=1					
					end
				else
			      @clientes=Cliente.nombres_ordenados
			      @detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
				end

      if @detalles.size>0
			@detalle = @detalles.last.clone
			@detalle.poliza=""
			@detalle.descripcion=""
         @detalle.presentacion="" 
         @detalle.unidades=0
         @detalle.tarimas=0
         @detalle.peso_unitario=0
         @detalle.peso_total=0
	 		   @detalle.dai_unitario=0
	         @detalle.dai_total=0
				@detalle.iva_unitario=0
	         @detalle.iva_total=0
	         @detalle.cif_total=0

         @detalle.codigo_producto=""
         @detalle.valor_cif=0
         @detalle.lotes=""
         @detalle.fecha_vencimiento=""
         @detalle.status=""
         @detalle.espesor=""
         @detalle.dureza=""
         @detalle.no_serie=""
         @detalle.no_modelo=""
         @detalle.metros_cuadrados=0
         @detalle.no_pedido=""
         @detalle.factura=""
         @detalle.orden_compra=""
         @detalle.posicion=""
      else
         @detalle = Detalle.new
			@detalle.orden_ml=params[:orden]
      end
	     orden=Orden.find(:first,:conditions=>["orden = ?",params[:orden]])
        @orden=params[:orden]
        
		if !orden.nil?
	      if orden.impreso.to_i==1
	      	@impreso=1
		   else
	      	@impreso=0
	     	end
     else
        	@orden=(Orden.maximum(:orden).gsub("C","").to_i+1).to_s.rjust(6, '0')+"C"
     		@impreso=0
	  end
			respond_to do |format|
         	format.html # new.html.erb
         	format.xml  { render :xml => @detalle }
      	end
   end


    def mostrar_productos
		flash[:viene]="orden" 
			bodega=params[:bodega]
    		@poliza=Inventario.find(:all,:conditions=>["poliza like ? and (saldo_tarimas > ? or saldo_unidades > ?) and cliente_id = ?",params[:poliza],0,0,params[:cliente]],:order=>"created_at")

		if !bodega.nil?
	      @poliza=@poliza.select{|x|(x.bodega=bodega or x.bodega==0)}
	   end

    	
    render :update do |page|
        
       if @poliza
            page.replace_html 'producto', collection_select(:detalle, :inventario_id,@poliza,:id,:descripcion_in,{:prompt => "Seleccione Póliza"}, :onchange=>remote_function(:url => {:controller=>'detalles', :action => 'mostrar_datos'},:with => "'inventario=' + this.value"))
       else
            page.replace_html 'producto', ' '
       end
    end
  end

  def mostrar_productos_b
	flash[:viene]="orden" 
		
	texto=params[:busqueda].to_s.upcase
	
	if texto!=""
		cliente=params[:cliente].to_i
		bodega=params[:bodega]
	      @inventarios=Inventario.por_poliza("%"+texto+"%")
	      @inventarios+=Inventario.por_lotes("%"+texto+"%")
	      @inventarios+=Inventario.por_descripcion("%"+texto+"%")
	      @inventarios+=Inventario.por_peso_total(texto)
	      @inventarios+=Inventario.por_codigo_producto("%"+texto+"%")
		if !bodega.nil?
		      @poliza=@inventarios.select{|x| x.saldo_unidades>0 and x.cliente_id==cliente and (x.bodega=bodega or x.bodega==0)}
	         else
		   	@poliza=@inventarios.select{|x| x.saldo_unidades>0 and x.cliente_id==cliente}
	        end
         end
        render :update do |page|
        
       if @poliza
	    if @poliza.size>0       
   	          page.replace_html 'producto', collection_select(:detalle, :inventario_id,@poliza,:id,:descripcion_in,{:prompt => "Seleccione Póliza"}, :onchange=>remote_function(:url => {:controller=>'detalles', :action => 'mostrar_datos'},:with => "'inventario=' + this.value"))
	    else
		  page.replace_html 'producto', 'No encontrado ...'
	    end
       else
            page.replace_html 'producto', 'No encontrado ... '
       end
    end
  end



def mostrar_datos
		flash[:viene]="orden" 
    @inve=Inventario.find(params[:inventario])
    render :update do |page|
       if @inve
       		page.replace_html 'producto', '' 
       		page.replace_html 'producto2', hidden_field(:detalle,:inventario_id, :size=>13, :value=>@inve.id)+@inve.poliza
            page.replace_html 'descripcion', @inve.descripcion
            page.replace_html 'presentacion', @inve.presentacion
            page.replace_html 'codigo', @inve.codigo_producto
				page.replace_html 'vencimiento', fesp(@inve.fecha_vencimiento)
            page.replace_html 'status', @inve.status_texto
            page.replace_html 'espesor',@inve.espesor
            page.replace_html 'dureza', @inve.dureza
            page.replace_html 'no_serie', @inve.no_serie
            page.replace_html 'no_modelo', @inve.no_modelo
            page.replace_html 'factura', @inve.factura
            page.replace_html 'no_pedido',@inve.no_pedido
            page.replace_html 'orden_compra',@inve.orden_compra
            page.replace_html 'hora',fhora(@inve.hora)
            page.replace_html 'almacen_id',@inve.almacen.nombre
            page.replace_html 'posicion', @inve.posicion
 			   page.replace_html 'unidades', "/"+@inve.saldo_unidades.to_s
			   page.replace_html 'tarimas', "/"+@inve.saldo_tarimas.to_s
				page.visual_effect :appear, 'ingreso'
			   page.replace_html 'peso_unitario', text_field(:detalle,:peso_unitario, :size=>10, :value=>@inve.peso_unitario,:onblur=>remote_function(:url => {:controller=>'detalles', :action => 'calculo_total1'}, :with => 'Form.Element.serialize(this)'))
			   page.replace_html 'valor_cif', text_field(:detalle,:valor_cif, :size=>10, :value=>@inve.valor_cif,:onblur=>remote_function(:url => {:controller=>'detalles', :action => 'calculo_cif1'}, :with => 'Form.Element.serialize(this)'))
			   page.replace_html 'dai_unitario', text_field(:detalle,:dai_unitario, :size=>10, :value=>@inve.dai_unitario,:onblur=>remote_function(:url => {:controller=>'detalles', :action => 'calculo_dai1'}, :with => 'Form.Element.serialize(this)'))
			   page.replace_html 'iva_unitario', text_field(:detalle,:iva_unitario, :size=>10, :value=>@inve.iva_unitario,:onblur=>remote_function(:url => {:controller=>'detalles', :action => 'calculo_iva1'}, :with => 'Form.Element.serialize(this)'))

       else
				page.visual_effect :puff, 'ingreso'
            page.replace_html 'descripcion', ' '
            page.replace_html 'presentacion', ' '
            page.replace_html 'codigo', ' '
            page.replace_html 'vencimiento', ' '
            page.replace_html 'status', ' '
            page.replace_html 'espesor', ' '
            page.replace_html 'dureza', ' '
            page.replace_html 'no_serie', ' '
            page.replace_html 'no_modelo', ' '
            page.replace_html 'factura', ' '
            page.replace_html 'no_pedido', ' '
            page.replace_html 'orden_compra', ' '
            page.replace_html 'hora', ' '
            page.replace_html 'almacen_id', ' '
            page.replace_html 'posicion', ' '
       end
    end
  end


   def index
      #@detalles = Detalle.all
      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @detalles }
      end
   end

   # GET /detalles/1
   # GET /detalles/1.xml
   def show
      @detalle = Detalle.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @detalle }
      end
   end

   # GET /detalles/new
   # GET /detalles/new.xml
   def new
      @detalle = Inventario.find(params[:id]).detalles.new
      @detalle.piloto = session[:piloto] rescue nil
      @detalle.placas_vehiculo = session[:placas_vehiculo] rescue nil
      @detalle.placas_tc = session[:placas_tc] rescue nil
      @detalle.tipo_transporte = session[:tipo_transporte] rescue nil
      
      @detalle.poliza = session[:poliza] rescue nil
      @detalle.contenedor = session[:contenedor] rescue nil
      @detalle.cant_contenedores = session[:cant_contenedores] rescue nil
      
      @detalle.orden_ml = session[:orden_ml] rescue nil
      #@detalle.observ = session[:observ] rescue nil
      @detalle.cuadrilla = session[:cuadrilla] rescue nil
      @detalle.marchamo_sat = session[:marchamo_sat] rescue nil
      
      @catalogo = (@detalle.inventario.cliente.catalogo rescue 0)
      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @detalle }
      end
   end

	def nueva_ordend
      	flash[:viene]="orden" 
		   respond_to do |format|
				format.html { 
						redirect_to :action=>"salida_nueva"
				}
		   end
	end

	def grabard
    @orden=params[:orden]
		if @orden.size>0
   	   orde=Orden.find(:first,:conditions=>["orden = ?",@orden])
	      if orde
   	      orde.impreso=1
   	      orde.save
   	   end
		end
			flash[:viene]="orden" 
		   respond_to do |format|
				format.html { 
						redirect_to :action=>"busca_ordend",:orden=>@orden
				}
		   end
	end



   # GET /detalles/1/edit
   def edit
      @detalle = Detalle.find(params[:id])
      @catalogo = (@detalle.inventario.cliente.catalogo rescue 0)
   end

   # POST /detalles
   # POST /detalles.xml
   def create
      @detalle = Detalle.new(params[:detalle])
      if params[:detalle][:inventario_id]==""
      	@detalle.inventario_id=0
      end
      respond_to do |format|
         if @detalle.save
           session[:piloto] = @detalle.piloto 
           session[:placas_vehiculo] = @detalle.placas_vehiculo
           session[:placas_tc] = @detalle.placas_tc 
           session[:tipo_transporte] = @detalle.tipo_transporte
           
           session[:poliza] = @detalle.poliza
           session[:contenedor] = @detalle.contenedor
           session[:cant_contenedores] = @detalle.cant_contenedores
           
           session[:orden_ml] = @detalle.orden_ml
           session[:observ] = @detalle.observ
           session[:cuadrilla] = @detalle.cuadrilla
           session[:marchamo_sat] = @detalle.marchamo_sat
           
           
           format.html{

					redirect_to :action=>"busca_ordend",:orden=>@detalle.orden_ml if flash[:viene]=="orden"         
			      redirect_to :controller=>"inventarios",:action=>"buscar_por_poliza",:id=>@detalle.inventario.poliza if flash[:viene]!="orden"}
            format.xml  { render :xml => @detalle, :status => :created, :location => @detalle }
         else
          orden=Orden.find(:first,:conditions=>["orden = ?",params[:orden]])
		        @orden=params[:orden]
				
			
					@otro=0	
					@detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",@detalle.orden_ml])
 							
  					cliente=session[:usuario].cliente_id.to_i
					#@bodega_orden=(params[:bodega][:id] rescue 0)
					#@cliente_id=(params[:cliente][:id] rescue 0)
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])	
						if cliente > 0
							@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
						   @detalles=Detalle.find(:all,:conditions=>["detalles.orden_ml = ? and inventarios.cliente_id = ? and inventarios.bodega = ?",params[:orden],cliente,@bodega_orden],:joins=>:inventario)
					      @deta=Detalle.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
							if @deta.size>0 and @detalles.size==0 then
								@otro=1					
							end
						else
					      @clientes=Cliente.nombres_ordenados
				      	
						end
				  @cliente_orden=Cliente.find(@detalle.inventario.cliente_id)
				  @bodega_orden=@detalle.inventario.bodega
				  @poli=@detalle.inventario.poliza
					 @poliza=Inventario.find(:all,:conditions=>["poliza like ? and (saldo_tarimas > ? or saldo_unidades > ?) and cliente_id = ? and bodega = ?",@poli,0,0,@cliente_orden.id,@bodega_orden],:order=>"created_at desc")
			   @catalogo = (@detalle.inventario.cliente.catalogo rescue 0)
			if !orden.nil?
		      if orden.impreso.to_i==1
		      	@impreso=1
			   else
		      	@impreso=0
		     	end
	     else
	     		@impreso=0
		  end
			@mostrar=1
			@error=1

            format.html { 
									render :action=>"salida_nueva",:orden=>@detalle.orden_ml if flash[:viene]=="orden"
									render :action => "new" if flash[:viene]!="orden" }
            format.xml  { render :xml => @detalle.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /detalles/1
   # PUT /detalles/1.xml
   def update
      @detalle = Detalle.find(params[:id])
		orden_ml=@detalle.orden_ml
      respond_to do |format|
         if @detalle.update_attributes(params[:detalle])
		  
				if flash[:viene]=="orden" 
					@detalles_ant=Detalle.find(:all,:conditions=>["orden_ml = ? and id <> ? ",orden_ml, @detalle.id])
					for det_ant in @detalles_ant
						# logger.info "************* FLASH "+flash[:viene].to_s+"  *****  ORDEN "+@orden.to_s+" *** ID "+det_ant.id.to_s
						det_ant.piloto=params[:detalle][:piloto]
						det_ant.tipo_transporte=params[:detalle][:tipo_transporte]
   					det_ant.cant_contenedores=params[:detalle][:cant_contenedores]
						det_ant.contenedor=params[:detalle][:contenedor]
						det_ant.placas_vehiculo=params[:detalle][:placas_vehiculo]
						det_ant.marchamo_sat=params[:detalle][:marchamo_sat]
						det_ant.cuadrilla=params[:detalle][:cuadrilla]	
						if det_ant.save 
						#	logger.info "              ************* SI GRABE "+det_ant.id.to_s
						else
						#	logger.info "              ************* NO GRABE "+det_ant.id.to_s
						end
					end
				end
			##
            format.html { 
					redirect_to :action=>"busca_ordend",:orden=>orden_ml if flash[:viene]=="orden" 
					redirect_to :controller=>"inventarios",:action=>"edit",:id=>@detalle.inventario.id if flash[:viene]!="orden"}
            format.xml  { head :ok }
         else
##
		 if flash[:viene]=="orden" 
				@otro=0	
  				cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
				else
			      @clientes=Cliente.nombres_ordenados
				end
	   		@detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",@orden])
 				 orden=Orden.find(:first,:conditions=>["orden = ?",@orden])
        
				if !orden.nil?
	   		   if orden.impreso.to_i==1
	   		   	@impreso=1
				   else
	   		   	@impreso=0
	   		  	end
     			else
     				@impreso=0
	  			end
			end
##
            format.html { 
						render :action=>"edit_nuevo",:orden=>orden_ml if flash[:viene]=="orden" 
						render :action => "edit" if flash[:viene]!="orden"}
            format.xml  { render :xml => @detalle.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /detalles/1
   # DELETE /detalles/1.xml
   def destroy
      @detalle = Detalle.find(params[:id])
		viene=""
		if flash[:viene]=="orden"
			viene="orden"
		end
		orden_ml = @detalle.orden_ml
      @detalle.destroy
		logger.info "********* ORDEN ==> "+orden_ml.to_s+" ***** VIENE ==> "+viene+" ***** "
      respond_to do |format|
         format.html { 
								redirect_to :action=>"busca_ordend",:orden=>orden_ml if viene=="orden" 
								redirect_to :controller=>"inventarios",:action=>"edit",:id=>@detalle.inventario.id if viene!="orden" }
         format.xml  { head :ok }
      end
   end
   
   def calculo_tarimas
      tarima="----"
      if params[:detalle].to_i>0
        @inventario=Inventario.find(params[:detalle])
        @producto=Producto.find(@inventario.producto_id)
        cantidad=params[:cantidad].to_i
        tarima=cantidad/@producto.factor
         decimal=0
        if (tarima==tarima.to_i)
          decimal=1
        end
      
      end
      render :update do |page|
         page.replace_html 'tarimapr', text_field(:detalle, :tarimas, :value=>tarima, :readonly=> true,  :size=>7,:onblur=>remote_function(:url => {:controller=>'detalles', :action => 'calculo_todo2'}, :with => 'Form.Element.serialize(this)'))
         if decimal==0
           page.replace_html 'nomparcial',"Parciales"
           page.replace_html 'parcialpr', check_box(:detalle, :parciales, {}, 1, 0)
         end
      end
   end
   

   def calculo_total
      respond_to do |format|
         format.js
      end
   end

end
