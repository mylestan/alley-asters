class UserMailer < ApplicationMailer
  def password_reset(user)
    @user = user
    @url = edit_password_reset_url(user.generate_token_for(:password_reset))
    mail to: user.email, subject: "Reset your Alley Asters password"
  end

  def email_confirmation(user)
    @user = user
    @url = confirm_email_url(user.generate_token_for(:email_confirmation))
    mail to: user.email, subject: "Confirm your email for Alley Asters"
  end
end
