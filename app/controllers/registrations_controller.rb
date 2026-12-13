class RegistrationsController < ApplicationController
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    unless Turnstile.verify(params[Turnstile::RESPONSE_PARAM], request.remote_ip)
      flash.now[:alert] = "Please complete the verification check and try again."
      return render :new, status: :unprocessable_entity
    end

    if @user.save(context: :signup)
      @user.send_confirmation_email
      redirect_to root_path, notice: "Account created! Check your email to confirm your address. An admin will grant you access."
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:first_name, :last_name, :email, :password, :password_confirmation)
  end
end
