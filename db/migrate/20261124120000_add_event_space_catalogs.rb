class AddEventSpaceCatalogs < ActiveRecord::Migration[8.1]
  ROLE_NAMES = { "client" => "Клиент", "employee" => "Сотрудник", "admin" => "Администратор" }.freeze
  STATUS_NAMES = {
    "pending" => "Ожидает подтверждения", "confirmed" => "Подтверждено",
    "cancelled" => "Отменено", "completed" => "Завершено", "rejected" => "Отклонено"
  }.freeze

  def up
    create_catalog :roles, codes: true
    create_catalog :booking_statuses, codes: true
    create_catalog :venue_types
    create_catalog :equipment
    create_table :venue_equipment do |t|
      t.references :venue, null: false, foreign_key: true, index: false
      t.references :equipment, null: false, foreign_key: { to_table: :equipment }
      t.index [ :venue_id, :equipment_id ], unique: true
    end

    ROLE_NAMES.each { |code, name| insert_catalog_row(:roles, name, code) }
    STATUS_NAMES.each { |code, name| insert_catalog_row(:booking_statuses, name, code) }
    seed_venue_types

    add_column :users, :phone, :string
    add_reference :users, :role, foreign_key: true
    add_index :users, "lower(btrim(email))", unique: true, name: "index_users_on_normalized_email"

    add_reference :venues, :venue_type, foreign_key: true
    add_column :venues, :is_active, :boolean, null: false, default: true
    change_column :venues, :hourly_rate, :decimal, precision: 12, scale: 2

    add_reference :bookings, :booking_status, foreign_key: true
    add_column :bookings, :guest_count, :integer
    add_column :bookings, :event_name, :string
    add_column :bookings, :comment, :text
    add_column :bookings, :total_price, :decimal, precision: 12, scale: 2
    add_index :bookings, [ :venue_id, :booking_status_id, :start_at ]
    add_check_constraint :bookings, "guest_count > 0", name: "bookings_positive_guest_count"
    add_check_constraint :bookings, "total_price >= 0", name: "bookings_nonnegative_total_price"

    backfill_references
    change_column_null :users, :role_id, false
    change_column_null :bookings, :booking_status_id, false
    change_column_null :venues, :venue_type_id, false
    [ :city_id, :name, :address, :description, :capacity, :hourly_rate ].each do |column|
      change_column_null :venues, column, false
    end
    add_check_constraint :venues, "capacity > 0", name: "venues_positive_capacity"
    change_column_null :reviews, :booking_id, false
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Новые справочники и значения могут уже использоваться."
  end

  private

  def create_catalog(table, codes: false)
    create_table table do |t|
      t.string :name, null: false
      t.string :code, null: false if codes
      t.text :description
      t.index :name, unique: true
      t.index :code, unique: true if codes
    end
  end

  def insert_catalog_row(table, name, code)
    execute "INSERT INTO #{quote_table_name(table)} (name, code) VALUES (#{quote(name)}, #{quote(code)})"
  end

  def seed_venue_types
    [ "Конференц-зал", "Переговорная", "Учебный зал", "Лекторий", "Студия", "Лофт", "Другой тип" ].each do |name|
      execute "INSERT INTO venue_types (name) VALUES (#{quote(name)})"
    end
  end

  def backfill_references
    execute <<~SQL
      UPDATE users SET role_id = roles.id FROM roles
      WHERE roles.code = CASE users.role WHEN 0 THEN 'client' WHEN 1 THEN 'employee' END
    SQL
    execute <<~SQL
      UPDATE bookings SET booking_status_id = booking_statuses.id FROM booking_statuses
      WHERE booking_statuses.code = CASE bookings.status
        WHEN 0 THEN 'pending' WHEN 1 THEN 'confirmed' WHEN 2 THEN 'cancelled' WHEN 3 THEN 'completed'
      END
    SQL
    execute <<~SQL
      UPDATE venues SET venue_type_id = venue_types.id FROM venue_types
      WHERE venue_types.name = CASE
        WHEN venues.name LIKE 'Конференц-зал%' THEN 'Конференц-зал'
        WHEN venues.name LIKE 'Переговорная%' THEN 'Переговорная'
        WHEN venues.name LIKE 'Лекторий%' THEN 'Лекторий'
        WHEN venues.name LIKE 'Студия%' THEN 'Студия'
        WHEN venues.name LIKE 'Лофт%' THEN 'Лофт'
        WHEN venues.name IN ('Зал для семинаров', 'Зал «Мастерская»', 'Аудитория «Диалог»') THEN 'Учебный зал'
        ELSE 'Другой тип'
      END
    SQL
  end
end
