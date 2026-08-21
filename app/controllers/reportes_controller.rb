class ReportesController < ApplicationController
require "csv"
require "fileutils"
require "securerandom"


   before_filter :validar

   def validar
      if session[:usuario].nil?
         render 'usuarios/login', :layout => 'simple'
      else
         if (params[:action]=='p05' or params[:action]=='r05')
            if (session[:usuario].permiso!=0 and session[:usuario].permiso!=3 and session[:usuario].permiso!=5)
               render :text =>"No tiene permisos para esta área", :layout => 'application'
            end
         else
            if (session[:usuario].permiso!=0 and session[:usuario].permiso!=2 and session[:usuario].permiso!=4 and session[:usuario].permiso!=5 )
               if !((session[:usuario].permiso==3) and (params[:action]=='p09' or params[:action]=='r09'))
                  render :text =>"No tiene permisos para esta área", :layout => 'application'
               end
            end
         end
      end
   end

   def index
   end

   # GET /reportes/kardex
   # GET /reportes/kardex?fecha_desde=2025-01-01&fecha_hasta=2026-01-01&cliente_id=1&format=csv
   # GET /reportes/kardex?fecha_desde=2025-01-01&fecha_hasta=2026-01-01&cliente_id=1&format=xls
   def kardex
      if params[:format].nil? || params[:format].to_s.strip == ""
         y = Date.today.year
         @fecha_desde_default = Date.new(y, 1, 1).strftime("%Y-%m-%d")
         @fecha_hasta_default = Date.new(y + 1, 1, 1).strftime("%Y-%m-%d")

         @cliente_default =
            if session[:usuario] && session[:usuario].cliente_id.to_i > 0
               session[:usuario].cliente_id
            else
               nil
            end

         if @cliente_default.present?
            @clientes = Cliente.find(:all, :conditions => ["id = ?", @cliente_default], :order => "nombre")
         else
            @clientes = Cliente.find(:all, :order => "nombre")
            @cliente_default = (@clientes.first && @clientes.first.id) rescue nil
         end

         render :action => "kardex"
         return
      end

      fmt = params[:format].to_s.downcase.strip
      unless fmt == "csv" || fmt == "xls"
         render :text => "Formato invalido. Use format=csv o format=xls", :status => 400
         return
      end

      cliente_id = kardex_positive_int(params[:cliente_id])
      if cliente_id.nil?
         render :text => "Parametro 'cliente_id' invalido", :status => 400
         return
      end

      if session[:usuario] && session[:usuario].cliente_id.to_i > 0 && session[:usuario].cliente_id.to_i != cliente_id
         render :text => "No tiene permisos para este cliente", :status => 403
         return
      end

      fecha_desde = kardex_parse_date(params[:fecha_desde])
      fecha_hasta = kardex_parse_date(params[:fecha_hasta])
      if fecha_desde.nil? || fecha_hasta.nil?
         render :text => "Fechas invalidas (use YYYY-MM-DD)", :status => 400
         return
      end

      if fecha_hasta <= fecha_desde
         render :text => "Rango invalido: fecha_hasta debe ser mayor a fecha_desde", :status => 400
         return
      end

      poliza = params[:poliza].to_s.strip

      sql = kardex_build_query(fecha_desde, fecha_hasta, cliente_id, poliza)
      reports_dir = File.join(RAILS_ROOT, "tmp", "reportes")
      FileUtils.mkdir_p(reports_dir)
      kardex_cleanup_old_reports(reports_dir, 24 * 60 * 60)

      ext = (fmt == "xls" ? "xls" : "csv")
      token = (SecureRandom.hex(8) rescue rand(10_000_000).to_s)
      poliza_tag = poliza.blank? ? "todas" : poliza.gsub(/[^a-zA-Z0-9_-]/, "_")
      file_id = "kardex_cliente#{cliente_id}_#{poliza_tag}_#{fecha_desde.strftime('%Y_%m_%d')}_a_#{fecha_hasta.strftime('%Y_%m_%d')}_#{token}"
      out_path = File.join(reports_dir, "#{file_id}.#{ext}")

      ok, err = kardex_export_to_file(sql, out_path, fmt)
      unless ok
         File.delete(out_path) rescue nil
         render :text => "Error generando reporte: #{err}", :status => 500
         return
      end

      redirect_to "/reportes/kardex_descargar/#{file_id}?format=#{ext}"
   end

   def kardex_descargar
      id = params[:id].to_s
      fmt = params[:format].to_s.downcase

      unless fmt == "csv" || fmt == "xls"
         render :text => "Archivo invalido", :status => 400
         return
      end

      unless id =~ /\A[a-zA-Z0-9_\-]+\z/
         render :text => "Archivo invalido", :status => 400
         return
      end

      path = File.join(RAILS_ROOT, "tmp", "reportes", "#{id}.#{fmt}")
      unless File.exist?(path)
         render :text => "Archivo no encontrado o ya expiro", :status => 404
         return
      end

      if fmt == "xls"
         send_file path, :type => "application/vnd.ms-excel", :filename => "#{id}.xls", :disposition => "attachment"
      else
         send_file path, :type => "text/csv; charset=utf-8", :filename => "#{id}.csv", :disposition => "attachment"
      end
   end

   # GET /reportes/ocupacion
   # GET /reportes/ocupacion?semana_desde=1&anio_desde=2026&semana_hasta=3&anio_hasta=2026&format=csv
   def ocupacion
      if params[:format].nil? || params[:format].to_s.strip == ""
         y = Date.today.year
         @anio_desde_default = y
         @anio_hasta_default = y
         @semana_desde_default = 1
         @semana_hasta_default = ocupacion_semana_para_fecha(Date.today)
         @anios = ((y - 5)..(y + 1)).to_a

         @cliente_default =
            if session[:usuario] && session[:usuario].cliente_id.to_i > 0
               session[:usuario].cliente_id
            else
               nil
            end

         if @cliente_default.present?
            @clientes = Cliente.find(:all, :conditions => ["id = ?", @cliente_default], :order => "nombre")
         else
            @clientes = Cliente.find(:all, :order => "nombre")
         end

         render :action => "ocupacion"
         return
      end

      fmt = params[:format].to_s.downcase.strip
      unless fmt == "csv" || fmt == "xls"
         render :text => "Formato invalido. Use format=csv o format=xls", :status => 400
         return
      end

      semana_desde = ocupacion_semana_param(params[:semana_desde])
      semana_hasta = ocupacion_semana_param(params[:semana_hasta])
      anio_desde = ocupacion_anio_param(params[:anio_desde])
      anio_hasta = ocupacion_anio_param(params[:anio_hasta])
      if semana_desde.nil? || semana_hasta.nil? || anio_desde.nil? || anio_hasta.nil?
         render :text => "Semanas o anios invalidos", :status => 400
         return
      end

      periodos = ocupacion_periodos(semana_desde, anio_desde, semana_hasta, anio_hasta)
      if periodos.empty?
         render :text => "Rango de semanas invalido", :status => 400
         return
      end

      cliente_id = params[:cliente_id].to_s.strip
      if session[:usuario] && session[:usuario].cliente_id.to_i > 0
         cliente_id = session[:usuario].cliente_id.to_s
      end
      cliente_id = "" if cliente_id == "0"
      unless cliente_id == "" || ocupacion_positive_int(cliente_id)
         render :text => "Parametro 'cliente_id' invalido", :status => 400
         return
      end

      bodega_id = params[:bodega_id].to_s.strip
      bodega_id = "" if bodega_id == "2"
      unless bodega_id == "" || ocupacion_positive_or_zero_int(bodega_id)
         render :text => "Parametro 'bodega_id' invalido", :status => 400
         return
      end

      sql = ocupacion_build_query(periodos, cliente_id, bodega_id)
      reports_dir = File.join(RAILS_ROOT, "tmp", "reportes")
      FileUtils.mkdir_p(reports_dir)
      kardex_cleanup_old_reports(reports_dir, 24 * 60 * 60)

      ext = (fmt == "xls" ? "xls" : "csv")
      token = (SecureRandom.hex(8) rescue rand(10_000_000).to_s)
      cliente_tag = cliente_id.blank? ? "todos" : "cliente#{cliente_id}"
      bodega_tag = bodega_id.blank? ? "todas" : "bodega#{bodega_id}"
      file_id = "ocupacion_#{cliente_tag}_#{bodega_tag}_s#{semana_desde}_#{anio_desde}_a_s#{semana_hasta}_#{anio_hasta}_#{token}"
      out_path = File.join(reports_dir, "#{file_id}.#{ext}")

      ok, err = ocupacion_export_to_file(sql, out_path, fmt)
      unless ok
         File.delete(out_path) rescue nil
         render :text => "Error generando reporte: #{err}", :status => 500
         return
      end

      redirect_to "/reportes/ocupacion_descargar/#{file_id}?format=#{ext}"
   end

   def ocupacion_descargar
      id = params[:id].to_s
      fmt = params[:format].to_s.downcase

      unless fmt == "csv" || fmt == "xls"
         render :text => "Archivo invalido", :status => 400
         return
      end

      unless id =~ /\A[a-zA-Z0-9_\-]+\z/
         render :text => "Archivo invalido", :status => 400
         return
      end

      path = File.join(RAILS_ROOT, "tmp", "reportes", "#{id}.#{fmt}")
      unless File.exist?(path)
         render :text => "Archivo no encontrado o ya expiro", :status => 404
         return
      end

      if fmt == "xls"
         send_file path, :type => "application/vnd.ms-excel", :filename => "#{id}.xls", :disposition => "attachment"
      else
         send_file path, :type => "text/csv; charset=utf-8", :filename => "#{id}.csv", :disposition => "attachment"
      end
   end

   # GET /reportes/ocupacion_mensual
   # GET /reportes/ocupacion_mensual?mes_desde=1&anio_desde=2026&mes_hasta=3&anio_hasta=2026&format=csv
   def ocupacion_mensual
      if params[:format].nil? || params[:format].to_s.strip == ""
         y = Date.today.year
         @anio_desde_default = y
         @anio_hasta_default = y
         @mes_desde_default = 1
         @mes_hasta_default = Date.today.month
         @anios = ((y - 5)..(y + 1)).to_a

         @cliente_default =
            if session[:usuario] && session[:usuario].cliente_id.to_i > 0
               session[:usuario].cliente_id
            else
               nil
            end

         if @cliente_default.present?
            @clientes = Cliente.find(:all, :conditions => ["id = ?", @cliente_default], :order => "nombre")
         else
            @clientes = Cliente.find(:all, :order => "nombre")
         end

         render :action => "ocupacion_mensual"
         return
      end

      fmt = params[:format].to_s.downcase.strip
      unless fmt == "csv" || fmt == "xls"
         render :text => "Formato invalido. Use format=csv o format=xls", :status => 400
         return
      end

      mes_desde = ocupacion_mes_param(params[:mes_desde])
      mes_hasta = ocupacion_mes_param(params[:mes_hasta])
      anio_desde = ocupacion_anio_param(params[:anio_desde])
      anio_hasta = ocupacion_anio_param(params[:anio_hasta])
      if mes_desde.nil? || mes_hasta.nil? || anio_desde.nil? || anio_hasta.nil?
         render :text => "Meses o anios invalidos", :status => 400
         return
      end

      periodos = ocupacion_periodos_mensuales(mes_desde, anio_desde, mes_hasta, anio_hasta)
      if periodos.empty?
         render :text => "Rango de meses invalido", :status => 400
         return
      end

      cliente_id = params[:cliente_id].to_s.strip
      if session[:usuario] && session[:usuario].cliente_id.to_i > 0
         cliente_id = session[:usuario].cliente_id.to_s
      end
      cliente_id = "" if cliente_id == "0"
      unless cliente_id == "" || ocupacion_positive_int(cliente_id)
         render :text => "Parametro 'cliente_id' invalido", :status => 400
         return
      end

      bodega_id = params[:bodega_id].to_s.strip
      bodega_id = "" if bodega_id == "2"
      unless bodega_id == "" || ocupacion_positive_or_zero_int(bodega_id)
         render :text => "Parametro 'bodega_id' invalido", :status => 400
         return
      end

      sql = ocupacion_build_query(periodos, cliente_id, bodega_id, "Mes")
      reports_dir = File.join(RAILS_ROOT, "tmp", "reportes")
      FileUtils.mkdir_p(reports_dir)
      kardex_cleanup_old_reports(reports_dir, 24 * 60 * 60)

      ext = (fmt == "xls" ? "xls" : "csv")
      token = (SecureRandom.hex(8) rescue rand(10_000_000).to_s)
      cliente_tag = cliente_id.blank? ? "todos" : "cliente#{cliente_id}"
      bodega_tag = bodega_id.blank? ? "todas" : "bodega#{bodega_id}"
      file_id = "ocupacion_mensual_#{cliente_tag}_#{bodega_tag}_m#{mes_desde}_#{anio_desde}_a_m#{mes_hasta}_#{anio_hasta}_#{token}"
      out_path = File.join(reports_dir, "#{file_id}.#{ext}")

      ok, err = ocupacion_export_to_file(sql, out_path, fmt)
      unless ok
         File.delete(out_path) rescue nil
         render :text => "Error generando reporte: #{err}", :status => 500
         return
      end

      redirect_to "/reportes/ocupacion_descargar/#{file_id}?format=#{ext}"
   end



   def r01bk
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if session[:usuario].permiso!=2
         if @bodega_id==""
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
         else
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=?",@fecha_ini,@fecha_fin,@bodega_id])
         end
      else
         if @bodega_id==""
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and cliente_id = ? ",@fecha_ini,@fecha_fin,session[:usuario].cliente_id])
         else
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? and cliente_id = ?",@fecha_ini,@fecha_fin,@bodega_id,session[:usuario].cliente_id])
         end
      end
      @contenedores =@inventarios.collect(&:contenedor).uniq
      render 'r01',:layout=>"simple"
   end

   def r01
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @bodega_id!=""
         @condicion=@condicion+2
      end

      if @condicion==0
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
      end
      if @condicion==1
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and cliente_id=?",@fecha_ini,@fecha_fin,@cliente_id])
      end
      if @condicion==2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? ",@fecha_ini,@fecha_fin,@bodega_id])
      end
      if @condicion==3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? and cliente_id = ?",@fecha_ini,@fecha_fin,@bodega_id,@cliente_id])
      end
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size

      #@contenedores =@inventarios.collect(&:contenedor).uniq

      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size

      @resumen_cont=Array.new
      @inventarios_contenedores=@inventarios.group_by{|i| i.contenedor}
      @inventarios_contenedores.each do |contenedor, inventarios|
         cantidad=inventarios.collect(&:orden_ml).uniq.count
         ordenes=inventarios.collect(&:orden_ml).uniq.join(", ")
         @resumen_cont<<[contenedor,cantidad,ordenes]
      end
      @total_cont=@inventarios.collect(&:orden_ml).uniq.count

      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r01',:layout=>"excel"
      else
         render 'r01',:layout=>"simple"
      end


   end



   def r02
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @bodega_id!=""
         @condicion=@condicion+2
      end

      if @condicion==0
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
      end
      if @condicion==1
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and cliente_id=?",@fecha_ini,@fecha_fin,@cliente_id])
      end
      if @condicion==2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? ",@fecha_ini,@fecha_fin,@bodega_id])
      end
      if @condicion==3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? and cliente_id = ?",@fecha_ini,@fecha_fin,@bodega_id,@cliente_id])
      end
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size

      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size

      #        @contenedores =@inventarios.collect(&:contenedor).uniq


      @resumen_cont=Array.new
      @inventarios_contenedores=@inventarios.group_by{|i| i.contenedor}
      @inventarios_contenedores.each do |contenedor, inventarios|
         cantidad=inventarios.collect(&:orden_ml).uniq.count
         ordenes=inventarios.collect(&:orden_ml).uniq.join(", ")
         @resumen_cont<<[contenedor,cantidad,ordenes]
      end
      @total_cont=@inventarios.collect(&:orden_ml).uniq.count

      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r02',:layout=>"excel"
      else
         render 'r02',:layout=>"simple"
      end
   end



   def r02bk
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      if session[:usuario].permiso!=2
         if @bodega_id==""
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? ",@fecha_ini,@fecha_fin])
         else
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=?",@fecha_ini,@fecha_fin,@bodega_id])
         end
      else
         if @bodega_id==""
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and cliente_id = ? ",@fecha_ini,@fecha_fin,session[:usuario].cliente_id])
         else
            @inventarios=Inventario.find(:all,:conditions=>["ingreso between ? and ? and bodega=? and cliente_id = ?",@fecha_ini,@fecha_fin,@bodega_id,session[:usuario].cliente_id])
         end
      end
      @contenedores =@inventarios.collect(&:contenedor).uniq
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r02',:layout=>"excel"
      else
         render 'r02',:layout=>"simple"
      end
   end

   def r03
      @fecha_ini = Time.now.beginning_of_day
      @fecha_fin = Time.now
      @bodega_id=params[:bodega][:id]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @bodega_id!=""
         @condicion=@condicion+2
      end

      if @condicion==0
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? ",@fecha_ini,@fecha_fin])
      end
      if @condicion==1
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id = ?",@fecha_ini,@fecha_fin,@cliente_id],:joins=>:inventario)
      end
      if @condicion==2
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@bodega_id],:joins=>:inventario)
      end
      if @condicion==3
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id = ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@cliente_id,@bodega_id],:joins=>:inventario)
      end
      @metros=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      #@contenedores =@detalles.collect(&:contenedor).uniq
      @resumen_cont=Array.new
      @detalles_contenedores=@detalles.group_by{|i| i.contenedor}
      @detalles_contenedores.each do |contenedor, detalles|
         cantidad=detalles.collect(&:orden_ml).uniq.count
         ordenes=detalles.collect(&:orden_ml).uniq.join(", ")
         @resumen_cont<<[contenedor,cantidad,ordenes]
      end
      @total_cont=@detalles.collect(&:orden_ml).uniq.count
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r03',:layout=>"excel"
      else
         render 'r03',:layout=>"simple"
      end
   end

   def r04

      @fecha_ini=DateTime.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_fin=DateTime.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i,23,59,59,-(6.0/24.0)).utc
      #@fecha_ini ||= Time.now-1.day
      #@fecha_fin ||= Time.now
      #@fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      #@fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]

       if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @bodega_id!=""
         @condicion=@condicion+2
      end

      if @condicion==0
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? ",@fecha_ini,@fecha_fin],:order=>"fecha")
      end
      if @condicion==1
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id = ?",@fecha_ini,@fecha_fin,@cliente_id],:joins=>:inventario,:order=>"fecha")
      end
      if @condicion==2
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@bodega_id],:joins=>:inventario,:order=>"fecha")
      end
      if @condicion==3
         @detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id = ? and inventarios.bodega=?",@fecha_ini,@fecha_fin,@cliente_id,@bodega_id],:joins=>:inventario,:order=>"fecha")
      end
      @metros=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @resumen_cont=Array.new
      @detalles_contenedores=@detalles.group_by{|i| i.contenedor}
      @detalles_contenedores.each do |contenedor, detalles|
         cantidad=detalles.collect(&:orden_ml).uniq.count
         ordenes=detalles.collect(&:orden_ml).uniq.join(", ")
         @resumen_cont<<[contenedor,cantidad,ordenes]
      end
      @total_cont=@detalles.collect(&:orden_ml).uniq.count

      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r04',:layout=>"excel"
      else
         render 'r04',:layout=>"simple"
      end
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
			cliente=session[:usuario].cliente_id.to_i
	      @orden=params[:forma][:orden]
			@formato=params[:forma][:formato]
         @copias=params[:forma][:copias]
			
			if @orden.size>0
				if cliente > 0
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",@orden,cliente])	
	   		   @detalles=Detalle.find(:all,:conditions=>["detalles.orden_ml = ? and inventarios.cliente_id = ?",@orden,cliente],:joins=>:inventario)

