class UsersController < ApplicationController
  before_action :authenticate_request, only: [ :me ]

  def me
    render json: {
      id: current_user.id,
      name: current_user.name,
      email: current_user.email
    }, status: :ok
  end

end
