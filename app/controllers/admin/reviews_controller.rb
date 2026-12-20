module Admin
  class ReviewsController < BaseController
    before_action :require_admin

    def index
      @reviews = Review.includes(:user, :venue).order(created_at: :desc, id: :desc)
    end

    def destroy
      Review.find(params[:id]).destroy!
      redirect_to admin_reviews_path, status: :see_other, notice: "Отзыв удалён."
    end
  end
end