# 					@detalles=Detalle.find(:all,:conditions=>["fecha between ? and ? and inventarios.cliente_id = ?",@fecha_ini,@fecha_fin,@cliente_id],:joins=>:inventario)
				else
		         @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])	
	   		   @detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",@orden])
				end
	   		   orde=Orden.find(:first,:conditions=>["orden = ?",@orden])
			      if orde
	   		      orde.impreso=1
	   		      orde.save
	   		   end
	   		   @usuario = session[:usuario].usu.upcase
	  		   	if @formato=="1"
                  if @copias!="1"
      		   	   render 'r05',:layout=>"orden" if @inventarios.size!=0 and @detalles.size==0 
                     render 'r06',:layout=>"orden" if @detalles.size!=0 and @inventarios.size==0
      		   	   render 'r08',:layout=>"orden" if @detalles.size!=0 and @inventarios.size!=0
      		   	   render 'r08',:layout=>"orden" if @detalles.size==0 and @inventarios.size==0
                  else
                     render 'r05a',:layout=>"orden" if @inventarios.size!=0 and @detalles.size==0
                     render 'r06a',:layout=>"orden" if @detalles.size!=0 and @inventarios.size==0
                     render 'r08a',:layout=>"orden" if @detalles.size!=0 and @inventarios.size!=0
                     render 'r08a',:layout=>"orden" if @detalles.size==0 and @inventarios.size==0
                  end
   		   	else
   		   	   if @inventarios.size!=0 and @detalles.size==0
   		   	      send_data Imporden.orden(@orden,@usuario),:filename=>'orden.pdf',:type=>'application/pdf', :disposition=>'inline'
   		   	   else
   		   	      if @inventarios.size==0 and @detalles.size!=0
   		   	         send_data Impordens.orden(@orden,@usuario),:filename=>'orden.pdf',:type=>'application/pdf', :disposition=>'inline'
   		   	      else
   		   	         render 'r08',:layout=>"orden"
   		   	      end
   		   	   end
   		   	end
			
			else
				 render 'r08',:layout=>"orden"
			end
   end

  def impresion
      @orden=params[:orden]
      @usuario = session[:usuario].usu.upcase
		render 'p05'
   end


   def r09

	      @orden=params[:forma][:orden]
         @formato=params[:forma][:formato]
			cliente=session[:usuario].cliente_id.to_i
				if cliente > 0
					@inventarios=Inventario.find(:all,:conditions=>["orden_ml = ? and cliente_id = ?",@orden,cliente])	
				else
			      @inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",@orden])
				end
      @usuario = session[:usuario].usu.upcase
      if @formato=="1"
         if @inventarios.size!=0
            send_data Etiqueta.orden(@orden),:filename=>'etiquetas.pdf',:type=>'application/pdf', :disposition=>'inline'
         else
            render 'r08',:layout=>"orden"
         end
      else
         if @inventarios.size!=0
            send_data Etiquetapeq.orden(@orden),:filename=>'etiquetas.pdf',:type=>'application/pdf', :disposition=>'inline'
         else
            render 'r08',:layout=>"orden"
         end
      end
   end


   def r07
      @descripcion=params[:inventario][:descripcion]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
      end


      if @condicion==0
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and (status=2 or bodega=0)"],:order=>"cliente_id, descripcion DESC")
      end

      if @condicion==1
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and (status=2 or bodega=0) and inventarios.cliente_id=?",@cliente_id],:order=>"cliente_id, descripcion DESC")
      end

      if @condicion==3
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and (status=2 or bodega=0) and inventarios.descripcion=?",@descripcion],:order=>"cliente_id, descripcion DESC")
      end

      if @condicion==4
         @columnas=1
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and (status=2 or bodega=0) and cliente_id=? and inventarios.descripcion=?",@cliente_id,@descripcion],:order=>"cliente_id, descripcion DESC")
      end
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'r07',:layout=>"excel"
      else
         render 'r07'
      end

   end



   def m02
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso,poliza DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=?",@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm02',:layout=>"excel"
      else
         render 'm02'
      end
   end




   def mh02
      @fecha_ini=Date.new(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i) rescue nil
      @fecha_fin=Date.new(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i) rescue nil
      @fecha_ini ||= Date.current
      @fecha_fin ||= Date.current
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=?",@fecha_ini,@fecha_fin],:order=>"ingreso,poliza DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and inventarios.cliente_id=?",@fecha_ini,@fecha_fin,@cliente_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and inventarios.poliza=?",@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and inventarios.bodega=?",@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso>=? and ingreso<=? and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'mh02',:layout=>"excel"
      else
         render 'mh02'
      end
   end


   def m03
      @bodega_id=params[:bodega][:id]
      @descripcion=params[:inventario][:descripcion].to_s
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
         @descripcion=@descripcion.strip.upcase
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0 "],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==3
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and upper(trim(descripcion))=?",@descripcion],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==4
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and upper(trim(descripcion))=?",@cliente_id,@descripcion],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==8
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and upper(trim(descripcion))=? and inventarios.bodega=?",@descripcion,@bodega_id],:order=>"ingreso, descripcion DESC")
      end

      if @condicion==9
         @columnas=1
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and upper(trim(descripcion))=? and inventarios.bodega=?",@cliente_id,@descripcion,@bodega_id],:order=>"ingreso, descripcion DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm03',:layout=>"excel"
      else
         render 'm03'
      end
   end

   def m04
      @bodega_id=params[:bodega][:id]
      @descripcion=params[:inventario][:descripcion]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
         @descripcion=@descripcion.strip.upcase
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0 "],:order=>"descripcion DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"descripcion DESC")
      end

      if @condicion==3
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and upper(inventarios.descripcion)=?",@descripcion],:order=>"descripcion DESC")
      end

      if @condicion==4
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and upper(inventarios.descripcion)=?",@cliente_id,@descripcion],:order=>"descripcion DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"descripcion DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"descripcion DESC")
      end

      if @condicion==8
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and upper(inventarios.descripcion)=? and inventarios.bodega=?",@descripcion,@bodega_id],:order=>"descripcion DESC")
      end

      if @condicion==9
         @columnas=1
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and upper(inventarios.descripcion)=? and inventarios.bodega=?",@cliente_id,@descripcion,@bodega_id],:order=>"descripcion DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      render 'm04'
   end

   def m04a
      @bodega_id=params[:bodega][:id]
      @descripcion=params[:inventario][:descripcion].to_s
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
         @descripcion=@descripcion.strip.upcase
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:order=>"descripcion, ingreso DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==3
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["upper(trim(descripcion))=?",@descripcion],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==4
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and upper(trim(descripcion))=?",@cliente_id,@descripcion],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==8
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["upper(trim(descripcion))=? and inventarios.bodega=?",@descripcion,@bodega_id],:order=>"descripcion, ingreso DESC")
      end

      if @condicion==9
         @columnas=1
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and upper(trim(descripcion))=? and inventarios.bodega=?",@cliente_id,@descripcion,@bodega_id],:order=>"descripcion, ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      logger.info "Condicion ***** "+@condicion.to_s
      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm04',:layout=>"excel"
      else
         render 'm04'
      end
   end

   def m05a
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"ingreso, poliza")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, poliza")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=?",@poliza],:order=>"ingreso, poliza")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"ingreso, poliza")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"ingreso, poliza")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm05',:layout=>"excel"
      else
         render 'm05'
      end
   end

 def mh05a
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"ingreso, poliza")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, poliza")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=?",@poliza],:order=>"ingreso, poliza")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"ingreso, poliza")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"ingreso, poliza")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"ingreso, poliza")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'mh05',:layout=>"excel"
      else
         render 'mh05'
      end
   end

   def m05p
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"poliza, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=?",@poliza],:order=>"poliza,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"poliza,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"poliza,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm05p',:layout=>"excel"
      else
         render 'm05p'
      end
   end


   def m05
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0 "],:order=>"poliza, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=?",@poliza],:order=>"poliza,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"poliza,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"poliza,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"poliza,ingreso DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm05',:layout=>"excel"
      else
         render 'm05'
      end
   end

   def m08
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"poliza, ingreso")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"poliza, ingreso")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=?",@poliza],:order=>"poliza, ingreso")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"poliza, ingreso")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"poliza, ingreso")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"poliza, ingreso")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"poliza, ingreso")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"poliza, ingreso")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      render 'm08',:layout=>"simple"
   end

   def colocar_productos
      if params[:cliente].to_i>0
         @productos=Inventario.find(:all, :select => "distinct(descripcion)", :conditions=> ["cliente_id = ?",params[:cliente].to_i], :order => "upper(descripcion)")
      else
         @productos=Inventario.find(:all, :select => "distinct(descripcion)", :order => "upper(descripcion)")
      end
      render :update do |page|
         page.replace_html 'seleccion_producto', collection_select(:inventario,:descripcion1, @productos,:descripcion,:descripcion, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_productos1" }, :with => "'cliente=' + this.value")})
      end
   end

   def colocar_productos2
      if params[:cliente].to_i>0
         @productos=Inventario.find(:all, :select => "distinct(descripcion)", :conditions=> ["cliente_id = ?",params[:cliente].to_i], :order => "upper(descripcion)")
      else
         @productos=Inventario.find(:all, :select => "distinct(descripcion)", :order => "upper(descripcion)")
      end
      render :update do |page|
         page.replace_html 'seleccion_producto', collection_select(:inventario,:descripcion, @productos,:descripcion,:descripcion, {:include_blank => 'Todas'})
      end
   end


   def prueba
      @parametros = params

      render 'prueba',:layout=>"prueba"
   end


   def ir01
      @bodega_id=params[:bodega][:id].to_s
      @lote=params[:forma][:lote].to_s
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id].to_s
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @lote!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, lotes DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, lotes DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and lotes=?",@lote],:order=>"ingreso, lotes DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.lotes=?",@cliente_id,@lote],:order=>"ingreso, lotes DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, lotes DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, lotes DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.lotes=? and inventarios.bodega=?",@lote,@bodega_id],:order=>"ingreso, lotes DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@lote,@bodega_id],:order=>"ingreso, lotes DESC")
      end
      logger.info "CONDICION -----> "+@condicion.to_s
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir01',:layout=>"excel"
      else
         render 'ir01'
      end
   end

   def ir02
      @bodega_id=params[:bodega][:id]
      @codigo_producto=params[:forma][:codigo_producto]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @codigo_producto!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, codigo_producto")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, codigo_producto")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.codigo_producto=?",@codigo_producto],:order=>"ingreso, codigo_producto")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.codigo_producto=?",@cliente_id,@codigo_producto],:order=>"ingreso, codigo_producto")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, codigo_producto")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, codigo_producto")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.codigo_producto=? and inventarios.bodega=?",@codigo_producto,@bodega_id],:order=>"ingreso, codigo_producto")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@codigo_producto,@bodega_id],:order=>"ingreso, codigo_producto")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir02',:layout=>"excel"
      else
         render 'ir02'
      end
   end


   def ir03
      @bodega_id=params[:bodega][:id]
      @presentacion=params[:forma][:presentacion].to_s
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @presentacion!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.presentacion=?",@presentacion],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.presentacion=?",@cliente_id,@presentacion],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.presentacion=? and inventarios.bodega=?",@presentacion,@bodega_id],:order=>"presentacion, ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@presentacion,@bodega_id],:order=>"presentacion, ingreso DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir03',:layout=>"excel"
      else
         render 'ir03'
      end
   end


   def ir04
      @bodega_id=params[:bodega][:id]
      @factura=params[:forma][:factura]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @factura!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, factura")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, factura")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.factura=?",@factura],:order=>"ingreso, factura")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.factura=?",@cliente_id,@factura],:order=>"ingreso, factura")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, factura")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, factura")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.factura=? and inventarios.bodega=?",@factura,@bodega_id],:order=>"ingreso, factura")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@factura,@bodega_id],:order=>"ingreso, factura")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir04',:layout=>"excel"
      else
         render 'ir04'
      end
   end
   
   def ir05
      @bodega_id=params[:bodega][:id].to_s
      @orden_compra=params[:forma][:orden_compra]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @orden_compra!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, orden_compra")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, orden_compra")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.orden_compra=?",@orden_compra],:order=>"ingreso, orden_compra")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.orden_compra=?",@cliente_id,@orden_compra],:order=>"ingreso, orden_compra")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, orden_compra")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, orden_compra")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.orden_compra=? and inventarios.bodega=?",@orden_compra,@bodega_id],:order=>"ingreso, orden_compra")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.orden_compra=? and inventarios.bodega=?",@cliente_id,@orden_compra,@bodega_id],:order=>"ingreso, orden_compra")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir05',:layout=>"excel"
      else
         render 'ir05'
      end
   end



   def ir06
      @bodega_id=params[:bodega][:id].to_s
      @almacen=params[:forma][:almacen]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @almacen!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, almacen_id")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, almacen_id")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.almacen_id=?",@almacen],:order=>"ingreso, almacen_id")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.almacen_id=?",@cliente_id,@almacen],:order=>"ingreso, almacen_id")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, almacen_id")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, almacen_id")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.almacen_id = ? and inventarios.bodega=?",@almacen,@bodega_id],:order=>"ingreso, almacen_id")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.almacen_id=? and inventarios.bodega=?",@cliente_id,@almacen,@bodega_id],:order=>"ingreso, almacen_id")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'ir06',:layout=>"excel"
      else
         render 'ir06'
      end
   end



   def kr01
      @bodega_id=params[:bodega][:id]
		@lote=params[:forma][:lote].to_s
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id].to_s
         @formato=params[:forma][:formato].to_s
      else
         @cliente_id=session[:usuario].cliente_id.to_s
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @lote!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"lotes, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=?",@cliente_id],:order=>"lotes,ingreso DESC")
      end

      if @condicion==3
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["lotes=?",@lote],:order=>"lotes,ingreso DESC")
      end

      if @condicion==4
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and lotes=?",@cliente_id,@lote],:order=>"lotes,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["bodega=?",@bodega_id],:order=>"lotes,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and bodega=?",@cliente_id,@bodega_id],:order=>"lotes,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["lotes=? and bodega=?",@lote,@bodega_id],:order=>"lotes,ingreso DESC")
      end

      if @condicion==9
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and lotes=? and bodega=?",@cliente_id,@lote,@bodega_id],:order=>"lotes,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      logger.info "CONDICION ----> kr01 "+@condicion.to_s+" --- LOTE -->"+@lote.to_s
      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'kr01',:layout=>"excel"
      else
         render 'kr01'
      end
   end

   def kr02
      @bodega_id=params[:bodega][:id]
      @codigo_producto=params[:forma][:codigo_producto]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @codigo_producto!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"codigo_producto, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.codigo_producto=?",@codigo_producto],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.codigo_producto=?",@cliente_id,@codigo_producto],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.codigo_producto=? and inventarios.bodega=?",@codigo_producto,@bodega_id],:order=>"codigo_producto,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.codigo_producto=? and inventarios.bodega=?",@cliente_id,@codigo_producto,@bodega_id],:order=>"codigo_producto,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'kr02',:layout=>"excel"
      else
         render 'kr02'
      end
   end

   def kr03
      @bodega_id=params[:bodega][:id]
      @presentacion=params[:forma][:presentacion]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @presentacion!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"presentacion, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.presentacion=?",@presentacion],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.presentacion=?",@cliente_id,@presentacion],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.presentacion=? and inventarios.bodega=?",@presentacion,@bodega_id],:order=>"presentacion,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.presentacion=? and inventarios.bodega=?",@cliente_id,@presentacion,@bodega_id],:order=>"presentacion,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'kr03',:layout=>"excel"
      else
         render 'kr03'
      end
   end

   def kr04
      @bodega_id=params[:bodega][:id]
      @factura=params[:forma][:factura]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @factura!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"factura, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"factura,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.factura=?",@factura],:order=>"factura,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.factura=?",@cliente_id,@factura],:order=>"factura,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"factura,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"factura,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.factura=? and inventarios.bodega=?",@factura,@bodega_id],:order=>"factura,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.factura=? and inventarios.bodega=?",@cliente_id,@factura,@bodega_id],:order=>"factura,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'kr04',:layout=>"excel"
      else
         render 'kr04'
      end
   end

   def kr05
      @bodega_id=params[:bodega][:id]
      @orden=params[:forma][:orden_compra]
      @orden_compra=params[:forma][:orden_compra]
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
         @formato=params[:forma][:formato]
      else
         @cliente_id=session[:usuario].cliente_id
         @formato=0
      end

      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @orden!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=5
         @inventarios=Inventario.find(:all,:order=>"orden_compra, ingreso DESC")
      end

      if @condicion==1
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.cliente_id=?",@cliente_id],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.orden_compra=?",@orden_compra],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.orden_compra=?",@cliente_id,@orden_compra],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.bodega=?",@bodega_id],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["inventarios.orden_compra=? and inventarios.bodega=?",@orden_compra,@bodega_id],:order=>"orden_compra,ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["cliente_id=? and inventarios.orden_compra=? and inventarios.bodega=?",@cliente_id,@orden_compra,@bodega_id],:order=>"orden_compra,ingreso DESC")
      end
      if @formato!="1"
         @inventarios.reject!{|x| x.saldo_tarimas<=0 and x.saldo_unidades<=0}
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end

      @metrosi=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @detalles=Detalle.find(:all, :conditions=>{:inventario_id => @inventarios.id})
      @metrosd=@detalles.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'kr05',:layout=>"excel"
      else
         render 'kr05'
      end
   end

   def hr01
         #@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i)+6.hours	
			@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      @bodega2_id=@bodega_id
      if @bodega_id!=""
         @condicion=@condicion+5
         if @bodega_id="4"
             @bodega2_id="0"
	 end
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? ",@fecha_],:order=>"ingreso,poliza DESC")
      end
 logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")

      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=?",@fecha_,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=?",@fecha_,@cliente_id,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@cliente_id,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@poliza,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@cliente_id,@poliza,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'hr01',:layout=>"excel"
      else
         render 'hr01'
      end
   end


   def htr01
         #@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i)+6.hours	
			@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? ",@fecha_],:order=>"ingreso,poliza DESC")
      end
 logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")

      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=?",@fecha_,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=?",@fecha_,@cliente_id,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.bodega=?",@fecha_,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.bodega=?",@fecha_,@cliente_id,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=? and inventarios.bodega=?",@fecha_,@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@fecha_,@cliente_id,@poliza,@bodega_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'htr01',:layout=>"excel"
      else
         render 'htr01'
      end
   end


   def hr02
         #@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i)+6.hours	
			@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
     @bodega2_id=@bodega_id
      if @bodega_id!=""
         @condicion=@condicion+5
         if @bodega_id="4"
             @bodega2_id="0"
	 end
      end

     
      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? ",@fecha_],:order=>"ingreso,poliza DESC")
      end
 logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")

      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=?",@fecha_,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=?",@fecha_,@cliente_id,@poliza],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@cliente_id,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.poliza=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@poliza,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.poliza=? and (inventarios.bodega=? or inventarios.bodega=?)",@fecha_,@cliente_id,@poliza,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'hr02',:layout=>"excel"
      else
         render 'hr02'
      end
   end

