class ReviewsController < ApplicationController
  before_action :load_booking
  before_action :require_reviewable_booking, only: [ :new, :create ]
  before_action :load_review, only: [ :edit, :update, :destroy ]

  def new
    @review = @booking.build_review
  end

  def create
    @review = @booking.build_review(review_params.merge(user: current_user, venue: @booking.venue))
    if @review.save
      return render json: review_json(@review), status: :created if request.format.json?

      redirect_to booking_path(@booking), status: :see_other, notice: "Отзыв опубликован."
    else
      return render json: { errors: @review.errors.to_hash }, status: :unprocessable_entity if request.format.json?

      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    duplicate_review
  end

  def edit
  end

  def update
    if @review.update(review_params)
      return render json: review_json(@review) if request.format.json?

      redirect_to booking_path(@booking), status: :see_other, notice: "Отзыв обновлён."
    else
      return render json: { errors: @review.errors.to_hash }, status: :unprocessable_entity if request.format.json?

      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @review.destroy!
    return head :no_content if request.format.json?

    redirect_to booking_path(@booking), status: :see_other, notice: "Отзыв удалён."
  end

  private

  def load_booking
    return login_required("Войдите, чтобы управлять отзывами.") unless logged_in?

    @booking = current_user.bookings.find(params[:booking_id])
  end

  def require_reviewable_booking
    return head :forbidden unless current_user.client? && @booking.reviewable?
    return unless @booking.review

    duplicate_review
  end

  def duplicate_review
    message = "Для этого бронирования уже есть отзыв."
    if request.format.json?
      render json: { error: message }, status: :conflict
    else
      redirect_to booking_path(@booking), status: :see_other, alert: message
    end
  end

  def load_review
    @review = Review.find_by!(booking: @booking, user: current_user)
  end

  def review_params
    params.expect(review: [ :rating, :body ])
  end
end
