class EmailConfirmationsController < ApplicationController
  # Opened from the link in the confirmation email. Works whether or not they're logged in.
  def show
    user = User.find_by_token_for(:email_confirmation, params[:token])
    destination = logged_in? ? profile_path : login_path

    if user
      user.confirm_email!
      redirect_to destination, notice: "Thanks, your email is confirmed."
    else
      redirect_to destination, alert: "That confirmation link is invalid or has expired." +
        (logged_in? ? " You can send a new one below." : " Log in to send a new one from your profile.")
    end
  end

  # "Resend confirmation email" on the profile page.
  def create
    return redirect_to login_path unless logged_in?

    if current_user.confirmed?
      redirect_to profile_path, notice: "Your email is already confirmed."
    elsif current_user.send_confirmation_email
      redirect_to profile_path, notice: "We've sent a confirmation link to #{current_user.email}."
    else
      redirect_to profile_path, alert: "Sorry, we couldn't send the email. Please try again later."
    end
  end
end
