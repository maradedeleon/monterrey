class InventariosController < ApplicationController
   # GET /inventarios
   # GET /inventarios.xml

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
      @inventarios = Inventario.find(:all,:limit=>0)
      @cliente = Cliente.first
      #debugger
      respond_to do |format|
         format.html # index.html.erb
         format.xml  { render :xml => @inventarios }
      end
   end

   # GET /inventarios/1
   # GET /inventarios/1.xml
   def show
      @inventario = Inventario.find(params[:id])

      respond_to do |format|
         format.html # show.html.erb
         format.xml  { render :xml => @inventario }
      end
   end

   # GET /inventarios/new
   # GET /inventarios/new.xml
   def new
      @inventario = Inventario.new


      respond_to do |format|
         format.html # new.html.erb
         format.xml  { render :xml => @inventario }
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
						redirect_to :action=>"ingreso_nuevo",:orden=>@orden
				}
		   end
	end

	def nueva_orden
      	flash[:viene]="orden" 
		   respond_to do |format|
				format.html { 
						redirect_to :action=>"ingreso_nuevo"
				}
		   end
	end

 def busca_orden
 @catalogo=0
				@otro=0	
  				cliente=session[:usuario].cliente_id.to_i
	    		@detalles=Detalle.find(:all,:conditions=>["detalles.orden_ml = ? ",params[:orden]])
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])
					@catalogo=@clientes.first.catalogo
					if @catalogo==1
        @productos=Producto.find(:all,:conditions=>["cliente_id = ? ",cliente])
       
     end
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",params[:orden],cliente])
			      @inven=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
					if @inven.size>0 and @inventarios.size==0 then
						@otro=1					
					end

				@clienteelegido=1
				else
			      @clientes=Cliente.nombres_ordenados
			      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
			      	@clienteelegido=0
				end
		if @detalles.size>0
			@otro=2
		end
      if @inventarios.size>0
			@inventario = @inventarios.last.clone
			@inventario.poliza=""
			@inventario.descripcion=""
         @inventario.presentacion="" 
         @inventario.unidades=0
         @inventario.tarimas=0
         @inventario.peso_unitario=0
         @inventario.peso_total=0
 		   @inventario.dai_unitario=0
         @inventario.dai_total=0
			@inventario.iva_unitario=0
         @inventario.iva_total=0
         @inventario.cif_total=0
         @inventario.codigo_producto=""
         @inventario.valor_cif=0
         @inventario.lotes=""
         @inventario.fecha_vencimiento=""
         @inventario.status=""
         @inventario.espesor=""
         @inventario.dureza=""
         @inventario.no_serie=""
         @inventario.no_modelo=""
         @inventario.metros_cuadrados=0
         # @inventario.no_pedido=""
         # @inventario.factura=""
         # @inventario.orden_compra=""
         # @inventario.posicion=""
         @inventario.observ=""
      else
         @inventario = Inventario.new
			@inventario.orden_ml=params[:orden]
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
			flash[:viene]="orden" 
			render "ingreso_nuevo"         
			#respond_to do |format|
         #	format.html # new.html.erb
         #	format.xml  { render :xml => @inventario }
      	#end
   end

   def ingreso_nuevo

				cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",params[:orden],cliente])
					@clienteelegido=1
				else
			      @clientes=Cliente.nombres_ordenados
			      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
			      @clienteelegido=0
				end
     
		
      if @inventarios.size>0
         @inventario = @inventarios.last.clone
			@inventario.poliza=""
			@inventario.descripcion=""
         @inventario.presentacion="" 
         @invetario.unidades=0
         @inventario.tarimas=0
         @inventario.peso_unitario=0
         @inventario.peso_total=0
 		   @inventario.dai_unitario=0
         @inventario.dai_total=0
			@inventario.iva_unitario=0
         @inventario.iva_total=0
         @inventario.cif_total=0

         @inventario.codigo_producto=""
         @inventario.valor_cif=0

         @inventario.lotes=""
         @inventario.fecha_vencimiento=""
         @inventario.status=""
         @inventario.espesor=""
         @inventario.dureza=""
         @inventario.no_serie=""
         @inventario.no_modelo=""
         @inventario.metros_cuadrados=0
         # @inventario.no_pedido=""
         # @inventario.factura=""
         # @inventario.orden_compra=""
         # @inventario.posicion=""
      else
         @inventario = Inventario.new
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
     	  #@norden=(Orden.all.collect(&:orden).sort.reverse[0].gsub("C","").to_i+1).to_s.rjust(6, '0')+"C"

     	  @norden=(Orden.maximum(:orden).gsub("C","").to_i+1).to_s.rjust(6, '0')+"C"
	      		@impreso=0
	  end
         respond_to do |format|
         	format.html # new.html.erb
         	format.xml  { render :xml => @inventario }
      	end
   end


   # GET /inventarios/1/edit
   def edit
      @inventario = Inventario.find(params[:id])
      @inventario_cliente=@inventario.cliente.inventarios
      @catalogo = (@inventario.cliente.catalogo rescue 0)
      if @catalogo==1 
        @productos=Producto.find(:all,:conditions=>["cliente_id = ?",@inventario.cliente_id],:order=>"codigo")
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
						@catalogo=@clientes.first.catalogo
					if @catalogo==1
         @productos=Producto.find(:all,:conditions=>["cliente_id = ?",cliente],:order=>"codigo")
     end
				
								      @inventario = Inventario.find(params[:id])
      @inventario_cliente=@inventario.cliente.inventarios
		@orden=@inventario.orden_ml
	   @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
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

	def modificar_encabezado
		@orden=params[:inventario][:orden_ml]
		logger.info "***************** O R D E N"+@orden.to_s
		@inventarios_ant=Inventario.find(:all,:conditions=>["orden_ml = '?'",@orden])
			for inven_ant in @inventarios_ant
				inven_ant.piloto=params[:inventario][:piloto]
				inven_ant.bodega=params[:inventario][:bodega]
				inven_ant.tipo_transporte=params[:inventario][:tipo_transporte]
				inven_ant.cliente_id=params[:inventario][:cliente_id]
				inven_ant.ingreso=Date.current
   			inven_ant.cant_contenedores=params[:inventario][:cant_contenedores]
				inven_ant.contenedor=params[:inventario][:contendedor]
				inven_ant.placas_vehiculo=params[:inventario][:placas_vehiculo]
				inven_ant.division=params[:inventario][:division]
				inven_ant.marchamo_sat=params[:inventario][:marchamo_sat]
				inven_ant.cuadrilla=params[:inventario][:cuadrilla]	
				inven_ant.tipocobro=params[:inventario][:tipocobro]
		
    

				inven_ant.save
			end
	      flash[:viene]="orden" 
			 format.html { 
					redirect_to :action=>"ingreso_nuevo",:orden=>@orden
			}
	end

   # POST /inventarios
   # POST /inventarios.xml
   def create
      @inventario = Inventario.new(params[:inventario])
		@orden=params[:inventario][:orden_ml]
      @inventario.saldo_tarimas=@inventario.tarimas
      @inventario.saldo_unidades=@inventario.unidades
      @inventario.saldo_metros_cuadrados=@inventario.metros_cuadrados
		logger.info "************* FLASH "+flash[:viene].to_s
		if flash[:viene]=="orden" 
			@inventarios_ant=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
			for inven_ant in @inventarios_ant
					inven_ant.piloto=@inventario.piloto
					if params[:inventario][:bodega].to_i!=0 and inven_ant.bodega!=0
						inven_ant.bodega=params[:inventario][:bodega]
					end
					inven_ant.tipo_transporte=params[:inventario][:tipo_transporte]
					inven_ant.cliente_id=params[:inventario][:cliente_id]
					inven_ant.ingreso=Date.current
   				inven_ant.cant_contenedores=params[:inventario][:cant_contenedores]
					inven_ant.contenedor=params[:inventario][:contenedor]
					inven_ant.placas_vehiculo=params[:inventario][:placas_vehiculo]
					inven_ant.division=params[:inventario][:division]
					inven_ant.marchamo_sat=params[:inventario][:marchamo_sat]
					inven_ant.cuadrilla=params[:inventario][:cuadrilla]	
					inven_ant.tipocobro=params[:inventario][:tipocobro]
					inven_ant.observgen=params[:inventario][:observgen]
					inven_ant.save
			end
		end
      respond_to do |format|
         if @inventario.save
           format.html { 
					redirect_to :action=>"busca_orden",:orden=>@inventario.orden_ml if flash[:viene]=="orden"         
			      redirect_to :action=>"buscar_por_poliza",:id=>@inventario.poliza if flash[:viene]!="orden"}
            # format.html { redirect_to(inventarios_path, :notice => 'Bodega was successfully created.') }
            format.xml  { render :xml => @inventario, :status => :created, :location => @inventario }
         else
				@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
	     		orden=Orden.find(:first,:conditions=>["orden = ?",@orden])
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
				@otro=0
				cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",params[:orden],cliente])
					@catalogo=@clientes.first.catalogo
					if @catalogo==1
         @productos=Producto.find(:all,:conditions=>["cliente_id = ?",cliente],:order=>"codigo")
     end
				else
			      @clientes=Cliente.nombres_ordenados
			      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",params[:orden]])
				end


            format.html { 
									render :action=>"ingreso_nuevo" if flash[:viene]=="orden"    
									render :action => "new" if flash[:viene]!="orden"}
            format.xml  { render :xml => @inventario.errors, :status => :unprocessable_entity }
         end
      end
   end

   # PUT /inventarios/1
   # PUT /inventarios/1.xml
   def update
      @inventario = Inventario.find(params[:id])
      @inventario.update_attributes(params[:inventario])
		@orden=params[:inventario][:orden_ml]

			
      respond_to do |format|
         if @inventario.save
				if flash[:viene]=="orden" 
					@inventarios_ant=Inventario.find(:all,:conditions=>["orden_ml = ? and id <> ? ",@inventario.orden_ml, @inventario.id])
					for inven_ant in @inventarios_ant
						inven_ant.piloto=@inventario.piloto
