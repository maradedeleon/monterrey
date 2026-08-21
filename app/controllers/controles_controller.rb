class ControlesController < ApplicationController

   def index
   end


   def c01
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      bodega_id=params[:bodega][:id]
      if bodega_id==""
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
      else
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=?",@fecha_ini,@fecha_fin,bodega_id])
      end
      render 'c01',:layout=>"simple"
   end

   def c02
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      bodega_id=params[:bodega][:id]
      if bodega_id==""
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
      else
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=?",@fecha_ini,@fecha_fin,bodega_id])
      end
      render 'c02',:layout=>"simple"
   end

   def r03
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if @bodega_id==""
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? ",@fecha_ini,@fecha_fin])
      else
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@bodega_id],:joins=>:inventario)
      end
      render 'r03',:layout=>"simple"
   end

   def r04
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if @bodega_id==""
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? ",@fecha_ini,@fecha_fin])
      else
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@bodega_id],:joins=>:inventario)
      end
      render 'r04',:layout=>"simple"
   end

   def r10
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      @descripcion=params[:inventario][:descripcion]
      @cliente_id=params[:cliente][:id]
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? ",@fecha_ini,@fecha_fin])
      end

      if @condicion==1
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id=?",@fecha_ini,@fecha_fin,@cliente_id],:joins=>:inventario)
      end

      if @condicion==3
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.descripcion=?",@fecha_ini,@fecha_fin,@descripcion],:joins=>:inventario)
      end

      if @condicion==4
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and cliente_id=? and inventarios.descripcion=?",@fecha_ini,@fecha_fin,@cliente_id,@descripcion],:joins=>:inventario)
      end

      if @condicion==5
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@bodega_id],:joins=>:inventario)
      end

      if @condicion==6
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and cliente_id=? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@cliente_id,@bodega_id],:joins=>:inventario)
      end

      if @condicion==8
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and inventarios.descripcion=? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@descripcion,@bodega_id],:joins=>:inventario)
      end

      if @condicion==9
         @movimientos=Movimiento.find(:all,:conditions=>["fecha between ? and ? and cliente_id=? and inventarios.descripcion=? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@cliente_id,@descripcion,@bodega_id],:joins=>:inventario)
      end

      render 'r10',:layout=>"simple"
   end

   def r05
      #@fecha_ini=DateTime.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i,0,0,0) rescue nil
      #@fecha_fin=DateTime.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i,23,59,59) rescue nil
      #@fecha_ini ||= Date.current
      #@fecha_fin ||= Date.current
      #area_id=params[:area][:id]
      #status_id=params[:status][:id]
      @orden=params[:forma][:orden]
      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
      @detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",@orden])



      render 'r05',:layout=>"orden" if @inventarios.size!=0 and @detalles.size==0
      render 'r06',:layout=>"orden" if @detalles.size!=0 and @inventarios.size==0
      render 'r08',:layout=>"orden" if @detalles.size!=0 and @inventarios.size!=0
      render 'r08',:layout=>"orden" if @detalles.size==0 and @inventarios.size==0
   end


   def r07
      @fecha_ini=DateTime.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i,0,0,0) rescue nil
      @fecha_fin=DateTime.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i,23,59,59) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      area_id=params[:area][:id]
      status_id=params[:status][:id]
      if area_id=="" and status_id==""
         @incidentes=Incidente.find(:all,:conditions=>["fecha_boleta between ? and ?",@fecha_ini,@fecha_fin])
      end
      if area_id!="" and status_id!=""
         @incidentes=Incidente.find(:all,:conditions=>["fecha_boleta between ? and ? and status=? and area_id=?",@fecha_ini,@fecha_fin,status_id,area_id])
      end
      if area_id!="" and status_id==""
         @incidentes=Incidente.find(:all,:conditions=>["fecha_boleta between ? and ? and falla_id=?",@fecha_ini,@fecha_fin,falla_id])
      end
      if area_id=="" and status_id!=""
         @incidentes=Incidente.find(:all,:conditions=>["fecha_boleta between ? and ? and status=?",@fecha_ini,@fecha_fin,status_id])
      end
      render 'r07',:layout=>"simple"
   end

end

