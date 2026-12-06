module Admin
  class BaseController < ApplicationController
    private

    def require_admin
      head :forbidden unless current_user&.admin?
    end
  end
end
