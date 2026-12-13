class ProfilesController < ApplicationController
  before_action :require_login

  def edit
    @user = current_user
  end

  def update
    @user = current_user
    attrs = profile_params
    attrs[:email] = attrs[:email].to_s.strip if attrs.key?(:email)
    changing_email = attrs.key?(:email) && attrs[:email] != @user.email

    # The email is where password resets go, so changing it needs the current password.
    if changing_email && !@user.authenticate(params[:current_password].to_s)
      @user.assign_attributes(attrs)
      flash.now[:alert] = "To change your email, enter your current password."
      return render :edit, status: :unprocessable_entity
    end

    if @user.update(attrs)
      if @user.saved_change_to_email?
        if @user.send_confirmation_email
          redirect_to profile_path, notice: "Profile updated. We've sent a confirmation link to #{@user.email}."
        else
          redirect_to profile_path, alert: "Profile updated, but we couldn't send the confirmation email. Try the resend button below."
        end
      else
        redirect_to profile_path, notice: "Profile updated."
      end
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def require_login
    redirect_to login_path unless logged_in?
  end

  def profile_params
    params.require(:user).permit(:first_name, :last_name, :email, :street_address, :city, :state, :zip, :latitude, :longitude, :instagram_handle)
  end
end
