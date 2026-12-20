require "test_helper"

class AdminUsersControllerTest < ActionDispatch::IntegrationTest
  test "only the administrator can open the user list" do
    client = users(:one)
    post login_path, params: { email: client.email, password: "Password123" }
    follow_redirect!
    assert_select ".admin-menu", count: 0
    get admin_users_path
    assert_response :forbidden

    admin = users(:administrator)
    post login_path, params: { email: admin.email, password: "Password123" }
    get admin_users_path
    assert_response :success
    assert_select ".admin-user", count: 3
    assert_select ".booking-group", count: 2
    assert_select ".booking-group:first-of-type" do
      assert_select "h2", text: "Клиенты"
      assert_select ".admin-user", count: 2
    end
    assert_select ".booking-group:last-of-type" do
      assert_select "h2", text: "Персонал"
      assert_select ".admin-user p", text: "#{admin.email} · Администратор"
    end
    assert_select ".admin-user form", count: 0
    assert_select ".admin-menu nav a", count: 2
    %w[.main-nav .footer-links].each do |navigation|
      assert_select "#{navigation} a[href=?]", venues_path, text: "Каталог площадок"
      assert_select "#{navigation} a[href=?]", admin_venues_path, text: "Площадки"
      assert_select "#{navigation} a[href=?]", admin_bookings_path, text: "Бронирования"
      assert_select "#{navigation} a[href=?]", admin_reviews_path, text: "Отзывы"
      assert_select "#{navigation} a[href=?]", favorites_path, count: 0
      assert_select "#{navigation} a[href=?]", my_bookings_path, count: 0
    end
  end

  test "cannot create a second administrator" do
    second = User.new(name: "Второй администратор", email: "other-admin@example.com", role: roles(:admin),
      password: "Password123", password_confirmation: "Password123")

    assert_no_difference("users(:administrator).role.users.count") do
      assert_not second.save
    end
    assert_includes second.errors[:base], "Администратор уже существует."
  end
end