def hr03
      @fecha1_=DateTime.new(params[:fecha1_][:year].to_i,params[:fecha1_][:month].to_i,params[:fecha1_][:day].to_i)+6.hours
      @fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i)+6.hours	
		#@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @fecha1_ ||= Time.now
      @descripcion = params[:inventario][:descripcion].to_s
      #@descripcion = "BARB 16-RING 16W RING"
      @bodega_id=params[:bodega][:id]
      
      if (params[:cliente][:id].nil? rescue true)
                     @cliente_id=session[:usuario].cliente_id
      else
     
            if (session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5) 
                  @cliente_id=params[:cliente][:id]
            else
                  @cliente_id=session[:usuario].cliente_id
            end
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @descripcion!=""
         @condicion=@condicion+3
      end
     @bodega2_id=@bodega_id
      if @bodega_id!=""
         @condicion=@condicion+5
         if @bodega_id="4"
             @bodega2_id="0"
	 end
      end

     
      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and inventarios.bodega <> 4",@fecha_],:order=>"ingreso,poliza DESC")
      end
 logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.cliente_id=? and inventarios.bodega <> 4",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")

      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and upper(trim(descripcion))=? and inventarios.bodega <> 4 ",@fecha_,@descripcion],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and upper(trim(descripcion))=? and inventarios.bodega <> 4 ",@fecha_,@cliente_id,@descripcion],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (inventarios.bodega=? or inventarios.bodega=?) and inventarios.bodega <> 4",@fecha_,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and (inventarios.bodega=? or inventarios.bodega=?) and inventarios.bodega <> 4",@fecha_,@cliente_id,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and upper(trim(descripcion))=?  and (inventarios.bodega=? or inventarios.bodega=?) and inventarios.bodega <> 4",@fecha_,@descripcion,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and upper(trim(descripcion))=?  and (inventarios.bodega=? or inventarios.bodega=?) and inventarios.bodega <> 4",@fecha_,@cliente_id,@descripcion,@bodega_id,@bodega2_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'hr03',:layout=>"excel"
      else
         render 'hr03'
      end
   end

  def hrbk02
         #@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i)+6.hours	
		@fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
     @bodega2_id=@bodega_id
      if @bodega_id!=""
         @condicion=@condicion+5
         if @bodega_id="4"
             @bodega2_id="0"
	 end
      end

     
      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? ",@fecha_],:order=>"ingreso,poliza DESC")
      end
 logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"ingreso,poliza DESC")

      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and upper(trim(descripcion))=?",@fecha_,@descripcion],:order=>"ingreso,poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and upper(trim(descripcion))=?",@fecha_,@cliente_id,@descricpion],:order=>"ingreso,poliza DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and inventarios.bodega=?",@fecha_,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and inventarios.bodega=?",@fecha_,@cliente_id,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and upper(trim(descripcion))=? and inventarios.bodega=?",@fecha_,@descripcion,@bodega_id],:order=>"ingreso,poliza DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <= ? and cliente_id=? and upper(trim(descripcion))=? and inventarios.bodega=?",@fecha_,@cliente_id,@descripcion,@bodega_id],:order=>"ingreso,poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'hr02',:layout=>"excel"
      else
         render 'hr02'
      end
   end


   def hr02n
      @fecha_=DateTime.new(params[:fecha_][:year].to_i,params[:fecha_][:month].to_i,params[:fecha_][:day].to_i,0,0,0,-(6.0/24.0)).utc
      @fecha_ ||= Time.now
      @bodega_id=params[:bodega][:id]
      @poliza=params[:forma][:poliza]
      if session[:usuario].permiso==0 or session[:usuario].permiso==4 or session[:usuario].permiso==5
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? ",@fecha_],:order=>"poliza, ingreso DESC")
      end
      logger.info "	condicion ******************** "+@condicion.to_s
      if @condicion==1
         @columnas=3
