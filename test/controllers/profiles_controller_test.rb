require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
    @user = User.create!(email: "sam@example.com", password: "secret123", first_name: "Sam", confirmed_at: 1.day.ago)
    post login_path, params: { email: @user.email, password: "secret123" }
  end

  test "shows the email and its confirmation status" do
    get profile_path
    assert_select "input[name='user[email]'][value='sam@example.com']"
    assert_includes response.body, "Confirmed on"
    assert_not_includes response.body, "Send confirmation email"
  end

  test "changing the email needs the current password" do
    patch profile_path, params: { user: { email: "new@example.com" } }
    assert_response :unprocessable_entity
    patch profile_path, params: { user: { email: "new@example.com" }, current_password: "wrong" }
    assert_response :unprocessable_entity
    assert_equal "sam@example.com", @user.reload.email
    assert @user.confirmed?
    assert_empty ActionMailer::Base.deliveries
  end

  test "changing the email unconfirms it and sends a confirmation to the new address" do
    patch profile_path, params: { user: { email: " new@example.com " }, current_password: "secret123" }
    assert_redirected_to profile_path
    @user.reload
    assert_equal "new@example.com", @user.email
    assert_not @user.confirmed?
    assert_equal [ "new@example.com" ], ActionMailer::Base.deliveries.last.to

    get profile_path
    assert_includes response.body, "Send confirmation email"
  end

  test "other edits don't need a password or send email" do
    patch profile_path, params: { user: { first_name: "Samuel", email: "sam@example.com" } }
    assert_redirected_to profile_path
    assert_equal "Samuel", @user.reload.first_name
    assert @user.confirmed?
    assert_empty ActionMailer::Base.deliveries
  end

  test "can't take another account's email" do
    User.create!(email: "taken@example.com", password: "secret123")
    patch profile_path, params: { user: { email: "TAKEN@example.com" }, current_password: "secret123" }
    assert_response :unprocessable_entity
    assert_equal "sam@example.com", @user.reload.email
  end
end
