module Admin
  class BookingsController < BaseController
    before_action :require_admin

    def index
      @bookings = Booking.includes(:venue, :user, :booking_status).order(start_at: :desc, id: :desc)
    end

    def status
      code = params[:status_code]
      return head :unprocessable_entity unless %w[confirmed rejected].include?(code)

      booking = Booking.find(params[:id])
      reason = params[:admin_comment]
      reason = reason.strip if reason.is_a?(String)
      if code == "rejected" && (!reason.is_a?(String) || reason.empty? || reason.length > Booking::ADMIN_COMMENT_LIMIT)
        @rejection_booking_id = booking.id
        @rejection_reason = reason if reason.is_a?(String)
        @rejection_error = "Укажите причину отклонения длиной до #{Booking::ADMIN_COMMENT_LIMIT} символов."
        index
        return render :index, status: :unprocessable_entity
      end

      if booking.transition_to(code, admin_comment: reason)
        SettleBookingJob.set(wait_until: booking.end_at).perform_later(booking.id) if code == "confirmed"
        redirect_to admin_bookings_path, status: :see_other, notice: "Статус заявки обновлён."
      else
        redirect_to admin_bookings_path, status: :see_other, alert: "Этот статус уже нельзя изменить."
      end
    end
  end
end