#         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"poliza, ingreso DESC")
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and inventarios.cliente_id=?",@fecha_,@cliente_id],:order=>"poliza, ingreso DESC")
 
      end


      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=?",@fecha_,@poliza],:order=>"poliza, ingreso DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=?",@fecha_,@cliente_id,@poliza],:order=>"poliza, ingreso DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@fecha_,@bodega_id],:order=>"poliza, ingreso DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@fecha_,@cliente_id,@bodega_id],:order=>"poliza, ingreso DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=? and inventarios.bodega=?",@fecha_,@poliza,@bodega_id],:order=>"poliza, ingreso DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["ingreso <=? and (saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@fecha_,@cliente_id,@poliza,@bodega_id],:order=>"poliza,ingreso DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      @orden=@inventarios.select {|n| n.orden_compra!="" and n.orden_compra.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'hr02',:layout=>"excel"
      else
         render 'hr02'
      end
   end


   def m09
      @bodega_id=params[:bodega][:id]
      @poliza=""
      if session[:usuario].cliente_id.to_i==0
         @cliente_id=params[:cliente][:id]
      else
         @cliente_id=session[:usuario].cliente_id
      end
      @condicion=0
      if @cliente_id!=""
         @condicion=@condicion+1
      end
      if @poliza!=""
         @condicion=@condicion+3
      end
      if @bodega_id!=""
         @condicion=@condicion+5
      end

      if @condicion==0
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["saldo_tarimas>0 or saldo_unidades>0"],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==1
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.cliente_id=?",@cliente_id],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==3
         @columnas=4
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=?",@poliza],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==4
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=?",@cliente_id,@poliza],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==5
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.bodega=?",@bodega_id],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==6
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.bodega=?",@cliente_id,@bodega_id],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==8
         @columnas=3
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and inventarios.poliza=? and inventarios.bodega=?",@poliza,@bodega_id],:order=>"ingreso, cliente_id, poliza DESC")
      end

      if @condicion==9
         @columnas=2
         @inventarios=Inventario.find(:all,:conditions=>["(saldo_tarimas>0 or saldo_unidades>0) and cliente_id=? and inventarios.poliza=? and inventarios.bodega=?",@cliente_id,@poliza,@bodega_id],:order=>"ingreso, cliente_id, poliza DESC")
      end
      @unico="no"
      if (@inventarios.size==1 and @inventarios.first.saldo_unidades==1)
         @unico="si"
      end
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      if params[:formato][:dato].to_i==1
         headers['Content-Type']="application/vnd.ms-excel"
         headers['Content-Disposition']='attachment;filename="reporte.xls"'
         headers['Cache-Control']=''
         render 'm09',:layout=>"excel"
      else
         render 'm09'
      end
   end

   def mostrar_codigos
 		cliente=params[:cliente]
	  	if params[:cliente].to_s!=""
      	@codigos=Cliente.find(params[:cliente]).codigos_unicos
		else
  			@codigos=Inventario.codigos_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:codigo_producto1, @codigos, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_codigos1" }, :with => "'cliente=' + this.value")})
      end

   end

  def mostrar_codigos2
 		cliente=params[:cliente]
	  	if params[:cliente].to_s!=""
      	@codigos=Cliente.find(params[:cliente]).codigos_unicos
		else
  			@codigos=Inventario.codigos_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:codigo_producto, @codigos, {:include_blank => 'Todas'})
      end

   end
   
    def mostrar_almacen2
 		cliente=params[:cliente]
	  	if params[:cliente].to_s!=""
      	@almacen=Cliente.find(params[:cliente]).almacen_unicos
      	@almacenes=Almacen.find(:all, :conditions=>{:id=>@almacen})
		else
  			@almacenes=Almacen.all
	  end
      render :update do |page|
         page.replace_html 'forma', collection_select(:forma, :almacen, @almacenes,:id, :nombre, {:include_blank => 'Todos'})
      end

   end

  def mostrar_codigos1
 		cliente=params[:cliente]
      render :update do |page|
         page.replace_html 'codigo_', text_field(:forma, :codigo_producto, :size=>8, :value=>cliente)
      end

   end
   
   def mostrar_presen1
 		cliente=params[:cliente]
      render :update do |page|
         page.replace_html 'presen_', text_field(:forma, :presentacion, :size=>8, :value=>cliente)
      end

   end
   
     def mostrar_productos1
 		cliente=params[:cliente].strip
      render :update do |page|
			 page.replace_html 'producto_', text_field(:inventario, :descripcion, :size=>70, :value=>cliente)
      end

   end
   
     def mostrar_lotes1
 		cliente=params[:cliente].strip
      render :update do |page|
         page.replace_html 'lote_', text_field(:forma, :lote, :size=>18, :value=>cliente)
      end

   end
   
   def mostrar_orden1
 		cliente=params[:cliente].strip
      render :update do |page|
         page.replace_html 'orden_', text_field(:forma, :orden_compra, :size=>18, :value=>cliente)
      end

   end
   
   def mostrar_facturas1
 		cliente=params[:cliente].strip
      render :update do |page|
         page.replace_html 'factura_', text_field(:forma, :facturas, :size=>18, :value=>cliente)
      end

   end

   def mostrar_facturas
 		cliente=params[:cliente]
	  	if params[:cliente].to_s!=""
      	 @codigos=Cliente.find(params[:cliente]).facturas_unicas
		else
  			@codigos=Inventario.facturas_unicas
	  end
	  
     
      render :update do |page|
         page.replace_html 'forma', select(:forma,:factura, @codigos, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_facturas1" }, :with => "'cliente=' + this.value")})
      end

   end
   
    def mostrar_facturas2
 		cliente=params[:cliente]
	  	if params[:cliente].to_s!=""
      	 @codigos=Cliente.find(params[:cliente]).facturas_unicas
		else
  			@codigos=Inventario.facturas_unicas
	  end
	  
     
      render :update do |page|
         page.replace_html 'forma', select(:forma,:factura, @codigos, {:include_blank => 'Todas'})
      end

   end

  def mostrar_lotes
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
        @codigos=Cliente.find(params[:cliente]).lotes_unicos
	  else
		  @codigos=Inventario.lotes_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:lote1, @codigos, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_lotes1" }, :with => "'cliente=' + this.value")})
      end
   end
   
    def mostrar_lotes2
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
        @codigos=Cliente.find(params[:cliente]).lotes_unicos
	  else
		  @codigos=Inventario.lotes_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:lote1, @codigos, {:include_blank => 'Todas'})
      end
   end

 def mostrar_presentaciones
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
        @codigos=Cliente.find(params[:cliente]).presentaciones_unicas
	  else
		  @codigos=Inventario.presentaciones_unicas
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:presentacion1, @codigos, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_presen1" }, :with => "'cliente=' + this.value")})
      end

   end


 def mostrar_presentaciones2
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
        @codigos=Cliente.find(params[:cliente]).presentaciones_unicas
	  else
		  @codigos=Inventario.presentaciones_unicas
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:presentacion, @codigos, {:include_blank => 'Todas'})
      end

   end

  def mostrar_ordenes
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
         @ordenes=Cliente.find(params[:cliente]).orden_compra_unicos
	  else
		  @ordenes=Inventario.orden_compra_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:orden_compra1, @ordenes, {:include_blank => 'Todas'}, {:onChange => remote_function(:url => { :action => "mostrar_orden1" }, :with => "'cliente=' + this.value")})
      end
   end

 def mostrar_ordenes2
	  cliente=params[:cliente]
	  if params[:cliente].to_s!=""
         @ordenes=Cliente.find(params[:cliente]).orden_compra_unicos
	  else
		  @ordenes=Inventario.orden_compra_unicos
	  end
      render :update do |page|
         page.replace_html 'forma', select(:forma,:orden_compra, @ordenes, {:include_blank => 'Todas'})
      end
   end

   def rlog
      @fecha_ini=Time.zone.local(params[:fecha_ini][:year].to_i,params[:fecha_ini][:month].to_i,params[:fecha_ini][:day].to_i,0,0,0).utc rescue nil
      @fecha_fin=Time.zone.local(params[:fecha_fin][:year].to_i,params[:fecha_fin][:month].to_i,params[:fecha_fin][:day].to_i,23,59,59).utc rescue nil

      @bitacoras=Bitacora.por_usuario(params[:user][:id]).por_fecha(@fecha_ini,@fecha_fin)

   end
   def plog
   end

   def busca_doco
      texto=params[:forma][:busca].to_s.upcase
      @inventarios=Inventario.por_poliza("%"+texto+"%")
      @inventarios+=Inventario.por_lotes("%"+texto+"%")
      @inventarios+=Inventario.por_descripcion("%"+texto+"%")
      @inventarios+=Inventario.por_peso_total(texto)
      @inventarios+=Inventario.por_codigo_producto("%"+texto+"%")
      @columnas=4
      @codigo=@inventarios.select {|n| n.codigo_producto.to_s!="" and n.codigo_producto!=0}.size
      @serie=@inventarios.select {|n| n.no_serie!="" and n.no_serie.to_i!=0}.size
      @espesor=@inventarios.select {|n| (n.espesor!="" and n.espesor.to_i!=0)}.size
      @dureza=@inventarios.select {|n| n.dureza!="" and n.dureza.to_i!=0}.size
      @modelo=@inventarios.select {|n| n.no_modelo!="" and n.no_modelo.to_i!=0}.size
      @metros=@inventarios.select {|n| n.metros_cuadrados!="" and n.metros_cuadrados.to_i!=0}.size
      @calibre=@inventarios.select {|n| n.calibre!="" and n.calibre.to_i!=0}.size
      @factura=@inventarios.select {|n| n.factura!="" and n.factura.to_i!=0}.size
      @pedido=@inventarios.select {|n| n.no_pedido!="" and n.no_pedido.to_i!=0}.size
      render 'm02'
   end

   private

   def ocupacion_semana_param(value)
      n = ocupacion_positive_int(value)
      return nil if n.nil? || n > 53
      n
   end

   def ocupacion_mes_param(value)
      n = ocupacion_positive_int(value)
      return nil if n.nil? || n > 12
      n
   end

   def ocupacion_anio_param(value)
      n = ocupacion_positive_int(value)
      return nil if n.nil? || n < 2000 || n > 2100
      n
   end

   def ocupacion_positive_int(value)
      v = value.to_s.strip
      return nil if v == ""
      n = Integer(v) rescue nil
      return nil if n.nil? || n <= 0
      n
   end

   def ocupacion_positive_or_zero_int(value)
      v = value.to_s.strip
      return nil if v == ""
      n = Integer(v) rescue nil
      return nil if n.nil? || n < 0
      n
   end

   def ocupacion_primer_domingo(anio)
      d = Date.new(anio.to_i, 1, 1)
      d + ((7 - d.wday) % 7)
   end

   def ocupacion_fecha_corte(anio, semana)
      ocupacion_primer_domingo(anio) + ((semana.to_i - 1) * 7)
   end

   def ocupacion_semana_para_fecha(fecha)
      primer = ocupacion_primer_domingo(fecha.year)
      return 1 if fecha < primer
      (((fecha - primer).to_i) / 7) + 1
   end

   def ocupacion_periodos(semana_desde, anio_desde, semana_hasta, anio_hasta)
      inicio = ocupacion_fecha_corte(anio_desde, semana_desde)
      fin = ocupacion_fecha_corte(anio_hasta, semana_hasta)
      return [] if fin < inicio

      periodos = []
      anio = anio_desde.to_i
      semana = semana_desde.to_i
      loop do
         fecha = ocupacion_fecha_corte(anio, semana)
         break if fecha > fin
         periodos << [semana, anio, fecha]
         semana += 1
         if semana > 53 || ocupacion_fecha_corte(anio, semana).year > anio
            anio += 1
            semana = 1
         end
      end
      periodos
   end

   def ocupacion_periodos_mensuales(mes_desde, anio_desde, mes_hasta, anio_hasta)
      inicio = Date.new(anio_desde.to_i, mes_desde.to_i, 1)
      fin = Date.new(anio_hasta.to_i, mes_hasta.to_i, 1)
      return [] if fin < inicio

      periodos = []
      fecha = inicio
      while fecha <= fin
         fecha_corte = (fecha >> 1) - 1
         periodos << [fecha.month, fecha.year, fecha_corte]
         fecha = fecha >> 1
      end
      periodos
   rescue
      []
   end

   def ocupacion_build_query(periodos, cliente_id, bodega_id, periodo_nombre = "Semana")
      periodo_nombre = periodo_nombre.to_s == "Mes" ? "Mes" : "Semana"
      semanas_sql = periodos.map do |periodo, anio, fecha|
         "SELECT #{periodo.to_i} AS periodo, #{anio.to_i} AS anio, date('#{fecha.strftime('%Y-%m-%d')}') AS fecha_ultima"
      end.join("\nUNION ALL\n")

      cliente_sql = cliente_id.to_s.strip == "" ? "" : "AND i.cliente_id = #{cliente_id.to_i}"
      bodega_sql = bodega_id.to_s.strip == "" ? "" : "AND i.bodega = #{bodega_id.to_i}"

      <<-SQL