#						inven_ant.bodega=@inventario.bodega
#						inven_ant.tipo_transporte=@inventario.tipo_transporte
#						inven_ant.cliente_id=@inventario.cliente_id
#						inven_ant.ingreso=Date.current
#  					inven_ant.cant_contenedores=@inventario.cant_contenedores
#						inven_ant.contenedor=@inventario.contenedor
#						inven_ant.placas_vehiculo=@inventario.placas_vehiculo
#						inven_ant.division=@inventario.division
#						inven_ant.marchamo_sat=@inventario.marchamo_sat
#						inven_ant.cuadrilla=@inventario.cuadrilla
#						inven_ant.tipocobro=@inventario.tipocobro


						if params[:inventario][:bodega].to_i!=0 and inven_ant.bodega!=0
							if inven_ant.bodega!=params[:inventario][:bodega].to_i
								inven_ant.bodega=params[:inventario][:bodega]
							end
						end
						if	inven_ant.tipo_transporte!=params[:inventario][:tipo_transporte].to_i
							inven_ant.tipo_transporte=params[:inventario][:tipo_transporte]
						end
						if inven_ant.cliente_id!=params[:inventario][:cliente_id].to_i
							inven_ant.cliente_id=params[:inventario][:cliente_id]
						end
						inven_ant.ingreso=Date.current
						if inven_ant.cant_contenedores!=params[:inventario][:cant_contenedores].to_i
							inven_ant.cant_contenedores=params[:inventario][:cant_contenedores]
						end
						if inven_ant.contenedor!=params[:inventario][:contenedor].to_i
							inven_ant.contenedor=params[:inventario][:contenedor]
						end
						if inven_ant.placas_vehiculo!=params[:inventario][:placas_vehiculo].to_i
							inven_ant.placas_vehiculo=params[:inventario][:placas_vehiculo]
						end
						if inven_ant.division!=params[:inventario][:division].to_i
							inven_ant.division=params[:inventario][:division]
						end
						if inven_ant.marchamo_sat!=params[:inventario][:marchamo_sat].to_i
							inven_ant.marchamo_sat=params[:inventario][:marchamo_sat]
						end
						if inven_ant.cuadrilla=params[:inventario][:cuadrilla].to_i
							inven_ant.cuadrilla=params[:inventario][:cuadrilla]
						end
						if inven_ant.tipocobro=params[:inventario][:tipocobro].to_i
							inven_ant.tipocobro=params[:inventario][:tipocobro]
						end
						if inven_ant.observgen=params[:inventario][:observgen].to_s
							inven_ant.observgen=params[:inventario][:observgen]
						end

						if inven_ant.save 
							logger.info "              ************* SI GRABE "+inven_ant.id.to_s
						else
							logger.info "              ************* NO GRABE "+inven_ant.id.to_s
						end
					end
				end

   	format.html { 
					redirect_to :action=>"busca_orden",:orden=>@inventario.orden_ml if flash[:viene]=="orden"         
			      redirect_to :action=>"buscar_por_poliza",:id=>@inventario.poliza if flash[:viene]!="orden"}
            #  format.html { redirect_to(@inventario, :notice => 'Inventario was successfully updated.') }
            format.xml  { head :ok }
         else
				@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
	     		orden=Orden.find(:first,:conditions=>["orden = ?",@orden])
				if !orden.nil?
       @catalogo=0
	      		if orden.impreso.to_i==1
	      			@impreso=1
		   		else
	      			@impreso=0
	     			end
     			else
     				@impreso=0
	  			end
				@otro=0
				cliente=session[:usuario].cliente_id.to_i
				 @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
 		 		orden=Orden.find(:first,:conditions=>["orden = ?",@orden])
				if cliente > 0
					@clientes=Cliente.find(:all,:conditions=>["id = ? ",cliente])	
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",@orden,cliente])
					
				else
			      @clientes=Cliente.nombres_ordenados
			      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
				end
      	   flash[:viene]=="orden" 

            format.html {  render :action=>"edit_nuevo" if flash[:viene]=="orden"    
       							render :action => "index" if flash[:viene]!="orden"}
            format.xml  { render :xml => @inventario.errors, :status => :unprocessable_entity }
         end
      end
   end

   # DELETE /inventarios/1
   # DELETE /inventarios/1.xml
   def destroy
      @inventario = Inventario.find(params[:id])
      poliza=@inventario.poliza
		orden_ml=@inventario.orden_ml
      @inventario.destroy
		orde=Orden.find(:first,:conditions=>["orden = ?",orden_ml])
      orde.tuplas=orde.tuplas.to_i-1
		if orde.tuplas<=0
			orde.destroy
		end

      respond_to do |format|
         format.html { redirect_to :action=>"busca_orden",:orden=>orden_ml if flash[:viene]=="orden"         
							  redirect_to :action=>"buscar_por_poliza",:id=>poliza if flash[:viene]!="orden"}
         #     format.html { redirect_to(inventarios_url) }
         format.xml  { head :ok }
      end
   end

   def ingreso
      @inventario = Inventario.new
      @inventario.transaccion="Ingreso"
      @inventario.ingreso=Date.current

      respond_to do |format|
         format.html  { render :action => "new"}
         format.xml  { render :xml => @inventario }
      end
   end


   def egreso
      @inventario = Inventario.new
      @inventario.transaccion="Egreso"

      respond_to do |format|
         format.html  { render :action => "new"}
         format.xml  { render :xml => @inventario }
      end
   end

   def agregar_uno
      @inventario = Inventario.new
      inventario=Inventario.find(params[:id])

      @inventario.transaccion=inventario.ingreso
      @inventario.cliente_id=inventario.cliente_id
      @inventario.poliza=inventario.poliza
      @inventario.piloto=inventario.piloto
      @inventario.placas_vehiculo=inventario.placas_vehiculo
      @inventario.placas_tc=inventario.placas_tc
      @inventario.tipo_transporte=inventario.tipo_transporte
      @inventario.contenedor=inventario.contenedor
      @inventario.cant_contenedores=inventario.cant_contenedores
      @inventario.bodega_id=inventario.bodega_id
      @inventario.registro =inventario.registro
      @inventario.cuadrilla=inventario.cuadrilla
      @inventario.hora     =inventario.hora
      @inventario.posicion =inventario.posicion
      @inventario.danos    =inventario.danos
      @inventario.ingreso=Date.current
      render 'new'
   end

   def buscar_cliente
      if params[:cliente][:id]==""
         render "errores/sin_cliente"
      else
         @cliente=Cliente.find(params[:cliente][:id])
         @inventarios=@cliente.inventarios
         #debugger
         render "index"
      end
   end

   def buscar
      cliente=Cliente.find(params[:cliente][:id])
      @inventario=cliente.inventarios.new
      @inventario.transaccion="Ingreso" if params[:transaccion][:id]==1
      @inventario.transaccion="Egreso" if params[:transaccion][:id]==2
      @inventario.ingreso=Date.current
      render "new"
   end

   def por_cliente
      @inventario=Cliente.find(params[:id]).inventarios.new
      @inventario.division=@inventario.cliente.division
      @catalogo=(@inventario.cliente.catalogo rescue 0)
      if @catalogo==1 
        @productos=Producto.find(:all,:conditions=>["cliente_id = ?",@inventario.cliente.id],:order=>"codigo")
      end
      render "new"
   end

   def buscar_por_poliza
      @inventarios=Inventario.find(:all,:conditions=>["poliza like ? and (saldo_tarimas > ? or saldo_unidades > ?)",params[:id],0,0],:order=>"created_at")
      if @inventarios.size >0
         @inventario = Inventario.new(@inventarios.last.attributes)
         @inventario.unidades=0;
         @inventario.tarimas=0;
         @inventario.ingreso=Date.current
      else
         @inventario = Inventario.new
      end
        @catalogo=@inventario.cliente.catalogo
      if @catalogo==1 
        @productos=Producto.find(:all,:conditions=>["cliente_id = ?",@inventario.cliente.id],:order=>"codigo")
      end
      render "new"
   end

   def calculo_total
      respond_to do |format|
         format.js
      end
   end
  
      def colocar_marchamo
       render :update do |page|
            bodega=params[:bodega]
            if bodega.to_i==5
	            page.replace_html 'bodegat', ""
  	            page.replace_html 'bodega', "&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;"
            else
	            page.replace_html 'bodegat', "Marchamo Sat"
  	            page.replace_html 'bodega', text_field(:inventario, :marchamo_sat, :size=>11)	            
            end
       end
     end
	   
	   def colocar_datos
       render :update do |page|
            cliente=Cliente.find(params[:cliente])
            if !cliente.nil?
	            page.replace_html 'division', text_field(:inventario,:division, :value=>cliente.division.to_s, :size=>10)
  	            #page.replace_html "tipocobro", text_field(:inventario,:tipocobro, :value=>cliente.tipocobro, :size=>10)
            else
	            page.replace_html 'division', ""
  	            #page.replace_html 'tipocobro',""
	         end
      end
	   end

	   def colocar_codigo
       render :update do |page|
            codigo=Inventario.find(:first,:conditions=>["codigo_producto = ? and cliente_id = ?",params[:codigo], params[:cliente_id]], :order=>"ingreso DESC")
	            if !codigo.nil?
		            page.replace_html 'poliza', text_field(:inventario,:poliza, :value=>codigo.poliza.to_s, :size=>15)
		            page.replace_html 'descripcion', text_field(:inventario,:descripcion, :value=>codigo.descripcion.to_s, :size=>30)	            
		            page.replace_html 'presentacion', text_field(:inventario,:presentacion, :value=>codigo.presentacion.to_s, :size=>13)	            
	            
   	         else
		            page.replace_html 'poliza', text_field(:inventario,:poliza, :size=>15)
  		            page.replace_html 'descripcion', text_field(:inventario,:descripcion, :size=>30)	            
		            page.replace_html 'presentacion', text_field(:inventario,:presentacion, :size=>13)	            
		         end
     end
	   end
	   
	   def mostrar_descripcion
      if params[:producto].to_i>0
        @producto=Producto.find(params[:producto])
      end
      render :update do |page|
         page.replace_html 'descrip', text_field(:inventario, :descripcion, :value=>@producto.descripcion.to_s, :readonly=> true,  :size=>30)
         page.replace_html 'codigopr', text_field(:inventario, :codigo_producto, :value=>@producto.codigo.to_s, :readonly=> true, :size=>13)
      end
   end
	   
	    def calculo_tarimas
      tarima="----"
      if params[:producto].to_i>0
        @producto=Producto.find(params[:producto])
        cantidad=params[:cantidad].to_i
        tarima=cantidad/@producto.factor
        decimal=0
        if (tarima==tarima.to_i)
          decimal=1
        end
      end
      render :update do |page|
         page.replace_html 'tarimapr', text_field(:inventario, :tarimas, :value=>tarima, :readonly=> true,  :size=>7)
         if decimal==0
           page.replace_html 'nomparcial',"Parciales"
           page.replace_html 'parcialpr', check_box(:inventario, :parciales, {}, 1, 0)
         end
         
         
      end
   end
	   
 def colocar_bodega
      if params[:cliente].to_i>0
        @clien=Cliente.find(params[:cliente])
      end
      render :update do |page|
         if @clien.fiscal==1
             page.replace_html 'bodegae',  select(:inventario,:bodega, Inventario.bodega_hash)
         else 
            page.replace_html 'bodegae',  select(:inventario,:bodega, Inventario.bodega1_hash)
         end 
         if @clien.catalogo==1
            @productos=Producto.find(:all,:conditions=>["cliente_id = ?",@clien.id],:order=>"codigo")
            page.replace_html 'producto', collection_select(:inventario,:producto_id,
                                  @productos, :id, :codigoproducto, {:include_blank => ''}, {:onChange => remote_function(:url =>{:action => "mostrar_descripcion" },:with => "'producto=' + this.value")}) 
         end
         
      end
   end
end
