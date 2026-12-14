class RemoveLegacyRoleAndStatus < ActiveRecord::Migration[8.1]
  def up
    remove_column :users, :role
    remove_check_constraint :bookings, name: "bookings_valid_status"
    remove_column :bookings, :status
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Старые поля не представляют администратора и отклонённые заявки."
  end
end
