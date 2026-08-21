require 'test_helper'

class DetallesControllerTest < ActionController::TestCase
  test "should get index" do
    get :index
    assert_response :success
    assert_not_nil assigns(:detalles)
  end

  test "should get new" do
    get :new
    assert_response :success
  end

  test "should create detalle" do
    assert_difference('Detalle.count') do
      post :create, :detalle => { }
    end

    assert_redirected_to detalle_path(assigns(:detalle))
  end

  test "should show detalle" do
    get :show, :id => detalles(:one).to_param
    assert_response :success
  end

  test "should get edit" do
    get :edit, :id => detalles(:one).to_param
    assert_response :success
  end

  test "should update detalle" do
    put :update, :id => detalles(:one).to_param, :detalle => { }
    assert_redirected_to detalle_path(assigns(:detalle))
  end

  test "should destroy detalle" do
    assert_difference('Detalle.count', -1) do
      delete :destroy, :id => detalles(:one).to_param
    end

    assert_redirected_to detalles_path
  end
end
