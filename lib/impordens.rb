class Impordens
  def self.orden(id,usuario)
    detalles=Detalle.find(:all,:conditions=>["orden_ml = ?",id])

#//    parametro=Parametro.find(:first)
    pdf=PDF::Writer.new
   pdf.select_font "Helvetica"
#   pdf.select_font "Times-Roman"
    pdf.bottom_margin=0
    observ=""
    #// encabezado
   
    pdf.add_text_wrap 450,714,100, "EGRESO", 12
    pdf.add_text_wrap 450,697,100, detalles.first.inventario.bodega_texto.to_s.upcase, 12
    pdf.text "", :font_size => 5, :spacing => 0
    pdf.add_text_wrap 90,621,100, detalles.first.inventario.cliente.nombre.to_s, 8
    pdf.add_text_wrap 272,629,200, detalles.first.piloto.to_s, 8
    pdf.add_text_wrap 530,611,200, detalles.first.orden_ml.to_s, 8  
    pdf.add_text_wrap 90,591,200, detalles.first.inventario.division.to_s, 8
    pdf.add_text_wrap 300,608,200, detalles.first.tipo_transporte_texto.to_s, 8
    pdf.add_text_wrap 480,589,200, Impordens.fesp(detalles.first.fecha).to_s, 8
    pdf.add_text_wrap 300,586,200, detalles.first.placas_vehiculo.to_s, 8
   a=0 
   b=19
    media=b/2
    poliza=48
    desc=110
    uni=281
    obs=220
    pres=310
    codi=387
    lote=457
    peso=551
    linea=569
    for detalle in detalles
      a=a+1
     linea=linea-b
	  observ=observ+" - "+detalle.observ
        pdf.add_text_wrap poliza,linea,200, detalle.poliza.to_s, 8
       lin1=pdf.add_text_wrap desc,linea,168,detalle.inventario.descripcion.to_s, 9
       lin2=pdf.add_text_wrap desc,linea-media,168, lin1, 9
       
	pdf.add_text_wrap uni,linea,200, detalle.unidades.to_s, 9
	pdf.add_text_wrap pres,linea,200, detalle.inventario.presentacion.to_s, 9
   lin1=pdf.add_text_wrap codi,linea,60, detalle.inventario.codigo_producto.to_s, 9
   lin2=pdf.add_text_wrap codi,linea-media,60, lin1, 9
	lin1=pdf.add_text_wrap lote,linea,45, detalle.inventario.lotes.to_s, 9
   lin2=pdf.add_text_wrap lote,linea-media,45, lin1, 9
	pdf.add_text_wrap peso-180,linea,200, detalle.peso_total.to_s, 9, :right
     end

    until a>=14
       a=a+1
       linea=linea-b
       pdf.add_text_wrap poliza,linea,200, "-", 5
	pdf.add_text_wrap desc,linea,200, "-", 5
	pdf.add_text_wrap uni,linea,200, "-", 5
	pdf.add_text_wrap pres,linea,200, "-", 5
	pdf.add_text_wrap codi,linea,200, "-", 5
	pdf.add_text_wrap lote,linea,200, "-", 5
	pdf.add_text_wrap peso,linea,200, "-", 5
    end
    linea=336 
    ltotales=260
    lcuadrilla=230
    lcont=230
    lncont=230


    pdf.add_text_wrap uni,ltotales,200, detalles.collect(&:unidades).sum.to_s, 8
   
    pdf.add_text_wrap peso-180,ltotales,200, (detalles.collect(&:peso_total).sum.to_s rescue "0"), 8, :right


    pdf.add_text_wrap desc+8,lcuadrilla,200, Impordens.sino(detalles.first.cuadrilla).to_s.upcase, 8
    pdf.add_text_wrap peso,lncont,200, detalles.first.cant_contenedores.to_s, 8

    pdf.add_text_wrap pres,lncont,200, detalles.first.contenedor.to_s, 8 
  
    observaciones=""
    if detalles.first.placas_tc!=nil
       observaciones="TC: "+detalles.first.placas_tc.to_s
    end
    if detalles.first.marchamo_sat!=nil
       observaciones=observaciones+" - MARCHAMO SAT: "+detalles.first.marchamo_sat.to_s
    end

       observaciones=observaciones+" - TOTAL DE TARIMAS: "+detalles.collect(&:tarimas).sum.to_s+"    -    "+Imporden.fhesp(Time.current).to_s
         observ = observ + " - "
	    c=Iconv.new("ISO-8859-15//IGNORE//TRANSLIT", "UTF-8")
	    iso=c.iconv(observ.to_s)

    a=pdf.add_text_wrap obs,133,350, iso, 8
    b=pdf.add_text_wrap obs,126,350, a, 8
    c=pdf.add_text_wrap obs,119,350, b, 8
    d=pdf.add_text_wrap obs,112,350, c, 8
    pdf.add_text_wrap obs,100,500, observaciones.to_s, 8    


    pdf.add_text_wrap desc,124,200, "OPERACIONES", 8
    pdf.add_text_wrap desc,98,500, usuario, 8
    pdf.render
  end

 def self.sino(par)
    return "si" if par==1
    return "no" if par==0
  end

def self.fesp(fecha)
    return "No Indica" if fecha.nil?
    fecha.strftime('%d-%m-%Y') if fecha!=nil
  end

 def self.fhesp(fecha)
    fecha.strftime('%d-%m-%Y %H:%M') if fecha!=nil
  end


end