WITH
semanas AS (
#{semanas_sql}
),

inventario_saldos AS (
  SELECT
    s.periodo,
    s.anio,
    s.fecha_ultima,
    c.nombre AS cliente,
    i.bodega,
    (COALESCE(i.saldo_unidades, 0) + COALESCE((
      SELECT SUM(d2.unidades)
      FROM detalles d2
      WHERE d2.inventario_id = i.id
        AND d2.fecha >= s.fecha_ultima
    ), 0)) AS saldo_unidades,
    (COALESCE(i.saldo_tarimas, 0) + COALESCE((
      SELECT SUM(d2.tarimas)
      FROM detalles d2
      WHERE d2.inventario_id = i.id
        AND d2.fecha >= s.fecha_ultima
    ), 0)) AS saldo_tarimas,
    (
      COALESCE(i.peso_total, 0)
      - COALESCE((
        SELECT SUM(d2.peso_total)
        FROM detalles d2
        WHERE d2.inventario_id = i.id
      ), 0)
      + COALESCE((
        SELECT SUM(CAST(d2.peso_total AS INTEGER))
        FROM detalles d2
        WHERE d2.inventario_id = i.id
          AND d2.fecha >= s.fecha_ultima
      ), 0)
    ) AS saldo_peso_total
  FROM semanas s
  JOIN inventarios i ON i.ingreso <= s.fecha_ultima
  JOIN clientes c ON c.id = i.cliente_id
  WHERE 1 = 1
    #{cliente_sql}
    #{bodega_sql}
),

