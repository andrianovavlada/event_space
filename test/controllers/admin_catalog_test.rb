require "test_helper"

class AdminCatalogTest < ActionDispatch::IntegrationTest
  test "administrator manages venues and equipment while retaining booking history" do
    sign_in(users(:administrator))
    get admin_venues_path
    assert_response :success
    assert_select "button", text: "Удалить/снять с публикации"
    get new_admin_venue_path
    assert_response :success
    item = Equipment.create!(name: "Микрофон")

    fields = { name: "Зал администратора", city_id: cities(:sample).id, venue_type_id: venue_types(:sample).id,
      address: "ул. Полевая, 1", description: "Зал для встреч", capacity: 40, hourly_rate: 1500,
      is_active: "1", equipment_item_ids: [ "", item.id ] }
    assert_difference("Venue.count", 1) { post admin_venues_path, params: { venue: fields } }
    assert_redirected_to admin_venues_path
    venue = Venue.find_by!(name: fields[:name])
    assert_equal [ item ], venue.equipment_items.to_a
    get edit_admin_venue_path(venue)
    assert_response :success

    booking = venue.bookings.create!(user: users(:one), start_at: 2.days.ago, end_at: 1.day.ago,
      booking_status: booking_statuses(:completed), guest_count: 3, total_price: 3000)
    patch admin_venue_path(venue), params: { venue: { hourly_rate: 2000, equipment_item_ids: [ "" ] } }
    assert_redirected_to admin_venues_path
    assert_empty venue.reload.equipment_items
    assert_equal 3000, booking.reload.total_price
    assert_no_difference("Venue.count") { delete admin_venue_path(venue) }
    assert_not venue.reload.is_active?
    assert Booking.exists?(booking.id)
    get venue_path(venue)
    assert_response :not_found
    spare = create_venue(name: "Без истории")
    assert_difference("Venue.count", -1) { delete admin_venue_path(spare) }
  end

  test "administrator uploads, appends and replaces venue photos without changing another venue" do
    sign_in(users(:administrator))
    fields = { name: "Зал с фото", city_id: cities(:sample).id, venue_type_id: venue_types(:sample).id,
      address: "ул. Полевая, 1", description: "Зал для встреч", capacity: 40, hourly_rate: 1500 }
    post admin_venues_path, params: { venue: fields.merge(photos: [ photo_upload("hero-background.jpg") ]) }
    assert_redirected_to admin_venues_path
    venue = Venue.find_by!(name: fields[:name])
    original = venue.images_attachments.sole
    assert_equal "image/png", original.blob.content_type
    expected = Digest::SHA256.file(Rails.root.join("app/assets/images/hero-background.jpg")).hexdigest
    assert_equal expected, Digest::SHA256.hexdigest(original.download)

    patch admin_venue_path(venue), params: { venue: { photos: [ png_upload("second.png") ] } }
    assert_redirected_to admin_venues_path
    assert_equal 2, venue.images_attachments.reload.count
    get edit_admin_venue_path(venue)
    assert_select 'input[type=file][name="venue[photos][]"]'
    assert_select ".admin-photos img", count: 2
    get venue_path(venue)
    assert_select ".venue-gallery img", count: 1

    other_venue = venues(:two)
    other_venue.images.attach(io: StringIO.new(Rails.root.join("app/assets/images/hero-background.jpg").binread),
      filename: "other.jpg", content_type: "image/jpeg")
    patch admin_venue_path(venue), params: { venue: { remove_photo_ids: [ other_venue.images_attachments.sole.id ] } }
    assert_response 422
    assert_equal 2, venue.images_attachments.reload.count

    bogus = Rack::Test::UploadedFile.new(Rails.root.join("README.md").to_s, "image/jpeg")
    patch admin_venue_path(venue), params: { venue: { remove_photo_ids: [ original.id ], photos: [ bogus ] } }
    assert_response 422
    assert venue.images_attachments.reload.exists?(original.id)

    patch admin_venue_path(venue), params: { venue: { photos: [ photo_upload("venue-meeting.jpg") ] } }
    assert_response 422
    assert_equal 2, venue.images_attachments.reload.count

    patch admin_venue_path(venue), params: { venue: {
      remove_photo_ids: [ original.id ], photos: [ png_upload("replacement.png") ]
    } }
    assert_redirected_to admin_venues_path
    assert_equal %w[replacement.png second.png], venue.images_attachments.reload.map { |file| file.filename.to_s }.sort

    patch admin_venue_path(venue), params: { venue: { remove_photo_ids: venue.images_attachments.pluck(:id) } }
    assert_redirected_to admin_venues_path
    assert_empty venue.images_attachments.reload
    get venue_path(venue)
    assert_select ".venue-cover-photo[src*='hero-background']"
  end

  test "only administrator edits dictionaries and moderates reviews" do
    venue = venues(:one)
    author = users(:one)
    booking = venue.bookings.create!(user: author, start_at: 2.days.ago, end_at: 1.day.ago,
      booking_status: booking_statuses(:completed), guest_count: 1, total_price: 1000)
    review = booking.create_review!(user: author, venue: venue, rating: 4, body: "Отзыв")
    sign_in(author)
    get admin_venues_path
    assert_response :forbidden
    sign_in(users(:two))
    post admin_catalogs_path("cities"), params: { entry: { name: "Омск" } }
    assert_response :forbidden
    delete admin_review_path(review)
    assert_response :forbidden

    sign_in(users(:administrator))
    %w[cities venue_types equipment].each do |catalog|
      get admin_catalogs_path(catalog)
      assert_response :success
    end
    assert_difference("City.count", 1) do
      post admin_catalogs_path("cities"), params: { entry: { name: "Омск" } }
    end
    city = City.find_by!(name: "Омск")
    patch admin_catalog_path("cities", city), params: { entry: { name: "Томск" } }
    assert_equal "Томск", city.reload.name
    assert_difference("City.count", -1) { delete admin_catalog_path("cities", city) }
    assert_no_difference("City.count") { delete admin_catalog_path("cities", cities(:sample)) }

    get admin_reviews_path
    assert_response :success
    assert_difference("Review.count", -1) { delete admin_review_path(review) }
    assert Booking.exists?(booking.id)
  end

  private

  def photo_upload(filename)
    Rack::Test::UploadedFile.new(Rails.root.join("app/assets/images", filename).to_s, "image/jpeg", true)
  end

  def png_upload(filename)
    # Однопиксельное изображение для проверки нескольких вложений.
    png = Base64.strict_decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a17sAAAAASUVORK5CYII=")
    Rack::Test::UploadedFile.new(StringIO.new(png), "image/png", true, original_filename: filename)
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "Password123" }
  end
end
