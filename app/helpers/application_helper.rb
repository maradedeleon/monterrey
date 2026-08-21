# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper

	def bodega_nombre(valor)
		if valor==0
			"Daños"					
		else
			if valor==4
				"Fiscal"
					
			else
				"General"
			end
		end
	end

   def moneda(numero)
      if numero.to_f != 0 then
         numero=sprintf("Q.%0.2f",numero.to_f)
      else
         numero=""
      end
      numero.gsub(/(\d)(?=(\d\d\d)+(?!\d))/,"\\1,")
   end

   def dosd(numero)
      if numero!=nil
         numero=sprintf("%8.2f",numero.to_f)
         return numero.gsub(/(\d)(?=(\d\d\d)+(?!\d))/,"\\1,")
      else
         return "0.00"
      end
   end

   def fesp(fecha)
      return "No Indica" if fecha.nil?
      fecha.strftime('%d-%m-%Y') if fecha!=nil
   end

   def fhesp(fecha)
      fecha.strftime('%d-%m-%Y %H:%M') if fecha!=nil
   end

   def nommes(mes)
      texto = case mes
      when 1 then "enero"
      when 2 then "febrero"
      when 3 then "marzo"
      when 4 then "abril"
      when 5 then "mayo"
      when 6 then "junio"
      when 7 then "julio"
      when 8 then "agosto"
      when 9 then "septiembre"
      when 10 then "octubre"
      when 11 then "noviembre"
      when 12 then "diciembre"
      else "indefinido"
      end
      return texto
   end

   def nomdia(dia)
      texto = case dia
      when 1 then "lunes"
      when 2 then "martes"
      when 3 then "miercoles"
      when 4 then "jueves"
      when 5 then "viernes"
      when 6 then "sabado"
      when 0 then "domingo"
      else "indefinido"
      end
      return texto
   end

   def fespl(fecha)
      nomdia(fecha.wday).capitalize+", "+fecha.day.to_s+" de "+nommes(fecha.month)+ " de"+(fecha.year>1999? "l " : " ")+fecha.year.to_s
   end

   def fhespl(fecha)
      nomdia(fecha.wday).capitalize+", "+fecha.day.to_s+" de "+nommes(fecha.month)+ " de"+(fecha.year>1999? "l " : " ")+fecha.year.to_s+fecha.strftime(' %H:%M') if fecha!=nil
   end

   def fhora(fecha)
      	fecha.strftime(' %H:%M') if fecha!=nil
   end


   def fesplc(fecha)
      nomdia(fecha.wday).capitalize[0..2]+", "+fecha.day.to_s+"/"+nommes(fecha.month).capitalize[0..2]+ "/"+fecha.year.to_s
   end

   def lista(listtext,sep1=", ", sep2=" y ")
      n=listtext.size
      if n>1 : (listtext.first(n-1)).join(sep1) + sep2 +listtext.last
      else listtext.first end
   end

   def sino(par)
      return "si" if par==1
      return "no" if par==0
   end

   def hord(h)
      h.sort{|a,b| a[1]<=>b[1]}
   end

end


