# Preview at http://localhost:3000/rails/mailers/user_mailer
class UserMailerPreview < ActionMailer::Preview
  def password_reset
    UserMailer.password_reset(sample_user)
  end

  def email_confirmation
    UserMailer.email_confirmation(sample_user)
  end

  private

  def sample_user
    User.first || User.new(email: "someone@example.com", first_name: "Sam", password: "example-password")
  end
end
