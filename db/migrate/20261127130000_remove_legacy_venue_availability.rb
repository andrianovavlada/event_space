class RemoveLegacyVenueAvailability < ActiveRecord::Migration[8.1]
  def up
    execute "LOCK TABLE availability_blocks IN ACCESS EXCLUSIVE MODE"
    if select_value("SELECT EXISTS (SELECT 1 FROM availability_blocks)")
      raise "availability_blocks содержит данные. Сохраните их и согласуйте перенос перед удалением."
    end

    drop_table :availability_blocks
    remove_column :venues, :availability_configured
  end

  def down
    add_column :venues, :availability_configured, :boolean, null: false, default: false
    create_table :availability_blocks do |t|
      t.references :venue, null: false, foreign_key: true
      t.datetime :start_at, null: false
      t.datetime :end_at, null: false
      t.timestamps
      t.check_constraint "end_at > start_at", name: "availability_blocks_time_order"
    end
  end
end
