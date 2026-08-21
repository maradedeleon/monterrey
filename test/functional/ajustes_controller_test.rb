require 'test_helper'

class AjustesControllerTest < ActionController::TestCase
  test "should get index" do
    get :index
    assert_response :success
    assert_not_nil assigns(:ajustes)
  end

  test "should get new" do
    get :new
    assert_response :success
  end

  test "should create ajuste" do
    assert_difference('Ajuste.count') do
      post :create, :ajuste => { }
    end

    assert_redirected_to ajuste_path(assigns(:ajuste))
  end

  test "should show ajuste" do
    get :show, :id => ajustes(:one).to_param
    assert_response :success
  end

  test "should get edit" do
    get :edit, :id => ajustes(:one).to_param
    assert_response :success
  end

  test "should update ajuste" do
    put :update, :id => ajustes(:one).to_param, :ajuste => { }
    assert_redirected_to ajuste_path(assigns(:ajuste))
  end

  test "should destroy ajuste" do
    assert_difference('Ajuste.count', -1) do
      delete :destroy, :id => ajustes(:one).to_param
    end

    assert_redirected_to ajustes_path
  end
end
