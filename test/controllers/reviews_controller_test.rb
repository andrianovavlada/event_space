require "test_helper"

class ReviewsControllerTest < ActionDispatch::IntegrationTest
  test "client manages one review for a completed booking" do
    booking = create_booking(users(:one), :completed)
    sign_in(users(:one))

    get new_booking_review_path(booking)
    assert_response :success
    assert_select "form[action=?]", booking_review_path(booking)

    assert_no_difference("Review.count") do
      post booking_review_path(booking), params: { review: { rating: "4.5", body: "Отзыв" } }
    end
    assert_response 422

    assert_difference("Review.count", 1) do
      post booking_review_path(booking), params: { review: { rating: 5, body: "Отзыв", user_id: users(:two).id } }
    end
    assert_redirected_to booking_path(booking)
    assert_equal users(:one), booking.review.user
    assert_equal booking.venue, booking.review.venue

    assert_no_difference("Review.count") do
      post booking_review_path(booking), params: { review: { rating: 4, body: "Повтор" } }
    end
    assert_redirected_to booking_path(booking)

    get edit_booking_review_path(booking)
    assert_response :success
    patch booking_review_path(booking), params: { review: { rating: 4, body: "Уточнённый отзыв" } }
    assert_redirected_to booking_path(booking)
    assert_equal 4, booking.review.reload.rating
    get venue_path(booking.venue)
    assert_select ".venue-reviews p", text: "Уточнённый отзыв"

    assert_difference("Review.count", -1) { delete booking_review_path(booking) }
    assert_redirected_to booking_path(booking)
  end

  test "cannot review a current booking or access another user's booking and review" do
    client = users(:one)
    own = create_booking(client, :confirmed)
    other = create_booking(users(:two), :completed)
    review = other.create_review!(user: other.user, venue: other.venue, rating: 4, body: "Чужой отзыв")
    sign_in(client)

    post booking_review_path(own), params: { review: { rating: 5, body: "Ранний отзыв" } }
    assert_response :forbidden
    get booking_path(other)
    assert_response :not_found
    patch booking_review_path(other), params: { review: { rating: 1, body: "Подмена" } }
    assert_response :not_found
    delete booking_review_path(other)
    assert_response :not_found
    assert_equal "Чужой отзыв", review.reload.body
  end

  private

  def create_booking(user, status)
    user.bookings.create!(venue: create_venue(name: "Зал для отзыва"),
      start_at: 2.days.ago, end_at: 1.day.ago, booking_status: booking_statuses(status), guest_count: 1, total_price: 1000)
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "Password123" }
  end
end
