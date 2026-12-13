require "test_helper"

class PasswordResetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
    @user = User.create!(email: "sam@example.com", password: "oldpass123", first_name: "Sam")
  end

  test "login pages link to password reset" do
    get login_path
    assert_includes response.body, new_password_reset_path
    get admin_login_path
    assert_includes response.body, new_password_reset_path
  end

  test "sends a reset email, matching the address case-insensitively" do
    post password_resets_path, params: { email: " SAM@example.com " }
    assert_redirected_to login_path
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "sam@example.com" ], mail.to
    assert_match %r{/password/reset/\S+}, mail.text_part.body.to_s
  end

  test "gives the same answer for an unknown email and sends nothing" do
    post password_resets_path, params: { email: "nobody@example.com" }
    assert_redirected_to login_path
    assert_match "If an account exists", flash[:notice]
    assert_empty ActionMailer::Base.deliveries
  end

  test "resets the password, logs in, and the link works only once" do
    token = @user.generate_token_for(:password_reset)
    get edit_password_reset_path(token)
    assert_response :success

    patch password_reset_path(token), params: { password: "newpass456", password_confirmation: "newpass456" }
    assert_redirected_to user_tasks_path
    assert @user.reload.authenticate("newpass456")
    assert @user.confirmed?

    get edit_password_reset_path(token)
    assert_redirected_to new_password_reset_path
  end

  test "rejects mismatched or blank passwords" do
    token = @user.generate_token_for(:password_reset)
    patch password_reset_path(token), params: { password: "newpass456", password_confirmation: "nope" }
    assert_response :unprocessable_entity
    patch password_reset_path(token), params: { password: "", password_confirmation: "" }
    assert_response :unprocessable_entity
    assert @user.reload.authenticate("oldpass123")
  end

  test "expired links are refused" do
    token = @user.generate_token_for(:password_reset)
    travel 61.minutes do
      patch password_reset_path(token), params: { password: "newpass456", password_confirmation: "newpass456" }
      assert_redirected_to new_password_reset_path
    end
    assert @user.reload.authenticate("oldpass123")
  end
end
