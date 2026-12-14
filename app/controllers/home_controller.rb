class HomeController < ApplicationController
  def index
    @popular_venues = Venue.published.ranked_by_reviews.includes(:venue_type).with_attached_images.limit(3)
  end
end