inventario_saldos_con_saldo AS (
  SELECT *
  FROM inventario_saldos
  WHERE saldo_unidades > 0 OR saldo_tarimas > 0
)

SELECT
  periodo AS #{periodo_nombre},
  anio AS Anio,
  fecha_ultima AS Fecha_ultima,
  cliente AS Cliente,
  CASE COALESCE(bodega, -1)
    WHEN 0 THEN 'Danos'
    WHEN 4 THEN 'Fiscal'
    WHEN 5 THEN 'General'
    ELSE COALESCE(bodega, '')
  END AS Bodega,
  ROUND(SUM(saldo_unidades), 2) AS Saldo_Unidades,
  ROUND(SUM(saldo_tarimas), 2) AS Saldo_Tarimas,
  ROUND(SUM(saldo_peso_total), 2) AS Saldo_Peso_Total
FROM inventario_saldos_con_saldo
GROUP BY periodo, anio, fecha_ultima, cliente, bodega
HAVING
  ROUND(SUM(saldo_unidades), 4) <> 0
  OR ROUND(SUM(saldo_tarimas), 4) <> 0
  OR ROUND(SUM(saldo_peso_total), 4) <> 0
ORDER BY cliente, anio, periodo, bodega;
      SQL
   end

   def ocupacion_export_to_file(sql, out_path, fmt)
      db = ActiveRecord::Base.connection.raw_connection
      stmt = db.prepare(sql)
      cols = stmt.columns
      if cols.nil? || cols.size == 0
         stmt.close rescue nil
         return [false, "No se pudieron obtener columnas del resultado."]
      end

      rs = stmt.execute
      cleaner = lambda { |row| row.map { |x| x.to_s.gsub(/[\r\n\t]+/, " ").gsub(/  +/, " ").strip } }

      if fmt == "xls"
         File.open(out_path, "wb") do |f|
            f.write(cols.join("\t") + "\n")
            while row = rs.next
               row = cols.map { |c| row[c] || row[c.to_s] } if row.is_a?(Hash)
               f.write(cleaner.call(row).join("\t") + "\n")
            end
         end
      else
         CSV.open(out_path, "wb") do |csv|
            csv << cols
            while row = rs.next
               row = cols.map { |c| row[c] || row[c.to_s] } if row.is_a?(Hash)
               csv << cleaner.call(row)
            end
         end
      end

      rs.close rescue nil
      stmt.close rescue nil

      if !File.exist?(out_path) || File.size(out_path).to_i == 0
         return [false, "Archivo vacio."]
      end

      [true, ""]
   rescue => e
      rs.close rescue nil
      stmt.close rescue nil
      [false, "#{e.class}: #{e.message}"]
   end

   def kardex_parse_date(str)
      return nil if str.to_s.strip == ""
      return nil unless str.to_s.strip =~ /\A\d{4}-\d{2}-\d{2}\z/
      Date.parse(str) rescue nil
   end

   def kardex_positive_int(value)
      v = value.to_s.strip
      return nil if v == ""
      n = Integer(v) rescue nil
      return nil if n.nil? || n <= 0
      n
   end

   def kardex_cleanup_old_reports(dir, max_age_seconds)
      now = Time.now
      Dir.glob(File.join(dir, "*")).each do |path|
         begin
            next unless File.file?(path)
            File.delete(path) if (now - File.mtime(path)) > max_age_seconds
         rescue
         end
      end
   end


   def kardex_build_query(fecha_desde, fecha_hasta, cliente_id, poliza = nil)
      fd  = fecha_desde.strftime("%Y-%m-%d")
      fh  = fecha_hasta.strftime("%Y-%m-%d")
      cid = cliente_id.to_i
      poliza_like = poliza.to_s.strip == "" ? "" : "%#{poliza.to_s.strip}%"
      poliza_like_sql = ActiveRecord::Base.connection.quote(poliza_like)

      <<-SQL
