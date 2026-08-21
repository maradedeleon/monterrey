class Imporden


	def self.orden(id,usuario)
    inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",id])

#//    parametro=Parametro.find(:first)
    pdf=PDF::Writer.new
    pdf.bottom_margin=0
    #// encabezado
   
    pdf.add_text_wrap 450,695,100, "INGRESO", 12
    pdf.add_text_wrap 450,678,100, inventarios.first.bodega_texto.to_s.upcase, 12
    pdf.text "", :font_size => 5, :spacing => 0
    pdf.add_text_wrap 90,611,100, inventarios.first.cliente.nombre.to_s, 6
    pdf.add_text_wrap 300,616,200, inventarios.first.piloto.to_s, 5
    pdf.add_text_wrap 530,615,200, inventarios.first.orden_ml.to_s, 8  
    pdf.add_text_wrap 90,590,200, inventarios.first.division.to_s, 6
    pdf.add_text_wrap 300,598,200, inventarios.first.tipo_transporte_texto.to_s, 5
    pdf.add_text_wrap 480,580,200, Imporden.fesp(inventarios.first.ingreso).to_s, 7 
    pdf.add_text_wrap 300,578,200, inventarios.first.placas_vehiculo.to_s, 5 
    a=0 
    b=14.45
    poliza=20
    desc=90
    uni=220
    pres=300
    codi=420
    lote=500
    peso=553
    linea=555
    for inventario in inventarios
      a=a+1
     linea=linea-b
	
        pdf.add_text_wrap poliza,linea,200, inventario.poliza.to_s, 5
	pdf.add_text_wrap desc,linea,200, inventario.descripcion.to_s, 5
	pdf.add_text_wrap uni,linea,200, inventario.unidades.to_s, 5
	pdf.add_text_wrap pres,linea,200, inventario.presentacion.to_s, 5
	pdf.add_text_wrap codi,linea,200, inventario.codigo_producto.to_s, 5
	pdf.add_text_wrap lote,linea,200, inventario.lotes.to_s, 5
	pdf.add_text_wrap peso-180,linea,200, inventario.peso_total.to_s, 5, :right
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
    ltotales=320
    lcuadrilla=298
    lcont=278
    lncont=260


    pdf.add_text_wrap uni,ltotales,200, inventarios.collect(&:unidades).sum.to_s, 7
    pdf.add_text_wrap pres,ltotales,200, "-", 5
    pdf.add_text_wrap codi,ltotales,200, "-", 5
    pdf.add_text_wrap lote,ltotales,200, "-", 5
    pdf.add_text_wrap peso-180,ltotales,200, inventarios.collect(&:peso_total).sum.to_s, 7, :right


    pdf.add_text_wrap uni,lcuadrilla,200, Imporden.sino(inventarios.first.cuadrilla).to_s.upcase, 7
    pdf.add_text_wrap uni,lcont,200, inventarios.first.cant_contenedores.to_s, 7 

    pdf.add_text_wrap uni-20,lncont,200, inventarios.first.contenedor.to_s, 7 
    pdf.add_text_wrap pres,lncont,200, "-", 5
    pdf.add_text_wrap codi,lncont,200, "-", 5
   
    
    observaciones=""
    if inventarios.first.placas_tc!=nil
       observaciones="TC: "+inventarios.first.placas_tc.to_s
    end
    if inventarios.first.marchamo_sat!=nil
       observaciones=observaciones+" - MARCHAMO SAT: "+inventarios.first.marchamo_sat.to_s
    end

       observaciones=observaciones+" - TOTAL DE TARIMAS: "+inventarios.collect(&:tarimas).sum.to_s
	    c=Iconv.new("ISO-8859-15//IGNORE//TRANSLIT", "UTF-8")
	    iso=c.iconv(inventarios.first.observ.to_s)

    a=pdf.add_text_wrap uni,130,350, iso, 6
    b=pdf.add_text_wrap uni,124,350, a, 6
    c=pdf.add_text_wrap uni,118,350, b, 6
    d=pdf.add_text_wrap uni,112,350, c, 6
    pdf.add_text_wrap uni,100,500, observaciones.to_s, 8
    pdf.add_text_wrap uni,65,500, Imporden.fhesp(Time.current).to_s, 8

    pdf.add_text_wrap desc,135,200, "OPERACIONES", 7
    pdf.add_text_wrap desc,109,500, usuario, 7	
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
