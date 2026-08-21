class Imporden
	def self.orden(id,usuario)
    inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",id])

#// parametro=Parametro.find(:first)
    pdf=PDF::Writer.new
   pdf.select_font "Helvetica"
#    pdf.select_font "Times-Roman"

    pdf.bottom_margin=0
    #// encabezado
    observ=""
    pdf.add_text_wrap 450,703,100, "INGRESO", 12
    pdf.add_text_wrap 450,686,100, inventarios.first.bodega_texto.to_s.upcase, 12
    pdf.text "", :font_size => 5, :spacing => 0
    pdf.add_text_wrap 90,613,100, inventarios.first.cliente.nombre.to_s, 8
    pdf.add_text_wrap 272,620,200, inventarios.first.piloto.to_s, 8
    pdf.add_text_wrap 530,600,200, inventarios.first.orden_ml.to_s, 8  
    pdf.add_text_wrap 90,592,200, inventarios.first.division.to_s, 8
    pdf.add_text_wrap 300,603,200, inventarios.first.tipo_transporte_texto.to_s, 8
    pdf.add_text_wrap 480,581,200, Imporden.fesp(inventarios.first.ingreso).to_s, 8 
    pdf.add_text_wrap 300,581,200, inventarios.first.placas_vehiculo.to_s, 8 
    a=0 
    b=19
    media=b/2
    poliza=25
    desc=92
    uni=272
    obs=220
    pres=310
    codi=387
    lote=457
    peso=560
    linea=558
    for inventario in inventarios
       observ=observ + " - "+inventario.observ
      a=a+1
     linea=linea-b
	
     pdf.add_text_wrap poliza,linea,200, inventario.poliza.to_s, 8
	  lin1=pdf.add_text_wrap desc,linea,185, inventario.descripcion.to_s, 9
     lin2=pdf.add_text_wrap desc,linea-media,185, lin1, 9
	
	pdf.add_text_wrap uni,linea,200, inventario.unidades.to_s, 9
	pdf.add_text_wrap pres,linea,200, inventario.presentacion.to_s, 9
	lin1=pdf.add_text_wrap codi,linea,60, inventario.codigo_producto.to_s, 9
   lin2=pdf.add_text_wrap codi,linea-media,60, lin1, 9
	lin1=pdf.add_text_wrap lote,linea,45, inventario.lotes.to_s, 9
   lin2=pdf.add_text_wrap lote,linea-media,45, lin1, 9
	pdf.add_text_wrap peso-180,linea,200, inventario.peso_total.to_s, 9, :right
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
    linea=325 
    ltotales=260
    lcuadrilla=230
    lcont=230
    lncont=230


    pdf.add_text_wrap uni,ltotales,200, inventarios.collect(&:unidades).sum.to_s, 8
    pdf.add_text_wrap peso-180,ltotales,200, (inventarios.collect(&:peso_total).sum.to_s rescue "0"), 8, :right


    pdf.add_text_wrap desc+8,lcuadrilla,200, Imporden.sino(inventarios.first.cuadrilla).to_s.upcase, 8
    pdf.add_text_wrap peso,lncont,200, inventarios.first.cant_contenedores.to_s, 8 

    pdf.add_text_wrap pres,lncont,200, inventarios.first.contenedor.to_s, 8 
    
    
    observaciones=""
    if inventarios.first.placas_tc!=nil
       observaciones="TC: "+inventarios.first.placas_tc.to_s
    end
    if inventarios.first.marchamo_sat!=nil
       observaciones=observaciones+" - MARCHAMO SAT: "+inventarios.first.marchamo_sat.to_s
    end

       observaciones=observaciones+" - TOTAL DE TARIMAS: "+inventarios.collect(&:tarimas).sum.to_s+"   -   "+Imporden.fhesp(Time.current).to_s
	    c=Iconv.new("ISO-8859-15//IGNORE//TRANSLIT", "UTF-8")
	    observ=observ + " - "
	    iso=c.iconv(observ.to_s)

    a=pdf.add_text_wrap obs,133,350, iso, 8
    b=pdf.add_text_wrap obs,126,350, a, 8
    c=pdf.add_text_wrap obs,119,350, b, 8
    d=pdf.add_text_wrap obs,112,350, c, 8
    pdf.add_text_wrap obs,100,500, observaciones.to_s, 8

    pdf.add_text_wrap desc,136,200, "OPERACIONES", 8
    pdf.add_text_wrap desc,110,500, usuario, 8	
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

  def dosd(numero)
    if numero!=nil
        numero=sprintf("%8.2f",numero.to_f)
        return numero.gsub(/(\d)(?=(\d\d\d)+(?!\d))/,"\\1,")
           else
               return "0.00"
           end   
  end

end
