class Etiqueta

 
  
  def self.orden(id)
    inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",id])

#//    parametro=Parametro.find(:first)
    pdf=PDF::Writer.new(:paper=>[21.59, 13.9])
    #// encabezado
    s=1
    for inventario in inventarios
      a=inventario.tarimas.to_i
      while a>0
        if s>1 
          pdf.new_page
        end
        s=s+1 
        pdf.bottom_margin=0
        bultos=inventario.descripcion+" - "+inventario.codigo_producto.to_s+" -- "+inventario.unidades.to_s+" bultos/ "+inventario.tarimas.to_s+" tarimas"
        ubicacion="Almacen "+inventario.almacen.nombre.to_s+" - "+inventario.posicion.to_s
        pdf.add_text_wrap 255,207,400, Etiqueta.fesp(inventarios.first.ingreso).to_s, 15 
        pdf.add_text_wrap 199,168,400, inventario.poliza.to_s , 15
	pdf.add_text_wrap 114,130,400, inventario.cliente.nombre.to_s, 15
	pdf.add_text_wrap 170,94,600, bultos.to_s, 12
	pdf.add_text_wrap 128,57,600, ubicacion.to_s, 15
        
      
        a=a-1
      end
    end
    
    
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
