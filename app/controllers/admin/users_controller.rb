module Admin
  class UsersController < BaseController
    before_action :require_admin

    def index
      personnel, clients = User.includes(:role).order(:name, :id).partition(&:admin?)
      @user_groups = { "Клиенты" => clients, "Персонал" => personnel }
    end
  end
end
