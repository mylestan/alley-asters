require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(email: "admin@example.com", password: "secret123", is_admin: true, first_name: "Ada")
    @sam = User.create!(email: "sam@example.com", password: "secret123", first_name: "Sam", last_name: "Lee")
    post admin_login_path, params: { email: @admin.email, password: "secret123" }
  end

  test "lists users and searches by name or email" do
    get admin_users_path
    assert_response :success
    assert_includes response.body, "sam@example.com"
    assert_includes response.body, "admin@example.com"

    get admin_users_path, params: { q: "sam lee" }
    assert_includes response.body, "sam@example.com"
    assert_not_includes response.body, "admin@example.com"
  end

  test "shows a user" do
    get admin_user_path(@sam)
    assert_response :success
    assert_includes response.body, "Sam Lee"
  end

  test "updates a user's details and admin flag" do
    patch admin_user_path(@sam), params: { user: { first_name: "Samuel", email: "samuel@example.com", is_admin: "1" } }
    assert_redirected_to admin_user_path(@sam)
    @sam.reload
    assert_equal "Samuel", @sam.first_name
    assert_equal "samuel@example.com", @sam.email
    assert @sam.is_admin?
  end

  test "rejects a duplicate email" do
    patch admin_user_path(@sam), params: { user: { email: "ADMIN@example.com" } }
    assert_response :unprocessable_entity
    assert_equal "sam@example.com", @sam.reload.email
  end

  test "an admin cannot remove their own admin access" do
    patch admin_user_path(@admin), params: { user: { first_name: "Ada L", is_admin: "0" } }
    @admin.reload
    assert @admin.is_admin?
    assert_equal "Ada L", @admin.first_name
  end

  test "non-admins are sent to the login page" do
    delete admin_logout_path
    post admin_login_path, params: { email: @sam.email, password: "secret123" }
    get admin_users_path
    assert_redirected_to admin_login_path
  end

  test "shows confirmation status and sends the confirmation email" do
    ActionMailer::Base.deliveries.clear
    get admin_user_path(@sam)
    assert_includes response.body, "Email not confirmed"

    post send_confirmation_admin_user_path(@sam)
    assert_redirected_to admin_user_path(@sam)
    assert_equal [ "sam@example.com" ], ActionMailer::Base.deliveries.last.to

    @sam.update!(confirmed_at: Time.current)
    get admin_user_path(@sam)
    assert_includes response.body, "Email confirmed on"
  end

  test "changing a user's email in admin clears confirmation" do
    @sam.update!(confirmed_at: Time.current)
    patch admin_user_path(@sam), params: { user: { email: "samuel@example.com" } }
    assert_not @sam.reload.confirmed?
  end
end