WITH
params AS (
  SELECT
    date('#{fd}') AS fecha_desde,
    date('#{fh}') AS fecha_hasta,
    #{cid} AS cliente_id,
    #{poliza_like_sql} AS poliza_like
),

inv_seleccionados AS (
  SELECT i.id
  FROM inventarios i
  JOIN params p
  WHERE i.cliente_id = p.cliente_id
    AND (p.poliza_like = '' OR COALESCE(i.poliza, '') LIKE p.poliza_like)
    AND (
      COALESCE(i.saldo_unidades, 0) > 0
      OR COALESCE(i.saldo_tarimas, 0) > 0
      OR (i.ingreso >= p.fecha_desde AND i.ingreso < p.fecha_hasta)
      OR EXISTS (
        SELECT 1
        FROM detalles d
        WHERE d.inventario_id = i.id
          AND d.fecha >= p.fecha_desde
          AND d.fecha <  p.fecha_hasta
      )
    )
),

ledger AS (
  SELECT
    i.id AS inventario_id,
    REPLACE(REPLACE(COALESCE(i.descripcion, ''), char(10), ' '), char(13), ' ') AS descripcion,
    COALESCE(i.codigo_producto, '') AS codigo_producto,
    COALESCE(i.lotes, '') AS lote,
    COALESCE(i.factura, '') AS factura,
    COALESCE(i.presentacion, '') AS presentacion,
    COALESCE(i.poliza, '') AS poliza_inventario,
    COALESCE(i.orden_ml, '') AS orden_ml_inventario,
    i.ingreso AS fecha_ingreso,
    i.bodega AS bodega,
    i.saldo_unidades AS saldo_unidades_actual,
    i.saldo_tarimas AS saldo_tarimas_actual,

    i.ingreso AS fecha,
    'ENTRADA' AS tipo_mov,
    COALESCE(i.poliza, '') AS poliza_evento,
    COALESCE(i.orden_ml, '') AS orden_ml_evento,

    COALESCE(i.unidades, 0) AS unidades_entradas,
    0.0 AS unidades_salidas,
    0.0 AS unidades_saldos,

    COALESCE(i.tarimas, 0) AS tarimas_entradas,
    0.0 AS tarimas_salidas,
    0.0 AS tarimas_saldos,

    COALESCE(i.peso_total, 0) AS peso_entradas,
    0.0 AS peso_salidas,
    0.0 AS peso_saldos,

    COALESCE(i.cif_total, i.valor_cif, 0) AS valor_cif_entradas,
    0.0 AS valor_cif_salidas,
    0.0 AS valor_cif_saldos,

    COALESCE(i.metros_cuadrados, 0) AS metros_entradas,
    0.0 AS metros_salidas,
    0.0 AS metros_saldos,

    REPLACE(REPLACE(COALESCE(i.observ, ''), char(10), ' '), char(13), ' ') AS observaciones,

    i.id AS evento_id,
    0 AS orden_evento
  FROM inventarios i
  JOIN inv_seleccionados s ON s.id = i.id

  UNION ALL

  SELECT
    d.inventario_id,
    REPLACE(REPLACE(COALESCE(i.descripcion, ''), char(10), ' '), char(13), ' ') AS descripcion,
    COALESCE(i.codigo_producto, '') AS codigo_producto,
    COALESCE(i.lotes, '') AS lote,
    COALESCE(i.factura, '') AS factura,
    COALESCE(i.presentacion, '') AS presentacion,
    COALESCE(i.poliza, '') AS poliza_inventario,
    COALESCE(i.orden_ml, '') AS orden_ml_inventario,
    i.ingreso AS fecha_ingreso,
    i.bodega AS bodega,
    i.saldo_unidades AS saldo_unidades_actual,
    i.saldo_tarimas AS saldo_tarimas_actual,

    d.fecha AS fecha,
    'SALIDA' AS tipo_mov,
    COALESCE(d.poliza, '') AS poliza_evento,
    COALESCE(d.orden_ml, '') AS orden_ml_evento,

    0.0 AS unidades_entradas,
    COALESCE(d.unidades, 0) AS unidades_salidas,
    0.0 AS unidades_saldos,

    0.0 AS tarimas_entradas,
    COALESCE(d.tarimas, 0) AS tarimas_salidas,
    0.0 AS tarimas_saldos,

    0.0 AS peso_entradas,
    COALESCE(d.peso_total, 0) AS peso_salidas,
    0.0 AS peso_saldos,

    0.0 AS valor_cif_entradas,
    COALESCE(d.cif_total, 0) AS valor_cif_salidas,
    0.0 AS valor_cif_saldos,

    0.0 AS metros_entradas,
    COALESCE(d.metros_cuadrados, 0) AS metros_salidas,
    0.0 AS metros_saldos,

    REPLACE(REPLACE(COALESCE(d.observ, ''), char(10), ' '), char(13), ' ') AS observaciones,

    d.id AS evento_id,
    1 AS orden_evento
  FROM detalles d
  JOIN inventarios i ON i.id = d.inventario_id
  JOIN inv_seleccionados s ON s.id = i.id
)

