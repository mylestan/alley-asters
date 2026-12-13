class PasswordResetsController < ApplicationController
  before_action :set_user_by_token, only: [ :edit, :update ]

  def new
  end

  # Always gives the same answer, so the form can't be used to find out who has an account.
  def create
    if (user = User.find_by_email(params[:email]))
      user.send_password_reset_email
    end
    redirect_to login_path, notice: "If an account exists for that email, we've sent a link to reset the password. It works for 1 hour."
  end

  def edit
  end

  def update
    if params[:password].blank?
      flash.now[:alert] = "Please enter a new password."
      return render :edit, status: :unprocessable_entity
    end

    if @user.update(password: params[:password], password_confirmation: params[:password_confirmation])
      @user.confirm_email! # They proved they can read email sent to this address.
      reset_session
      session[:user_id] = @user.id
      redirect_to user_tasks_path, notice: "Your password has been changed and you're logged in."
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user_by_token
    @token = params[:token]
    @user = User.find_by_token_for(:password_reset, @token)
    unless @user
      redirect_to new_password_reset_path, alert: "That reset link is invalid or has expired. Please request a new one."
    end
  end
end
