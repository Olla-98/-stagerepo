class SessionsController < ApplicationController
  before_action :authenticate_request, only: :destroy

  def create
    email = User.normalize_email(params[:email])
    return render_api_error("invalid_email", :unprocessable_entity) unless URI::MailTo::EMAIL_REGEXP.match?(email)

    user = User.find_by(email: email)
    return render_api_error("dashboard_user_not_found", :not_found) unless user

    code = format("%06d", SecureRandom.random_number(1_000_000))
    user.login_code_digest = BCrypt::Password.create(code)
    user.login_code_expires_at = 10.minutes.from_now
    user.save!
    LoginCodeMailer.with(email: email, code: code).code.deliver_now
    render json: { message_code: "login_code_sent" }, status: :accepted
  end

  def verify
    email = User.normalize_email(params[:email])
    user = User.find_by(email: email)
    unless user&.login_code_valid?(params[:code])
      return render_api_error("invalid_or_expired_code", :unauthorized)
    end

    user.consume_login_code!
    user.issue_api_token!
    render json: { token: user.api_token, user: { id: user.id, name: user.name, email: user.email } }, status: :ok
  end

  def destroy
    current_user.revoke_api_token!
    head :no_content
  end

  private

  def render_api_error(code, status)
    render json: { error_code: code }, status: status
  end
end
