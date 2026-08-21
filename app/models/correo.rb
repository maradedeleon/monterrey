class Correo < ActionMailer::Base
  def notificacion(accion)
#    recipients "rherrera72@gmail.com,maradedeleon@gmail.com,avielman@monterreylogistics.com"
    recipients "maradedeleon@gmail.com"
    from       "Monterrey WMS"
    subject    "Notificación de actividad"
    sent_on    Time.now
    @accion=accion
  end

end
