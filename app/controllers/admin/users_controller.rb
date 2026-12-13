class Admin::UsersController < ApplicationController
  include AdminAuthenticatable
  layout "admin"
  before_action :require_admin
  before_action :set_user, only: [ :show, :update, :send_confirmation ]

  def index
    @query = params[:q].to_s.strip
    @users = User.order(:first_name, :last_name, :email)
    if @query.present?
      term = "%#{User.sanitize_sql_like(@query.downcase)}%"
      @users = @users.where(
        "LOWER(email) LIKE :t OR LOWER(first_name) LIKE :t OR LOWER(last_name) LIKE :t " \
        "OR LOWER(COALESCE(first_name, '') || ' ' || COALESCE(last_name, '')) LIKE :t",
        t: term
      )
    end
  end

  def show
  end

  def update
    attrs = user_params
    if @user == current_user && attrs.key?(:is_admin) && !ActiveModel::Type::Boolean.new.cast(attrs[:is_admin])
      attrs = attrs.except(:is_admin)
      flash[:alert] = "You can't remove your own admin access."
    end

    if @user.update(attrs)
      redirect_to admin_user_path(@user), notice: "User updated."
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      render :show, status: :unprocessable_entity
    end
  end

  def send_confirmation
    if @user.confirmed?
      redirect_to admin_user_path(@user), notice: "#{@user.email} is already confirmed."
    elsif @user.send_confirmation_email
      redirect_to admin_user_path(@user), notice: "Sent a confirmation email to #{@user.email}."
    else
      redirect_to admin_user_path(@user), alert: "Couldn't send the email. Check the email settings and try again."
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:first_name, :last_name, :email, :is_admin, :street_address, :city, :state, :zip, :instagram_handle)
  end
end
