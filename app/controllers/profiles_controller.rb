class ProfilesController < ApplicationController
  before_action :require_login

  def show
    render json: user_json(current_user) if request.format.json?
  end

  def edit
    @user = current_user
  end

  def update
    @user = User.find(current_user.id)
    attributes = params.expect(user: [ :name, :email, :phone, :password, :password_confirmation, :password_challenge ])
    attributes[:password_challenge] = attributes[:password_challenge].presence
    if attributes[:password].blank? && attributes[:password_confirmation].blank?
      attributes.delete(:password)
      attributes.delete(:password_confirmation)
    else
      attributes[:password_confirmation] = attributes[:password_confirmation].presence
    end
    @user.assign_attributes(attributes)

    if @user.save(context: :profile)
      if @user.saved_change_to_password_digest? || @user.saved_change_to_email?
        reset_session
        session[:user_id] = @user.id
      end
      return render json: user_json(@user).merge(csrf_token: form_authenticity_token) if request.format.json?

      redirect_to profile_path, status: :see_other, notice: "Профиль обновлён."
    else
      render_profile_errors
    end
  rescue ActiveRecord::RecordNotUnique
    @user.errors.add(:email, :taken)
    render_profile_errors
  end

  private

  def render_profile_errors
    if request.format.json?
      render json: { errors: @user.errors.to_hash }, status: :unprocessable_entity
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def require_login
    return if logged_in?

    login_required("Войдите, чтобы открыть профиль.")
  end
end