SELECT
  *
FROM ledger
ORDER BY inventario_id, orden_evento, fecha, evento_id;
      SQL
   end

   def kardex_export_to_file(sql, out_path, fmt)
      db = ActiveRecord::Base.connection.raw_connection
      stmt = db.prepare(sql)
      cols = stmt.columns
      if cols.nil? || cols.size == 0
         stmt.close rescue nil
         return [false, "No se pudieron obtener columnas del resultado."]
      end

      col_index = {}
      cols.each_with_index { |c, idx| col_index[c.to_s] = idx }

      need = [
         "inventario_id",
         "unidades_entradas", "unidades_salidas", "unidades_saldos",
         "tarimas_entradas", "tarimas_salidas", "tarimas_saldos",
         "peso_entradas", "peso_salidas", "peso_saldos",
         "valor_cif_entradas", "valor_cif_salidas", "valor_cif_saldos",
         "metros_entradas", "metros_salidas", "metros_saldos"
      ]
      missing = need.select { |k| !col_index.key?(k) }
      if missing.any?
         stmt.close rescue nil
         return [false, "Faltan columnas en SELECT: #{missing.join(', ')}"]
      end

      rs = stmt.execute
      current_inv = nil
      saldo_u = saldo_t = saldo_p = saldo_v = saldo_m = 0.0

      writer = lambda do |row|
         if row.is_a?(Hash)
            arr = Array.new(cols.size)
            cols.each_with_index { |c, idx| arr[idx] = row[c] || row[c.to_s] }
            row = arr
         end

         inv_id = row[col_index["inventario_id"]].to_i
         if current_inv != inv_id
            current_inv = inv_id
            saldo_u = saldo_t = saldo_p = saldo_v = saldo_m = 0.0
         end

         saldo_u += row[col_index["unidades_entradas"]].to_f - row[col_index["unidades_salidas"]].to_f
         saldo_t += row[col_index["tarimas_entradas"]].to_f - row[col_index["tarimas_salidas"]].to_f
         saldo_p += row[col_index["peso_entradas"]].to_f - row[col_index["peso_salidas"]].to_f
         saldo_v += row[col_index["valor_cif_entradas"]].to_f - row[col_index["valor_cif_salidas"]].to_f
         saldo_m += row[col_index["metros_entradas"]].to_f - row[col_index["metros_salidas"]].to_f

         row[col_index["unidades_saldos"]] = (saldo_u.abs < 0.0001 ? 0 : saldo_u)
         row[col_index["tarimas_saldos"]] = (saldo_t.abs < 0.0001 ? 0 : saldo_t)
         row[col_index["peso_saldos"]] = (saldo_p.abs < 0.0001 ? 0 : saldo_p)
         row[col_index["valor_cif_saldos"]] = (saldo_v.abs < 0.0001 ? 0 : saldo_v)
         row[col_index["metros_saldos"]] = (saldo_m.abs < 0.0001 ? 0 : saldo_m)

         row.map { |x| x.to_s.gsub(/[\r\n\t]+/, " ").gsub(/  +/, " ").strip }
      end

      if fmt == "xls"
         File.open(out_path, "wb") do |f|
            f.write(cols.join("\t") + "\n")
            while row = rs.next
               f.write(writer.call(row).join("\t") + "\n")
            end
         end
      else
         CSV.open(out_path, "wb") do |csv|
            csv << cols
            while row = rs.next
               csv << writer.call(row)
            end
         end
      end

      rs.close rescue nil
      stmt.close rescue nil

      if !File.exist?(out_path) || File.size(out_path).to_i == 0
         return [false, "Archivo vacio."]
      end

      [true, ""]
   rescue => e
      rs.close rescue nil
      stmt.close rescue nil
      [false, "#{e.class}: #{e.message}"]
   end
end
