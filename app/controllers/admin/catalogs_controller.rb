module Admin
  class CatalogsController < BaseController
    CATALOGS = {
      "cities" => [ City, "Города" ],
      "venue_types" => [ VenueType, "Типы площадок" ],
      "equipment" => [ Equipment, "Оборудование" ]
    }.freeze

    before_action :require_admin
    before_action :load_catalog

    def index
      load_entries
    end

    def create
      save_entry(@model.new)
    end

    def update
      save_entry(@model.find(params[:id]))
    end

    def destroy
      entry = @model.find(params[:id])
      if entry.destroy
        redirect_to admin_catalogs_path(@catalog), status: :see_other, notice: "Запись удалена."
      else
        used_entry
      end
    rescue ActiveRecord::InvalidForeignKey
      used_entry
    end

    private

    def load_catalog
      @catalog = params[:catalog]
      @model, @title = CATALOGS.fetch(@catalog) { raise ActiveRecord::RecordNotFound }
    end

    def load_entries
      @entries = @model.order(:name).to_a
      @new_entry = @model.new
    end

    def save_entry(entry)
      allowed = @model == City ? [ :name ] : [ :name, :description ]
      if entry.update(params.expect(entry: allowed))
        redirect_to admin_catalogs_path(@catalog), status: :see_other, notice: "Справочник обновлён."
      else
        load_entries
        @entries.map! { |item| item.id == entry.id ? entry : item } if entry.persisted?
        @new_entry = entry if entry.new_record?
        render :index, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotUnique
      redirect_to admin_catalogs_path(@catalog), status: :see_other, alert: "Запись с таким названием уже существует."
    end

    def used_entry
      redirect_to admin_catalogs_path(@catalog), status: :see_other, alert: "Запись используется площадками. Удаление недоступно."
    end
  end
end
