require "test_helper"

class EmailConfirmationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "signing up sends a confirmation email and leaves the user unconfirmed" do
    post signup_path, params: { user: { first_name: "New", last_name: "Person", email: "new@example.com", password: "secret123", password_confirmation: "secret123" } }
    user = User.find_by!(email: "new@example.com")
    assert_not user.confirmed?
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "new@example.com" ], mail.to
    assert_match %r{/confirm-email/\S+}, mail.text_part.body.to_s
  end

  test "the emailed link confirms the user" do
    user = User.create!(email: "sam@example.com", password: "secret123")
    get confirm_email_path(user.generate_token_for(:email_confirmation))
    assert_redirected_to login_path
    assert user.reload.confirmed?
  end

  test "a link for an old email address no longer works" do
    user = User.create!(email: "sam@example.com", password: "secret123")
    token = user.generate_token_for(:email_confirmation)
    user.update!(email: "samuel@example.com")
    get confirm_email_path(token)
    assert_not user.reload.confirmed?
  end

  test "changing the email clears confirmation" do
    user = User.create!(email: "sam@example.com", password: "secret123", confirmed_at: Time.current)
    user.update!(first_name: "Sam")
    assert user.reload.confirmed?
    user.update!(email: "samuel@example.com")
    assert_not user.reload.confirmed?
  end

  test "a logged-in user can resend the confirmation email from their profile" do
    user = User.create!(email: "sam@example.com", password: "secret123")
    post login_path, params: { email: user.email, password: "secret123" }
    get profile_path
    assert_includes response.body, "Resend confirmation email"

    post resend_email_confirmation_path
    assert_redirected_to profile_path
    assert_equal [ "sam@example.com" ], ActionMailer::Base.deliveries.last.to

    get confirm_email_path(user.generate_token_for(:email_confirmation))
    assert_redirected_to profile_path
    get profile_path
    assert_includes response.body, "Confirmed on"
  end
end
