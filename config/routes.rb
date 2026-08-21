ActionController::Routing::Routes.draw do |map|
  map.connect 'reportes/ocupacion',
    :controller => 'reportes',
    :action => 'ocupacion'

  map.connect 'reportes/ocupacion_mensual',
    :controller => 'reportes',
    :action => 'ocupacion_mensual'

  map.connect 'reportes/ocupacion_descargar/:id',
    :controller => 'reportes',
    :action => 'ocupacion_descargar'

  map.connect 'reportes/kardex',
    :controller => 'reportes',
    :action => 'kardex'

  map.connect 'reportes/kardex_descargar/:id',
    :controller => 'reportes',
    :action => 'kardex_descargar'

  map.resources :ajustes


  map.resources :detalles

  map.resources :almacenes


map.connect 'buscar', :controller => 'inventarios', :action => 'buscar'  
map.connect 'login', :controller => 'usuarios', :action => 'login'
map.connect 'usuarios/logon', :controller => 'usuarios', :action => 'logon'

map.resources :contactos

   map.connect 'ingreso', :controller => 'inventarios', :action => 'ingreso'
   map.connect 'grabar', :controller => 'inventarios', :action => 'grabar'
   map.connect 'grabard', :controller => 'detalles', :action => 'grabard'
   map.connect 'nueva_orden', :controller => 'inventarios', :action => 'nueva_orden'
   map.connect 'nueva_ordend', :controller => 'detalles', :action => 'nueva_ordend'
   map.connect 'salida', :controller => 'detalles', :action => 'salida_nueva'
   map.connect 'busca_orden', :controller => 'inventarios', :action => 'busca_orden'
   map.connect 'busca_ordend', :controller => 'detalles', :action => 'busca_ordend'
   map.connect 'ingreson', :controller => 'inventarios', :action => 'ingreso_nuevo'
   map.connect 'editusu', :controller => 'usuarios', :action => 'editusu'

   map.connect 'egreso', :controller => 'inventarios', :action => 'egreso'
   map.connect 'inventarios/buscar_cliente', :controller => 'inventarios', :action => 'buscar_cliente'
  
  map.resources :movimientos

  map.resources :inventarios

  map.resources :bodegas

  map.resources :usuarios

  map.resources :clientes

   map.resources :productos
  # The priority is based upon order of creation: first created -> highest priority.

  # Sample of regular route:
  #   map.connect 'products/:id', :controller => 'catalog', :action => 'view'
  # Keep in mind you can assign values other than :controller and :action

  # Sample of named route:
  #   map.purchase 'products/:id/purchase', :controller => 'catalog', :action => 'purchase'
  # This route can be invoked with purchase_url(:id => product.id)

  # Sample resource route (maps HTTP verbs to controller actions automatically):
  #   map.resources :products

  # Sample resource route with options:
  #   map.resources :products, :member => { :short => :get, :toggle => :post }, :collection => { :sold => :get }

  # Sample resource route with sub-resources:
  #   map.resources :products, :has_many => [ :comments, :sales ], :has_one => :seller
  
  # Sample resource route with more complex sub-resources
  #   map.resources :products do |products|
  #     products.resources :comments
  #     products.resources :sales, :collection => { :recent => :get }
  #   end

  # Sample resource route within a namespace:
  #   map.namespace :admin do |admin|
  #     # Directs /admin/products/* to Admin::ProductsController (app/controllers/admin/products_controller.rb)
  #     admin.resources :products
  #   end

  # You can have the root of your site routed with map.root -- just remember to delete public/index.html.
   map.root :controller => "usuarios", :action => 'login'

  # See how all your routes lay out with "rake routes"

  # Install the default routes as the lowest priority.
  # Note: These default routes make all actions in every controller accessible via GET requests. You should
  # consider removing or commenting them out if you're using named routes and resources.
  map.connect ':controller/:action/:id'
  map.connect ':controller/:action/:id.:format'
end
