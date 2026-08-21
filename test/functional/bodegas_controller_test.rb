require 'test_helper'

class BodegasControllerTest < ActionController::TestCase
  test "should get index" do
    get :index
    assert_response :success
    assert_not_nil assigns(:bodegas)
  end

  test "should get new" do
    get :new
    assert_response :success
  end

  test "should create bodega" do
    assert_difference('Bodega.count') do
      post :create, :bodega => { }
    end

    assert_redirected_to bodega_path(assigns(:bodega))
  end

  test "should show bodega" do
    get :show, :id => bodegas(:one).to_param
    assert_response :success
  end

  test "should get edit" do
    get :edit, :id => bodegas(:one).to_param
    assert_response :success
  end

  test "should update bodega" do
    put :update, :id => bodegas(:one).to_param, :bodega => { }
    assert_redirected_to bodega_path(assigns(:bodega))
  end

  test "should destroy bodega" do
    assert_difference('Bodega.count', -1) do
      delete :destroy, :id => bodegas(:one).to_param
    end

    assert_redirected_to bodegas_path
  end
end
