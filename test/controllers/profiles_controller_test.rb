require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  test "rejects malformed phone numbers and allows the user to clear the phone" do
    user = users(:one)
    user.update!(phone: "+7 (900) 123-45-67")
    post login_path, params: { email: user.email, password: "Password123" }

    [ "8900123456", "+7 (900 123-45-67", "900abc4567", "+123456789012" ].each do |phone|
      patch profile_path, params: { user: { phone: phone } }
      assert_response 422
      assert_select "#profile-phone-error", text: "Введите номер телефона из 11 цифр, например 8 (800) 555-45-45"
      assert_equal "+7 (900) 123-45-67", user.reload.phone
    end

    patch profile_path, params: { user: { phone: "  " } }
    assert_redirected_to profile_path
    assert_nil user.reload.phone
  end
  test "requires login and only updates the signed-in user's contact data" do
    get profile_path
    assert_redirected_to login_path
    user = users(:two)
    post login_path, params: { email: user.email, password: "Password123" }
    get profile_path
    assert_select "dd", text: "Клиент"
    assert_select ".profile-page a[href=?]", my_bookings_path, count: 0
    assert_select ".profile-page a[href=?]", favorites_path, count: 0

    patch profile_path, params: { user: { name: "Новое имя", phone: "+7 900 123-45-67", role_id: roles(:admin).id } }
    assert_redirected_to profile_path
    assert_equal "Новое имя", user.reload.name
    assert_equal "+7 900 123-45-67", user.phone
    assert_predicate user, :client?
  end

  test "requires the current password to change email or password" do
    user = users(:one)
    post login_path, params: { email: user.email, password: "Password123" }

    patch profile_path, params: { user: { email: "new@example.com" } }
    assert_response 422
    assert_select "[role=alert]", text: /Введите текущий пароль/
    assert_not_equal "new@example.com", user.reload.email

    patch profile_path, params: { user: { password: "Changed123", password_confirmation: "Changed123", password_challenge: "Wrong123" } }
    assert_response 422
    assert_select "[role=alert]", text: /Текущий пароль указан неверно/
    assert user.reload.authenticate("Password123")

    patch profile_path, params: { user: { email: "new@example.com", password: "Changed123",
      password_confirmation: "Changed123", password_challenge: "Password123" } }
    assert_redirected_to profile_path
    assert_equal "new@example.com", user.reload.email
    assert user.authenticate("Changed123")
    assert_equal user.id, session[:user_id]
  end
end
