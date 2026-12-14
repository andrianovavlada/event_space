class KeepClientAndAdminRoles < ActiveRecord::Migration[8.1]
  def up
    execute "LOCK TABLE roles, users IN SHARE ROW EXCLUSIVE MODE"
    if select_value("SELECT COUNT(*) FROM users JOIN roles ON roles.id = users.role_id WHERE roles.code = 'admin'").to_i > 1
      raise "В базе несколько администраторов. Сначала выберите аккаунт, который сохранит эту роль."
    end

    execute <<~SQL
      UPDATE users SET role_id = (SELECT id FROM roles WHERE code = 'client')
      WHERE role_id = (SELECT id FROM roles WHERE code = 'employee')
    SQL
    execute "DELETE FROM roles WHERE code = 'employee'"
    add_check_constraint :roles, "code IN ('client', 'admin')", name: "roles_client_or_admin"
    execute <<~SQL
      UPDATE booking_statuses
      SET description = replace(description, 'сотрудником или администратором', 'администратором')
      WHERE code IN ('confirmed', 'rejected')
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Исходные роли бывших сотрудников восстановить автоматически нельзя."
  end
end
