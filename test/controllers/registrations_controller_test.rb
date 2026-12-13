require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  def signup_params(overrides = {})
    { user: { first_name: "Sam", last_name: "Rivera", email: "sam@example.com",
              password: "secret123", password_confirmation: "secret123" }.merge(overrides) }
  end

  def with_turnstile_keys
    ENV["TURNSTILE_SITE_KEY"] = "site-key"
    ENV["TURNSTILE_SECRET_KEY"] = "secret-key"
    yield
  ensure
    ENV.delete("TURNSTILE_SITE_KEY")
    ENV.delete("TURNSTILE_SECRET_KEY")
  end

  test "sign-up form asks for first and last name" do
    get signup_path
    assert_response :success
    assert_select "input[name='user[first_name]'][required]"
    assert_select "input[name='user[last_name]'][required]"
    assert_select ".cf-turnstile", count: 0
  end

  test "signing up with names creates the user" do
    assert_difference "User.count", 1 do
      post signup_path, params: signup_params
    end
    user = User.find_by(email: "sam@example.com")
    assert_equal "Sam", user.first_name
    assert_equal "Rivera", user.last_name
  end

  test "signing up without names is rejected" do
    assert_no_difference "User.count" do
      post signup_path, params: signup_params(first_name: "", last_name: " ")
    end
    assert_response :unprocessable_entity
    assert_match "First name can&#39;t be blank", response.body
    assert_match "Last name can&#39;t be blank", response.body
  end

  test "existing users without names can still be saved outside sign-up" do
    user = User.create!(email: "old@example.com", password: "secret123")
    assert user.update(city: "Chicago")
  end

  test "with Turnstile keys set, the widget shows and a missing check is rejected" do
    with_turnstile_keys do
      get signup_path
      assert_select ".cf-turnstile[data-sitekey='site-key']"
      assert_match "challenges.cloudflare.com/turnstile", response.body

      assert_no_difference "User.count" do
        post signup_path, params: signup_params
      end
      assert_response :unprocessable_entity
      assert_match "verification check", response.body
    end
  end
end
