class BookingsController < ApplicationController
  before_action :require_client, only: [ :new, :create ]
  before_action :load_venue, only: [ :new, :create ]

  def index
    unless logged_in?
      return login_required("Войдите, чтобы посмотреть свои бронирования.") if request.format.json?

      session[:show_bookings_after_login] = true
      return redirect_to login_path, alert: "Войдите, чтобы посмотреть свои бронирования."
    end

    bookings = current_user.bookings.includes(:booking_status, :review, venue: :city).order(start_at: :desc, id: :desc).to_a
    return render json: { bookings: bookings.map { |booking| booking_json(booking) } } if request.format.json?

    @booking_groups = {
      "Текущие" => %w[pending confirmed],
      "Завершённые" => %w[completed],
      "Отменённые и отклонённые" => %w[cancelled rejected]
    }.transform_values { |codes| bookings.select { |booking| codes.include?(booking.booking_status.code) } }
  end

  def show
    unless logged_in?
      return login_required("Войдите, чтобы посмотреть свои бронирования.") if request.format.json?

      session[:show_bookings_after_login] = true
      return redirect_to login_path, alert: "Войдите, чтобы посмотреть свои бронирования."
    end

    @booking = current_user.bookings.includes(:venue, :review, :booking_status).find(params[:id])
    if request.format.json?
      render json: booking_json(@booking).merge(review: @booking.review && review_json(@booking.review))
    end
  end

  def new
    @booking = current_user.bookings.build(venue: @venue)
    prepare_form(VenueAvailability.date(params[:date]))
  end

  def create
    attributes = params.expect(booking: [ :date, :start_hour, :end_hour, :guest_count, :event_name, :comment ])
    date = VenueAvailability.date(attributes[:date])
    @start_hour = Integer(attributes[:start_hour].to_s, 10, exception: false)
    @end_hour = Integer(attributes[:end_hour].to_s, 10, exception: false)
    @booking = current_user.bookings.build(attributes.slice(:guest_count, :event_name, :comment).merge(venue: @venue))

    if @booking.submit_request(date, @start_hour, @end_hour)
      return render json: booking_json(@booking), status: :created if request.format.json?

      redirect_to my_bookings_path, status: :see_other, notice: "Заявка отправлена. Время зарезервировано."
    else
      if request.format.json?
        status = @booking.errors.of_kind?(:base, :unavailable) ? :conflict : :unprocessable_entity
        return render json: { errors: @booking.errors.to_hash }, status: status
      end

      prepare_form(date)
      render :new, status: :unprocessable_entity
    end
  end

  def cancel
    return login_required("Войдите, чтобы отменить бронирование.") unless logged_in?
    return head :forbidden unless current_user.client?

    booking = current_user.bookings.find(params[:id])
    if booking.transition_to("cancelled")
      return render json: booking_json(booking) if request.format.json?

      redirect_to my_bookings_path, status: :see_other, notice: "Бронирование отменено."
    else
      return render json: { error: "Это бронирование уже нельзя отменить." }, status: :conflict if request.format.json?

      redirect_to my_bookings_path, status: :see_other, alert: "Это бронирование уже нельзя отменить."
    end
  end

  private

  def require_client
    unless logged_in?
      return login_required("Войдите, чтобы забронировать площадку.") if request.format.json?

      session[:booking_venue_id] = params[:venue_id]
      session[:booking_date] = VenueAvailability.date(params[:date])&.iso8601
      return redirect_to login_path, status: :see_other, alert: "Войдите, чтобы забронировать площадку."
    end

    head :forbidden unless current_user.client?
  end

  def load_venue
    @venue = Venue.published.find(params[:venue_id])
  end

  def prepare_form(date)
    @date = [ date || Date.current, Date.current ].max
    @slots = VenueAvailability.new(@venue.id, @date..@date).slots(@venue.id, @date)
  end
end
