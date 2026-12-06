module Admin
  class VenuesController < BaseController
    PHOTO_TYPES = %w[image/jpeg image/png image/webp].freeze
    PHOTO_LIMIT = 5.megabytes

    before_action :require_admin
    before_action :load_venue, only: [ :edit, :update, :destroy ]
    before_action :load_catalogs, only: [ :new, :create, :edit, :update ]

    def index
      @venues = Venue.includes(:city, :venue_type, :equipment_items).order(:name, :id)
    end

    def new
      @venue = Venue.new
    end

    def create
      @venue = Venue.new
      if save_venue
        redirect_to admin_venues_path, status: :see_other, notice: "Площадка создана."
      else
        render :new, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotFound, ActiveRecord::InvalidForeignKey
      @venue = Venue.new(venue_params.except(:equipment_item_ids, :photos, :remove_photo_ids))
      @venue.errors.add(:base, "Проверьте город, тип и оборудование площадки.")
      render :new, status: :unprocessable_entity
    end

    def edit
    end

    def update
      # Цена, вместимость и публикация меняются под той же блокировкой, что и бронирование.
      if @venue.with_lock { save_venue }
        redirect_to admin_venues_path, status: :see_other, notice: "Площадка обновлена."
      else
        render :edit, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotFound, ActiveRecord::InvalidForeignKey
      @venue.errors.add(:base, "Проверьте город, тип и оборудование площадки.")
      render :edit, status: :unprocessable_entity
    end

    def destroy
      archived = @venue.with_lock do
        if @venue.bookings.exists? || @venue.reviews.exists?
          @venue.update!(is_active: false)
          true
        else
          @venue.destroy!
          false
        end
      end
      message = archived ? "Площадка снята с публикации. История сохранена." : "Площадка удалена."
      redirect_to admin_venues_path, status: :see_other, notice: message
    end

    private

    def load_venue
      @venue = Venue.find(params[:id])
    end

    def load_catalogs
      @cities = City.order(:name)
      @types = VenueType.order(:name)
      @equipment = Equipment.order(:name)
    end

    def venue_params
      params.expect(venue: [ :name, :address, :description, :city_id, :venue_type_id,
        :capacity, :hourly_rate, :is_active, equipment_item_ids: [], photos: [], remove_photo_ids: [] ])
    end

    def save_venue
      attributes = venue_params
      uploads = Array(attributes.delete(:photos)).reject(&:blank?)
      removals = Array(attributes.delete(:remove_photo_ids)).reject(&:blank?).map(&:to_s)
      if uploads.any? || removals.any?
        @existing_photos = @venue.images_attachments.includes(:blob).to_a
        attachments = uploads.map { |file| photo_attachment(file) }
        if attachments.any?(&:nil?)
          @venue.assign_attributes(attributes.except(:equipment_item_ids))
          @venue.errors.add(:base, "Загрузите изображения JPEG, PNG или WebP размером до 5 МБ каждое.")
          return false
        end
        unless (removals - @existing_photos.map { |photo| photo.id.to_s }).empty?
          @venue.errors.add(:base, "Выберите для удаления фотографии этой площадки.")
          return false
        end

        retained = @existing_photos.reject { |photo| removals.include?(photo.id.to_s) }
        attributes[:images] = retained.map(&:blob) + attachments
      end

      @venue.update(attributes)
    end

    def photo_attachment(file)
      return unless file.is_a?(ActionDispatch::Http::UploadedFile) && file.size.between?(1, PHOTO_LIMIT)

      io = file.tempfile
      io.binmode
      content_type = Marcel::MimeType.for(io)
      io.rewind
      return unless PHOTO_TYPES.include?(content_type)

      { io: io, filename: file.original_filename, content_type: content_type, identify: false }
    end
  end
end
