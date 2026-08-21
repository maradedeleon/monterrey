class Etiquetapeq

 
  
  def self.orden(id)
    inventarios=Inventario.find(:all,:conditions=>["orden_ml = ?",id])

#//    parametro=Parametro.find(:first)
#    pdf=PDF::Writer.new(:paper=>[13.9, 10.7])
     pdf=PDF::Writer.new(:paper=>[18, 10.7])
    #// encabezado
    s=1
    for inventario in inventarios
      a=inventario.tarimas.to_i
      while a>0
        if s>1 
          pdf.new_page
        end
        s=s+1 
        corrx=50
        pdf.bottom_margin=0
        descripcion=inventario.descripcion+" - "+inventario.codigo_producto.to_s
        bultos=inventario.unidades.to_s+" bultos/ "+inventario.tarimas.to_s+" tarimas"
        ubicacion="Almacen "+inventario.almacen.nombre.to_s+" - "+inventario.posicion.to_s
        pdf.add_text_wrap corrx+230,240,400, "BODEGA "+inventarios.first.bodega_texto.upcase, 15 
        pdf.add_text_wrap corrx+157,188,400, Etiqueta.fesp(inventarios.first.ingreso).to_s, 10 
        pdf.add_text_wrap corrx+144,151,400, inventario.poliza.to_s , 10
        pdf.add_text_wrap corrx+128,117,400, inventario.cliente.nombre.to_s, 10
        lin1=pdf.add_text_wrap corrx+170,97,250, descripcion.to_s, 8
        lin2=pdf.add_text_wrap corrx+178,87,325, lin1.to_s, 8
        pdf.add_text_wrap corrx+178,78,450, bultos, 8
	pdf.add_text_wrap corrx+164,43,600, ubicacion.to_s, 10
        
      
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
